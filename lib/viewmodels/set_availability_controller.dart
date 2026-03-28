import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:medimeet_app/viewmodels/dashboard_models/doctor_dashboard_controllers.dart';

class SetAvailabilityController extends GetxController {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String get _uid => _auth.currentUser?.uid ?? '';

  // ── State ─────────────────────────────────────────────────
  var isLoading  = true.obs;
  var isSaving   = false.obs;

  // Working days – stored as short names: 'Mon','Tue',…
  final List<String> allDays = [
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'
  ];
  var selectedDays = <String>[].obs;

  // Working hours
  var fromTime = const TimeOfDay(hour: 9, minute: 0).obs;
  var toTime   = const TimeOfDay(hour: 17, minute: 0).obs;

  // Break time (optional)
  var hasBreak      = false.obs;
  var breakFromTime = const TimeOfDay(hour: 13, minute: 0).obs;
  var breakToTime   = const TimeOfDay(hour: 14, minute: 0).obs;

  // Max appointments per day (0 = unlimited)
  var maxAppointments = 0.obs;

  // ─────────────────────────────────────────────────────────
  @override
  void onInit() {
    super.onInit();
    _loadAvailability();
  }

  // ─────────────────────────────────────────────────────────
  // LOAD from Firestore /doctors/{uid}
  // ─────────────────────────────────────────────────────────
  Future<void> _loadAvailability() async {
    try {
      isLoading.value = true;
      if (_uid.isEmpty) return;

      final doc = await _firestore.collection('doctors').doc(_uid).get();
      if (!doc.exists) return;

      final data = doc.data()!;

      final rawDays = data['workingDays'];
      if (rawDays is List) {
        selectedDays.value = List<String>.from(rawDays);
      }

      final fromStr = data['workingHoursFrom'] as String? ?? '09:00';
      final toStr   = data['workingHoursTo']   as String? ?? '17:00';
      fromTime.value = _parseTime(fromStr);
      toTime.value   = _parseTime(toStr);

      final breakFrom = data['breakFrom'] as String?;
      final breakTo   = data['breakTo']   as String?;
      if (breakFrom != null &&
          breakTo != null &&
          breakFrom.isNotEmpty &&
          breakTo.isNotEmpty) {
        hasBreak.value      = true;
        breakFromTime.value = _parseTime(breakFrom);
        breakToTime.value   = _parseTime(breakTo);
      }

      maxAppointments.value =
          (data['maxAppointmentsPerDay'] as num?)?.toInt() ?? 0;
    } catch (e) {
      debugPrint('❌ LOAD AVAILABILITY ERROR: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // ─────────────────────────────────────────────────────────
  // SAVE  ➜  Go back  ➜  show snackbar on dashboard  ➜  refresh
  // ─────────────────────────────────────────────────────────
  Future<void> saveAvailability() async {
    if (selectedDays.isEmpty) {
      _errorSnack('Please select at least one working day.');
      return;
    }
    if (!_isFromBeforeTo(fromTime.value, toTime.value)) {
      _errorSnack('Start time must be before end time.');
      return;
    }
    if (hasBreak.value &&
        !_isFromBeforeTo(breakFromTime.value, breakToTime.value)) {
      _errorSnack('Break start must be before break end.');
      return;
    }

    try {
      isSaving.value = true;

      // NOTE: slotDuration intentionally NOT saved — token system
      // is used now, fixed slot times are no longer needed.
      final payload = <String, dynamic>{
        'workingDays':           selectedDays.toList(),
        'workingHoursFrom':      _formatTime(fromTime.value),
        'workingHoursTo':        _formatTime(toTime.value),
        'maxAppointmentsPerDay': maxAppointments.value,
        'breakFrom': hasBreak.value ? _formatTime(breakFromTime.value) : '',
        'breakTo':   hasBreak.value ? _formatTime(breakToTime.value)   : '',
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await _firestore
          .collection('doctors')
          .doc(_uid)
          .set(payload, SetOptions(merge: true));

      isSaving.value = false;

      // Go back FIRST — snackbar must show on the visible screen
      Get.back();
      await Future.delayed(const Duration(milliseconds: 400));

      Get.snackbar(
        'Availability Saved ✅',
        'Your schedule has been updated successfully.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF0EA5A0).withOpacity(0.15),
        colorText: const Color(0xFF0EA5A0),
        icon: const Icon(Icons.check_circle_rounded,
            color: Color(0xFF0EA5A0), size: 22),
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        duration: const Duration(seconds: 3),
        isDismissible: true,
      );

      if (Get.isRegistered<DoctorDashboardController>()) {
        await Get.find<DoctorDashboardController>().refresh();
        debugPrint('✅ Dashboard refreshed after availability save');
      }
    } catch (e) {
      isSaving.value = false;
      debugPrint('❌ SAVE AVAILABILITY ERROR: $e');
      _errorSnack('Failed to save. Please try again.');
    }
  }

  // ─────────────────────────────────────────────────────────
  // HELPERS
  // ─────────────────────────────────────────────────────────
  void _errorSnack(String message) {
    Get.snackbar('Validation', message,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFEF4444).withOpacity(0.12),
        colorText: const Color(0xFFEF4444),
        margin: const EdgeInsets.all(16),
        borderRadius: 12);
  }

  void toggleDay(String day) {
    if (selectedDays.contains(day)) {
      selectedDays.remove(day);
    } else {
      selectedDays.add(day);
    }
  }

  TimeOfDay _parseTime(String s) {
    final parts = s.split(':');
    if (parts.length < 2) return const TimeOfDay(hour: 9, minute: 0);
    return TimeOfDay(
      hour:   int.tryParse(parts[0]) ?? 9,
      minute: int.tryParse(parts[1]) ?? 0,
    );
  }

  String _formatTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:'
      '${t.minute.toString().padLeft(2, '0')}';

  bool _isFromBeforeTo(TimeOfDay from, TimeOfDay to) =>
      (from.hour * 60 + from.minute) < (to.hour * 60 + to.minute);

  String formatTimeOfDay(TimeOfDay t) {
    final h     = t.hour;
    final m     = t.minute;
    final amPm  = h < 12 ? 'AM' : 'PM';
    final dispH = h > 12 ? h - 12 : (h == 0 ? 12 : h);
    return '${dispH.toString().padLeft(2, '0')}:'
        '${m.toString().padLeft(2, '0')} $amPm';
  }
}