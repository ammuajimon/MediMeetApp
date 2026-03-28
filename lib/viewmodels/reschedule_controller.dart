import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:medimeet_app/services/notification_services.dart';
import 'package:medimeet_app/services/token_services.dart';

// ─────────────────────────────────────────────────────────────────────────────
// RESCHEDULE CONTROLLER  (Token-based — no time slots)
//
// Flow:
//   1. Patient picks a new date.
//   2. Controller loads token_counters for that date to show:
//        - tokensIssuedForDate  (lastIssuedToken from counter doc)
//        - maxTokensPerDay      (from doctor doc)
//        - remaining            = max - issued
//   3. If tokens are available → patient picks a reason → confirms.
//   4. performReschedule():
//        a. Mark old appointment as 'rescheduled' (frees old date).
//        b. Issue a NEW token on the new date via TokenService.issueToken().
//        c. Create new 'pending' appointment with the new tokenNumber.
//        d. Notify doctor + patient.
//        e. Adjust waiting list for the freed old date.
// ─────────────────────────────────────────────────────────────────────────────

class RescheduleController extends GetxController {
  final FirebaseFirestore _db   = FirebaseFirestore.instance;
  final FirebaseAuth      _auth = FirebaseAuth.instance;

  // ── Public constants ──────────────────────────────────────────────────────
  static const int    maxReschedules   = 2;
  static const int    blockBeforeHours = 2;
  static const String _apptColl        = 'appointments';
  static const String _waitlistColl    = 'waitingList';

  static const List<String> _blockedStatuses = [
    'pending',
    'confirmed',
    'approved',
    'completed',
  ];

  // ── Observable state ──────────────────────────────────────────────────────
  var isLoading            = false.obs;
  var selectedDate         = Rx<DateTime?>(null);
  var selectedReason       = ''.obs;

  // ── Token availability for selected date ─────────────────────────────────
  var tokensIssuedForDate  = 0.obs;  // lastIssuedToken from counter doc
  var maxTokensPerDay      = 0.obs;  // from doctor doc
  var isTokensLoading      = false.obs;
  var tokenAvailabilityLoaded = false.obs; // true once loaded for selected date

  static const List<String> rescheduleReasons = [
    'Personal emergency',
    'Doctor unavailable',
    'Time conflict',
    'Transportation issue',
    'Health condition changed',
    'Other',
  ];

  String   get _uid => _auth.currentUser?.uid ?? '';
  DateTime get _now => DateTime.now().toUtc()
      .add(const Duration(hours: 5, minutes: 30));

  // ── Derived ───────────────────────────────────────────────────────────────
  int get tokensRemaining {
    final max    = maxTokensPerDay.value;
    final issued = tokensIssuedForDate.value;
    if (max <= 0) return 999; // unlimited
    return (max - issued).clamp(0, 999);
  }

  bool get isFull => maxTokensPerDay.value > 0 &&
      tokensIssuedForDate.value >= maxTokensPerDay.value;

  int get estimatedNewToken => tokensIssuedForDate.value + 1;

  double get capacityPercent {
    if (maxTokensPerDay.value <= 0) return 0.0;
    return (tokensIssuedForDate.value / maxTokensPerDay.value)
        .clamp(0.0, 1.0);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // ELIGIBILITY CHECK
  // ─────────────────────────────────────────────────────────────────────────
  Future<String?> checkEligibility(Map<String, dynamic> appt) async {
    final count = (appt['rescheduleCount'] ?? 0) as int;
    if (count >= maxReschedules) {
      return 'You have reached the maximum reschedule limit '
          '($maxReschedules) for this appointment.';
    }

    final status = (appt['status'] as String? ?? '').toLowerCase();
    if (status == 'cancelled' ||
        status == 'completed' ||
        status == 'rescheduled') {
      return 'This appointment cannot be rescheduled (status: $status).';
    }

    final dateStr = appt['date']     as String? ?? '';
    final tokenNum = appt['tokenNumber'];
    if (dateStr.isNotEmpty) {
      try {
        final apptDate = DateTime.parse(dateStr);
        final apptDt   = DateTime(
            apptDate.year, apptDate.month, apptDate.day, 23, 59);
        if (apptDt.difference(_now).inHours < blockBeforeHours) {
          return 'Rescheduling is not allowed within $blockBeforeHours hours '
              'of the appointment date.';
        }
      } catch (_) {}
    }
    return null;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // LOAD TOKEN AVAILABILITY FOR SELECTED DATE
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> loadTokenAvailability({
    required String   doctorId,
    required DateTime date,
  }) async {
    try {
      isTokensLoading.value        = true;
      tokenAvailabilityLoaded.value = false;
      tokensIssuedForDate.value    = 0;

      final dateKey = _fmtDate(date);

      // ── 1. Get doctor's max tokens per day ──────────────────────────────
      try {
        final docSnap = await _db.collection('doctors').doc(doctorId).get();
        if (docSnap.exists) {
          final raw = docSnap.data()?['maxAppointmentsPerDay'];
          maxTokensPerDay.value =
              (raw == null ? 30 : int.tryParse(raw.toString()) ?? 30);
        } else {
          maxTokensPerDay.value = 30;
        }
      } catch (e) {
        maxTokensPerDay.value = 30;
        debugPrint('loadTokenAvailability: doctor fetch error $e');
      }

      // ── 2. Get token counter for this date ──────────────────────────────
      // Uses the same token_counters/{doctorId}_{date} doc as booking.
      final counter = await TokenService.instance
          .getCounter(doctorId, dateKey);

      tokensIssuedForDate.value =
          (counter?['lastIssuedToken'] as num?)?.toInt() ?? 0;

      tokenAvailabilityLoaded.value = true;

      debugPrint('loadTokenAvailability[$dateKey]: '
          'issued=${tokensIssuedForDate.value} '
          'max=${maxTokensPerDay.value} '
          'remaining=$tokensRemaining');
    } catch (e) {
      debugPrint('❌ loadTokenAvailability: $e');
      tokensIssuedForDate.value    = 0;
      tokenAvailabilityLoaded.value = true;
    } finally {
      isTokensLoading.value = false;
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // PERFORM RESCHEDULE — Cancel old + Issue new token + Rebook
  // ─────────────────────────────────────────────────────────────────────────
  Future<bool> performReschedule({
    required Map<String, dynamic> oldAppointment,
    required String               oldAppointmentId,
    required DateTime             newDate,
    required String               reason,
  }) async {
    try {
      isLoading.value = true;

      final newDateStr = _fmtDate(newDate);
      final now        = Timestamp.now();
      final count      = (oldAppointment['rescheduleCount'] ?? 0) as int;

      final oldDate    = oldAppointment['date']      as String? ?? '';
      final oldToken   = oldAppointment['tokenNumber'];
      final doctorId   = oldAppointment['doctorId']  as String? ?? '';
      final doctorName = oldAppointment['doctorName'] as String? ?? 'your doctor';

      // ── Step 1: FREE old token slot ────────────────────────────────────
      // 'rescheduled' is NOT in _blockedStatuses → old date slot becomes free
      await _db.collection(_apptColl).doc(oldAppointmentId).update({
        'status':           'rescheduled',
        'rescheduledAt':    now,
        'rescheduleReason': reason,
        'updatedAt':        now,
      });
      debugPrint('✅ Old appt ($oldAppointmentId) → rescheduled');

      // ── Step 2: Issue a NEW token on the new date ──────────────────────
      // Uses TokenService.issueToken() — same as BookAppointmentController.
      // This atomically increments lastIssuedToken in the counter doc.
      final slotDuration = (oldAppointment['slotDuration'] ?? 10) as int;
      final newToken = await TokenService.instance.issueToken(
        doctorId:           doctorId,
        date:               newDateStr,
        avgMinutesPerToken: slotDuration,
      );
      debugPrint('✅ New token issued: #$newToken for $newDateStr');

      // ── Step 3: Create new appointment with the new token ──────────────
      final newData = Map<String, dynamic>.from(oldAppointment)
        ..remove('id')
        ..addAll({
          'date':             newDateStr,
          'tokenNumber':      newToken,
          'timeSlot':         'Token #$newToken',
          'tokenStatus':      'waiting',
          'status':           'pending',
          'rescheduleCount':  count + 1,
          'previousApptId':   oldAppointmentId,
          'rescheduleReason': reason,
          'createdAt':        now,
          'updatedAt':        now,
          'paymentStatus':    oldAppointment['paymentStatus']   ?? 'half_paid',
          'amountPaid':       oldAppointment['amountPaid']      ?? 0,
          'remainingAmount':  oldAppointment['remainingAmount'] ?? 0,
          'refundStatus':     'none',
        });

      final newRef = await _db.collection(_apptColl).add(newData);
      debugPrint('✅ New appt (${newRef.id}) created → Token #$newToken');

      final formatted = DateFormat('MMM d, yyyy').format(newDate);

      // ── Step 4: Notify PATIENT ─────────────────────────────────────────
      NotificationService.instance.addNotification(
        title: '📅 Appointment Rescheduled',
        body:  'Your appointment with Dr. $doctorName has been rescheduled '
               'to $formatted. Your new token is #$newToken.',
      );

      await NotificationService.instance.notifyBookingConfirmed(
        appointmentId:   newRef.id,
        doctorName:      doctorName,
        date:            newDateStr,
        timeSlot:        'Token #$newToken',
        appointmentType: oldAppointment['appointmentType'] ?? 'Appointment',
      );

      // ── Step 5: Notify DOCTOR ──────────────────────────────────────────
      if (doctorId.isNotEmpty) {
        await _db
            .collection('doctors')
            .doc(doctorId)
            .collection('notifications')
            .add({
          'title':     '📅 Appointment Rescheduled',
          'body':      'Patient ${oldAppointment['patientName'] ?? ''} '
                       'rescheduled their appointment to $formatted. '
                       'New token: #$newToken.',
          'type':      'reschedule',
          'apptId':    newRef.id,
          'isRead':    false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      // ── Step 6: Notify patient subcollection ───────────────────────────
      final patientId = oldAppointment['patientId'] as String? ?? '';
      if (patientId.isNotEmpty) {
        await _db
            .collection('patients')
            .doc(patientId)
            .collection('notifications')
            .add({
          'title':     '📅 Rescheduled Successfully!',
          'body':      'Your new token is #$newToken with Dr. $doctorName '
                       'on $formatted.',
          'type':      'reschedule_success',
          'apptId':    newRef.id,
          'isRead':    false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      // ── Step 7: Audit trail ────────────────────────────────────────────
      await _db.collection('rescheduleHistory').add({
        'patientId':        _uid,
        'patientName':      oldAppointment['patientName']  ?? '',
        'doctorId':         doctorId,
        'doctorName':       doctorName,
        'oldAppointmentId': oldAppointmentId,
        'newAppointmentId': newRef.id,
        'oldDate':          oldDate,
        'oldToken':         oldToken,
        'newDate':          newDateStr,
        'newToken':         newToken,
        'reason':           reason,
        'rescheduledAt':    now,
      });

      return true;
    } catch (e) {
      debugPrint('❌ performReschedule: $e');
      Get.snackbar(
        'Reschedule Failed',
        'Something went wrong. Please try again.',
        snackPosition:   SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFEF4444).withOpacity(0.1),
        colorText:       const Color(0xFFEF4444),
        margin:          const EdgeInsets.all(16),
        borderRadius:    12,
      );
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // PUBLIC WRAPPER for queue adjustment (called from TrackBookingController)
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> adjustQueuePublic({
    required String doctorId,
    required String doctorName,
    required String date,
    required String freedSlot,
    Map<String, dynamic>? originalAppointmentData,
  }) async {
    // Token-based system: no slot-specific waiting list to adjust.
    // Tokens are issued sequentially so no queue reordering needed.
    debugPrint('adjustQueuePublic: token-based system, no slot adjustment needed.');
  }

  // ── Helpers ───────────────────────────────────────────────────────────────
  String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  void reset() {
    selectedDate.value            = null;
    selectedReason.value          = '';
    tokensIssuedForDate.value     = 0;
    maxTokensPerDay.value         = 0;
    tokenAvailabilityLoaded.value = false;
    isTokensLoading.value         = false;
  }
}