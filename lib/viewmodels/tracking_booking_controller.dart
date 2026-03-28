import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:medimeet_app/services/token_services.dart';

class TrackBookingController extends GetxController {
  final FirebaseAuth      _auth      = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  var bookings  = <Map<String, dynamic>>[].obs;
  var isLoading = true.obs;

  // ── Live token counter per booking (keyed by appointmentId) ─
  /// Populated when the patient opens the live-tracking panel.
  final Map<String, RxMap<String, dynamic>> liveCounters = {};

  String get _uid => _auth.currentUser?.uid ?? '';

  // ── Doctor break time cache (doctorId → {breakFrom, breakTo}) ──
  final Map<String, Map<String, String>> _doctorBreakCache = {};

  Future<Map<String, String>> _getDoctorBreakTime(String doctorId) async {
    if (doctorId.isEmpty) return {'breakFrom': '', 'breakTo': ''};
    if (_doctorBreakCache.containsKey(doctorId)) {
      return _doctorBreakCache[doctorId]!;
    }
    try {
      final doc = await _firestore.collection('doctors').doc(doctorId).get();
      if (doc.exists) {
        final d = doc.data()!;
        final result = {
          'breakFrom': (d['breakFrom'] ?? '').toString(),
          'breakTo':   (d['breakTo']   ?? '').toString(),
        };
        _doctorBreakCache[doctorId] = result;
        return result;
      }
    } catch (e) {
      debugPrint('_getDoctorBreakTime error: $e');
    }
    return {'breakFrom': '', 'breakTo': ''};
  }

  /// Safely converts int / double / String to int (Firestore type-safety).
  static int _safeInt(dynamic v, [int fallback = 0]) {
    if (v == null)   return fallback;
    if (v is int)    return v;
    if (v is double) return v.toInt();
    if (v is String) return int.tryParse(v) ?? fallback;
    return fallback;
  }

  @override
  void onInit() {
    super.onInit();
    loadBookings();
  }

  // ═══════════════════════════════════════════════════════════
  // LOAD BOOKINGS
  // ═══════════════════════════════════════════════════════════
  Future<void> loadBookings() async {
    try {
      isLoading.value = true;
      if (_uid.isEmpty) return;

      final snap = await _firestore
          .collection('appointments')
          .where('patientId', isEqualTo: _uid)
          .get();

      final List<Map<String, dynamic>> list = [];
      for (final doc in snap.docs) {
        final data   = doc.data();
        final status = (data['status'] as String? ?? '').toLowerCase().trim();

        // Hide old rescheduled appointments
        if (status == 'rescheduled') continue;

        String createdAtStr = '';
        String paidAtStr    = '';
        final cTs = data['createdAt'];
        final pTs = data['paidAt'];
        if (cTs is Timestamp) {
          createdAtStr =
              DateFormat('MMM d, yyyy  hh:mm a').format(cTs.toDate());
        }
        if (pTs is Timestamp) {
          paidAtStr =
              DateFormat('MMM d, yyyy  hh:mm a').format(pTs.toDate());
        }

        // Fetch doctor's break time (cached by doctorId)
        final dId = (data['doctorId'] ?? '') as String;
        final breakInfo = await _getDoctorBreakTime(dId);

        list.add({
          'id':              doc.id,
          'doctorName':      data['doctorName']      ?? 'Doctor',
          'doctorId':        data['doctorId']        ?? '',
          'specialization':  data['specialization']  ?? '',
          'hospitalName':    data['hospitalName']    ?? '',
          'date':            data['date']            ?? '',
          'tokenNumber':     _safeInt(data['tokenNumber']),
          'timeSlot':        data['timeSlot']        ?? '',
          'tokenStatus':     data['tokenStatus']     ?? 'waiting',
          'requeued':        data['requeued']        ?? false,
          'originalToken':   data['originalToken'],
          'status':          data['status']          ?? 'pending',
          'appointmentType': data['appointmentType'] ?? 'Consultation',
          'consultationFee': (data['consultationFee'] ?? 0).toDouble(),
          'amountPaid':      (data['amountPaid']      ?? 0).toDouble(),
          'remainingAmount': (data['remainingAmount'] ?? 0).toDouble(),
          'paymentStatus':   data['paymentStatus']   ?? 'unpaid',
          'paymentId':       data['paymentId']       ?? '',
          'refundStatus':    data['refundStatus']    ?? 'none',
          'refundAmount':    (data['refundAmount']   ?? 0).toDouble(),
          'notes':           data['notes']           ?? '',
          'createdAt':       createdAtStr,
          'paidAt':          paidAtStr,
          'doctorEmail':     data['doctorEmail']     ?? '',
          'patientName':     data['patientName']     ?? '',
          'rescheduleCount': _safeInt(data['rescheduleCount']),
          'breakFrom':       breakInfo['breakFrom'] ?? '',
          'breakTo':         breakInfo['breakTo']   ?? '',
        });
      }

      // Sort: today first, then by date descending
      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
      list.sort((a, b) {
        final da = a['date'] as String;
        final db = b['date'] as String;
        if (da == today && db != today) return -1;
        if (db == today && da != today) return  1;
        return db.compareTo(da);
      });
      bookings.value = list;
    } catch (e) {
      debugPrint('❌ TRACK BOOKING ERROR: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // ═══════════════════════════════════════════════════════════
  // SUBSCRIBE TO LIVE TOKEN COUNTER + APPOINTMENT STATUS
  //
  // Two streams per booking:
  //   1. token_counters — live currentToken (who doctor is seeing now)
  //   2. appointments/{id} — live tokenStatus changes
  //      (called / serving / missed / done) set by nurse
  // ═══════════════════════════════════════════════════════════
  void subscribeToCounter(String appointmentId, String doctorId, String date) {
    if (liveCounters.containsKey(appointmentId)) return; // already subscribed

    // ── Stream 1: token counter (Now Serving, Last Issued) ──
    final rx = RxMap<String, dynamic>({
      'currentToken':       0,
      'lastIssuedToken':    0,
      'avgMinutesPerToken': 10,
    });
    liveCounters[appointmentId] = rx;

    TokenService.instance.counterStream(doctorId, date).listen((snap) {
      if (snap.exists) {
        rx.value = Map<String, dynamic>.from(snap.data()!);
      }
    });

    // ── Stream 2: appointment doc — live tokenStatus ─────────
    // When nurse calls, marks serving, or marks no-show,
    // the patient's panel updates in real-time without refresh.
    _firestore
        .collection('appointments')
        .doc(appointmentId)
        .snapshots()
        .listen((snap) {
      if (!snap.exists) return;
      final data        = snap.data()!;
      final newStatus   = (data['tokenStatus'] ?? 'waiting') as String;
      final newToken    = _safeInt(data['tokenNumber']);
      final newRequeued = data['requeued'] ?? false;

      final idx = bookings.indexWhere((b) => b['id'] == appointmentId);
      if (idx != -1) {
        final current = bookings[idx];
        // Only update if something actually changed
        if (current['tokenStatus'] != newStatus ||
            current['tokenNumber'] != newToken) {
          final updated = Map<String, dynamic>.from(current);
          updated['tokenStatus'] = newStatus;
          updated['tokenNumber'] = newToken;
          updated['requeued']    = newRequeued;
          bookings[idx] = updated;
          debugPrint('Live update: appt=$appointmentId '
              'tokenStatus=$newStatus token=#$newToken');
        }
      }
    });
  }

  // ═══════════════════════════════════════════════════════════
  // CONFIRM PATIENT ENTERED ROOM
  // Patient taps this after their token is called.
  // Sets tokenStatus = 'serving' → nurse sees they entered.
  // ═══════════════════════════════════════════════════════════
  Future<void> confirmPatientEntered({
    required String appointmentId,
    required int    tokenNumber,
  }) async {
    try {
      await _firestore.collection('appointments').doc(appointmentId).update({
        'tokenStatus': 'serving',
        'updatedAt':   FieldValue.serverTimestamp(),
      });

      // Update local list instantly
      final idx = bookings.indexWhere((b) => b['id'] == appointmentId);
      if (idx != -1) {
        final updated = Map<String, dynamic>.from(bookings[idx]);
        updated['tokenStatus'] = 'serving';
        bookings[idx] = updated;
      }

      Get.snackbar(
        'Confirmed!',
        'Doctor has been notified you have entered the room.',
        snackPosition:   SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF10B981).withOpacity(0.12),
        colorText:       const Color(0xFF10B981),
        margin:          const EdgeInsets.all(16),
        borderRadius:    12,
        icon: const Icon(Icons.login_rounded, color: Color(0xFF10B981)),
      );
    } catch (e) {
      debugPrint('confirmPatientEntered error: $e');
      Get.snackbar('Error', 'Could not update status. Please try again.',
          snackPosition:   SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFFEF4444).withOpacity(0.12),
          colorText:       const Color(0xFFEF4444),
          margin:          const EdgeInsets.all(16),
          borderRadius:    12);
    }
  }

  // ═══════════════════════════════════════════════════════════
  // RE-QUEUE MISSED TOKEN
  // ═══════════════════════════════════════════════════════════
  Future<void> requeueToken({
    required String appointmentId,
    required String doctorId,
    required String date,
    required int    originalToken,
    required String patientName,
  }) async {
    // Confirm dialog
    Get.dialog(
      AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: const Row(children: [
          Icon(Icons.refresh_rounded, color: Color(0xFF8B5CF6), size: 22),
          SizedBox(width: 10),
          Text('Re-queue Token?',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A))),
        ]),
        content: Text(
          'You missed token #$originalToken.\n\n'
          'We will assign you a new token at the end of today\'s queue. '
          'You can still see the doctor today.',
          style: const TextStyle(fontSize: 13, color: Color(0xFF64748B),
              height: 1.5),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Get.back(),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF64748B),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Get.back();
              await _performRequeue(
                appointmentId: appointmentId,
                doctorId:      doctorId,
                date:          date,
                originalToken: originalToken,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8B5CF6),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Yes, Re-queue',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Future<void> _performRequeue({
    required String appointmentId,
    required String doctorId,
    required String date,
    required int    originalToken,
  }) async {
    try {
      final newToken = await TokenService.instance.requeuePatient(
        appointmentId: appointmentId,
        doctorId:      doctorId,
        date:          date,
        originalToken: originalToken,
      );

      // Update local list
      final idx = bookings.indexWhere((b) => b['id'] == appointmentId);
      if (idx != -1) {
        final updated = Map<String, dynamic>.from(bookings[idx]);
        updated['tokenNumber']   = newToken;
        updated['tokenStatus']   = 'waiting';
        updated['requeued']      = true;
        updated['originalToken'] = originalToken;
        bookings[idx] = updated;
      }

      Get.snackbar(
        '✅ Re-queued as Next!',
        'You are next in line — Token #$newToken. Please proceed to the clinic now.',
        snackPosition:   SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF8B5CF6).withOpacity(0.12),
        colorText:       const Color(0xFF8B5CF6),
        margin:          const EdgeInsets.all(16),
        borderRadius:    12,
        duration:        const Duration(seconds: 4),
        icon: const Icon(Icons.confirmation_number_rounded,
            color: Color(0xFF8B5CF6)),
      );
    } catch (e) {
      debugPrint('❌ _performRequeue: $e');
      Get.snackbar('Error', 'Could not re-queue. Please try again.',
          snackPosition:   SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFFEF4444).withOpacity(0.12),
          colorText:       const Color(0xFFEF4444),
          margin:          const EdgeInsets.all(16),
          borderRadius:    12);
    }
  }

  // ═══════════════════════════════════════════════════════════
  // CANCEL APPOINTMENT + REFUND
  // ═══════════════════════════════════════════════════════════
  Future<void> cancelAppointmentWithRefund({
    required String bookingId,
    required double amountPaid,
  }) async {
    final booking =
        bookings.firstWhereOrNull((b) => b['id'] == bookingId);
    try {
      // ── Update local state INSTANTLY so cancel button disappears ──
      final index = bookings.indexWhere((b) => b['id'] == bookingId);
      if (index != -1) {
        final updated = Map<String, dynamic>.from(bookings[index]);
        updated['status']       = 'cancelled';
        updated['refundStatus'] = 'requested';
        bookings[index]         = updated;
      }

      // ── Firestore update ──────────────────────────────────────
      await _firestore.collection('appointments').doc(bookingId).update({
        'status':       'cancelled',
        'refundStatus': 'requested',
        'refundAmount': amountPaid,
        'cancelledAt':  FieldValue.serverTimestamp(),
        'updatedAt':    FieldValue.serverTimestamp(),
      });

      // ── Notify the doctor ─────────────────────────────────────
      if (booking != null) {
        final doctorId = booking['doctorId'] as String? ?? '';
        if (doctorId.isNotEmpty) {
          await _firestore
              .collection('doctors')
              .doc(doctorId)
              .collection('notifications')
              .add({
            'title':     '❌ Appointment Cancelled',
            'body':      'Patient ${booking['patientName'] ?? ''} cancelled '
                         'their token #${booking['tokenNumber']} on '
                         '${booking['date']}.',
            'type':      'cancellation',
            'apptId':    bookingId,
            'isRead':    false,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      }

      // ── Snackbar: inform patient admin will process refund ────
      Get.snackbar(
        '✅ Appointment Cancelled',
        'Your appointment has been cancelled. The admin will notify you once your refund of ₹${amountPaid.toStringAsFixed(0)} is completed.',
        snackPosition:   SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF22C55E).withOpacity(0.12),
        colorText:       const Color(0xFF22C55E),
        margin:          const EdgeInsets.all(16),
        borderRadius:    12,
        duration:        const Duration(seconds: 5),
        icon: const Icon(Icons.check_circle_rounded,
            color: Color(0xFF22C55E)),
      );

      Get.back();
    } catch (e) {
      debugPrint('❌ cancelAppointmentWithRefund: $e');
      await refresh();
      Get.snackbar('Error', 'Could not cancel appointment. Please try again.',
          snackPosition:   SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFFEF4444).withOpacity(0.12),
          colorText:       const Color(0xFFEF4444),
          margin:          const EdgeInsets.all(16),
          borderRadius:    12);
    }
  }

  Future<void> requestRefund({
    required String bookingId,
    required double amountPaid,
  }) async {
    try {
      await _firestore.collection('appointments').doc(bookingId).update({
        'refundStatus': 'requested',
        'refundAmount': amountPaid,
        'updatedAt':    FieldValue.serverTimestamp(),
      });
      await loadBookings();
      Get.snackbar('Refund Requested',
          'Refund of ₹${amountPaid.toStringAsFixed(0)} submitted.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF22C55E).withOpacity(0.12),
          colorText: const Color(0xFF22C55E),
          margin: const EdgeInsets.all(16), borderRadius: 12);
    } catch (e) {
      debugPrint('❌ REQUEST REFUND ERROR: $e');
      Get.snackbar('Error', 'Failed to submit refund request.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFFEF4444).withOpacity(0.12),
          colorText: const Color(0xFFEF4444),
          margin: const EdgeInsets.all(16), borderRadius: 12);
    }
  }

  Future<void> refresh() => loadBookings();

  // ── Color helpers ────────────────────────────────────────────
  ({Color bg, Color fg}) statusColour(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
      case 'approved':
        return (bg: const Color(0xFF3B82F6).withOpacity(0.12),
                fg: const Color(0xFF3B82F6));
      case 'completed':
        return (bg: const Color(0xFF10B981).withOpacity(0.12),
                fg: const Color(0xFF10B981));
      case 'cancelled':
        return (bg: const Color(0xFFEF4444).withOpacity(0.12),
                fg: const Color(0xFFEF4444));
      default:
        return (bg: const Color(0xFFF59E0B).withOpacity(0.12),
                fg: const Color(0xFFF59E0B));
    }
  }

  ({Color bg, Color fg}) paymentColour(String paymentStatus) {
    switch (paymentStatus.toLowerCase()) {
      case 'paid':
      case 'full_paid':
        return (bg: const Color(0xFF10B981).withOpacity(0.12),
                fg: const Color(0xFF10B981));
      case 'half_paid':
        return (bg: const Color(0xFFF59E0B).withOpacity(0.12),
                fg: const Color(0xFFF59E0B));
      default:
        return (bg: const Color(0xFFEF4444).withOpacity(0.12),
                fg: const Color(0xFFEF4444));
    }
  }

  String paymentLabel(String paymentStatus) {
    switch (paymentStatus.toLowerCase()) {
      case 'paid':
      case 'full_paid': return 'Fully Paid';
      case 'half_paid': return 'Half Paid';
      default:          return 'Unpaid';
    }
  }
}