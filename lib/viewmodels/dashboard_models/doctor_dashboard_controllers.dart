import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:medimeet_app/viewmodels/dashboard_models/logout_controller.dart';
import 'package:medimeet_app/views/homescreens/widgets/referal_view_screen.dart';
import 'package:medimeet_app/views/homescreens/widgets/set_availability_screen.dart';

class DoctorDashboardController extends GetxController {
  final FirebaseAuth      _auth      = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ── Doctor info ───────────────────────────────────────────
  var doctorName     = ''.obs;
  var specialization = ''.obs;
  var hospitalName   = ''.obs;
  var hospitalId     = ''.obs; // ← needed for referral
  var doctorEmail    = ''.obs;
  var isLoading      = true.obs;

  // ── Stats ─────────────────────────────────────────────────
  var selectedDateAppointments = 0.obs;
  var weeklyAppointments       = 0.obs;
  var completedSelected        = 0.obs;
  var pendingSelected          = 0.obs;

  // ── Schedule ──────────────────────────────────────────────
  var selectedDate         = DateTime.now().obs;
  var viewMode             = 'daily'.obs;
  var isAppointmentLoading = false.obs;

  // ── Appointments ──────────────────────────────────────────
  var appointments     = <Map<String, dynamic>>[].obs; // display map
  var appointmentsFull = <Map<String, dynamic>>[].obs; // raw Firestore data

  // ── Token Counter (real-time) ─────────────────────────────
  var currentToken       = 0.obs;
  var lastIssuedToken    = 0.obs;
  var isOnBreak          = false.obs;
  var avgMinutesPerToken = 0.obs;
  var tokenDocExists     = false.obs;

  int get tokensDone => completedSelected.value;
  int get tokensRemaining =>
      (lastIssuedToken.value -
          completedSelected.value -
          (currentToken.value > 0 ? 1 : 0))
          .clamp(0, 9999);

  StreamSubscription<DocumentSnapshot>? _tokenSub;
  StreamSubscription<DocumentSnapshot>? _sessionSub;
  int _lastNurseConfirmedToken = 0;

  String get _uid => _auth.currentUser?.uid ?? '';

  DateTime get _nowIST =>
      DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));

  String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  void onInit() {
    super.onInit();
    _loadDoctorProfile();
    final istToday = _nowIST;
    selectedDate.value = istToday;
    loadAppointmentsForDate(istToday);
    _loadWeeklyCount();
    _subscribeTokenCounter();
    _listenToNurseActions();
  }

  @override
  void onClose() {
    _tokenSub?.cancel();
    _sessionSub?.cancel();
    super.onClose();
  }

  // ════════════════════════════════════════════════════════════
  // REAL-TIME: TOKEN COUNTER STREAM
  // ════════════════════════════════════════════════════════════
  void _subscribeTokenCounter() {
    if (_uid.isEmpty) return;
    final todayStr = _fmtDate(_nowIST);
    final docId    = '${_uid}_$todayStr';

    _tokenSub = _firestore
        .collection('token_counters')
        .doc(docId)
        .snapshots()
        .listen((snap) async {
      if (snap.exists) {
        final data               = snap.data()!;
        tokenDocExists.value      = true;
        final newCurrent          = (data['currentToken']       as num?)?.toInt() ?? 0;
        lastIssuedToken.value     = (data['lastIssuedToken']    as num?)?.toInt() ?? 0;
        isOnBreak.value           = data['isOnBreak']           as bool? ?? false;
        avgMinutesPerToken.value  = (data['avgMinutesPerToken'] as num?)?.toInt() ?? 0;

        if (newCurrent > currentToken.value && currentToken.value > 0) {
          await _markAppointmentDoneByToken(currentToken.value, todayStr);
        }
        currentToken.value = newCurrent;
      } else {
        tokenDocExists.value     = false;
        currentToken.value       = 0;
        lastIssuedToken.value    = 0;
        isOnBreak.value          = false;
        avgMinutesPerToken.value = 0;
      }
    }, onError: (e) => debugPrint('❌ TOKEN STREAM ERROR: $e'));
  }

  // ════════════════════════════════════════════════════════════
  // REAL-TIME: NURSE SESSION LISTENER
  // ════════════════════════════════════════════════════════════
  void _listenToNurseActions() {
    if (_uid.isEmpty) return;
    final todayStr  = _fmtDate(_nowIST);
    final sessionId = '${_uid}_$todayStr';

    _sessionSub = _firestore
        .collection('doctor_sessions')
        .doc(sessionId)
        .snapshots()
        .listen((snap) async {
      if (!snap.exists) return;
      final data           = snap.data()!;
      final completedBy    = (data['lastActionBy']         ?? '').toString();
      final completedToken = (data['lastCompletedToken']   as num?)?.toInt() ?? 0;
      final patientName    = (data['lastCompletedPatient'] ?? '').toString();

      if (completedBy == 'nurse' &&
          completedToken > 0 &&
          completedToken != _lastNurseConfirmedToken) {
        _lastNurseConfirmedToken = completedToken;
        await loadAppointmentsForDate(selectedDate.value);
        Get.snackbar(
          '✅ Consultation Confirmed by Nurse',
          'Token #$completedToken — $patientName has been marked as done.',
          snackPosition:   SnackPosition.TOP,
          backgroundColor: const Color(0xFFD1FAE5),
          colorText:       const Color(0xFF065F46),
          duration:        const Duration(seconds: 5),
          margin:          const EdgeInsets.all(12),
          borderRadius:    12,
          icon: const Icon(Icons.check_circle_outline_rounded,
              color: Color(0xFF065F46)),
        );
      }
    }, onError: (e) => debugPrint('_listenToNurseActions error: $e'));
  }

  Future<void> _markAppointmentDoneByToken(
      int tokenNumber, String dateStr) async {
    try {
      final query = await _firestore
          .collection('appointments')
          .where('doctorId',    isEqualTo: _uid)
          .where('date',        isEqualTo: dateStr)
          .where('tokenNumber', isEqualTo: tokenNumber)
          .limit(1)
          .get();

      if (query.docs.isEmpty) return;
      final aptDoc        = query.docs.first;
      final currentStatus = aptDoc.data()['status'] as String? ?? '';
      if (currentStatus == 'completed' || currentStatus == 'cancelled') return;

      await aptDoc.reference.update({
        'status':      'completed',
        'tokenStatus': 'done',
        'completedAt': FieldValue.serverTimestamp(),
        'updatedAt':   FieldValue.serverTimestamp(),
      });
      await loadAppointmentsForDate(selectedDate.value);
    } catch (e) {
      debugPrint('❌ _markAppointmentDoneByToken: $e');
    }
  }

  // ════════════════════════════════════════════════════════════
  // LOAD DOCTOR PROFILE
  // ════════════════════════════════════════════════════════════
  Future<void> _loadDoctorProfile() async {
    try {
      isLoading.value = true;
      if (_uid.isEmpty) return;
      final doc = await _firestore.collection('doctors').doc(_uid).get();
      if (doc.exists) {
        final data           = doc.data()!;
        doctorName.value     = data['fullName']       ?? 'Doctor';
        specialization.value = data['specialization'] ?? '';
        hospitalName.value   = data['hospitalName']   ?? '';
        hospitalId.value     = data['hospitalId']     ?? ''; // ← NEW
        doctorEmail.value    = data['email']          ?? '';
      }
    } catch (e) {
      debugPrint('❌ LOAD PROFILE ERROR: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<String> _fetchPatientName(
      String patientId, String fallbackEmail) async {
    if (patientId.isEmpty) {
      return fallbackEmail.isNotEmpty ? fallbackEmail : 'Patient';
    }
    try {
      final docById =
          await _firestore.collection('patient').doc(patientId).get();
      if (docById.exists) {
        final name =
            (docById.data()!['fullName'] as String?)?.trim() ?? '';
        if (name.isNotEmpty) return name;
      }
      for (final field in ['uid', 'userId', 'patientId']) {
        final snap = await _firestore
            .collection('patient')
            .where(field, isEqualTo: patientId)
            .limit(1)
            .get();
        if (snap.docs.isNotEmpty) {
          final name =
              (snap.docs.first.data()['fullName'] as String?)?.trim() ?? '';
          if (name.isNotEmpty) return name;
        }
      }
    } catch (e) {
      debugPrint('❌ FETCH PATIENT NAME ERROR: $e');
    }
    return fallbackEmail.isNotEmpty ? fallbackEmail : 'Patient';
  }

  Map<String, dynamic> _buildAppointmentMap(
      QueryDocumentSnapshot<Map<String, dynamic>> doc,
      String resolvedPatientName) {
    final data    = doc.data();
    final timeStr = (data['timeSlot'] as String?)?.trim() ??
        (data['time'] as String?)?.trim() ?? '';
    return {
      'id':                   doc.id,
      'patientName':          resolvedPatientName,
      'patientId':            data['patientId']           ?? '',
      'patientEmail':         data['patientEmail']        ?? '',
      'patientPhone':         data['patientPhone']        ?? '',
      'time':                 timeStr,
      'type':                 data['appointmentType']     ?? 'Consultation',
      'status':               data['status']              ?? 'pending',
      'notes':                data['notes']               ?? '',
      'date':                 data['date']                ?? '',
      'isReferral':           data['isReferral']          ?? false,
      'referralReason':       data['referralReason']      ?? '',
      'referringDoctorName':  data['referringDoctorName'] ?? '',
      'referringHospitalName':data['referringHospitalName'] ?? '',
    };
  }

  // ════════════════════════════════════════════════════════════
  // LOAD APPOINTMENTS FOR DATE
  // ════════════════════════════════════════════════════════════
  Future<void> loadAppointmentsForDate(DateTime date) async {
    try {
      if (_uid.isEmpty) return;
      isAppointmentLoading.value = true;
      selectedDate.value         = date;

      final dateStr = _fmtDate(date);
      final query   = await _firestore
          .collection('appointments')
          .where('doctorId', isEqualTo: _uid)
          .where('date',     isEqualTo: dateStr)
          .get();

      final nameResults = await Future.wait(
        query.docs.map((doc) {
          final data      = doc.data();
          final patientId = data['patientId']    as String? ?? '';
          final fallback  = data['patientEmail'] as String? ?? '';
          return _fetchPatientName(patientId, fallback);
        }),
      );

      int completed = 0;
      int pending   = 0;
      final list     = <Map<String, dynamic>>[];
      final fullList = <Map<String, dynamic>>[];

      for (int i = 0; i < query.docs.length; i++) {
        final apt    = _buildAppointmentMap(query.docs[i], nameResults[i]);
        final status = apt['status'] as String;
        if (status == 'completed') completed++; else pending++;
        list.add(apt);

        // Store full raw data including all fields for referral
        final rawData          = Map<String, dynamic>.from(query.docs[i].data());
        rawData['id']          = query.docs[i].id;
        rawData['patientName'] = nameResults[i];
        fullList.add(rawData);
      }

      list.sort((a, b) =>
          (a['time'] as String).compareTo(b['time'] as String));

      appointments.value             = list;
      appointmentsFull.value         = fullList;
      selectedDateAppointments.value = list.length;
      completedSelected.value        = completed;
      pendingSelected.value          = pending;
    } catch (e) {
      debugPrint('❌ LOAD APPOINTMENTS FOR DATE ERROR: $e');
    } finally {
      isAppointmentLoading.value = false;
    }
  }

  Future<void> _loadWeeklyCount() async {
    try {
      if (_uid.isEmpty) return;
      final istNow    = _nowIST;
      final monday    = istNow.subtract(Duration(days: istNow.weekday - 1));
      final sunday    = monday.add(const Duration(days: 6));
      final mondayStr = _fmtDate(monday);
      final sundayStr = _fmtDate(sunday);

      final query = await _firestore
          .collection('appointments')
          .where('doctorId', isEqualTo: _uid)
          .where('date', isGreaterThanOrEqualTo: mondayStr)
          .where('date', isLessThanOrEqualTo: sundayStr)
          .orderBy('date')
          .get();

      weeklyAppointments.value = query.docs.length;
    } catch (e) {
      debugPrint('❌ LOAD WEEKLY COUNT ERROR: $e');
    }
  }

  // ════════════════════════════════════════════════════════════
  // CONFIRM APPOINTMENT
  // ════════════════════════════════════════════════════════════
  Future<void> confirmAppointment(String appointmentId) async {
    try {
      await _firestore
          .collection('appointments')
          .doc(appointmentId)
          .update({
        'status':      'confirmed',
        'confirmedAt': FieldValue.serverTimestamp(),
      });

      final today     = _fmtDate(_nowIST);
      final sessionId = '${_uid}_$today';
      await _firestore.collection('doctor_sessions').doc(sessionId).set({
        'doctorId':         _uid,
        'date':             today,
        'lastActionBy':     'doctor',
        'lastActionType':   'confirmed',
        'lastActionApptId': appointmentId,
        'lastActionAt':     FieldValue.serverTimestamp(),
        'updatedAt':        FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      final index = appointments.indexWhere((a) => a['id'] == appointmentId);
      if (index != -1) {
        appointments[index]['status'] = 'confirmed';
        appointments.refresh();
      }

      Get.snackbar(
        '✅ Confirmed', 'Appointment has been confirmed.',
        snackPosition:   SnackPosition.BOTTOM,
        backgroundColor: Colors.green.shade100,
        colorText:       Colors.green.shade900,
        margin:          const EdgeInsets.all(16),
        borderRadius:    12,
      );
    } catch (e) {
      debugPrint('❌ CONFIRM ERROR: $e');
      Get.snackbar('Error', 'Failed to confirm appointment.',
          snackPosition:   SnackPosition.BOTTOM,
          backgroundColor: Colors.red.shade100,
          colorText:       Colors.red.shade900,
          margin:          const EdgeInsets.all(16),
          borderRadius:    12);
    }
  }

  // ════════════════════════════════════════════════════════════
  // MARK AS COMPLETED
  // ════════════════════════════════════════════════════════════
  Future<void> markAsCompleted(String appointmentId) async {
    try {
      final apptSnap = await _firestore
          .collection('appointments').doc(appointmentId).get();
      final apptData        = apptSnap.data() ?? {};
      final payStatus       =
          (apptData['paymentStatus'] as String? ?? '').toLowerCase();
      final remainingAmt    =
          (apptData['remainingAmount'] as num?)?.toDouble() ?? 0.0;
      final consultationFee =
          (apptData['consultationFee'] as num?)?.toDouble() ?? 0.0;
      final hasDue = (payStatus == 'half_paid' || payStatus == 'unpaid') &&
          remainingAmt > 0;

      final Map<String, dynamic> updates = {
        'status':      'completed',
        'completedAt': FieldValue.serverTimestamp(),
        'completedBy': 'doctor',
        'updatedAt':   FieldValue.serverTimestamp(),
      };
      if (hasDue) {
        updates['paymentStatus']   = 'paid';
        updates['remainingAmount'] = 0;
        updates['amountPaid']      = consultationFee > 0
            ? consultationFee
            : ((apptData['amountPaid'] as num?)?.toDouble() ?? 0.0) +
                remainingAmt;
        updates['paidAt'] = FieldValue.serverTimestamp();
      }

      await _firestore
          .collection('appointments').doc(appointmentId).update(updates);

      final today       = _fmtDate(_nowIST);
      final sessionId   = '${_uid}_$today';
      final patientName = appointments.firstWhereOrNull(
              (a) => a['id'] == appointmentId)?['patientName'] ?? '';
      await _firestore.collection('doctor_sessions').doc(sessionId).set({
        'doctorId':             _uid,
        'date':                 today,
        'lastCompletedApptId':  appointmentId,
        'lastCompletedPatient': patientName,
        'lastActionBy':         'doctor',
        'lastActionType':       'completed',
        'lastActionAt':         FieldValue.serverTimestamp(),
        'updatedAt':            FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      final index = appointments.indexWhere((apt) => apt['id'] == appointmentId);
      if (index != -1) {
        appointments[index]['status'] = 'completed';
        appointments.refresh();
        completedSelected.value++;
        pendingSelected.value = (pendingSelected.value - 1).clamp(0, 999);
      }

      Get.snackbar(
        '✅ Completed', 'Appointment marked as completed.',
        snackPosition:   SnackPosition.BOTTOM,
        backgroundColor: Colors.green.shade100,
        colorText:       Colors.green.shade900,
        margin:          const EdgeInsets.all(16),
        borderRadius:    12,
      );
    } catch (e) {
      debugPrint('❌ MARK COMPLETED ERROR: $e');
      Get.snackbar('Error', 'Failed to update appointment.',
          snackPosition:   SnackPosition.BOTTOM,
          backgroundColor: Colors.red.shade100,
          colorText:       Colors.red.shade900,
          margin:          const EdgeInsets.all(16),
          borderRadius:    12);
    }
  }

  // ════════════════════════════════════════════════════════════
  // REFER PATIENT — opens ReferralScreen via named route
  // ════════════════════════════════════════════════════════════
  void referPatient(Map<String, dynamic> apt) {
  final fullApt = appointmentsFull.firstWhereOrNull(
          (a) => a['id'] == apt['id']) ??
      apt;

  Get.to(
    () => ReferralScreen(
      appointment:           fullApt,
      appointmentId:         apt['id'] as String,
      referringDoctorName:   doctorName.value,
      referringHospitalName: hospitalName.value,
      referringHospitalId:   hospitalId.value,
    ),
    transition: Transition.rightToLeft,
    duration: const Duration(milliseconds: 280),
  );
}

  void setViewMode(String mode) {
    viewMode.value = mode;
    loadAppointmentsForDate(selectedDate.value);
    if (mode == 'weekly') _loadWeeklyCount();
  }

  Future<void> refresh() async {
    await _loadDoctorProfile();
    await _loadWeeklyCount();
    await loadAppointmentsForDate(selectedDate.value);
  }

  void viewPatientRecord(String appointmentId) {
    final apt = appointments.firstWhereOrNull(
        (a) => a['id'] == appointmentId);
    if (apt == null) return;
    Get.toNamed('/doctor-patient-reports', arguments: {
      'patientId':   apt['patientId'],
      'patientName': apt['patientName'],
    });
  }

  void setAvailability() => Get.to(
        () => const SetAvailabilityScreen(),
        transition: Transition.rightToLeft,
        duration: const Duration(milliseconds: 280),
      );
  void updateConsultationDuration() =>
      Get.toNamed('/consultation-settings');
  void viewSchedule() => Get.toNamed('/doctor-full-schedule');
  void viewReports()  => Get.toNamed('/doctor-reports');

  void logout() {
    final logoutController = Get.isRegistered<LogoutController>()
        ? Get.find<LogoutController>()
        : Get.put(LogoutController());
    logoutController.confirmLogout();
  }
}



// import 'dart:async';

// import 'package:flutter/material.dart';
// import 'package:get/get.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:medimeet_app/viewmodels/dashboard_models/logout_controller.dart';
// import 'package:medimeet_app/views/homescreens/widgets/set_availability_screen.dart';

// class DoctorDashboardController extends GetxController {
//   final FirebaseAuth      _auth      = FirebaseAuth.instance;
//   final FirebaseFirestore _firestore = FirebaseFirestore.instance;

//   // ── Doctor info ───────────────────────────────────────────
//   var doctorName     = ''.obs;
//   var specialization = ''.obs;
//   var hospitalName   = ''.obs;
//   var doctorEmail    = ''.obs;
//   var isLoading      = true.obs;

//   // ── Stats ─────────────────────────────────────────────────
//   var selectedDateAppointments = 0.obs;
//   var weeklyAppointments       = 0.obs;
//   var completedSelected        = 0.obs;
//   var pendingSelected          = 0.obs;

//   // ── Schedule ──────────────────────────────────────────────
//   var selectedDate         = DateTime.now().obs;
//   var viewMode             = 'daily'.obs;
//   var isAppointmentLoading = false.obs;

//   // ── Appointments list ─────────────────────────────────────
//   var appointments = <Map<String, dynamic>>[].obs;

//   // ── Token Counter (real-time) ─────────────────────────────
//   var currentToken       = 0.obs;
//   var lastIssuedToken    = 0.obs;
//   var isOnBreak          = false.obs;
//   var avgMinutesPerToken = 0.obs;
//   var tokenDocExists     = false.obs;

//   /// Derived: how many consultations are done today
//   int get tokensDone => completedSelected.value;

//   /// Derived: how many are still WAITING
//   int get tokensRemaining =>
//       (lastIssuedToken.value -
//           completedSelected.value -
//           (currentToken.value > 0 ? 1 : 0))
//           .clamp(0, 9999);

//   // ── Streams ───────────────────────────────────────────────
//   StreamSubscription<DocumentSnapshot>? _tokenSub;
//   StreamSubscription<DocumentSnapshot>? _sessionSub;

//   // ── Nurse session sync state ──────────────────────────────
//   // Tracks last token confirmed by nurse to avoid duplicate
//   // snackbars when the stream fires multiple times.
//   int _lastNurseConfirmedToken = 0;

//   String get _uid => _auth.currentUser?.uid ?? '';

//   DateTime get _nowIST =>
//       DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));

//   String _fmtDate(DateTime d) =>
//       '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

//   // ════════════════════════════════════════════════════════════
//   @override
//   void onInit() {
//     super.onInit();
//     _loadDoctorProfile();
//     final istToday = _nowIST;
//     selectedDate.value = istToday;
//     loadAppointmentsForDate(istToday);
//     _loadWeeklyCount();
//     _subscribeTokenCounter();
//     _listenToNurseActions(); // ← real-time nurse → doctor sync
//   }

//   @override
//   void onClose() {
//     _tokenSub?.cancel();
//     _sessionSub?.cancel();
//     super.onClose();
//   }

//   // ════════════════════════════════════════════════════════════
//   // REAL-TIME: TOKEN COUNTER stream
//   // ════════════════════════════════════════════════════════════
//   void _subscribeTokenCounter() {
//     if (_uid.isEmpty) return;
//     final todayStr = _fmtDate(_nowIST);
//     final docId    = '${_uid}_$todayStr';

//     _tokenSub = _firestore
//         .collection('token_counters')
//         .doc(docId)
//         .snapshots()
//         .listen((snap) async {
//       if (snap.exists) {
//         final data = snap.data()!;
//         tokenDocExists.value     = true;
//         final newCurrent         = (data['currentToken']       as num?)?.toInt() ?? 0;
//         lastIssuedToken.value    = (data['lastIssuedToken']    as num?)?.toInt() ?? 0;
//         isOnBreak.value          = data['isOnBreak']           as bool? ?? false;
//         avgMinutesPerToken.value = (data['avgMinutesPerToken'] as num?)?.toInt() ?? 0;

//         // If nurse advanced the token, the previous token's patient is done
//         if (newCurrent > currentToken.value && currentToken.value > 0) {
//           final completedTokenNumber = currentToken.value;
//           await _markAppointmentDoneByToken(
//               completedTokenNumber, todayStr);
//         }

//         currentToken.value = newCurrent;
//       } else {
//         tokenDocExists.value     = false;
//         currentToken.value       = 0;
//         lastIssuedToken.value    = 0;
//         isOnBreak.value          = false;
//         avgMinutesPerToken.value = 0;
//       }
//     }, onError: (e) {
//       debugPrint('❌ TOKEN STREAM ERROR: $e');
//     });
//   }

//   // ════════════════════════════════════════════════════════════
//   // REAL-TIME: NURSE SESSION LISTENER
//   // Listens to doctor_sessions/{doctorId}_{date}.
//   // When the nurse confirms a consultation done, this fires
//   // instantly and refreshes the doctor's appointment list.
//   // ════════════════════════════════════════════════════════════
//   void _listenToNurseActions() {
//     if (_uid.isEmpty) return;
//     final todayStr  = _fmtDate(_nowIST);
//     final sessionId = '${_uid}_$todayStr';

//     _sessionSub = _firestore
//         .collection('doctor_sessions')
//         .doc(sessionId)
//         .snapshots()
//         .listen((snap) async {
//       if (!snap.exists) return;

//       final data          = snap.data()!;
//       final completedBy   = (data['lastActionBy']         ?? '').toString();
//       final completedToken = (data['lastCompletedToken']  as num?)?.toInt() ?? 0;
//       final patientName   = (data['lastCompletedPatient'] ?? '').toString();

//       // Only react when nurse confirmed (not doctor themselves)
//       // and only if this is a NEW token (not a replay of old data)
//       if (completedBy == 'nurse' &&
//           completedToken > 0 &&
//           completedToken != _lastNurseConfirmedToken) {
//         _lastNurseConfirmedToken = completedToken;

//         debugPrint('✅ Nurse confirmed Token #$completedToken — $patientName');

//         // ── Refresh the appointment list ──────────────────────
//         await loadAppointmentsForDate(selectedDate.value);

//         // ── Show notification on doctor's screen ──────────────
//         Get.snackbar(
//           '✅ Consultation Confirmed by Nurse',
//           'Token #$completedToken — $patientName has been marked as done.',
//           snackPosition:   SnackPosition.TOP,
//           backgroundColor: const Color(0xFFD1FAE5),
//           colorText:       const Color(0xFF065F46),
//           duration:        const Duration(seconds: 5),
//           margin:          const EdgeInsets.all(12),
//           borderRadius:    12,
//           icon: const Icon(Icons.check_circle_outline_rounded,
//               color: Color(0xFF065F46)),
//         );
//       }
//     }, onError: (e) {
//       debugPrint('_listenToNurseActions error: $e');
//     });
//   }

//   // ════════════════════════════════════════════════════════════
//   // Find appointment by token number for today and mark done
//   // ════════════════════════════════════════════════════════════
//   Future<void> _markAppointmentDoneByToken(
//       int tokenNumber, String dateStr) async {
//     try {
//       final query = await _firestore
//           .collection('appointments')
//           .where('doctorId',    isEqualTo: _uid)
//           .where('date',        isEqualTo: dateStr)
//           .where('tokenNumber', isEqualTo: tokenNumber)
//           .limit(1)
//           .get();

//       if (query.docs.isEmpty) {
//         debugPrint('⚠️ No appointment for token #$tokenNumber on $dateStr');
//         return;
//       }

//       final aptDoc        = query.docs.first;
//       final currentStatus = aptDoc.data()['status'] as String? ?? '';

//       if (currentStatus == 'completed' || currentStatus == 'cancelled') return;

//       await aptDoc.reference.update({
//         'status':      'completed',
//         'tokenStatus': 'done',
//         'completedAt': FieldValue.serverTimestamp(),
//         'updatedAt':   FieldValue.serverTimestamp(),
//       });

//       debugPrint('✅ Token #$tokenNumber appointment marked as completed');
//       await loadAppointmentsForDate(selectedDate.value);
//     } catch (e) {
//       debugPrint('❌ _markAppointmentDoneByToken error: $e');
//     }
//   }

//   // ════════════════════════════════════════════════════════════
//   // LOAD DOCTOR PROFILE
//   // ════════════════════════════════════════════════════════════
//   Future<void> _loadDoctorProfile() async {
//     try {
//       isLoading.value = true;
//       if (_uid.isEmpty) return;
//       final doc = await _firestore.collection('doctors').doc(_uid).get();
//       if (doc.exists) {
//         final data           = doc.data()!;
//         doctorName.value     = data['fullName']       ?? 'Doctor';
//         specialization.value = data['specialization'] ?? '';
//         hospitalName.value   = data['hospitalName']   ?? '';
//         doctorEmail.value    = data['email']          ?? '';
//       }
//     } catch (e) {
//       debugPrint('❌ LOAD PROFILE ERROR: $e');
//     } finally {
//       isLoading.value = false;
//     }
//   }

//   // ════════════════════════════════════════════════════════════
//   // FETCH PATIENT NAME
//   // ════════════════════════════════════════════════════════════
//   Future<String> _fetchPatientName(
//       String patientId, String fallbackEmail) async {
//     if (patientId.isEmpty) {
//       return fallbackEmail.isNotEmpty ? fallbackEmail : 'Patient';
//     }
//     try {
//       final docById =
//           await _firestore.collection('patient').doc(patientId).get();
//       if (docById.exists) {
//         final name = (docById.data()!['fullName'] as String?)?.trim() ?? '';
//         if (name.isNotEmpty) return name;
//       }
//       for (final field in ['uid', 'userId', 'patientId']) {
//         final snap = await _firestore
//             .collection('patient')
//             .where(field, isEqualTo: patientId)
//             .limit(1)
//             .get();
//         if (snap.docs.isNotEmpty) {
//           final name =
//               (snap.docs.first.data()['fullName'] as String?)?.trim() ?? '';
//           if (name.isNotEmpty) return name;
//         }
//       }
//     } catch (e) {
//       debugPrint('❌ FETCH PATIENT NAME ERROR: $e');
//     }
//     return fallbackEmail.isNotEmpty ? fallbackEmail : 'Patient';
//   }

//   Map<String, dynamic> _buildAppointmentMap(
//       QueryDocumentSnapshot<Map<String, dynamic>> doc,
//       String resolvedPatientName) {
//     final data    = doc.data();
//     final timeStr = (data['timeSlot'] as String?)?.trim() ??
//         (data['time'] as String?)?.trim() ?? '';
//     return {
//       'id':          doc.id,
//       'patientName': resolvedPatientName,
//       'patientId':   data['patientId']       ?? '',
//       'time':        timeStr,
//       'type':        data['appointmentType'] ?? 'Consultation',
//       'status':      data['status']          ?? 'pending',
//       'notes':       data['notes']           ?? '',
//       'date':        data['date']            ?? '',
//     };
//   }

//   // ════════════════════════════════════════════════════════════
//   // LOAD APPOINTMENTS FOR DATE
//   // ════════════════════════════════════════════════════════════
//   Future<void> loadAppointmentsForDate(DateTime date) async {
//     try {
//       if (_uid.isEmpty) return;
//       isAppointmentLoading.value = true;
//       selectedDate.value         = date;

//       final dateStr = _fmtDate(date);
//       final query   = await _firestore
//           .collection('appointments')
//           .where('doctorId', isEqualTo: _uid)
//           .where('date',     isEqualTo: dateStr)
//           .get();

//       final nameResults = await Future.wait(
//         query.docs.map((doc) {
//           final data      = doc.data();
//           final patientId = data['patientId']    as String? ?? '';
//           final fallback  = data['patientEmail'] as String? ?? '';
//           return _fetchPatientName(patientId, fallback);
//         }),
//       );

//       int completed = 0;
//       int pending   = 0;
//       final list    = <Map<String, dynamic>>[];

//       for (int i = 0; i < query.docs.length; i++) {
//         final apt    = _buildAppointmentMap(query.docs[i], nameResults[i]);
//         final status = apt['status'] as String;
//         if (status == 'completed') {
//           completed++;
//         } else {
//           pending++;
//         }
//         list.add(apt);
//       }

//       list.sort((a, b) =>
//           (a['time'] as String).compareTo(b['time'] as String));

//       appointments.value             = list;
//       selectedDateAppointments.value = list.length;
//       completedSelected.value        = completed;
//       pendingSelected.value          = pending;
//     } catch (e) {
//       debugPrint('❌ LOAD APPOINTMENTS FOR DATE ERROR: $e');
//     } finally {
//       isAppointmentLoading.value = false;
//     }
//   }

//   // ════════════════════════════════════════════════════════════
//   // LOAD WEEKLY COUNT
//   // ════════════════════════════════════════════════════════════
//   Future<void> _loadWeeklyCount() async {
//     try {
//       if (_uid.isEmpty) return;
//       final istNow    = _nowIST;
//       final monday    = istNow.subtract(Duration(days: istNow.weekday - 1));
//       final sunday    = monday.add(const Duration(days: 6));
//       final mondayStr = _fmtDate(monday);
//       final sundayStr = _fmtDate(sunday);

//       final query = await _firestore
//           .collection('appointments')
//           .where('doctorId', isEqualTo: _uid)
//           .where('date', isGreaterThanOrEqualTo: mondayStr)
//           .where('date', isLessThanOrEqualTo: sundayStr)
//           .orderBy('date')
//           .get();

//       weeklyAppointments.value = query.docs.length;
//     } catch (e) {
//       debugPrint('❌ LOAD WEEKLY COUNT ERROR: $e');
//     }
//   }

//   // ════════════════════════════════════════════════════════════
//   // CONFIRM APPOINTMENT (pending → confirmed)
//   // Also writes to doctor_sessions so nurse can see confirmation
//   // ════════════════════════════════════════════════════════════
//   Future<void> confirmAppointment(String appointmentId) async {
//     try {
//       await _firestore
//           .collection('appointments')
//           .doc(appointmentId)
//           .update({
//         'status':      'confirmed',
//         'confirmedAt': FieldValue.serverTimestamp(),
//       });

//       // ── Write to doctor_sessions so nurse sees it ──────────
//       final today     = _fmtDate(_nowIST);
//       final sessionId = '${_uid}_$today';
//       await _firestore.collection('doctor_sessions').doc(sessionId).set({
//         'doctorId':        _uid,
//         'date':            today,
//         'lastActionBy':    'doctor',
//         'lastActionType':  'confirmed',
//         'lastActionApptId': appointmentId,
//         'lastActionAt':    FieldValue.serverTimestamp(),
//         'updatedAt':       FieldValue.serverTimestamp(),
//       }, SetOptions(merge: true));

//       final index =
//           appointments.indexWhere((a) => a['id'] == appointmentId);
//       if (index != -1) {
//         appointments[index]['status'] = 'confirmed';
//         appointments.refresh();
//       }

//       Get.snackbar(
//         '✅ Confirmed',
//         'Appointment has been confirmed.',
//         snackPosition:   SnackPosition.BOTTOM,
//         backgroundColor: Colors.green.shade100,
//         colorText:       Colors.green.shade900,
//         margin:          const EdgeInsets.all(16),
//         borderRadius:    12,
//       );
//     } catch (e) {
//       debugPrint('❌ CONFIRM ERROR: $e');
//       Get.snackbar('Error', 'Failed to confirm appointment.',
//           snackPosition:   SnackPosition.BOTTOM,
//           backgroundColor: Colors.red.shade100,
//           colorText:       Colors.red.shade900,
//           margin:          const EdgeInsets.all(16),
//           borderRadius:    12);
//     }
//   }

//   // ════════════════════════════════════════════════════════════
//   // MARK AS COMPLETED (confirmed → completed)
//   // Also writes to doctor_sessions so nurse dashboard syncs.
//   // ════════════════════════════════════════════════════════════
//   Future<void> markAsCompleted(String appointmentId) async {
//     try {
//       // Fetch payment info to auto-clear any due amount
//       final apptSnap = await _firestore
//           .collection('appointments').doc(appointmentId).get();
//       final apptData        = apptSnap.data() ?? {};
//       final payStatus       =
//           (apptData['paymentStatus'] as String? ?? '').toLowerCase();
//       final remainingAmt    =
//           (apptData['remainingAmount'] as num?)?.toDouble() ?? 0.0;
//       final consultationFee =
//           (apptData['consultationFee'] as num?)?.toDouble() ?? 0.0;
//       final hasDue = (payStatus == 'half_paid' || payStatus == 'unpaid') &&
//           remainingAmt > 0;

//       final Map<String, dynamic> updates = {
//         'status':      'completed',
//         'completedAt': FieldValue.serverTimestamp(),
//         'completedBy': 'doctor',
//         'updatedAt':   FieldValue.serverTimestamp(),
//       };
//       if (hasDue) {
//         updates['paymentStatus']   = 'paid';
//         updates['remainingAmount'] = 0;
//         updates['amountPaid']      = consultationFee > 0
//             ? consultationFee
//             : ((apptData['amountPaid'] as num?)?.toDouble() ?? 0.0) +
//                 remainingAmt;
//         updates['paidAt'] = FieldValue.serverTimestamp();
//       }

//       await _firestore
//           .collection('appointments')
//           .doc(appointmentId)
//           .update(updates);

//       // ── Write to doctor_sessions so nurse dashboard syncs ──
//       final today         = _fmtDate(_nowIST);
//       final sessionId     = '${_uid}_$today';
//       final patientName   =
//           appointments.firstWhereOrNull((a) => a['id'] == appointmentId)
//               ?['patientName'] ?? '';
//       await _firestore.collection('doctor_sessions').doc(sessionId).set({
//         'doctorId':             _uid,
//         'date':                 today,
//         'lastCompletedApptId':  appointmentId,
//         'lastCompletedPatient': patientName,
//         'lastActionBy':         'doctor',
//         'lastActionType':       'completed',
//         'lastActionAt':         FieldValue.serverTimestamp(),
//         'updatedAt':            FieldValue.serverTimestamp(),
//       }, SetOptions(merge: true));

//       final index =
//           appointments.indexWhere((apt) => apt['id'] == appointmentId);
//       if (index != -1) {
//         appointments[index]['status'] = 'completed';
//         appointments.refresh();
//         completedSelected.value++;
//         pendingSelected.value =
//             (pendingSelected.value - 1).clamp(0, 999);
//       }

//       Get.snackbar(
//         '✅ Completed',
//         'Appointment marked as completed.',
//         snackPosition:   SnackPosition.BOTTOM,
//         backgroundColor: Colors.green.shade100,
//         colorText:       Colors.green.shade900,
//         margin:          const EdgeInsets.all(16),
//         borderRadius:    12,
//       );
//     } catch (e) {
//       debugPrint('❌ MARK COMPLETED ERROR: $e');
//       Get.snackbar('Error', 'Failed to update appointment.',
//           snackPosition:   SnackPosition.BOTTOM,
//           backgroundColor: Colors.red.shade100,
//           colorText:       Colors.red.shade900,
//           margin:          const EdgeInsets.all(16),
//           borderRadius:    12);
//     }
//   }

//   void setViewMode(String mode) {
//     viewMode.value = mode;
//     loadAppointmentsForDate(selectedDate.value);
//     if (mode == 'weekly') _loadWeeklyCount();
//   }

//   Future<void> refresh() async {
//     await _loadDoctorProfile();
//     await _loadWeeklyCount();
//     await loadAppointmentsForDate(selectedDate.value);
//   }

//   // ── NAVIGATION ────────────────────────────────────────────
//   void viewPatientRecord(String appointmentId) {
//     final apt = appointments.firstWhereOrNull(
//         (a) => a['id'] == appointmentId);
//     if (apt == null) return;
//     Get.toNamed('/doctor-patient-reports', arguments: {
//       'patientId':   apt['patientId'],
//       'patientName': apt['patientName'],
//     });
//   }

//   void setAvailability() => Get.to(
//         () => const SetAvailabilityScreen(),
//         transition: Transition.rightToLeft,
//         duration: const Duration(milliseconds: 280),
//       );

//   void updateConsultationDuration() =>
//       Get.toNamed('/consultation-settings');

//   void viewSchedule() => Get.toNamed('/doctor-full-schedule');
//   void viewReports()  => Get.toNamed('/doctor-reports');

//   void logout() {
//     final logoutController = Get.isRegistered<LogoutController>()
//         ? Get.find<LogoutController>()
//         : Get.put(LogoutController());
//     logoutController.confirmLogout();
//   }
// }