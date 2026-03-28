import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

/// ─────────────────────────────────────────────────────────────
/// TOKEN SERVICE
///
/// Centralises all token-related Firestore operations so that
/// BookAppointmentController, TrackBookingController, and the
/// doctor dashboard all share the same logic.
///
/// Firestore structure:
///   appointments/{id}
///     tokenNumber        : int   — patient's token (1-based)
///     tokenStatus        : String — 'waiting' | 'called' | 'serving'
///                                   | 'done' | 'missed' | 'requeued'
///     requeued           : bool  — true if patient missed & re-queued
///     originalToken      : int?  — token before re-queue
///
///   token_counters/{doctorId_date}
///     currentToken       : int    — token being served RIGHT NOW
///     lastIssuedToken    : int    — highest token issued so far
///     doctorId           : String
///     date               : String  (yyyy-MM-dd)
///     avgMinutesPerToken : int    — rolling average (default 10)
///     isOnBreak          : bool   — true when nurse triggers break
///     breakStartedAt     : String — HH:mm when break started
///     updatedAt          : Timestamp
/// ─────────────────────────────────────────────────────────────
class TokenService {
  TokenService._();
  static final TokenService instance = TokenService._();

  final FirebaseFirestore _db   = FirebaseFirestore.instance;
  final FirebaseAuth      _auth = FirebaseAuth.instance;

  // ── Counter document ID ─────────────────────────────────────
  static String counterId(String doctorId, String date) =>
      '${doctorId}_$date';

  // ═══════════════════════════════════════════════════════════
  // ISSUE NEXT TOKEN
  // Uses a Firestore transaction to atomically increment
  // lastIssuedToken and return the new token number.
  // ═══════════════════════════════════════════════════════════
  Future<int> issueToken({
    required String doctorId,
    required String date,
    int avgMinutesPerToken = 10,
  }) async {
    final ref = _db.collection('token_counters').doc(counterId(doctorId, date));

    int newToken = 1;
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) {
        newToken = 1;
        tx.set(ref, {
          'doctorId':           doctorId,
          'date':               date,
          'currentToken':       0,
          'lastIssuedToken':    1,
          'avgMinutesPerToken': avgMinutesPerToken,
          'updatedAt':          FieldValue.serverTimestamp(),
        });
      } else {
        final last = (snap.data()!['lastIssuedToken'] as int? ?? 0);
        newToken = last + 1;
        tx.update(ref, {
          'lastIssuedToken': newToken,
          'updatedAt':       FieldValue.serverTimestamp(),
        });
      }
    });
    return newToken;
  }

  // ═══════════════════════════════════════════════════════════
  // RE-QUEUE MISSED PATIENT — inserted as NEXT in line
  //
  // If doctor is on #5 and patient missed #3,
  // they get #6 — right after the current token.
  // All patients waiting at #6+ are shifted up by 1.
  // ═══════════════════════════════════════════════════════════
  Future<int> requeuePatient({
    required String appointmentId,
    required String doctorId,
    required String date,
    required int    originalToken,
  }) async {
    final ref = _db.collection('token_counters').doc(counterId(doctorId, date));

    int newToken = 1;
    int currentToken = 0;
    int lastToken = 0;

    // ── Step 1: read counter and compute newToken ──────────
    final counterSnap = await ref.get();
    if (counterSnap.exists) {
      currentToken = _toSafeInt(counterSnap.data()!['currentToken']) ?? 0;
      lastToken    = _toSafeInt(counterSnap.data()!['lastIssuedToken']) ?? 0;
    }

    // Insert immediately after currentToken (next in line)
    newToken = currentToken + 1;

    // ── Step 2: shift all waiting/called patients >= newToken up by 1 ──
    final waitingSnap = await _db
        .collection('appointments')
        .where('doctorId',    isEqualTo: doctorId)
        .where('date',        isEqualTo: date)
        .where('tokenStatus', whereIn: ['waiting', 'called'])
        .get();

    final batch = _db.batch();
    for (final doc in waitingSnap.docs) {
      if (doc.id == appointmentId) continue; // skip self
      final t = _toSafeInt(doc.data()['tokenNumber']) ?? 0;
      if (t >= newToken) {
        batch.update(doc.reference, {
          'tokenNumber': t + 1,
          'updatedAt':   FieldValue.serverTimestamp(),
        });
      }
    }
    await batch.commit();

    // ── Step 3: update counter lastIssuedToken ──────────────
    if (counterSnap.exists) {
      await ref.update({
        'lastIssuedToken': lastToken + 1,
        'updatedAt':       FieldValue.serverTimestamp(),
      });
    } else {
      await ref.set({
        'doctorId':           doctorId,
        'date':               date,
        'currentToken':       0,
        'lastIssuedToken':    newToken,
        'avgMinutesPerToken': 10,
        'updatedAt':          FieldValue.serverTimestamp(),
      });
    }

    // ── Step 4: assign newToken to missed patient ───────────
    await _db.collection('appointments').doc(appointmentId).update({
      'tokenNumber':   newToken,
      'tokenStatus':   'waiting',
      'requeued':      true,
      'originalToken': originalToken,
      'updatedAt':     FieldValue.serverTimestamp(),
    });

    return newToken;
  }

  // ═══════════════════════════════════════════════════════════
  // MARK TOKEN AS MISSED
  // Called by doctor dashboard when advancing past a token.
  // ═══════════════════════════════════════════════════════════
  Future<void> markTokenMissed({
    required String appointmentId,
  }) async {
    await _db.collection('appointments').doc(appointmentId).update({
      'tokenStatus': 'missed',
      'updatedAt':   FieldValue.serverTimestamp(),
    });
  }

  // ═══════════════════════════════════════════════════════════
  // ADVANCE CURRENT TOKEN (doctor action)
  // Increments currentToken in the counter doc and marks the
  // previous appointment as 'called'.
  // ═══════════════════════════════════════════════════════════
  Future<void> advanceToken({
    required String doctorId,
    required String date,
  }) async {
    final ref = _db.collection('token_counters').doc(counterId(doctorId, date));

    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final current = (snap.data()!['currentToken'] as int? ?? 0);
      tx.update(ref, {
        'currentToken': current + 1,
        'updatedAt':    FieldValue.serverTimestamp(),
      });
    });

    // Mark that token's appointment as 'called'
    final counterSnap = await ref.get();
    if (!counterSnap.exists) return;
    final calledToken = counterSnap.data()!['currentToken'] as int;

    final snap = await _db
        .collection('appointments')
        .where('doctorId',     isEqualTo: doctorId)
        .where('date',         isEqualTo: date)
        .where('tokenNumber',  isEqualTo: calledToken)
        .where('tokenStatus',  isEqualTo: 'waiting')
        .limit(1)
        .get();

    if (snap.docs.isNotEmpty) {
      await snap.docs.first.reference.update({
        'tokenStatus': 'called',
        'updatedAt':   FieldValue.serverTimestamp(),
      });
    }
  }

  // ═══════════════════════════════════════════════════════════
  // LIVE COUNTER STREAM
  // Used by patient tracking screen for real-time updates.
  // ═══════════════════════════════════════════════════════════
  Stream<DocumentSnapshot<Map<String, dynamic>>> counterStream(
      String doctorId, String date) {
    return _db
        .collection('token_counters')
        .doc(counterId(doctorId, date))
        .snapshots();
  }

  // ═══════════════════════════════════════════════════════════
  // GET COUNTER (one-shot)
  // ═══════════════════════════════════════════════════════════
  Future<Map<String, dynamic>?> getCounter(
      String doctorId, String date) async {
    final snap = await _db
        .collection('token_counters')
        .doc(counterId(doctorId, date))
        .get();
    return snap.exists ? snap.data() : null;
  }

  // ═══════════════════════════════════════════════════════════
  // ESTIMATED WAIT (minutes)
  // ═══════════════════════════════════════════════════════════
  int estimatedWaitMinutes({
    required int myToken,
    required int currentToken,
    required int avgMinutesPerToken,
  }) {
    final ahead = myToken - currentToken;
    if (ahead <= 0) return 0;
    return ahead * avgMinutesPerToken;
  }

  // ═══════════════════════════════════════════════════════════
  // TOKEN STATUS LABEL
  // ═══════════════════════════════════════════════════════════
  static String statusLabel(String tokenStatus, int myToken, int currentToken) {
    switch (tokenStatus) {
      case 'called':
        return '🔔 Your token is being called!';
      case 'serving':
        return '✅ You are being served';
      case 'done':
        return '✅ Consultation completed';
      case 'missed':
        return '⚠️ Your token was missed';
      case 'requeued':
        return '🔄 Re-queued with new token';
      case 'waiting':
        if (currentToken == 0)   return '⏳ Waiting to start';
        if (myToken - currentToken == 1)
          return '🟡 Next up! Be ready';
        if (myToken <= currentToken) return '⚠️ Token passed — tap Re-queue';
        return '⏳ Waiting — ${myToken - currentToken} ahead of you';
      default:
        return '⏳ Waiting';
    }
  }

  // ═══════════════════════════════════════════════════════════
  // COLOR FOR STATUS
  // ═══════════════════════════════════════════════════════════
  static Color statusColor(String tokenStatus, int myToken, int currentToken) {
    switch (tokenStatus) {
      case 'called':   return const Color(0xFF0EA5A0);
      case 'serving':  return const Color(0xFF10B981);
      case 'done':     return const Color(0xFF10B981);
      case 'missed':   return const Color(0xFFEF4444);
      case 'requeued': return const Color(0xFF8B5CF6);
      case 'waiting':
        if (myToken <= currentToken && currentToken > 0)
          return const Color(0xFFEF4444);
        if (myToken - currentToken == 1)
          return const Color(0xFFF59E0B);
        return const Color(0xFF64748B);
      default: return const Color(0xFF64748B);
    }
  }

  // ═══════════════════════════════════════════════════════════
  // START BREAK (nurse action)
  // Sets isOnBreak = true in the token_counters doc.
  // All patients streaming this doc see the break banner instantly.
  // ═══════════════════════════════════════════════════════════
  Future<void> startBreak({
    required String doctorId,
    required String date,
  }) async {
    final ref = _db
        .collection('token_counters')
        .doc(counterId(doctorId, date));

    final now = TimeOfDay.now();
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}';

    // Create counter doc if it doesn't exist yet
    final snap = await ref.get();
    if (!snap.exists) {
      await ref.set({
        'doctorId':           doctorId,
        'date':               date,
        'currentToken':       0,
        'lastIssuedToken':    0,
        'avgMinutesPerToken': 10,
        'isOnBreak':          true,
        'breakStartedAt':     timeStr,
        'updatedAt':          FieldValue.serverTimestamp(),
      });
    } else {
      await ref.update({
        'isOnBreak':      true,
        'breakStartedAt': timeStr,
        'updatedAt':      FieldValue.serverTimestamp(),
      });
    }
  }

  // ═══════════════════════════════════════════════════════════
  // END BREAK (nurse action)
  // Sets isOnBreak = false — patients see queue resume instantly.
  // ═══════════════════════════════════════════════════════════
  Future<void> endBreak({
    required String doctorId,
    required String date,
  }) async {
    final ref = _db
        .collection('token_counters')
        .doc(counterId(doctorId, date));

    final snap = await ref.get();
    if (snap.exists) {
      await ref.update({
        'isOnBreak':      false,
        'breakStartedAt': '',
        'updatedAt':      FieldValue.serverTimestamp(),
      });
    }
  }

  // ── Internal safe int helper ─────────────────────────────
  static int? _toSafeInt(dynamic v) {
    if (v == null)   return null;
    if (v is int)    return v;
    if (v is double) return v.toInt();
    if (v is String) return int.tryParse(v);
    return null;
  }
}