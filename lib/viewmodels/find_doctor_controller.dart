import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:medimeet_app/services/hospital_selection_service.dart';

class FindDoctorController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ── All approved doctors ───────────────────────────────
  var allDoctors      = <Map<String, dynamic>>[].obs;
  var filteredDoctors = <Map<String, dynamic>>[].obs;
  var isLoading       = true.obs;

  // ── Selected hospital info ─────────────────────────────
  var selectedHospitalName = ''.obs;
  var selectedHospitalId   = ''.obs;

  // ── Search & filter ───────────────────────────────────
  final searchController = TextEditingController();
  var searchQuery         = ''.obs;
  var selectedSpecialty   = 'All'.obs;
  var specialties         = <String>['All'].obs;

  @override
  void onInit() {
    super.onInit();
    // Load selected hospital from service
    selectedHospitalId.value   =
        HospitalSelectionService.instance.selectedHospitalId;
    selectedHospitalName.value =
        HospitalSelectionService.instance.selectedHospitalName;
    loadApprovedDoctors();
  }

  // ── LOAD doctors filtered by selected hospitalId ───────
  Future<void> loadApprovedDoctors() async {
    try {
      isLoading.value = true;

      final hid = selectedHospitalId.value;

      // Build query — filter by hospitalId if selected
      Query<Map<String, dynamic>> query = _firestore
          .collection('doctors')
          .where('status',   isEqualTo: 'approved')
          .where('isActive', isEqualTo: true);

      if (hid.isNotEmpty) {
        query = query.where('hospitalId', isEqualTo: hid);
      }

      final snap = await query.get();

      final List<Map<String, dynamic>> list = [];
      final Set<String> specs = {};

      for (final doc in snap.docs) {
        final data = doc.data();
        final spec = data['specialization'] ?? '';
        if (spec.isNotEmpty) specs.add(spec);

        list.add({
          'uid':              doc.id,
          'fullName':         data['fullName']         ?? 'Doctor',
          'specialization':   data['specialization']   ?? '',
          'hospitalName':     data['hospitalName']     ?? '',
          'hospitalId':       data['hospitalId']       ?? '',
          'email':            data['email']            ?? '',
          'workingDays':      data['workingDays']      ?? [],
          'workingHoursFrom': data['workingHoursFrom'] ?? '',
          'workingHoursTo':   data['workingHoursTo']   ?? '',
          'slotDuration':     data['slotDuration']     ?? 30,
          'consultationFee':  data['consultationFee']  ?? 0,
          'profileImageUrl':  data['profileImageUrl']  ?? '',
        });
      }

      allDoctors.value      = list;
      filteredDoctors.value = list;
      specialties.value     = ['All', ...specs.toList()..sort()];

      print('✅ Loaded ${list.length} doctors for hospital: '
            '${selectedHospitalName.value}');
    } catch (e) {
      print('❌ LOAD DOCTORS ERROR: $e');
      Get.snackbar(
        'Error', 'Failed to load doctors. Please try again.',
        snackPosition:   SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade100,
        colorText:       Colors.red.shade900,
        margin:          const EdgeInsets.all(16),
        borderRadius:    12,
      );
    } finally {
      isLoading.value = false;
    }
  }

  void onSearch(String query) {
    searchQuery.value = query;
    _applyFilters();
  }

  void onSpecialtySelected(String specialty) {
    selectedSpecialty.value = specialty;
    _applyFilters();
  }

  void _applyFilters() {
    var result = allDoctors.toList();

    if (selectedSpecialty.value != 'All') {
      result = result
          .where((d) =>
              d['specialization'].toString().toLowerCase() ==
              selectedSpecialty.value.toLowerCase())
          .toList();
    }

    if (searchQuery.value.isNotEmpty) {
      final q = searchQuery.value.toLowerCase();
      result = result
          .where((d) =>
              d['fullName'].toString().toLowerCase().contains(q) ||
              d['specialization'].toString().toLowerCase().contains(q) ||
              d['hospitalName'].toString().toLowerCase().contains(q))
          .toList();
    }

    filteredDoctors.value = result;
  }

  String formatWorkingDays(List<dynamic> days) {
    if (days.isEmpty) return 'Not set';
    return days.join(', ');
  }

  String formatWorkingHours(String from, String to) {
    if (from.isEmpty && to.isEmpty) return 'Not set';
    return '$from – $to';
  }

  void bookAppointment(Map<String, dynamic> doctor) {
    Get.toNamed('/book-appointment', arguments: doctor);
  }

  @override
  void onClose() {
    searchController.dispose();
    super.onClose();
  }
}