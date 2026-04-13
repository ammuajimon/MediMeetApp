import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:medimeet_app/services/hospital_selection_service.dart';
import 'package:medimeet_app/services/notification_services.dart'
    show NotificationService;
import 'package:medimeet_app/views/bookappointment/book_appointment.dart';

class PatientDashboardController extends GetxController {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ── Patient info ──────────────────────────────────────────
  var userName = ''.obs;
  var userGreeting = ''.obs;
  var isLoading = true.obs;
  var selectedHospitalId = ''.obs;
  var selectedHospitalName = ''.obs;

  // ── Upcoming appointments ─────────────────────────────────
  var upcomingAppointments = <Map<String, dynamic>>[].obs;
  var appointmentsLoading = true.obs;

  // ── Medical history ───────────────────────────────────────
  var medicalHistory = <Map<String, dynamic>>[].obs;
  var historyLoading = true.obs;

  // ── Reports sent by nurse ─────────────────────────────────
  var reports = <Map<String, dynamic>>[].obs;
  var reportsLoading = true.obs;

  String get _uid => _auth.currentUser?.uid ?? '';

  // ─────────────────────────────────────────────────────────
  // INDIAN STANDARD TIME (UTC+5:30)
  // ─────────────────────────────────────────────────────────
  DateTime get _nowIST =>
      DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));

  String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  // ─────────────────────────────────────────────────────────
  @override
  void onInit() {
    super.onInit();
    _initWithHospital();
  }

  Future<void> _initWithHospital() async {
    await HospitalSelectionService.instance.loadFromLocal();
    selectedHospitalId.value =
        HospitalSelectionService.instance.selectedHospitalId;
    selectedHospitalName.value =
        HospitalSelectionService.instance.selectedHospitalName;

    _loadPatientProfile();
    _loadUpcomingAppointments();
    _loadMedicalHistory();
    _loadReports();
  }

  // ─────────────────────────────────────────────────────────
  // LOAD PATIENT PROFILE
  // ─────────────────────────────────────────────────────────
  Future<void> _loadPatientProfile() async {
    try {
      isLoading.value = true;
      if (_uid.isEmpty) return;

      final doc = await _firestore.collection('patient').doc(_uid).get();
      if (doc.exists) {
        final data = doc.data()!;
        final fullName = data['fullName'] as String? ?? '';
        final firstName =
            fullName.contains(' ') ? fullName.split(' ').first : fullName;
        userName.value = firstName;
        userGreeting.value = _buildGreeting(firstName);
      } else {
        userName.value = 'Patient';
        userGreeting.value = 'How are you feeling today?';
      }
    } catch (e) {
      print('❌ LOAD PROFILE ERROR: $e');
      userName.value = 'Patient';
      userGreeting.value = 'How are you feeling today?';
    } finally {
      isLoading.value = false;
    }
  }

  String _buildGreeting(String name) {
    final hour = _nowIST.hour;
    if (hour < 12) return 'Good morning, $name! How are you feeling today? 😊';
    if (hour < 17) return 'Good afternoon, $name! How are you feeling today? 😊';
    return 'Good evening, $name! How are you feeling today? 😊';
  }

  // ─────────────────────────────────────────────────────────
  // LOAD UPCOMING APPOINTMENTS
  // ─────────────────────────────────────────────────────────
  Future<void> _loadUpcomingAppointments() async {
    try {
      appointmentsLoading.value = true;
      if (_uid.isEmpty) return;

      final todayStr = _fmtDate(_nowIST);

      final snapshot = await _firestore
          .collection('appointments')
          .where('patientId', isEqualTo: _uid)
          .where('hospitalId', isEqualTo: selectedHospitalId.value)
          .get();

      final upcomingDocs = snapshot.docs.where((doc) {
        final data = doc.data();
        final dateStr = (data['date'] as String?)?.trim() ?? '';
        final status =
            (data['status'] as String?)?.toLowerCase().trim() ?? '';
        final refundStatus =
            (data['refundStatus'] as String?)?.trim() ?? 'none';

        final dateOk =
            dateStr.isNotEmpty && dateStr.compareTo(todayStr) >= 0;

        if (status == 'rescheduled') return false;
        if (status == 'completed') return false;

        final statusOk = status != 'cancelled' ||
            refundStatus == 'requested' ||
            refundStatus == 'completed';

        return dateOk && statusOk;
      }).toList();

      // Sort by raw date + timeSlot
      upcomingDocs.sort((a, b) {
        final dateA = (a.data()['date'] as String?)?.trim() ?? '';
        final dateB = (b.data()['date'] as String?)?.trim() ?? '';
        final timeA = (a.data()['timeSlot'] as String?)?.trim() ??
            (a.data()['time'] as String?)?.trim() ??
            '';
        final timeB = (b.data()['timeSlot'] as String?)?.trim() ??
            (b.data()['time'] as String?)?.trim() ??
            '';
        final dateCmp = dateA.compareTo(dateB);
        return dateCmp != 0 ? dateCmp : timeA.compareTo(timeB);
      });

      final todayMidnight =
          DateTime(_nowIST.year, _nowIST.month, _nowIST.day);
      final tomorrowMidnight =
          todayMidnight.add(const Duration(days: 1));
      final dayAfterMidnight =
          tomorrowMidnight.add(const Duration(days: 1));

      final List<Map<String, dynamic>> list = [];

      for (final doc in upcomingDocs) {
        final data = doc.data();
        final dateRaw = (data['date'] as String?)?.trim() ?? '';
        final timeRaw = (data['timeSlot'] as String?)?.trim() ??
            (data['time'] as String?)?.trim() ??
            '';
        final status = (data['status'] as String?)?.trim() ?? 'pending';

        String dateLabel = dateRaw;
        try {
          if (dateRaw.isNotEmpty) {
            final dt = DateTime.parse(dateRaw);
            if (!dt.isBefore(todayMidnight) &&
                dt.isBefore(tomorrowMidnight)) {
              dateLabel = 'Today';
            } else if (!dt.isBefore(tomorrowMidnight) &&
                dt.isBefore(dayAfterMidnight)) {
              dateLabel = 'Tomorrow';
            } else {
              dateLabel = DateFormat('MMM d, yyyy').format(dt);
            }
          }
        } catch (_) {}

        // NOTE: We intentionally do NOT store minutesUntil here anymore.
        // It is computed fresh in real-time inside the view using
        // minutesUntilAppointment() so it never goes stale while
        // the app is open.
        list.add({
          'id': doc.id,
          'doctorName': data['doctorName'] ?? 'Doctor',
          'doctorId': data['doctorId'] ?? '',
          'specialization': data['specialization'] ?? '',
          'date': dateLabel,
          'dateRaw': dateRaw,
          'time': timeRaw,
          'timeSlot': timeRaw,
          'status': status,
          'type': data['appointmentType'] ?? 'Consultation',
          'refundStatus': data['refundStatus'] ?? 'none',
          'amountPaid':
              ((data['amountPaid'] ?? 0) as num).toDouble(),
          'rescheduleCount': (data['rescheduleCount'] ?? 0) as int,
          'hospitalPhone': data['hospitalPhone'] ?? '',
        });
      }

      upcomingAppointments.value = list;

      final rawList = upcomingDocs.map((doc) {
        final d = doc.data();
        d['appointmentId'] = doc.id;
        return d;
      }).toList();
      await NotificationService.instance.scheduleTomorrowReminders(rawList);
    } catch (e) {
      print('❌ LOAD APPOINTMENTS ERROR: $e');
    } finally {
      appointmentsLoading.value = false;
    }
  }

  // ─────────────────────────────────────────────────────────
  // MINUTES UNTIL APPOINTMENT (IST) — called fresh each time
  //
  // Handles two slot formats:
  //   • Clock time : "09:30", "9:30 AM", "09:30 AM"
  //   • Token-based: "Token #1", "Token #2", "#3", "1", etc.
  //
  // For token-based slots there is no specific clock time, so we
  // use end-of-day (23:59) of the appointment date as the anchor.
  // This means gates are based purely on the date difference,
  // which is the correct behaviour for token systems.
  //
  // Returns:
  //   > 240  → more than 4 h away  → reschedule ALLOWED
  //   121–240 → 2–4 h away         → cancel BLOCKED, reschedule BLOCKED
  //   0–120  → within 2 h          → cancel BLOCKED, reschedule BLOCKED
  //   < 0    → appointment passed
  // ─────────────────────────────────────────────────────────
  int minutesUntilAppointment(String dateRaw, String timeRaw) {
    try {
      if (dateRaw.isEmpty) return -1;

      // ── Parse date ────────────────────────────────────────
      final dateParts = dateRaw.split('-');
      if (dateParts.length != 3) return -1;
      final year  = int.parse(dateParts[0]);
      final month = int.parse(dateParts[1]);
      final day   = int.parse(dateParts[2]);

      // ── Detect token-based slot ───────────────────────────
      // e.g. "Token #1", "Token #2", "#3", "Token1", or purely numeric "1"
      final isTokenSlot = timeRaw.isEmpty ||
          RegExp(r'token', caseSensitive: false).hasMatch(timeRaw) ||
          RegExp(r'^#?\d+$').hasMatch(timeRaw.trim());

      int hour;
      int minute;

      if (isTokenSlot) {
        // Use end-of-day as anchor so the gate is date-based.
        // Appointment day 23:59 IST → any day before today is "past",
        // any future date is correctly "hours away".
        hour   = 23;
        minute = 59;
      } else {
        // ── Parse clock time ────────────────────────────────
        hour   = 0;
        minute = 0;
        final t     = timeRaw.trim().toUpperCase();
        final isPm  = t.contains('PM');
        final isAm  = t.contains('AM');
        final clean = t.replaceAll('AM', '').replaceAll('PM', '').trim();
        final parts = clean.split(':');
        hour   = int.parse(parts[0]);
        minute = parts.length > 1 ? int.parse(parts[1]) : 0;
        if (isPm && hour != 12) hour += 12;
        if (isAm && hour == 12) hour  = 0;
      }

      final apptIST = DateTime(year, month, day, hour, minute);
      return apptIST.difference(_nowIST).inMinutes;
    } catch (e) {
      print('minutesUntilAppointment parse error: $e');
      // On any parse failure, assume far future so we don't
      // wrongly lock the patient out of reschedule/cancel.
      return 9999;
    }
  }

  // ─────────────────────────────────────────────────────────
  // RESCHEDULE ELIGIBILITY
  // Returns null if allowed, or an error message string if not.
  // minutesUntil is passed in fresh from the view.
  // ─────────────────────────────────────────────────────────
  String? rescheduleEligibilityError(
      Map<String, dynamic> apt, int minutesUntil) {
    final status = (apt['status'] as String? ?? '').toLowerCase();

    if (status == 'cancelled') {
      return 'This appointment has been cancelled and cannot be rescheduled.';
    }
    if (status == 'completed') {
      return 'This appointment is already completed.';
    }
    if (status == 'rescheduled') {
      return 'This appointment has already been rescheduled.';
    }

    final rescheduleCount = (apt['rescheduleCount'] ?? 0) as int;
    if (rescheduleCount >= 2) {
      return 'You have already rescheduled this appointment the maximum number of times (2).';
    }

    // ── 4-HOUR GATE ───────────────────────────────────────────
    if (minutesUntil < 0) {
      return 'This appointment time has already passed.';
    }
    if (minutesUntil <= 240) {
      final hoursLeft = minutesUntil ~/ 60;
      final minsLeft = minutesUntil % 60;
      final timeLabel = hoursLeft > 0
          ? '$hoursLeft hr ${minsLeft > 0 ? '$minsLeft min' : ''}'
          : '$minsLeft min';
      return 'Rescheduling is not allowed within 4 hours of your appointment.\n\n'
          'Your appointment starts in $timeLabel. Please contact the hospital directly if you need to change it.';
    }

    return null; // ✅ All checks passed
  }

  // ─────────────────────────────────────────────────────────
  // CANCELLATION ELIGIBILITY
  // Returns null if allowed, or an error message string if not.
  // Gate: 2 hours before appointment (like BookMyShow).
  // minutesUntil is passed in fresh from the view.
  // ─────────────────────────────────────────────────────────
  String? cancellationEligibilityError(
      Map<String, dynamic> apt, int minutesUntil) {
    final status = (apt['status'] as String? ?? '').toLowerCase();

    if (status == 'cancelled') {
      return 'This appointment is already cancelled.';
    }
    if (status == 'completed') {
      return 'Completed appointments cannot be cancelled.';
    }

    // ── 2-HOUR GATE ───────────────────────────────────────────
    if (minutesUntil < 0) {
      return 'This appointment time has already passed and cannot be cancelled.';
    }
    if (minutesUntil <= 120) {
      final hoursLeft = minutesUntil ~/ 60;
      final minsLeft = minutesUntil % 60;
      final timeLabel = hoursLeft > 0
          ? '$hoursLeft hr ${minsLeft > 0 ? '$minsLeft min' : ''}'
          : '$minsLeft min';
      return 'Cancellation is not allowed within 2 hours of your appointment.\n\n'
          'Your appointment starts in $timeLabel. Please call the hospital directly to cancel.';
    }

    return null; // ✅ Cancellation allowed
  }

  // ─────────────────────────────────────────────────────────
  // CANCEL APPOINTMENT — full flow matching TrackBookingScreen:
  //   • Sets status → 'cancelled', refundStatus → 'requested'
  //   • Writes refundAmount (= amountPaid) so admin can process it
  //   • Notifies the doctor via their notifications sub-collection
  //   • Updates local upcomingAppointments list instantly
  //   • Returns true on success, false on failure
  // ─────────────────────────────────────────────────────────
  Future<bool> cancelAppointment(String appointmentId) async {
    // Find the appointment in our local list so we can read
    // amountPaid, doctorId, patientName, tokenNumber, date.
    final apt = upcomingAppointments.firstWhereOrNull(
      (b) => b['id'] == appointmentId,
    );
    final double amountPaid =
        apt != null ? (apt['amountPaid'] as double? ?? 0) : 0;

    try {
      // ── 1. Optimistic local update ────────────────────────
      final idx =
          upcomingAppointments.indexWhere((b) => b['id'] == appointmentId);
      if (idx != -1) {
        final updated =
            Map<String, dynamic>.from(upcomingAppointments[idx]);
        updated['status']       = 'cancelled';
        updated['refundStatus'] = amountPaid > 0 ? 'requested' : 'none';
        upcomingAppointments[idx] = updated;
      }

      // ── 2. Firestore write ────────────────────────────────
      final Map<String, dynamic> updateData = {
        'status':      'cancelled',
        'cancelledAt': FieldValue.serverTimestamp(),
        'cancelledBy': 'patient',
        'updatedAt':   FieldValue.serverTimestamp(),
      };
      if (amountPaid > 0) {
        updateData['refundStatus'] = 'requested';
        updateData['refundAmount'] = amountPaid;
      }
      await _firestore
          .collection('appointments')
          .doc(appointmentId)
          .update(updateData);

      // ── 3. Doctor notification ────────────────────────────
      if (apt != null) {
        final doctorId    = apt['doctorId']    as String? ?? '';
        final patientName = apt['patientName'] as String? ?? '';
        final tokenNum    = apt['tokenNumber'];
        final dateStr     = apt['dateRaw']     as String? ?? apt['date'] as String? ?? '';
        if (doctorId.isNotEmpty) {
          await _firestore
              .collection('doctors')
              .doc(doctorId)
              .collection('notifications')
              .add({
            'title':     '❌ Appointment Cancelled',
            'body':      'Patient $patientName cancelled their '                         'token #$tokenNum on $dateStr.',
            'type':      'cancellation',
            'apptId':    appointmentId,
            'isRead':    false,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      }

      // ── 4. Reload to sync with Firestore ──────────────────
      await _loadUpcomingAppointments();
      return true;
    } catch (e) {
      print('❌ CANCEL APPOINTMENT ERROR: $e');
      // Roll back optimistic update on failure
      await _loadUpcomingAppointments();
      return false;
    }
  }

  // ─────────────────────────────────────────────────────────
  // LOAD MEDICAL HISTORY
  // ─────────────────────────────────────────────────────────
  Future<void> _loadMedicalHistory() async {
    try {
      historyLoading.value = true;
      if (_uid.isEmpty) return;

      final query = await _firestore
          .collection('medicalHistory')
          .where('patientId', isEqualTo: _uid)
          .orderBy('date', descending: true)
          .limit(5)
          .get();

      final List<Map<String, dynamic>> list = [];
      for (final doc in query.docs) {
        final data = doc.data();
        final Timestamp? ts = data['date'] as Timestamp?;
        String dateStr = '';
        if (ts != null) {
          dateStr = DateFormat('MMM d, yyyy').format(ts.toDate());
        }
        list.add({
          'id': doc.id,
          'title': data['title'] ?? 'Record',
          'date': dateStr,
          'type': data['type'] ?? 'document',
          'fileUrl': data['fileUrl'] ?? '',
        });
      }
      medicalHistory.value = list;
    } catch (e) {
      print('❌ LOAD MEDICAL HISTORY ERROR: $e');
    } finally {
      historyLoading.value = false;
    }
  }

  // ─────────────────────────────────────────────────────────
  // LOAD REPORTS
  // ─────────────────────────────────────────────────────────
  Future<void> _loadReports() async {
    try {
      reportsLoading.value = true;
      if (_uid.isEmpty) return;

      final snap = await _firestore
          .collection('patients')
          .doc(_uid)
          .collection('reports')
          .where('hospitalId', isEqualTo: selectedHospitalId.value)
          .orderBy('uploadedAt', descending: true)
          .get();

      final List<Map<String, dynamic>> list = [];
      for (final doc in snap.docs) {
        final data = doc.data();
        String uploadedDate = '';
        final ts = data['uploadedAt'];
        if (ts is Timestamp) {
          uploadedDate = DateFormat('MMM d, yyyy').format(ts.toDate());
        }
        list.add({
          'id': doc.id,
          'fileName': data['fileName'] ?? 'Report',
          'fileUrl': data['fileUrl'] ?? '',
          'fileType': data['fileType'] ?? '',
          'uploadedAt': uploadedDate,
          'doctorName': data['doctorName'] ?? '',
          'specialization': data['specialization'] ?? '',
          'date': data['date'] ?? '',
          'timeSlot': data['timeSlot'] ?? '',
        });
      }
      reports.value = list;
    } catch (e) {
      print('❌ LOAD REPORTS ERROR: $e');
    } finally {
      reportsLoading.value = false;
    }
  }

  // ─────────────────────────────────────────────────────────
  // ICON / COLOR HELPERS
  // ─────────────────────────────────────────────────────────
  IconData getHistoryIcon(String type) {
    switch (type.toLowerCase()) {
      case 'blood_test':
      case 'blood test':
        return Icons.bloodtype;
      case 'xray':
      case 'x-ray':
        return Icons.medical_information;
      case 'prescription':
        return Icons.description;
      case 'scan':
      case 'mri':
        return Icons.document_scanner;
      default:
        return Icons.folder_outlined;
    }
  }

  IconData getReportIcon(String fileType) {
    switch (fileType.toLowerCase()) {
      case 'pdf':
        return Icons.picture_as_pdf_rounded;
      case 'jpg':
      case 'jpeg':
      case 'png':
        return Icons.image_rounded;
      default:
        return Icons.insert_drive_file_rounded;
    }
  }

  Color getReportColor(String fileType) {
    switch (fileType.toLowerCase()) {
      case 'pdf':
        return const Color(0xFFEF4444);
      case 'jpg':
      case 'jpeg':
      case 'png':
        return const Color(0xFF3B82F6);
      default:
        return const Color(0xFF8B5CF6);
    }
  }

  // ─────────────────────────────────────────────────────────
  // REFRESH
  // ─────────────────────────────────────────────────────────
  Future<void> refresh() async {
    await Future.wait([
      _loadPatientProfile(),
      _loadUpcomingAppointments(),
      _loadMedicalHistory(),
      _loadReports(),
    ]);
  }

  // ─────────────────────────────────────────────────────────
  // NAVIGATION
  // ─────────────────────────────────────────────────────────
  void bookAppointment() => Get.to(
        () => BookAppointmentScreen(),
        transition: Transition.rightToLeft,
        duration: const Duration(milliseconds: 280),
      );
  void findDoctor() => Get.toNamed('/find-doctor');
  void viewAppointments() => Get.toNamed('/track-booking');
  void viewMedicalHistory() => Get.toNamed('/medical-history');
  void viewReports() => Get.toNamed('/patient-reports');
  void trackBooking() => Get.toNamed('/track-booking');

  void emergencyContact() => Get.snackbar(
        'Emergency', 'Calling emergency services...',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFEF4444).withOpacity(0.1));
}