import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:medimeet_app/views/schedule/doctor_view_report.dart';

class DoctorFullScheduleController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  var allAppointments      = <Map<String, dynamic>>[].obs;
  var filteredAppointments = <Map<String, dynamic>>[].obs;

  var selectedFilter = 'All'.obs;
  var sortDescending = true.obs;
  var isLoading      = true.obs;

  // ── Brand colors for snackbars ────────────────────────────────
  static const Color _teal   = Color(0xFF0EA5A0);
  static const Color _card   = Color(0xFF161B22);
  static const Color _border = Color(0xFF21262D);

  @override
  void onInit() {
    super.onInit();
    loadAllAppointments();
  }

  // ─────────────────────────────────────────────────────────────
  // LOAD ALL APPOINTMENTS
  // ─────────────────────────────────────────────────────────────
  Future<void> loadAllAppointments() async {
    final user = _auth.currentUser;
    if (user == null) {
      Get.offAllNamed('/login');
      return;
    }

    try {
      isLoading.value = true;

      final query = await _firestore
          .collection('appointments')
          .where('doctorId', isEqualTo: user.uid)
          .get();

      final List<Map<String, dynamic>> list = [];
      for (final doc in query.docs) {
        final data = doc.data();

        final Timestamp? ts = data['appointmentDate'] as Timestamp?;
        String dateStr = '';
        String timeStr = '';

        if (ts != null) {
          final dt     = ts.toDate();
          dateStr      = DateFormat('yyyy-MM-dd').format(dt);
          final h      = dt.hour;
          final m      = dt.minute.toString().padLeft(2, '0');
          final period = h >= 12 ? 'PM' : 'AM';
          final h12    = h > 12 ? h - 12 : (h == 0 ? 12 : h);
          timeStr      = '$h12:$m $period';
        } else {
          dateStr = data['date']     ?? '';
          timeStr = data['timeSlot'] ?? '';
        }

        list.add({
          'id':              doc.id,
          'patientName':     data['patientName']    ?? 'Unknown',
          'patientEmail':    data['patientEmail']   ?? '',
          'patientId':       data['patientId']      ?? '',
          'date':            dateStr,
          'time':            timeStr,
          'type':            data['appointmentType'] ?? 'General',
          'notes':           data['notes']          ?? '',
          'status':          data['status']         ?? 'pending',
          'createdAt':       data['createdAt'],
          'appointmentDate': ts,
        });
      }

      allAppointments.value = list;
      _applyFilter();
      print('✅ Loaded ${list.length} appointments');
    } catch (e) {
      print('❌ LOAD APPOINTMENTS ERROR: $e');
      _showError('Failed to load appointments: ${e.toString()}');
    } finally {
      isLoading.value = false;
    }
  }

  // ─────────────────────────────────────────────────────────────
  // FILTER / SORT
  // ─────────────────────────────────────────────────────────────
  void setFilter(String filter) {
    selectedFilter.value = filter;
    _applyFilter();
  }

  void _applyFilter() {
    final now      = DateTime.now();
    final today    = DateTime(now.year, now.month, now.day);
    final todayStr = DateFormat('yyyy-MM-dd').format(today);

    var result = allAppointments.toList();

    switch (selectedFilter.value) {
      case 'Today':
        result = result.where((a) => a['date'] == todayStr).toList();
        break;
      case 'Upcoming':
        result = result.where((a) {
          try {
            final date = DateTime.parse(a['date']);
            return !date.isBefore(today);
          } catch (_) { return false; }
        }).toList();
        break;
      case 'Past':
        result = result.where((a) {
          try {
            final date = DateTime.parse(a['date']);
            return date.isBefore(today);
          } catch (_) { return false; }
        }).toList();
        break;
      case 'Pending':
        result = result
            .where((a) => a['status'] == 'pending')
            .toList();
        break;
      case 'Completed':
        result = result
            .where((a) => a['status'] == 'completed')
            .toList();
        break;
      case 'All':
      default:
        break;
    }

    result.sort((a, b) {
      final tsA = a['appointmentDate'] as Timestamp?;
      final tsB = b['appointmentDate'] as Timestamp?;
      if (tsA == null && tsB == null) return 0;
      if (tsA == null) return 1;
      if (tsB == null) return -1;
      final cmp = tsA.compareTo(tsB);
      return sortDescending.value ? -cmp : cmp;
    });

    filteredAppointments.value = result;
  }

  void toggleSort() {
    sortDescending.value = !sortDescending.value;
    _applyFilter();
  }

  Map<String, List<Map<String, dynamic>>> get groupedAppointments {
    final Map<String, List<Map<String, dynamic>>> grouped = {};
    for (final apt in filteredAppointments) {
      final date = apt['date'] ?? '';
      if (date.isEmpty) continue;
      grouped.putIfAbsent(date, () => []);
      grouped[date]!.add(apt);
    }
    return grouped;
  }

  // ─────────────────────────────────────────────────────────────
  // CONFIRM APPOINTMENT (pending → confirmed)
  // ─────────────────────────────────────────────────────────────
  Future<void> confirmAppointment(String appointmentId) async {
    try {
      await _firestore
          .collection('appointments')
          .doc(appointmentId)
          .update({
        'status':      'confirmed',
        'confirmedAt': FieldValue.serverTimestamp(),
        'updatedAt':   FieldValue.serverTimestamp(),
      });

      Get.snackbar(
        'Appointment Confirmed',
        'The appointment has been confirmed successfully.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF3B82F6).withOpacity(0.12),
        colorText: const Color(0xFF3B82F6),
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        duration: const Duration(seconds: 3),
      );

      await loadAllAppointments();
    } catch (e) {
      print('❌ CONFIRM APPOINTMENT ERROR: $e');
      _showError('Failed to confirm appointment.');
    }
  }

  // ─────────────────────────────────────────────────────────────
  // MARK AS COMPLETED (confirmed/approved → completed)
  // ─────────────────────────────────────────────────────────────
  Future<void> markAsCompleted(String appointmentId) async {
    try {
      await _firestore
          .collection('appointments')
          .doc(appointmentId)
          .update({
        'status':      'completed',
        'completedAt': FieldValue.serverTimestamp(),
        'updatedAt':   FieldValue.serverTimestamp(),
      });

      Get.snackbar(
        'Appointment Completed',
        'Appointment has been marked as completed.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF22C55E).withOpacity(0.12),
        colorText: const Color(0xFF22C55E),
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        duration: const Duration(seconds: 3),
      );

      await loadAllAppointments();
    } catch (e) {
      print('❌ MARK COMPLETED ERROR: $e');
      _showError('Failed to update appointment.');
    }
  }

  // ─────────────────────────────────────────────────────────────
  // VIEW PATIENT REPORTS
  // ─────────────────────────────────────────────────────────────
  void viewPatientRecord(String appointmentId) {
    final apt = allAppointments.firstWhereOrNull(
        (a) => a['id'] == appointmentId);

    if (apt == null) {
      _showError('Appointment not found.');
      return;
    }

    final patientId   = apt['patientId']   as String? ?? '';
    final patientName = apt['patientName'] as String? ?? 'Patient';

    if (patientId.isEmpty) {
      _showError('Patient ID not found.');
      return;
    }

    Get.to(() => DoctorPatientReportsScreen(
          patientId: patientId,
          patientName: patientName,
        ));
  }

  // ─────────────────────────────────────────────────────────────
  // HELPERS
  // ─────────────────────────────────────────────────────────────
  void _showError(String message) {
    Get.snackbar(
      'Error',
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFFEF4444).withOpacity(0.12),
      colorText: const Color(0xFFEF4444),
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      duration: const Duration(seconds: 4),
    );
  }
}