import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:medimeet_app/services/hospital_selection_service.dart';
import 'package:medimeet_app/services/notification_services.dart' show NotificationService;
import 'package:medimeet_app/views/bookappointment/book_appointment.dart';

class PatientDashboardController extends GetxController {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ── Patient info ──────────────────────────────────────────
  var userName     = ''.obs;
  var userGreeting = ''.obs;
  var isLoading    = true.obs;
  var selectedHospitalId   = ''.obs;
  var selectedHospitalName = ''.obs;

  // ── Upcoming appointments ─────────────────────────────────
  var upcomingAppointments = <Map<String, dynamic>>[].obs;
  var appointmentsLoading  = true.obs;

  // ── Medical history ───────────────────────────────────────
  var medicalHistory = <Map<String, dynamic>>[].obs;
  var historyLoading = true.obs;

  // ── Reports sent by nurse ─────────────────────────────────
  var reports        = <Map<String, dynamic>>[].obs;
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
    // Load hospital selection
    await HospitalSelectionService.instance.loadFromLocal();
    selectedHospitalId.value   =
        HospitalSelectionService.instance.selectedHospitalId;
    selectedHospitalName.value =
        HospitalSelectionService.instance.selectedHospitalName;

    _loadPatientProfile();
    _loadUpcomingAppointments();
    _loadMedicalHistory();
    _loadReports();
  }

  // ─────────────────────────────────────────────────────────
  // LOAD PATIENT PROFILE from /patient/{uid}
  // ─────────────────────────────────────────────────────────
  Future<void> _loadPatientProfile() async {
    try {
      isLoading.value = true;
      if (_uid.isEmpty) {
        print('❌ No logged-in user');
        return;
      }
      print('🔍 Loading patient profile for uid: $_uid');
      final doc = await _firestore.collection('patient').doc(_uid).get();
      if (doc.exists) {
        final data      = doc.data()!;
        final fullName  = data['fullName'] as String? ?? '';
        final firstName = fullName.contains(' ')
            ? fullName.split(' ').first
            : fullName;
        userName.value     = firstName;
        userGreeting.value = _buildGreeting(firstName);
        print('✅ Patient profile loaded: $fullName');
      } else {
        print('❌ Patient document not found for uid: $_uid');
        userName.value     = 'Patient';
        userGreeting.value = 'How are you feeling today?';
      }
    } catch (e) {
      print('❌ LOAD PROFILE ERROR: $e');
      userName.value     = 'Patient';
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
  //
  // FIX: Sort by raw date string FIRST, then convert to
  //      Today/Tomorrow/date labels AFTER sorting.
  //      This ensures today's appointments always appear at top,
  //      followed by tomorrow's, then future dates in order.
  //
  // Statuses shown on dashboard:
  //   ✅  pending | confirmed | approved | payment_pending
  //   ✅  cancelled  (only when refundStatus is requested/completed)
  //   ❌  rescheduled  ← HIDDEN (old appointment, replaced by new one)
  //   ❌  completed    ← HIDDEN (past, not "upcoming")
  // ─────────────────────────────────────────────────────────
  Future<void> _loadUpcomingAppointments() async {
    try {
      appointmentsLoading.value = true;
      if (_uid.isEmpty) return;

      final todayStr = _fmtDate(_nowIST);
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      print('🔍 PATIENT APPOINTMENTS DEBUG');
      print('   uid       : $_uid');
      print('   IST today : $todayStr');
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

      final snapshot = await _firestore
          .collection('appointments')
          .where('patientId',  isEqualTo: _uid)
          .where('hospitalId', isEqualTo: selectedHospitalId.value)
          .get();

      print('   Raw docs returned: ${snapshot.docs.length}');

      if (snapshot.docs.isNotEmpty) {
        print('   Sample doc fields:');
        snapshot.docs.first.data().forEach((k, v) => print('      $k → $v'));
      }

      // ── Step 1: Filter ──────────────────────────────────────────────────
      final upcomingDocs = snapshot.docs.where((doc) {
        final data         = doc.data();
        final dateStr      = (data['date']        as String?)?.trim() ?? '';
        final status       = (data['status']       as String?)?.toLowerCase().trim() ?? '';
        final refundStatus = (data['refundStatus'] as String?)?.trim() ?? 'none';

        // DATE FILTER: on or after today (using raw YYYY-MM-DD string comparison)
        final dateOk = dateStr.isNotEmpty && dateStr.compareTo(todayStr) >= 0;

        // STATUS FILTER
        if (status == 'rescheduled') {
          print('   doc ${doc.id}: SKIPPED — rescheduled (old appointment)');
          return false;
        }
        if (status == 'completed') {
          print('   doc ${doc.id}: SKIPPED — completed');
          return false;
        }

        final statusOk = status != 'cancelled' ||
            refundStatus == 'requested' ||
            refundStatus == 'completed';

        print('   doc ${doc.id}: date=$dateStr status=$status '
            '→ dateOk=$dateOk statusOk=$statusOk');

        return dateOk && statusOk;
      }).toList();

      // ── Step 2: Sort by RAW date string (YYYY-MM-DD) + timeSlot ────────
      // This is the KEY FIX: sort BEFORE converting dates to labels.
      // "2026-03-22" < "2026-03-23" works correctly as string comparison.
      // Today's appointments will always be at the top.
      upcomingDocs.sort((a, b) {
        final dateA = (a.data()['date']     as String?)?.trim() ?? '';
        final dateB = (b.data()['date']     as String?)?.trim() ?? '';
        final timeA = (a.data()['timeSlot'] as String?)?.trim() ??
                      (a.data()['time']     as String?)?.trim() ?? '';
        final timeB = (b.data()['timeSlot'] as String?)?.trim() ??
                      (b.data()['time']     as String?)?.trim() ?? '';
        final dateCmp = dateA.compareTo(dateB);
        return dateCmp != 0 ? dateCmp : timeA.compareTo(timeB);
      });

      print('   After filter+sort: ${upcomingDocs.length} upcoming');

      // ── Step 3: Build display list with labels AFTER sorting ────────────
      // Convert raw dates to "Today" / "Tomorrow" / "Mar 23, 2026" only here.
      final todayMidnight    = DateTime(_nowIST.year, _nowIST.month, _nowIST.day);
      final tomorrowMidnight = todayMidnight.add(const Duration(days: 1));
      final dayAfterMidnight = tomorrowMidnight.add(const Duration(days: 1));

      final List<Map<String, dynamic>> list = [];

      for (final doc in upcomingDocs) {
        final data    = doc.data();
        final dateRaw = (data['date']     as String?)?.trim() ?? '';
        final timeRaw = (data['timeSlot'] as String?)?.trim() ??
                        (data['time']     as String?)?.trim() ?? '';
        final status  = (data['status']   as String?)?.trim() ?? 'pending';

        // ── Convert raw date to human-friendly label ──────────────────────
        String dateLabel = dateRaw;
        try {
          if (dateRaw.isNotEmpty) {
            final dt = DateTime.parse(dateRaw);

            if (!dt.isBefore(todayMidnight) && dt.isBefore(tomorrowMidnight)) {
              dateLabel = 'Today';
            } else if (!dt.isBefore(tomorrowMidnight) &&
                dt.isBefore(dayAfterMidnight)) {
              dateLabel = 'Tomorrow';
            } else {
              dateLabel = DateFormat('MMM d, yyyy').format(dt);
            }
          }
        } catch (_) {}

        list.add({
          'id':              doc.id,
          'doctorName':      data['doctorName']      ?? 'Doctor',
          'doctorId':        data['doctorId']        ?? '',
          'specialization':  data['specialization']  ?? '',
          'date':            dateLabel,    // human-friendly label
          'dateRaw':         dateRaw,      // keep raw for any downstream use
          'time':            timeRaw,
          'timeSlot':        timeRaw,
          'status':          status,
          'type':            data['appointmentType'] ?? 'Consultation',
          'refundStatus':    data['refundStatus']    ?? 'none',
          'amountPaid':      ((data['amountPaid'] ?? 0) as num).toDouble(),
          'rescheduleCount': (data['rescheduleCount'] ?? 0) as int,
        });

        print('   ➕ Added: ${data['doctorName']} | $dateRaw ($dateLabel) '
            '$timeRaw | status=$status');
      }

      upcomingAppointments.value = list;
      print('✅ Total displayed: ${list.length} appointments');
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

      // Schedule 6 PM reminder for any appointment tomorrow
      final rawList = upcomingDocs.map((doc) {
        final d = doc.data();
        d['appointmentId'] = doc.id;
        return d;
      }).toList();
      await NotificationService.instance.scheduleTomorrowReminders(rawList);

    } catch (e) {
      print('❌ LOAD APPOINTMENTS ERROR: $e');
      print('   Full error: ${e.toString()}');
    } finally {
      appointmentsLoading.value = false;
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
        final data          = doc.data();
        final Timestamp? ts = data['date'] as Timestamp?;
        String dateStr      = '';
        if (ts != null) {
          dateStr = DateFormat('MMM d, yyyy').format(ts.toDate());
        }
        list.add({
          'id':      doc.id,
          'title':   data['title']   ?? 'Record',
          'date':    dateStr,
          'type':    data['type']    ?? 'document',
          'fileUrl': data['fileUrl'] ?? '',
        });
      }
      medicalHistory.value = list;
      print('✅ Loaded ${list.length} medical history records');
    } catch (e) {
      print('❌ LOAD MEDICAL HISTORY ERROR: $e');
    } finally {
      historyLoading.value = false;
    }
  }

  // ─────────────────────────────────────────────────────────
  // LOAD REPORTS sent by nurse
  // Reads from /patients/{uid}/reports sub-collection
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
          'id':             doc.id,
          'fileName':       data['fileName']      ?? 'Report',
          'fileUrl':        data['fileUrl']        ?? '',
          'fileType':       data['fileType']       ?? '',
          'uploadedAt':     uploadedDate,
          'doctorName':     data['doctorName']     ?? '',
          'specialization': data['specialization'] ?? '',
          'date':           data['date']           ?? '',
          'timeSlot':       data['timeSlot']       ?? '',
        });
      }
      reports.value = list;
      print('✅ Loaded ${list.length} reports from nurse');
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
  void findDoctor()         => Get.toNamed('/find-doctor');
  void viewAppointments()   => Get.toNamed('/track-booking');
  void viewMedicalHistory() => Get.toNamed('/medical-history');
  void viewReports()        => Get.toNamed('/patient-reports');
  void trackBooking()       => Get.toNamed('/track-booking');

  void emergencyContact() => Get.snackbar(
        'Emergency', 'Calling emergency services...',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFEF4444).withOpacity(0.1));
}