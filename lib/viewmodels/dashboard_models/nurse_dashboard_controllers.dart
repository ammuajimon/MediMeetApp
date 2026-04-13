import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:medimeet_app/services/token_services.dart';
import 'package:medimeet_app/viewmodels/dashboard_models/logout_controller.dart';

// ── GetBuilder update IDs ─────────────────────────────────────
const kIdHeader      = 'nurse_header';
const kIdTabBar      = 'nurse_tabbar';
const kIdTabBody     = 'nurse_tabbody';
const kIdStats       = 'nurse_stats';
const kIdRecentList  = 'nurse_recent';
const kIdDoctorList  = 'nurse_doc_list';
const kIdPatStatus   = 'nurse_pat_status';
const kIdPatDate     = 'nurse_pat_date';
const kIdApptList    = 'nurse_appt_list';
const kIdAssignedDoc = 'nurse_assigned_doc';
const kIdTokenQueue  = 'nurse_token_queue';
String kIdReport(String id) => 'report_$id';

// ── Cloudinary config ─────────────────────────────────────────
const kCloudName    = 'dkhatkqgs';
const kUploadPreset = 'medimeet';

class NurseDashboardController extends GetxController {
  final FirebaseFirestore _db   = FirebaseFirestore.instance;
  final FirebaseAuth      _auth = FirebaseAuth.instance;

  // ── Nurse info ───────────────────────────────────────────────
  String nurseName  = 'Nurse';
  String department = '';
  String shift      = 'Morning';

  // ── Assigned Doctor ──────────────────────────────────────────
  List<String>         assignedDoctorIds  = [];
  String               assignedDoctorId   = '';
  String               assignedDoctorName = '';
  Map<String, dynamic> assignedDoctorData = {};
  String               assignedHospitalId = '';

  // ── Tab state ─────────────────────────────────────────────────
  int selectedTab = 0;

  // ── Stats ─────────────────────────────────────────────────────
  int totalAppointments = 0;
  int bookedSlots       = 0;
  int walkinPatients    = 0;
  int pendingCount      = 0;
  int completedCount    = 0;

  // ── Appointments ──────────────────────────────────────────────
  List<Map<String, dynamic>> allAppointments      = [];
  List<Map<String, dynamic>> filteredAppointments = [];
  String selectedAppointmentStatus = 'All';
  String selectedDate              = '';
  String patientSearchQuery        = '';

  // ── Rescheduled old appointment IDs to hide ───────────────────
  // These are oldAppointmentIds from rescheduleHistory —
  // the original slot before rescheduling. We hide them so only
  // the NEW rescheduled appointment shows at the correct date.
  Set<String> _rescheduledOldIds = {};

  // ── Token Queue state ─────────────────────────────────────────
  List<Map<String, dynamic>> tokenQueueList    = [];
  int  currentServingToken = 0;
  int  lastIssuedToken     = 0;
  bool   isTokenQueueLoading = false;
  bool   isOnBreak          = false;
  bool   isEmergency        = false;
  String selectedTokenDate  = '';

  // ── Loading / upload ──────────────────────────────────────────
  bool   isLoadingDoctor       = false;
  bool   isLoadingAppointments = false;
  bool   isUploadingReport     = false;
  double uploadProgress        = 0.0;

  // ── Reports cache ─────────────────────────────────────────────
  Map<String, List<Map<String, dynamic>>> uploadedReports = {};

  // ── Today string helper ───────────────────────────────────────
  static String _todayStr() {
    final n = DateTime.now();
    return '${n.year}-'
        '${n.month.toString().padLeft(2, '0')}-'
        '${n.day.toString().padLeft(2, '0')}';
  }

  // ════════════════════════════════════════════════════════════
  @override
  void onInit() {
    super.onInit();
    _initDashboard();
  }

  Future<void> _initDashboard() async {
    await fetchNurseProfile();
    await fetchAssignedDoctor();
    await _loadRescheduledOldIds(); // ← load before appointments
    await fetchAppointments();
    await loadTokenQueue();
  }

  // ════════════════════════════════════════════════════════════
  // LOAD RESCHEDULED OLD IDs
  // Fetches rescheduleHistory for this doctor and collects all
  // oldAppointmentIds so we can hide them from the list.
  // Only the new rescheduled appointment (on the new date) shows.
  // ════════════════════════════════════════════════════════════
  Future<void> _loadRescheduledOldIds() async {
    if (assignedDoctorId.isEmpty) return;
    try {
      final snap = await _db
          .collection('rescheduleHistory')
          .where('doctorId', isEqualTo: assignedDoctorId)
          .get();

      _rescheduledOldIds = snap.docs
          .map((d) => (d.data()['oldAppointmentId'] ?? '').toString())
          .where((id) => id.isNotEmpty)
          .toSet();

      debugPrint(
          '📋 Rescheduled old IDs loaded: ${_rescheduledOldIds.length}');
    } catch (e) {
      debugPrint('_loadRescheduledOldIds error: $e');
      _rescheduledOldIds = {};
    }
  }

  // ════════════════════════════════════════════════════════════
  // NURSE PROFILE
  // ════════════════════════════════════════════════════════════
  Future<void> fetchNurseProfile() async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return;

      Map<String, dynamic>? data;

      final snap1 = await _db.collection('nurses').doc(uid).get();
      if (snap1.exists) data = snap1.data();

      if (data == null) {
        final q = await _db.collection('nurses')
            .where('uid', isEqualTo: uid).limit(1).get();
        if (q.docs.isNotEmpty) data = q.docs.first.data();
      }
      if (data == null) {
        final snap2 = await _db.collection('nurse').doc(uid).get();
        if (snap2.exists) data = snap2.data();
      }
      if (data == null) {
        final q = await _db.collection('nurse')
            .where('uid', isEqualTo: uid).limit(1).get();
        if (q.docs.isNotEmpty) data = q.docs.first.data();
      }
      if (data == null) return;

      nurseName  = (data['fullName']   ?? data['name'] ?? 'Nurse').toString();
      department = (data['department'] ?? '').toString();
      shift      = (data['shift']      ?? 'Morning').toString();

      final raw = data['assignedDoctors'];
      if (raw is List && raw.isNotEmpty) {
        assignedDoctorIds = raw
            .where((e) => e != null && e.toString().isNotEmpty)
            .map((e) => e.toString()).toList();
        assignedDoctorId = assignedDoctorIds.first;
      } else {
        final single = (data['assignedDoctorId'] ??
            data['doctorId'] ?? '').toString();
        if (single.isNotEmpty) {
          assignedDoctorIds = [single];
          assignedDoctorId  = single;
        }
      }
      update([kIdHeader]);
    } catch (e) {
      debugPrint('fetchNurseProfile error: $e');
    }
  }

  // ════════════════════════════════════════════════════════════
  // FETCH ASSIGNED DOCTOR
  // ════════════════════════════════════════════════════════════
  Future<void> fetchAssignedDoctor() async {
    if (assignedDoctorId.isEmpty) {
      update([kIdDoctorList, kIdAssignedDoc]); return;
    }
    isLoadingDoctor = true;
    update([kIdDoctorList, kIdAssignedDoc]);
    try {
      final docSnap = await _db.collection('doctors')
          .doc(assignedDoctorId).get();
      if (docSnap.exists) {
        final d = Map<String, dynamic>.from(docSnap.data()!);
        d['docId']         = docSnap.id;
        assignedDoctorData = d;
        assignedDoctorName =
            (d['fullName'] ?? d['name'] ?? '').toString();
        assignedHospitalId =
            (d['hospitalId'] ?? '').toString();
        debugPrint('✅ Nurse hospitalId = $assignedHospitalId');
      }
      update([kIdDoctorList, kIdAssignedDoc, kIdHeader]);
    } catch (e) {
      debugPrint('fetchAssignedDoctor error: $e');
    } finally {
      isLoadingDoctor = false;
      update([kIdDoctorList, kIdAssignedDoc]);
    }
  }

  // ── Tab ───────────────────────────────────────────────────────
  void setTab(int index) {
    selectedTab = index;
    if (index == 3) loadTokenQueue();
    update([kIdTabBar, kIdTabBody]);
  }

  // ════════════════════════════════════════════════════════════
  // SMART SORT helpers
  // ════════════════════════════════════════════════════════════
  static int _timeToMinutes(String? raw) {
    if (raw == null || raw.isEmpty) return 0;
    try {
      final s     = raw.trim().toUpperCase();
      final isPm  = s.contains('PM');
      final isAm  = s.contains('AM');
      final clean = s.replaceAll('AM','').replaceAll('PM','').trim();
      final parts = clean.split(':');
      int h = int.parse(parts[0]);
      int m = parts.length > 1 ? int.parse(parts[1]) : 0;
      if (isPm && h != 12) h += 12;
      if (isAm && h == 12) h = 0;
      return h * 60 + m;
    } catch (_) { return 0; }
  }

  static int _groupOf(Map<String, dynamic> appt, String today) {
    final date = (appt['date'] ?? '').toString();
    if (date == today)              return 0;
    if (date.compareTo(today) > 0) return 1;
    return 2;
  }

  static List<Map<String, dynamic>> _smartSort(
      List<Map<String, dynamic>> list) {
    final today  = _todayStr();
    final sorted = List<Map<String, dynamic>>.from(list);
    sorted.sort((a, b) {
      final ga = _groupOf(a, today);
      final gb = _groupOf(b, today);
      if (ga != gb) return ga.compareTo(gb);
      final dateA = (a['date'] ?? '').toString();
      final dateB = (b['date'] ?? '').toString();
      final timeA = _timeToMinutes(a['timeSlot']?.toString());
      final timeB = _timeToMinutes(b['timeSlot']?.toString());
      if (ga == 2) {
        final cmp = dateB.compareTo(dateA);
        return cmp != 0 ? cmp : timeB.compareTo(timeA);
      }
      final cmp = dateA.compareTo(dateB);
      return cmp != 0 ? cmp : timeA.compareTo(timeB);
    });
    return sorted;
  }

  // ════════════════════════════════════════════════════════════
  // FETCH APPOINTMENTS
  // After fetching, removes any appointment whose ID appears as
  // an oldAppointmentId in rescheduleHistory. This ensures that
  // rescheduled appointments show only at their NEW date/time,
  // not the original (old) slot.
  // ════════════════════════════════════════════════════════════
  Future<void> fetchAppointments() async {
    if (assignedDoctorId.isEmpty) {
      isLoadingAppointments = false;
      update([kIdApptList, kIdRecentList, kIdStats]);
      return;
    }
    isLoadingAppointments = true;
    update([kIdApptList, kIdRecentList]);
    try {
      final snap = await _db
          .collection('appointments')
          .where('doctorId', isEqualTo: assignedDoctorId)
          .get();

      debugPrint('fetchAppointments: got ${snap.docs.length} raw docs');

      final raw = snap.docs.map((doc) {
        final d = Map<String, dynamic>.from(doc.data());
        d['appointmentId'] = doc.id;
        return d;
      }).toList();

      // ── 1. Hospital filter in Dart ──────────────────────
      final hospitalFiltered = assignedHospitalId.isEmpty
          ? raw
          : raw.where((a) {
              final hid = (a['hospitalId'] ?? '').toString();
              return hid == assignedHospitalId || hid.isEmpty;
            }).toList();

      // ── 2. Remove OLD rescheduled appointments ──────────
      // Any appointment whose ID is in _rescheduledOldIds
      // was replaced by a new appointment on a new date.
      // We hide it so only the new appointment shows.
      final rescheduledFiltered = hospitalFiltered.where((a) {
        final apptId = (a['appointmentId'] ?? '').toString();
        final isOldRescheduled = _rescheduledOldIds.contains(apptId);
        if (isOldRescheduled) {
          debugPrint(
              '🔄 Hiding rescheduled old appointment: $apptId '
              '(date: ${a['date']})');
        }
        return !isOldRescheduled;
      }).toList();

      debugPrint(
          'fetchAppointments: after reschedule filter = '
          '${rescheduledFiltered.length} '
          '(removed ${hospitalFiltered.length - rescheduledFiltered.length} old slots)');

      final sorted = _smartSort(rescheduledFiltered);

      allAppointments       = sorted;
      filteredAppointments  = List<Map<String, dynamic>>.from(sorted);
      totalAppointments     = sorted.length;
      bookedSlots    = sorted.where((a) => a['status'] == 'confirmed').length;
      pendingCount   = sorted.where((a) => a['status'] == 'pending').length;
      completedCount = sorted.where((a) => a['status'] == 'completed').length;
      walkinPatients = sorted.where((a) =>
          (a['appointmentType'] ?? '').toString().toLowerCase() == 'walk-in').length;

      update([kIdStats, kIdApptList, kIdRecentList]);
      _fetchExistingReports(
          sorted.map((a) => a['appointmentId'] as String).toList());
    } catch (e) {
      debugPrint('❌ fetchAppointments error: $e');
      allAppointments      = [];
      filteredAppointments = [];
      totalAppointments = bookedSlots = pendingCount =
          completedCount = walkinPatients = 0;
      update([kIdStats, kIdApptList, kIdRecentList]);
    } finally {
      isLoadingAppointments = false;
      update([kIdApptList, kIdRecentList]);
    }
  }

  Future<void> _fetchExistingReports(List<String> ids) async {
    try {
      for (final id in ids) {
        final snap = await _db.collection('appointments')
            .doc(id).collection('reports').get();
        if (snap.docs.isNotEmpty) {
          uploadedReports[id] = snap.docs.map((d) => d.data()).toList();
          update([kIdReport(id)]);
        }
      }
    } catch (_) {}
  }

  // ── Filters ───────────────────────────────────────────────────
  void setAppointmentStatus(String s) {
    selectedAppointmentStatus = s;
    _applyFilters();
    update([kIdPatStatus, kIdApptList]);
  }

  void setPatientSearch(String q) {
    patientSearchQuery = q;
    _applyFilters();
    update([kIdApptList]);
  }

  void setDate(String d) {
    selectedDate = d;
    _applyFilters();
    update([kIdPatDate, kIdApptList]);
  }

  void clearDate() {
    selectedDate = '';
    _applyFilters();
    update([kIdPatDate, kIdApptList]);
  }

  Future<void> pickFilterDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2024), lastDate: DateTime(2027),
    );
    if (picked != null) {
      setDate('${picked.year}-'
          '${picked.month.toString().padLeft(2,'0')}-'
          '${picked.day.toString().padLeft(2,'0')}');
    }
  }

  void _applyFilters() {
    var r = List<Map<String, dynamic>>.from(allAppointments);

    if (selectedAppointmentStatus != 'All') {
      r = r.where((a) =>
          (a['status'] ?? '').toString().toLowerCase() ==
          selectedAppointmentStatus.toLowerCase()).toList();
    }

    if (selectedDate.isNotEmpty) {
      r = r.where((a) =>
          (a['date'] ?? '').toString() == selectedDate).toList();
    }

    if (patientSearchQuery.isNotEmpty) {
      final q = patientSearchQuery.toLowerCase();
      r = r.where((a) =>
          (a['patientName']  ?? '').toString().toLowerCase().contains(q) ||
          (a['patientEmail'] ?? '').toString().toLowerCase().contains(q))
          .toList();
    }

    filteredAppointments = r;
    debugPrint('_applyFilters: total=${allAppointments.length} '
        'filtered=${filteredAppointments.length} '
        'status=$selectedAppointmentStatus date=$selectedDate');
  }

  // ════════════════════════════════════════════════════════════
  // TOKEN QUEUE
  // Also filters out old rescheduled appointment IDs so the
  // token queue only shows the new appointment on the new date.
  // ════════════════════════════════════════════════════════════
  Future<void> loadTokenQueue() async {
    if (assignedDoctorId.isEmpty) {
      debugPrint('loadTokenQueue: assignedDoctorId empty, skipping.');
      return;
    }
    isTokenQueueLoading = true;
    update([kIdTokenQueue]);

    try {
      final today     = _todayStr();
      final tokenDate = selectedTokenDate.isNotEmpty
          ? selectedTokenDate : today;
      debugPrint('loadTokenQueue: doctorId=$assignedDoctorId  '
          'hospitalId=$assignedHospitalId  date=$tokenDate');

      // ── 1. Fetch token counter ──────────────────────────────
      final counter = await TokenService.instance
          .getCounter(assignedDoctorId, tokenDate);
      currentServingToken = _toInt(counter?['currentToken'])    ?? 0;
      lastIssuedToken     = _toInt(counter?['lastIssuedToken']) ?? 0;
      isOnBreak           = counter?['isOnBreak']   == true;
      isEmergency         = counter?['isEmergency'] == true;

      // ── 2. Fetch appointments for the selected date ─────────
      Query<Map<String, dynamic>> query = _db
          .collection('appointments')
          .where('doctorId', isEqualTo: assignedDoctorId)
          .where('date',     isEqualTo: tokenDate);

      if (assignedHospitalId.isNotEmpty) {
        query = query.where('hospitalId',
            isEqualTo: assignedHospitalId);
      }

      final snap = await query.get();
      debugPrint('loadTokenQueue: raw docs = ${snap.docs.length}');

      final list = <Map<String, dynamic>>[];
      for (final doc in snap.docs) {
        final d = Map<String, dynamic>.from(doc.data());
        d['appointmentId'] = doc.id;

        final int tokenNum = _toInt(d['tokenNumber']) ?? 0;
        if (tokenNum <= 0) continue;

        // ── Hide old rescheduled slots from token queue ─────
        // If this appointment was rescheduled to a new date,
        // its old slot should not appear in the queue.
        if (_rescheduledOldIds.contains(doc.id)) {
          debugPrint(
              '🔄 Token queue: hiding rescheduled old slot ${doc.id}');
          continue;
        }

        d['tokenNumber'] = tokenNum;
        d['tokenStatus'] = (d['tokenStatus'] ?? 'waiting').toString();

        list.add(d);
      }

      // ── 3. Sort ascending by token number ──────────────────
      list.sort((a, b) =>
          (_toInt(a['tokenNumber']) ?? 0)
              .compareTo(_toInt(b['tokenNumber']) ?? 0));

      tokenQueueList = list;
      debugPrint('loadTokenQueue: final list = ${list.length}');
    } catch (e, st) {
      debugPrint('loadTokenQueue error: $e\n$st');
      tokenQueueList = [];
    } finally {
      isTokenQueueLoading = false;
      update([kIdTokenQueue]);
    }
  }

  // ── Token queue date picker ─────────────────────────────────
  Future<void> pickTokenQueueDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedTokenDate.isNotEmpty
          ? DateTime.parse(selectedTokenDate)
          : DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate:  DateTime.now().add(const Duration(days: 60)),
      builder: (ctx, child) => Theme(
        data: ThemeData.light().copyWith(
          colorScheme: const ColorScheme.light(
              primary: Color(0xFF0EA5A0)),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      selectedTokenDate =
          '${picked.year}-'
          '${picked.month.toString().padLeft(2, '0')}-'
          '${picked.day.toString().padLeft(2, '0')}';
      await loadTokenQueue();
    }
  }

  void clearTokenQueueDate() {
    selectedTokenDate = '';
    loadTokenQueue();
  }

  // ════════════════════════════════════════════════════════════
  // START / END BREAK
  // ════════════════════════════════════════════════════════════
  Future<void> startBreak() async {
    try {
      final today = _todayStr();
      await TokenService.instance.startBreak(
          doctorId: assignedDoctorId, date: today);
      isOnBreak = true;
      update([kIdTokenQueue]);
      _snack('☕ Break Started',
          'Patients have been notified the doctor is on a break.');
    } catch (e) {
      _snack('Error', 'Could not start break.', isError: true);
    }
  }

  Future<void> endBreak() async {
    try {
      final today = _todayStr();
      await TokenService.instance.endBreak(
          doctorId: assignedDoctorId, date: today);
      isOnBreak = false;
      update([kIdTokenQueue]);
      _snack('✅ Break Ended',
          'Consultation has resumed. Patients have been notified.');
    } catch (e) {
      _snack('Error', 'Could not end break.', isError: true);
    }
  }

  // ════════════════════════════════════════════════════════════
  // EMERGENCY
  // ════════════════════════════════════════════════════════════
  Future<void> startEmergency() async {
    try {
      final today = _todayStr();
      final docId = TokenService.counterId(assignedDoctorId, today);
      await _db.collection('token_counters').doc(docId).set({
        'isEmergency':        true,
        'isOnBreak':          false,
        'emergencyStartedAt': FieldValue.serverTimestamp(),
        'updatedAt':          FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      isEmergency = true;
      isOnBreak   = false;
      update([kIdTokenQueue]);
      _snack('🚨 Emergency Pause',
          'Consultation paused. Patients have been notified.');
    } catch (e) {
      _snack('Error', 'Could not set emergency pause.', isError: true);
    }
  }

  Future<void> endEmergency() async {
    try {
      final today = _todayStr();
      final docId = TokenService.counterId(assignedDoctorId, today);
      await _db.collection('token_counters').doc(docId).set({
        'isEmergency':      false,
        'emergencyEndedAt': FieldValue.serverTimestamp(),
        'updatedAt':        FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      isEmergency = false;
      update([kIdTokenQueue]);
      _snack('✅ Emergency Resolved',
          'Consultation resumed. Patients have been notified.');
    } catch (e) {
      _snack('Error', 'Could not clear emergency.', isError: true);
    }
  }

  /// Safely converts int / double / String → int
  static int? _toInt(dynamic v) {
    if (v == null)   return null;
    if (v is int)    return v;
    if (v is double) return v.toInt();
    if (v is String) return int.tryParse(v);
    return null;
  }

  // ════════════════════════════════════════════════════════════
  // CALL NEXT TOKEN
  // ════════════════════════════════════════════════════════════
  Future<void> callNextToken() async {
    if (assignedDoctorId.isEmpty) return;
    final today = _todayStr();
    try {
      if (currentServingToken > 0) {
        final stillCalled = tokenQueueList.where((a) =>
            (_toInt(a['tokenNumber']) ?? 0) == currentServingToken &&
            (a['tokenStatus'] ?? '') == 'called').toList();
        for (final appt in stillCalled) {
          await _markNoShow(
              appointmentId: appt['appointmentId'],
              tokenNumber:   currentServingToken,
              patientName:   appt['patientName'] ?? '',
              notify:        true);
        }
      }
      await TokenService.instance.advanceToken(
          doctorId: assignedDoctorId, date: today);
      await loadTokenQueue();
      final called = currentServingToken;
      _snack('Token #$called Called',
          'Patient with token #$called has been notified.');
    } catch (e) {
      _snack('Error', 'Could not advance token.', isError: true);
    }
  }

  // ════════════════════════════════════════════════════════════
  // CALL SPECIFIC TOKEN
  // ════════════════════════════════════════════════════════════
  Future<void> callSpecificToken({
    required String appointmentId,
    required int    tokenNumber,
    required String patientName,
  }) async {
    try {
      await _db.collection('appointments').doc(appointmentId).update({
        'tokenStatus': 'called',
        'updatedAt':   FieldValue.serverTimestamp(),
      });
      final today = _todayStr();
      final counter = await TokenService.instance
          .getCounter(assignedDoctorId, today);
      final curr = (counter?['currentToken'] as int?) ?? 0;
      if (tokenNumber > curr) {
        await _db.collection('token_counters')
            .doc(TokenService.counterId(assignedDoctorId, today))
            .update({
          'currentToken': tokenNumber,
          'updatedAt':    FieldValue.serverTimestamp(),
        });
        currentServingToken = tokenNumber;
      }
      final apptDoc = await _db.collection('appointments')
          .doc(appointmentId).get();
      final patientId =
          apptDoc.data()?['patientId'] as String? ?? '';
      if (patientId.isNotEmpty) {
        await _db.collection('patients').doc(patientId)
            .collection('notifications').add({
          'title':     '🔔 Your Token is Called!',
          'body':      'Token #$tokenNumber — Please proceed to '
                       'the consultation room now.',
          'type':      'token_called',
          'apptId':    appointmentId,
          'isRead':    false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      _updateLocalToken(appointmentId, {'tokenStatus': 'called'});
      _snack('Token #$tokenNumber Called',
          '$patientName has been notified.');
    } catch (e) {
      _snack('Error', 'Could not call token.', isError: true);
    }
  }

  // ════════════════════════════════════════════════════════════
  // MARK NO-SHOW
  // ════════════════════════════════════════════════════════════
  Future<void> markNoShow({
    required String appointmentId,
    required int    tokenNumber,
    required String patientName,
  }) async {
    Get.dialog(AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16)),
      title: const Row(children: [
        Icon(Icons.person_off_rounded,
            color: Color(0xFFEF4444), size: 22),
        SizedBox(width: 10),
        Text('Mark as No-Show?',
            style: TextStyle(fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A))),
      ]),
      content: Text(
        'Token #$tokenNumber — $patientName did not enter the room.\n\n'
        'Their token will be marked as missed. '
        'The patient can re-queue from the app.',
        style: const TextStyle(fontSize: 13,
            color: Color(0xFF64748B), height: 1.5),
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
            await _markNoShow(
              appointmentId: appointmentId,
              tokenNumber:   tokenNumber,
              patientName:   patientName,
              notify:        true,
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFEF4444),
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
          child: const Text('Mark No-Show',
              style: TextStyle(fontWeight: FontWeight.w700)),
        ),
      ],
    ));
  }

  Future<void> _markNoShow({
    required String appointmentId,
    required int    tokenNumber,
    required String patientName,
    bool notify = false,
  }) async {
    try {
      await _db.collection('appointments').doc(appointmentId).update({
        'tokenStatus': 'missed',
        'updatedAt':   FieldValue.serverTimestamp(),
      });
      if (notify) {
        final apptDoc = await _db.collection('appointments')
            .doc(appointmentId).get();
        final patientId =
            apptDoc.data()?['patientId'] as String? ?? '';
        if (patientId.isNotEmpty) {
          await _db.collection('patients').doc(patientId)
              .collection('notifications').add({
            'title':     '⚠️ You Missed Your Token',
            'body':      'Token #$tokenNumber was called but you '
                         'were not present. Open the app to re-queue.',
            'type':      'token_missed',
            'apptId':    appointmentId,
            'isRead':    false,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      }
      _updateLocalToken(appointmentId, {'tokenStatus': 'missed'});
      _snack('Marked as No-Show',
          'Token #$tokenNumber — $patientName');
    } catch (e) {
      debugPrint('_markNoShow error: $e');
    }
  }

  // ════════════════════════════════════════════════════════════
  // MARK SERVING
  // ════════════════════════════════════════════════════════════
  Future<void> markServing({
    required String appointmentId,
    required int    tokenNumber,
    required String patientName,
  }) async {
    try {
      await _db.collection('appointments').doc(appointmentId).update({
        'tokenStatus': 'serving',
        'updatedAt':   FieldValue.serverTimestamp(),
      });
      _updateLocalToken(appointmentId, {'tokenStatus': 'serving'});

      final nextToken = tokenNumber + 1;
      final nextAppt  = tokenQueueList.firstWhereOrNull((a) =>
          (_toInt(a['tokenNumber']) ?? 0) == nextToken &&
          (a['tokenStatus'] ?? 'waiting') == 'waiting');

      if (nextAppt != null) {
        final nextPatientId =
            (nextAppt['patientId'] ?? '') as String;
        final nextApptId    =
            (nextAppt['appointmentId'] ?? '') as String;
        final nextName      =
            (nextAppt['patientName'] ?? 'Patient') as String;
        if (nextPatientId.isNotEmpty) {
          await _db.collection('patients').doc(nextPatientId)
              .collection('notifications').add({
            'title':     '🟡 You Are Next!',
            'body':      'Token #$nextToken — Please be ready.',
            'type':      'token_next_up',
            'apptId':    nextApptId,
            'isRead':    false,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
        _snack('Now Serving Token #$tokenNumber',
            'Next up: $nextName (Token #$nextToken) notified.');
      } else {
        _snack('Now Serving',
            'Token #$tokenNumber — $patientName');
      }
    } catch (e) {
      _snack('Error', 'Could not update status.', isError: true);
    }
  }

  // ════════════════════════════════════════════════════════════
  // MARK DONE
  // ════════════════════════════════════════════════════════════
  Future<void> markDone({
    required String appointmentId,
    required int    tokenNumber,
    required String patientName,
  }) async {
    try {
      await _db.collection('appointments').doc(appointmentId).update({
        'tokenStatus': 'done',
        'status':      'completed',
        'updatedAt':   FieldValue.serverTimestamp(),
      });
      _updateLocalToken(appointmentId, {
        'tokenStatus': 'done',
        'status':      'completed',
      });

      final nextAppt = tokenQueueList.firstWhereOrNull((a) {
        final num    = _toInt(a['tokenNumber']) ?? 0;
        final status = (a['tokenStatus'] ?? 'waiting') as String;
        return num > tokenNumber && status == 'waiting';
      });

      if (nextAppt != null) {
        final nextToken     = _toInt(nextAppt['tokenNumber']) ?? 0;
        final nextPatientId =
            (nextAppt['patientId'] ?? '') as String;
        final nextApptId    =
            (nextAppt['appointmentId'] ?? '') as String;
        final nextName      =
            (nextAppt['patientName'] ?? 'Patient') as String;
        if (nextPatientId.isNotEmpty) {
          await _db.collection('patients').doc(nextPatientId)
              .collection('notifications').add({
            'title':     '🔔 Your Turn is Coming Up!',
            'body':      'Token #$nextToken — The previous patient '
                         'just finished. Please be ready.',
            'type':      'token_next_up',
            'apptId':    nextApptId,
            'isRead':    false,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
        _snack('✅ Done — Token #$tokenNumber',
            'Next: $nextName (Token #$nextToken) notified.');
      } else {
        _snack('✅ Consultation Done',
            'Token #$tokenNumber — $patientName completed.');
      }
    } catch (e) {
      _snack('Error', 'Could not mark as done.', isError: true);
    }
  }

  // ── Helper: update a token in the local list ─────────────────
  void _updateLocalToken(String appointmentId,
      Map<String, dynamic> updates) {
    final idx = tokenQueueList
        .indexWhere((a) => a['appointmentId'] == appointmentId);
    if (idx != -1) {
      tokenQueueList[idx] = {...tokenQueueList[idx], ...updates};
    }
    final idx2 = allAppointments
        .indexWhere((a) => a['appointmentId'] == appointmentId);
    if (idx2 != -1) {
      allAppointments[idx2] =
          {...allAppointments[idx2], ...updates};
      _applyFilters();
    }
    update([kIdTokenQueue, kIdApptList, kIdRecentList, kIdStats]);
  }

  // ════════════════════════════════════════════════════════════
  // UPLOAD REPORT via Cloudinary
  // ════════════════════════════════════════════════════════════
  Future<void> uploadReport(Map<String, dynamic> appointment) async {
    final apptId = (appointment['appointmentId'] ?? '') as String;
    if (apptId.isEmpty) {
      _snack('Error', 'Invalid appointment ID',
          isError: true); return;
    }

    FilePickerResult? result;
    try {
      result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf','jpg','jpeg','png','doc','docx'],
        withData: true,
      );
    } catch (e) {
      _snack('Error', 'Could not open file picker',
          isError: true); return;
    }

    if (result == null || result.files.isEmpty) return;
    final file           = result.files.first;
    final Uint8List? bytes = file.bytes;
    if (bytes == null || bytes.isEmpty) {
      _snack('Error', 'File is empty', isError: true); return;
    }

    isUploadingReport = true;
    uploadProgress    = 0.0;
    update([kIdReport(apptId)]);

    try {
      final uri = Uri.parse(
          'https://api.cloudinary.com/v1_1/$kCloudName/auto/upload');
      final request = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = kUploadPreset
        ..fields['folder']        = 'medimeet/reports/$apptId'
        ..fields['public_id']     =
            '${DateTime.now().millisecondsSinceEpoch}_'
            '${file.name.replaceAll(RegExp(r'[^\w.]'), '_')}'
        ..files.add(http.MultipartFile.fromBytes(
            'file', bytes, filename: file.name));

      final streamedResponse = await request.send();
      final responseBody =
          await streamedResponse.stream.bytesToString();

      if (streamedResponse.statusCode != 200) {
        String errMsg =
            'Upload failed (${streamedResponse.statusCode})';
        try {
          final errJson = jsonDecode(responseBody) as Map;
          errMsg = errJson['error']?['message'] ?? errMsg;
        } catch (_) {}
        throw Exception(errMsg);
      }

      final json        =
          jsonDecode(responseBody) as Map<String, dynamic>;
      final downloadUrl = json['secure_url'] as String;
      final publicId    = json['public_id']  as String;
      final fileType    =
          (json['format'] as String?) ?? file.extension ?? '';
      final fileSize    = json['bytes'] as int? ?? bytes.length;

      final reportData = <String, dynamic>{
        'fileName':        file.name,
        'fileUrl':         downloadUrl,
        'cloudPublicId':   publicId,
        'fileType':        fileType,
        'fileSizeBytes':   fileSize,
        'uploadedAt':      FieldValue.serverTimestamp(),
        'uploadedBy':      'nurse',
        'appointmentId':   apptId,
        'patientId':       appointment['patientId']      ?? '',
        'patientName':     appointment['patientName']    ?? '',
        'patientEmail':    appointment['patientEmail']   ?? '',
        'doctorId':        appointment['doctorId']       ?? '',
        'doctorName':      appointment['doctorName']     ?? '',
        'doctorEmail':     appointment['doctorEmail']    ?? '',
        'date':            appointment['date']           ?? '',
        'timeSlot':        appointment['timeSlot']       ?? '',
        'specialization':  appointment['specialization'] ?? '',
        'storageProvider': 'cloudinary',
      };

      final batch = _db.batch();
      batch.set(
        _db.collection('appointments').doc(apptId)
            .collection('reports').doc(),
        reportData,
      );
      final patientId =
          (appointment['patientId'] ?? '') as String;
      if (patientId.isNotEmpty) {
        batch.set(
          _db.collection('patients').doc(patientId)
              .collection('reports').doc(),
          reportData,
        );
      }
      final doctorId =
          (appointment['doctorId'] ?? '') as String;
      if (doctorId.isNotEmpty) {
        batch.set(
          _db.collection('doctors').doc(doctorId)
              .collection('reports').doc(),
          reportData,
        );
      }
      await batch.commit();

      uploadedReports[apptId] ??= [];
      uploadedReports[apptId]!
          .add({...reportData, 'uploadedAt': Timestamp.now()});

      _snack('Report Uploaded ✓',
          'Sent to Dr. ${appointment['doctorName'] ?? ''} & '
          '${appointment['patientName'] ?? ''}');
    } catch (e) {
      _snack('Upload Failed',
          e.toString().replaceAll('Exception: ', ''),
          isError: true);
    } finally {
      isUploadingReport = false;
      uploadProgress    = 0.0;
      update([kIdReport(apptId)]);
    }
  }

  // ── Refresh ───────────────────────────────────────────────────
  Future<void> refresh() async {
    await fetchAssignedDoctor();
    await _loadRescheduledOldIds();
    await fetchAppointments();
    await loadTokenQueue();
  }

  // ── Misc ──────────────────────────────────────────────────────
  void _snack(String title, String message, {bool isError = false}) {
    Get.snackbar(
      title, message,
      snackPosition:   SnackPosition.BOTTOM,
      backgroundColor: isError
          ? const Color(0xFFFEE2E2) : const Color(0xFFD1FAE5),
      colorText: isError
          ? const Color(0xFF991B1B) : const Color(0xFF065F46),
      duration: const Duration(seconds: 4),
      margin: const EdgeInsets.all(12),
      borderRadius: 12,
      icon: Icon(
        isError
            ? Icons.error_outline : Icons.check_circle_outline,
        color: isError
            ? const Color(0xFF991B1B) : const Color(0xFF065F46),
      ),
    );
  }

  void logout() {
    final lc = Get.isRegistered<LogoutController>()
        ? Get.find<LogoutController>()
        : Get.put(LogoutController());
    lc.confirmLogout();
  }
}



// import 'dart:convert';
// import 'dart:typed_data';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:file_picker/file_picker.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:flutter/material.dart';
// import 'package:get/get.dart';
// import 'package:http/http.dart' as http;
// import 'package:medimeet_app/services/token_services.dart';
// import 'package:medimeet_app/viewmodels/dashboard_models/logout_controller.dart';

// // ── GetBuilder update IDs ─────────────────────────────────────
// const kIdHeader      = 'nurse_header';
// const kIdTabBar      = 'nurse_tabbar';
// const kIdTabBody     = 'nurse_tabbody';
// const kIdStats       = 'nurse_stats';
// const kIdRecentList  = 'nurse_recent';
// const kIdDoctorList  = 'nurse_doc_list';
// const kIdPatStatus   = 'nurse_pat_status';
// const kIdPatDate     = 'nurse_pat_date';
// const kIdApptList    = 'nurse_appt_list';
// const kIdAssignedDoc = 'nurse_assigned_doc';
// const kIdTokenQueue  = 'nurse_token_queue';
// String kIdReport(String id) => 'report_$id';

// // ── Cloudinary config ─────────────────────────────────────────
// const kCloudName    = 'dkhatkqgs';
// const kUploadPreset = 'medimeet';

// class NurseDashboardController extends GetxController {
//   final FirebaseFirestore _db   = FirebaseFirestore.instance;
//   final FirebaseAuth      _auth = FirebaseAuth.instance;

//   // ── Nurse info ───────────────────────────────────────────────
//   String nurseName  = 'Nurse';
//   String department = '';
//   String shift      = 'Morning';

//   // ── Assigned Doctor ──────────────────────────────────────────
//   List<String>         assignedDoctorIds  = [];
//   String               assignedDoctorId   = '';
//   String               assignedDoctorName = '';
//   Map<String, dynamic> assignedDoctorData = {};
//   String               assignedHospitalId = '';

//   // ── Tab state ─────────────────────────────────────────────────
//   int selectedTab = 0;

//   // ── Stats ─────────────────────────────────────────────────────
//   int totalAppointments = 0;
//   int bookedSlots       = 0;
//   int walkinPatients    = 0;
//   int pendingCount      = 0;
//   int completedCount    = 0;

//   // ── Appointments ──────────────────────────────────────────────
//   List<Map<String, dynamic>> allAppointments      = [];
//   List<Map<String, dynamic>> filteredAppointments = [];
//   String selectedAppointmentStatus = 'All';
//   String selectedDate              = '';
//   String patientSearchQuery        = '';

//   // ── Token Queue state ─────────────────────────────────────────
//   List<Map<String, dynamic>> tokenQueueList    = [];
//   int    currentServingToken = 0;
//   int    lastIssuedToken     = 0;
//   bool   isTokenQueueLoading = false;
//   bool   isOnBreak           = false;
//   bool   isEmergency         = false;
//   String selectedTokenDate   = '';

//   // ── Loading / upload ──────────────────────────────────────────
//   bool   isLoadingDoctor       = false;
//   bool   isLoadingAppointments = false;
//   bool   isUploadingReport     = false;
//   double uploadProgress        = 0.0;

//   // ── Reports cache ─────────────────────────────────────────────
//   Map<String, List<Map<String, dynamic>>> uploadedReports = {};

//   // ── Today string helper ───────────────────────────────────────
//   static String _todayStr() {
//     final n = DateTime.now();
//     return '${n.year}-'
//         '${n.month.toString().padLeft(2, '0')}-'
//         '${n.day.toString().padLeft(2, '0')}';
//   }

//   // ════════════════════════════════════════════════════════════
//   @override
//   void onInit() {
//     super.onInit();
//     _initDashboard();
//   }

//   Future<void> _initDashboard() async {
//     await fetchNurseProfile();
//     await fetchAssignedDoctor();
//     await fetchAppointments();
//     await loadTokenQueue();
//   }

//   // ════════════════════════════════════════════════════════════
//   // NURSE PROFILE
//   // ════════════════════════════════════════════════════════════
//   Future<void> fetchNurseProfile() async {
//     try {
//       final uid = _auth.currentUser?.uid;
//       if (uid == null) return;

//       Map<String, dynamic>? data;

//       final snap1 = await _db.collection('nurses').doc(uid).get();
//       if (snap1.exists) data = snap1.data();

//       if (data == null) {
//         final q = await _db.collection('nurses')
//             .where('uid', isEqualTo: uid).limit(1).get();
//         if (q.docs.isNotEmpty) data = q.docs.first.data();
//       }
//       if (data == null) {
//         final snap2 = await _db.collection('nurse').doc(uid).get();
//         if (snap2.exists) data = snap2.data();
//       }
//       if (data == null) {
//         final q = await _db.collection('nurse')
//             .where('uid', isEqualTo: uid).limit(1).get();
//         if (q.docs.isNotEmpty) data = q.docs.first.data();
//       }
//       if (data == null) return;

//       nurseName  = (data['fullName']   ?? data['name'] ?? 'Nurse').toString();
//       department = (data['department'] ?? '').toString();
//       shift      = (data['shift']      ?? 'Morning').toString();

//       final raw = data['assignedDoctors'];
//       if (raw is List && raw.isNotEmpty) {
//         assignedDoctorIds = raw
//             .where((e) => e != null && e.toString().isNotEmpty)
//             .map((e) => e.toString()).toList();
//         assignedDoctorId = assignedDoctorIds.first;
//       } else {
//         final single = (data['assignedDoctorId'] ??
//             data['doctorId'] ?? '').toString();
//         if (single.isNotEmpty) {
//           assignedDoctorIds = [single];
//           assignedDoctorId  = single;
//         }
//       }
//       update([kIdHeader]);
//     } catch (e) {
//       debugPrint('fetchNurseProfile error: $e');
//     }
//   }

//   // ════════════════════════════════════════════════════════════
//   // FETCH ASSIGNED DOCTOR
//   // ════════════════════════════════════════════════════════════
//   Future<void> fetchAssignedDoctor() async {
//     if (assignedDoctorId.isEmpty) {
//       update([kIdDoctorList, kIdAssignedDoc]); return;
//     }
//     isLoadingDoctor = true;
//     update([kIdDoctorList, kIdAssignedDoc]);
//     try {
//       final docSnap = await _db.collection('doctors')
//           .doc(assignedDoctorId).get();
//       if (docSnap.exists) {
//         final d = Map<String, dynamic>.from(docSnap.data()!);
//         d['docId']         = docSnap.id;
//         assignedDoctorData = d;
//         assignedDoctorName = (d['fullName'] ?? d['name'] ?? '').toString();
//         assignedHospitalId = (d['hospitalId'] ?? '').toString();
//         debugPrint('✅ Nurse hospitalId = $assignedHospitalId');
//       }
//       update([kIdDoctorList, kIdAssignedDoc, kIdHeader]);
//     } catch (e) {
//       debugPrint('fetchAssignedDoctor error: $e');
//     } finally {
//       isLoadingDoctor = false;
//       update([kIdDoctorList, kIdAssignedDoc]);
//     }
//   }

//   // ── Tab ───────────────────────────────────────────────────────
//   void setTab(int index) {
//     selectedTab = index;
//     if (index == 2) {
//       // Reset patient filters when switching to patients tab
//       selectedDate              = '';
//       patientSearchQuery        = '';
//       selectedAppointmentStatus = 'All';
//       filteredAppointments      = List<Map<String, dynamic>>.from(allAppointments);
//       update([kIdPatStatus, kIdPatDate, kIdApptList]);
//     }
//     if (index == 3) loadTokenQueue();
//     update([kIdTabBar, kIdTabBody]);
//   }

//   // ════════════════════════════════════════════════════════════
//   // SMART SORT helpers
//   // ════════════════════════════════════════════════════════════
//   static int _timeToMinutes(String? raw) {
//     if (raw == null || raw.isEmpty) return 0;
//     try {
//       final s     = raw.trim().toUpperCase();
//       final isPm  = s.contains('PM');
//       final isAm  = s.contains('AM');
//       final clean = s.replaceAll('AM','').replaceAll('PM','').trim();
//       final parts = clean.split(':');
//       int h = int.parse(parts[0]);
//       int m = parts.length > 1 ? int.parse(parts[1]) : 0;
//       if (isPm && h != 12) h += 12;
//       if (isAm && h == 12) h = 0;
//       return h * 60 + m;
//     } catch (_) { return 0; }
//   }

//   static int _groupOf(Map<String, dynamic> appt, String today) {
//     final date = (appt['date'] ?? '').toString();
//     if (date == today)              return 0;
//     if (date.compareTo(today) > 0) return 1;
//     return 2;
//   }

//   static List<Map<String, dynamic>> _smartSort(
//       List<Map<String, dynamic>> list) {
//     final today  = _todayStr();
//     final sorted = List<Map<String, dynamic>>.from(list);
//     sorted.sort((a, b) {
//       final ga = _groupOf(a, today);
//       final gb = _groupOf(b, today);
//       if (ga != gb) return ga.compareTo(gb);
//       final dateA = (a['date'] ?? '').toString();
//       final dateB = (b['date'] ?? '').toString();
//       final timeA = _timeToMinutes(a['timeSlot']?.toString());
//       final timeB = _timeToMinutes(b['timeSlot']?.toString());
//       if (ga == 2) {
//         final cmp = dateB.compareTo(dateA);
//         return cmp != 0 ? cmp : timeB.compareTo(timeA);
//       }
//       final cmp = dateA.compareTo(dateB);
//       return cmp != 0 ? cmp : timeA.compareTo(timeB);
//     });
//     return sorted;
//   }

//   // ════════════════════════════════════════════════════════════
//   // FETCH APPOINTMENTS
//   // Query only by doctorId — hospital filter done in Dart
//   // to avoid composite index requirement.
//   // ════════════════════════════════════════════════════════════
//   Future<void> fetchAppointments() async {
//     if (assignedDoctorId.isEmpty) {
//       isLoadingAppointments = false;
//       update([kIdApptList, kIdRecentList, kIdStats]);
//       return;
//     }
//     isLoadingAppointments = true;
//     update([kIdApptList, kIdRecentList]);
//     try {
//       final snap = await _db
//           .collection('appointments')
//           .where('doctorId', isEqualTo: assignedDoctorId)
//           .get();

//       debugPrint('fetchAppointments: got ${snap.docs.length} raw docs');

//       final raw = snap.docs.map((doc) {
//         final d = Map<String, dynamic>.from(doc.data());
//         d['appointmentId'] = doc.id;
//         return d;
//       }).toList();

//       // ── Hospital filter in Dart ─────────────────────────────
//       final filtered = assignedHospitalId.isEmpty
//           ? raw
//           : raw.where((a) {
//               final hid = (a['hospitalId'] ?? '').toString();
//               return hid == assignedHospitalId || hid.isEmpty;
//             }).toList();

//       debugPrint('fetchAppointments: after filter = ${filtered.length}');

//       final sorted = _smartSort(filtered);

//       allAppointments      = sorted;
//       filteredAppointments = List<Map<String, dynamic>>.from(sorted);
//       totalAppointments    = sorted.length;
//       bookedSlots    = sorted.where((a) => a['status'] == 'confirmed').length;
//       pendingCount   = sorted.where((a) => a['status'] == 'pending').length;
//       completedCount = sorted.where((a) => a['status'] == 'completed').length;
//       walkinPatients = sorted.where((a) =>
//           (a['appointmentType'] ?? '').toString().toLowerCase() == 'walk-in').length;

//       update([kIdStats, kIdApptList, kIdRecentList]);
//       _fetchExistingReports(
//           sorted.map((a) => a['appointmentId'] as String).toList());
//     } catch (e) {
//       debugPrint('❌ fetchAppointments error: $e');
//       allAppointments      = [];
//       filteredAppointments = [];
//       totalAppointments = bookedSlots = pendingCount =
//           completedCount = walkinPatients = 0;
//       update([kIdStats, kIdApptList, kIdRecentList]);
//     } finally {
//       isLoadingAppointments = false;
//       update([kIdApptList, kIdRecentList]);
//     }
//   }

//   Future<void> _fetchExistingReports(List<String> ids) async {
//     try {
//       for (final id in ids) {
//         final snap = await _db.collection('appointments')
//             .doc(id).collection('reports').get();
//         if (snap.docs.isNotEmpty) {
//           uploadedReports[id] = snap.docs.map((d) => d.data()).toList();
//           update([kIdReport(id)]);
//         }
//       }
//     } catch (_) {}
//   }

//   // ── Filters ───────────────────────────────────────────────────
//   void setAppointmentStatus(String s) {
//     selectedAppointmentStatus = s;
//     _applyFilters();
//     update([kIdPatStatus, kIdApptList]);
//   }

//   void setPatientSearch(String q) {
//     patientSearchQuery = q;
//     _applyFilters();
//     update([kIdApptList]);
//   }

//   void setDate(String d) {
//     selectedDate = d;
//     _applyFilters();
//     update([kIdPatDate, kIdApptList]);
//   }

//   void clearDate() {
//     selectedDate = '';
//     _applyFilters();
//     update([kIdPatDate, kIdApptList]);
//   }

//   Future<void> pickFilterDate(BuildContext context) async {
//     final picked = await showDatePicker(
//       context: context,
//       initialDate: DateTime.now(),
//       firstDate: DateTime(2024), lastDate: DateTime(2027),
//     );
//     if (picked != null) {
//       setDate('${picked.year}-'
//           '${picked.month.toString().padLeft(2, '0')}-'
//           '${picked.day.toString().padLeft(2, '0')}');
//     }
//   }

//   void _applyFilters() {
//     var r = List<Map<String, dynamic>>.from(allAppointments);

//     if (selectedAppointmentStatus != 'All') {
//       r = r.where((a) =>
//           (a['status'] ?? '').toString().toLowerCase() ==
//           selectedAppointmentStatus.toLowerCase()).toList();
//     }
//     if (selectedDate.isNotEmpty) {
//       r = r.where((a) =>
//           (a['date'] ?? '').toString() == selectedDate).toList();
//     }
//     if (patientSearchQuery.isNotEmpty) {
//       final q = patientSearchQuery.toLowerCase();
//       r = r.where((a) =>
//           (a['patientName']  ?? '').toString().toLowerCase().contains(q) ||
//           (a['patientEmail'] ?? '').toString().toLowerCase().contains(q))
//           .toList();
//     }

//     filteredAppointments = r;
//     debugPrint('_applyFilters: total=${allAppointments.length} '
//         'filtered=${filteredAppointments.length} '
//         'status=$selectedAppointmentStatus date=$selectedDate');
//   }

//   // ════════════════════════════════════════════════════════════
//   // TOKEN QUEUE
//   // Query by doctorId + date only — hospital filter in Dart
//   // ════════════════════════════════════════════════════════════
//   Future<void> loadTokenQueue() async {
//     if (assignedDoctorId.isEmpty) {
//       debugPrint('loadTokenQueue: assignedDoctorId empty, skipping.');
//       return;
//     }
//     isTokenQueueLoading = true;
//     update([kIdTokenQueue]);

//     try {
//       final today     = _todayStr();
//       final tokenDate = selectedTokenDate.isNotEmpty
//           ? selectedTokenDate : today;

//       // ── 1. Fetch token counter ──────────────────────────────
//       final counter = await TokenService.instance
//           .getCounter(assignedDoctorId, tokenDate);
//       currentServingToken = _toInt(counter?['currentToken'])    ?? 0;
//       lastIssuedToken     = _toInt(counter?['lastIssuedToken']) ?? 0;
//       isOnBreak           = counter?['isOnBreak']   == true;
//       isEmergency         = counter?['isEmergency'] == true;

//       // ── 2. Query by doctorId + date only ───────────────────
//       final snap = await _db
//           .collection('appointments')
//           .where('doctorId', isEqualTo: assignedDoctorId)
//           .where('date',     isEqualTo: tokenDate)
//           .get();

//       debugPrint('loadTokenQueue: raw docs = ${snap.docs.length}');

//       final list = <Map<String, dynamic>>[];
//       for (final doc in snap.docs) {
//         final d = Map<String, dynamic>.from(doc.data());
//         d['appointmentId'] = doc.id;

//         final int tokenNum = _toInt(d['tokenNumber']) ?? 0;
//         if (tokenNum <= 0) continue;

//         // ── Hospital filter in Dart ────────────────────────
//         if (assignedHospitalId.isNotEmpty) {
//           final hid = (d['hospitalId'] ?? '').toString();
//           if (hid.isNotEmpty && hid != assignedHospitalId) continue;
//         }

//         d['tokenNumber'] = tokenNum;
//         d['tokenStatus'] = (d['tokenStatus'] ?? 'waiting').toString();
//         list.add(d);
//       }

//       // ── 3. Sort ascending by token number ──────────────────
//       list.sort((a, b) =>
//           (_toInt(a['tokenNumber']) ?? 0)
//               .compareTo(_toInt(b['tokenNumber']) ?? 0));

//       tokenQueueList = list;
//       debugPrint('loadTokenQueue: final list = ${list.length}');
//     } catch (e, st) {
//       debugPrint('loadTokenQueue error: $e\n$st');
//       tokenQueueList = [];
//     } finally {
//       isTokenQueueLoading = false;
//       update([kIdTokenQueue]);
//     }
//   }

//   // ── Token queue date picker ─────────────────────────────────
//   Future<void> pickTokenQueueDate(BuildContext context) async {
//     final picked = await showDatePicker(
//       context: context,
//       initialDate: selectedTokenDate.isNotEmpty
//           ? DateTime.parse(selectedTokenDate)
//           : DateTime.now(),
//       firstDate: DateTime.now().subtract(const Duration(days: 30)),
//       lastDate:  DateTime.now().add(const Duration(days: 60)),
//       builder: (ctx, child) => Theme(
//         data: ThemeData.light().copyWith(
//           colorScheme: const ColorScheme.light(
//               primary: Color(0xFF0EA5A0)),
//         ),
//         child: child!,
//       ),
//     );
//     if (picked != null) {
//       selectedTokenDate =
//           '${picked.year}-'
//           '${picked.month.toString().padLeft(2, '0')}-'
//           '${picked.day.toString().padLeft(2, '0')}';
//       await loadTokenQueue();
//     }
//   }

//   void clearTokenQueueDate() {
//     selectedTokenDate = '';
//     loadTokenQueue();
//   }

//   // ════════════════════════════════════════════════════════════
//   // START / END BREAK
//   // ════════════════════════════════════════════════════════════
//   Future<void> startBreak() async {
//     try {
//       final today = _todayStr();
//       await TokenService.instance.startBreak(
//           doctorId: assignedDoctorId, date: today);
//       isOnBreak = true;
//       update([kIdTokenQueue]);
//       _snack('☕ Break Started',
//           'Patients have been notified the doctor is on a break.');
//     } catch (e) {
//       _snack('Error', 'Could not start break.', isError: true);
//     }
//   }

//   Future<void> endBreak() async {
//     try {
//       final today = _todayStr();
//       await TokenService.instance.endBreak(
//           doctorId: assignedDoctorId, date: today);
//       isOnBreak = false;
//       update([kIdTokenQueue]);
//       _snack('✅ Break Ended',
//           'Consultation has resumed. Patients have been notified.');
//     } catch (e) {
//       _snack('Error', 'Could not end break.', isError: true);
//     }
//   }

//   // ════════════════════════════════════════════════════════════
//   // EMERGENCY
//   // ════════════════════════════════════════════════════════════
//   Future<void> startEmergency() async {
//     try {
//       final today = _todayStr();
//       final docId = TokenService.counterId(assignedDoctorId, today);
//       await _db.collection('token_counters').doc(docId).set({
//         'isEmergency':        true,
//         'isOnBreak':          false,
//         'emergencyStartedAt': FieldValue.serverTimestamp(),
//         'updatedAt':          FieldValue.serverTimestamp(),
//       }, SetOptions(merge: true));
//       isEmergency = true;
//       isOnBreak   = false;
//       update([kIdTokenQueue]);
//       _snack('🚨 Emergency Pause',
//           'Consultation paused. Patients have been notified.');
//     } catch (e) {
//       _snack('Error', 'Could not set emergency pause.', isError: true);
//     }
//   }

//   Future<void> endEmergency() async {
//     try {
//       final today = _todayStr();
//       final docId = TokenService.counterId(assignedDoctorId, today);
//       await _db.collection('token_counters').doc(docId).set({
//         'isEmergency':      false,
//         'emergencyEndedAt': FieldValue.serverTimestamp(),
//         'updatedAt':        FieldValue.serverTimestamp(),
//       }, SetOptions(merge: true));
//       isEmergency = false;
//       update([kIdTokenQueue]);
//       _snack('✅ Emergency Resolved',
//           'Consultation resumed. Patients have been notified.');
//     } catch (e) {
//       _snack('Error', 'Could not clear emergency.', isError: true);
//     }
//   }

//   /// Safely converts int / double / String → int
//   static int? _toInt(dynamic v) {
//     if (v == null)   return null;
//     if (v is int)    return v;
//     if (v is double) return v.toInt();
//     if (v is String) return int.tryParse(v);
//     return null;
//   }

//   // ════════════════════════════════════════════════════════════
//   // CALL NEXT TOKEN
//   // ════════════════════════════════════════════════════════════
//   Future<void> callNextToken() async {
//     if (assignedDoctorId.isEmpty) return;
//     final today = _todayStr();
//     try {
//       if (currentServingToken > 0) {
//         final stillCalled = tokenQueueList.where((a) =>
//             (_toInt(a['tokenNumber']) ?? 0) == currentServingToken &&
//             (a['tokenStatus'] ?? '') == 'called').toList();
//         for (final appt in stillCalled) {
//           await _markNoShow(
//               appointmentId: appt['appointmentId'],
//               tokenNumber:   currentServingToken,
//               patientName:   appt['patientName'] ?? '',
//               notify:        true);
//         }
//       }
//       await TokenService.instance.advanceToken(
//           doctorId: assignedDoctorId, date: today);
//       await loadTokenQueue();
//       final called = currentServingToken;
//       _snack('Token #$called Called',
//           'Patient with token #$called has been notified.');
//     } catch (e) {
//       _snack('Error', 'Could not advance token.', isError: true);
//     }
//   }

//   // ════════════════════════════════════════════════════════════
//   // CALL SPECIFIC TOKEN
//   // ════════════════════════════════════════════════════════════
//   Future<void> callSpecificToken({
//     required String appointmentId,
//     required int    tokenNumber,
//     required String patientName,
//   }) async {
//     try {
//       await _db.collection('appointments').doc(appointmentId).update({
//         'tokenStatus': 'called',
//         'updatedAt':   FieldValue.serverTimestamp(),
//       });
//       final today   = _todayStr();
//       final counter = await TokenService.instance
//           .getCounter(assignedDoctorId, today);
//       final curr = (counter?['currentToken'] as int?) ?? 0;
//       if (tokenNumber > curr) {
//         await _db.collection('token_counters')
//             .doc(TokenService.counterId(assignedDoctorId, today))
//             .update({
//           'currentToken': tokenNumber,
//           'updatedAt':    FieldValue.serverTimestamp(),
//         });
//         currentServingToken = tokenNumber;
//       }
//       final apptDoc   = await _db.collection('appointments')
//           .doc(appointmentId).get();
//       final patientId = apptDoc.data()?['patientId'] as String? ?? '';
//       if (patientId.isNotEmpty) {
//         await _db.collection('patients').doc(patientId)
//             .collection('notifications').add({
//           'title':     '🔔 Your Token is Called!',
//           'body':      'Token #$tokenNumber — Please proceed to '
//                        'the consultation room now.',
//           'type':      'token_called',
//           'apptId':    appointmentId,
//           'isRead':    false,
//           'createdAt': FieldValue.serverTimestamp(),
//         });
//       }
//       _updateLocalToken(appointmentId, {'tokenStatus': 'called'});
//       _snack('Token #$tokenNumber Called',
//           '$patientName has been notified.');
//     } catch (e) {
//       _snack('Error', 'Could not call token.', isError: true);
//     }
//   }

//   // ════════════════════════════════════════════════════════════
//   // MARK NO-SHOW
//   // ════════════════════════════════════════════════════════════
//   Future<void> markNoShow({
//     required String appointmentId,
//     required int    tokenNumber,
//     required String patientName,
//   }) async {
//     Get.dialog(AlertDialog(
//       backgroundColor: Colors.white,
//       shape: RoundedRectangleBorder(
//           borderRadius: BorderRadius.circular(16)),
//       title: const Row(children: [
//         Icon(Icons.person_off_rounded,
//             color: Color(0xFFEF4444), size: 22),
//         SizedBox(width: 10),
//         Text('Mark as No-Show?',
//             style: TextStyle(fontSize: 16,
//                 fontWeight: FontWeight.w700,
//                 color: Color(0xFF0F172A))),
//       ]),
//       content: Text(
//         'Token #$tokenNumber — $patientName did not enter the room.\n\n'
//         'Their token will be marked as missed. '
//         'The patient can re-queue from the app.',
//         style: const TextStyle(fontSize: 13,
//             color: Color(0xFF64748B), height: 1.5),
//       ),
//       actions: [
//         OutlinedButton(
//           onPressed: () => Get.back(),
//           style: OutlinedButton.styleFrom(
//             foregroundColor: const Color(0xFF64748B),
//             side: const BorderSide(color: Color(0xFFE2E8F0)),
//             shape: RoundedRectangleBorder(
//                 borderRadius: BorderRadius.circular(10)),
//           ),
//           child: const Text('Cancel'),
//         ),
//         ElevatedButton(
//           onPressed: () async {
//             Get.back();
//             await _markNoShow(
//               appointmentId: appointmentId,
//               tokenNumber:   tokenNumber,
//               patientName:   patientName,
//               notify:        true,
//             );
//           },
//           style: ElevatedButton.styleFrom(
//             backgroundColor: const Color(0xFFEF4444),
//             foregroundColor: Colors.white,
//             elevation: 0,
//             shape: RoundedRectangleBorder(
//                 borderRadius: BorderRadius.circular(10)),
//           ),
//           child: const Text('Mark No-Show',
//               style: TextStyle(fontWeight: FontWeight.w700)),
//         ),
//       ],
//     ));
//   }

//   Future<void> _markNoShow({
//     required String appointmentId,
//     required int    tokenNumber,
//     required String patientName,
//     bool notify = false,
//   }) async {
//     try {
//       await _db.collection('appointments').doc(appointmentId).update({
//         'tokenStatus': 'missed',
//         'updatedAt':   FieldValue.serverTimestamp(),
//       });
//       if (notify) {
//         final apptDoc   = await _db.collection('appointments')
//             .doc(appointmentId).get();
//         final patientId = apptDoc.data()?['patientId'] as String? ?? '';
//         if (patientId.isNotEmpty) {
//           await _db.collection('patients').doc(patientId)
//               .collection('notifications').add({
//             'title':     '⚠️ You Missed Your Token',
//             'body':      'Token #$tokenNumber was called but you '
//                          'were not present. Open the app to re-queue.',
//             'type':      'token_missed',
//             'apptId':    appointmentId,
//             'isRead':    false,
//             'createdAt': FieldValue.serverTimestamp(),
//           });
//         }
//       }
//       _updateLocalToken(appointmentId, {'tokenStatus': 'missed'});
//       _snack('Marked as No-Show', 'Token #$tokenNumber — $patientName');
//     } catch (e) {
//       debugPrint('_markNoShow error: $e');
//     }
//   }

//   // ════════════════════════════════════════════════════════════
//   // MARK SERVING
//   // ════════════════════════════════════════════════════════════
//   Future<void> markServing({
//     required String appointmentId,
//     required int    tokenNumber,
//     required String patientName,
//   }) async {
//     try {
//       await _db.collection('appointments').doc(appointmentId).update({
//         'tokenStatus': 'serving',
//         'updatedAt':   FieldValue.serverTimestamp(),
//       });
//       _updateLocalToken(appointmentId, {'tokenStatus': 'serving'});

//       final nextToken = tokenNumber + 1;
//       final nextAppt  = tokenQueueList.firstWhereOrNull((a) =>
//           (_toInt(a['tokenNumber']) ?? 0) == nextToken &&
//           (a['tokenStatus'] ?? 'waiting') == 'waiting');

//       if (nextAppt != null) {
//         final nextPatientId = (nextAppt['patientId'] ?? '') as String;
//         final nextApptId    = (nextAppt['appointmentId'] ?? '') as String;
//         final nextName      = (nextAppt['patientName'] ?? 'Patient') as String;
//         if (nextPatientId.isNotEmpty) {
//           await _db.collection('patients').doc(nextPatientId)
//               .collection('notifications').add({
//             'title':     '🟡 You Are Next!',
//             'body':      'Token #$nextToken — Please be ready.',
//             'type':      'token_next_up',
//             'apptId':    nextApptId,
//             'isRead':    false,
//             'createdAt': FieldValue.serverTimestamp(),
//           });
//         }
//         _snack('Now Serving Token #$tokenNumber',
//             'Next up: $nextName (Token #$nextToken) notified.');
//       } else {
//         _snack('Now Serving', 'Token #$tokenNumber — $patientName');
//       }
//     } catch (e) {
//       _snack('Error', 'Could not update status.', isError: true);
//     }
//   }

//   // ════════════════════════════════════════════════════════════
//   // MARK DONE
//   // ── Also writes to doctor_sessions so the doctor dashboard
//   //    receives a real-time update instantly.
//   // ════════════════════════════════════════════════════════════
//   Future<void> markDone({
//     required String appointmentId,
//     required int    tokenNumber,
//     required String patientName,
//   }) async {
//     try {
//       final today = _todayStr();

//       // ── 1. Update appointment ────────────────────────────────
//       await _db.collection('appointments').doc(appointmentId).update({
//         'tokenStatus': 'done',
//         'status':      'completed',
//         'completedAt': FieldValue.serverTimestamp(),
//         'completedBy': 'nurse',
//         'updatedAt':   FieldValue.serverTimestamp(),
//       });

//       // ── 2. Write to doctor_sessions for real-time sync ───────
//       // The doctor dashboard listens to this collection via a
//       // real-time stream and will auto-refresh when this fires.
//       final sessionId = '${assignedDoctorId}_$today';
//       await _db.collection('doctor_sessions').doc(sessionId).set({
//         'doctorId':             assignedDoctorId,
//         'hospitalId':           assignedHospitalId,
//         'date':                 today,
//         'lastCompletedToken':   tokenNumber,
//         'lastCompletedApptId':  appointmentId,
//         'lastCompletedPatient': patientName,
//         'lastActionBy':         'nurse',
//         'lastActionAt':         FieldValue.serverTimestamp(),
//         'updatedAt':            FieldValue.serverTimestamp(),
//       }, SetOptions(merge: true));

//       _updateLocalToken(appointmentId, {
//         'tokenStatus': 'done',
//         'status':      'completed',
//       });

//       // ── 3. Notify next waiting patient ───────────────────────
//       final nextAppt = tokenQueueList.firstWhereOrNull((a) {
//         final num    = _toInt(a['tokenNumber']) ?? 0;
//         final status = (a['tokenStatus'] ?? 'waiting') as String;
//         return num > tokenNumber && status == 'waiting';
//       });

//       if (nextAppt != null) {
//         final nextToken     = _toInt(nextAppt['tokenNumber']) ?? 0;
//         final nextPatientId = (nextAppt['patientId'] ?? '') as String;
//         final nextApptId    = (nextAppt['appointmentId'] ?? '') as String;
//         final nextName      = (nextAppt['patientName'] ?? 'Patient') as String;
//         if (nextPatientId.isNotEmpty) {
//           await _db.collection('patients').doc(nextPatientId)
//               .collection('notifications').add({
//             'title':     '🔔 Your Turn is Coming Up!',
//             'body':      'Token #$nextToken — The previous patient '
//                          'just finished. Please be ready.',
//             'type':      'token_next_up',
//             'apptId':    nextApptId,
//             'isRead':    false,
//             'createdAt': FieldValue.serverTimestamp(),
//           });
//         }
//         _snack('✅ Done — Token #$tokenNumber',
//             'Next: $nextName (Token #$nextToken) notified.');
//       } else {
//         _snack('✅ Consultation Done',
//             'Token #$tokenNumber — $patientName completed.');
//       }
//     } catch (e) {
//       _snack('Error', 'Could not mark as done.', isError: true);
//     }
//   }

//   // ── Helper: update a token in the local list ─────────────────
//   void _updateLocalToken(String appointmentId,
//       Map<String, dynamic> updates) {
//     final idx = tokenQueueList
//         .indexWhere((a) => a['appointmentId'] == appointmentId);
//     if (idx != -1) {
//       tokenQueueList[idx] = {...tokenQueueList[idx], ...updates};
//     }
//     final idx2 = allAppointments
//         .indexWhere((a) => a['appointmentId'] == appointmentId);
//     if (idx2 != -1) {
//       allAppointments[idx2] = {...allAppointments[idx2], ...updates};
//       _applyFilters();
//     }
//     update([kIdTokenQueue, kIdApptList, kIdRecentList, kIdStats]);
//   }

//   // ════════════════════════════════════════════════════════════
//   // UPLOAD REPORT via Cloudinary
//   // ════════════════════════════════════════════════════════════
//   Future<void> uploadReport(Map<String, dynamic> appointment) async {
//     final apptId = (appointment['appointmentId'] ?? '') as String;
//     if (apptId.isEmpty) {
//       _snack('Error', 'Invalid appointment ID', isError: true); return;
//     }

//     FilePickerResult? result;
//     try {
//       result = await FilePicker.platform.pickFiles(
//         type: FileType.custom,
//         allowedExtensions: ['pdf','jpg','jpeg','png','doc','docx'],
//         withData: true,
//       );
//     } catch (e) {
//       _snack('Error', 'Could not open file picker', isError: true); return;
//     }

//     if (result == null || result.files.isEmpty) return;
//     final file            = result.files.first;
//     final Uint8List? bytes = file.bytes;
//     if (bytes == null || bytes.isEmpty) {
//       _snack('Error', 'File is empty', isError: true); return;
//     }

//     isUploadingReport = true;
//     uploadProgress    = 0.0;
//     update([kIdReport(apptId)]);

//     try {
//       final uri     = Uri.parse(
//           'https://api.cloudinary.com/v1_1/$kCloudName/auto/upload');
//       final request = http.MultipartRequest('POST', uri)
//         ..fields['upload_preset'] = kUploadPreset
//         ..fields['folder']        = 'medimeet/reports/$apptId'
//         ..fields['public_id']     =
//             '${DateTime.now().millisecondsSinceEpoch}_'
//             '${file.name.replaceAll(RegExp(r'[^\w.]'), '_')}'
//         ..files.add(http.MultipartFile.fromBytes(
//             'file', bytes, filename: file.name));

//       final streamedResponse = await request.send();
//       final responseBody     = await streamedResponse.stream.bytesToString();

//       if (streamedResponse.statusCode != 200) {
//         String errMsg = 'Upload failed (${streamedResponse.statusCode})';
//         try {
//           final errJson = jsonDecode(responseBody) as Map;
//           errMsg = errJson['error']?['message'] ?? errMsg;
//         } catch (_) {}
//         throw Exception(errMsg);
//       }

//       final json        = jsonDecode(responseBody) as Map<String, dynamic>;
//       final downloadUrl = json['secure_url'] as String;
//       final publicId    = json['public_id']  as String;
//       final fileType    = (json['format'] as String?) ?? file.extension ?? '';
//       final fileSize    = json['bytes'] as int? ?? bytes.length;

//       final reportData = <String, dynamic>{
//         'fileName':        file.name,
//         'fileUrl':         downloadUrl,
//         'cloudPublicId':   publicId,
//         'fileType':        fileType,
//         'fileSizeBytes':   fileSize,
//         'uploadedAt':      FieldValue.serverTimestamp(),
//         'uploadedBy':      'nurse',
//         'appointmentId':   apptId,
//         'patientId':       appointment['patientId']      ?? '',
//         'patientName':     appointment['patientName']    ?? '',
//         'patientEmail':    appointment['patientEmail']   ?? '',
//         'doctorId':        appointment['doctorId']       ?? '',
//         'doctorName':      appointment['doctorName']     ?? '',
//         'doctorEmail':     appointment['doctorEmail']    ?? '',
//         'date':            appointment['date']           ?? '',
//         'timeSlot':        appointment['timeSlot']       ?? '',
//         'specialization':  appointment['specialization'] ?? '',
//         'storageProvider': 'cloudinary',
//       };

//       final batch = _db.batch();
//       batch.set(
//         _db.collection('appointments').doc(apptId)
//             .collection('reports').doc(),
//         reportData,
//       );
//       final patientId = (appointment['patientId'] ?? '') as String;
//       if (patientId.isNotEmpty) {
//         batch.set(
//           _db.collection('patients').doc(patientId)
//               .collection('reports').doc(),
//           reportData,
//         );
//       }
//       final doctorId = (appointment['doctorId'] ?? '') as String;
//       if (doctorId.isNotEmpty) {
//         batch.set(
//           _db.collection('doctors').doc(doctorId)
//               .collection('reports').doc(),
//           reportData,
//         );
//       }
//       await batch.commit();

//       uploadedReports[apptId] ??= [];
//       uploadedReports[apptId]!
//           .add({...reportData, 'uploadedAt': Timestamp.now()});

//       _snack('Report Uploaded ✓',
//           'Sent to Dr. ${appointment['doctorName'] ?? ''} & '
//           '${appointment['patientName'] ?? ''}');
//     } catch (e) {
//       _snack('Upload Failed',
//           e.toString().replaceAll('Exception: ', ''),
//           isError: true);
//     } finally {
//       isUploadingReport = false;
//       uploadProgress    = 0.0;
//       update([kIdReport(apptId)]);
//     }
//   }

//   // ── Refresh ───────────────────────────────────────────────────
//   Future<void> refresh() async {
//     await fetchAssignedDoctor();
//     await fetchAppointments();
//     await loadTokenQueue();
//   }

//   // ── Snackbar helper ───────────────────────────────────────────
//   void _snack(String title, String message, {bool isError = false}) {
//     Get.snackbar(
//       title, message,
//       snackPosition:   SnackPosition.BOTTOM,
//       backgroundColor: isError
//           ? const Color(0xFFFEE2E2) : const Color(0xFFD1FAE5),
//       colorText: isError
//           ? const Color(0xFF991B1B) : const Color(0xFF065F46),
//       duration:        const Duration(seconds: 4),
//       margin:          const EdgeInsets.all(12),
//       borderRadius:    12,
//       icon: Icon(
//         isError ? Icons.error_outline : Icons.check_circle_outline,
//         color: isError
//             ? const Color(0xFF991B1B) : const Color(0xFF065F46),
//       ),
//     );
//   }

//   void logout() {
//     final lc = Get.isRegistered<LogoutController>()
//         ? Get.find<LogoutController>()
//         : Get.put(LogoutController());
//     lc.confirmLogout();
//   }
// }