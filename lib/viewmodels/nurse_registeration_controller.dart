import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:medimeet_app/services/auth_services.dart';
import 'package:medimeet_app/services/hospital_data.dart';

class NurseRegistrationController extends GetxController {
  // ── Text Controllers (declared late — assigned by the screen) ─
  late TextEditingController fullNameController;
  late TextEditingController emailController;
  late TextEditingController passwordController;
  late TextEditingController licenseNumberController;
  late TextEditingController hospitalController;

  // ── Observable Variables ──────────────────────────────────────
  var isLoading             = false.obs;
  var selectedQualification = ''.obs;

  // ── Hospital picker state ─────────────────────────────────────
  var selectedHospitalName = ''.obs;
  var selectedDistrict     = ''.obs;
  var hospitalSearchQuery  = ''.obs;
  var districtFilter       = 'All'.obs;
  var showHospitalPicker   = false.obs;

  // ── Dropdown options ──────────────────────────────────────────
  final qualifications = [
    'ANM (Auxiliary Nurse Midwife)',
    'GNM (General Nursing & Midwifery)',
    'B.Sc Nursing',
    'M.Sc Nursing',
    'Post Basic B.Sc Nursing',
    'Pharmacist (D.Pharm)',
    'Pharmacist (B.Pharm)',
    'Pharmacist (M.Pharm)',
    'MLHP (Mid-Level Health Provider)',
    'Other',
  ];

  // ── Firebase Service ──────────────────────────────────────────
  final AuthService _authService = AuthService();

  // ── Hospital picker helpers ───────────────────────────────────
  List<HospitalItem> get filteredHospitals {
    final q    = hospitalSearchQuery.value.toLowerCase().trim();
    final dist = districtFilter.value;
    return allKeralaHospitals.where((h) {
      final matchName = q.isEmpty || h.name.toLowerCase().contains(q);
      final matchDist = dist == 'All' || h.district == dist;
      return matchName && matchDist;
    }).toList();
  }

  List<String> get districtList => [
    'All',
    ...{...allKeralaHospitals.map((h) => h.district)}
        .where((d) => d.isNotEmpty)
        .toList()..sort(),
  ];

  void openHospitalPicker()  => showHospitalPicker.value = true;
  void closeHospitalPicker() => showHospitalPicker.value = false;

  void selectHospital(HospitalItem h) {
    selectedHospitalName.value = h.name;
    selectedDistrict.value     = h.district;
    hospitalController.text    = h.name;
    showHospitalPicker.value   = false;
    hospitalSearchQuery.value  = '';
  }

  // ── Setter ────────────────────────────────────────────────────
  void setQualification(String? qualification) {
    if (qualification != null) selectedQualification.value = qualification;
  }

  // ── Validation ────────────────────────────────────────────────
  bool validateForm() {
    if (fullNameController.text.trim().isEmpty) {
      _showError('Please enter your full name');
      return false;
    }
    if (emailController.text.trim().isEmpty ||
        !GetUtils.isEmail(emailController.text.trim())) {
      _showError('Please enter a valid email');
      return false;
    }
    if (passwordController.text.isEmpty ||
        passwordController.text.length < 6) {
      _showError('Password must be at least 6 characters');
      return false;
    }
    if (licenseNumberController.text.trim().isEmpty) {
      _showError('Please enter your nursing license number');
      return false;
    }
    if (selectedQualification.value.isEmpty) {
      _showError('Please select your qualification');
      return false;
    }
    if (selectedHospitalName.value.isEmpty) {
      _showError('Please select your hospital from the list');
      return false;
    }
    return true;
  }

  // ── Register ──────────────────────────────────────────────────
  Future<void> register() async {
    if (!validateForm()) return;

    isLoading.value = true;

    final result = await _authService.registerNurse(
      fullName:             fullNameController.text.trim(),
      email:                emailController.text.trim(),
      password:             passwordController.text.trim(),
      nursingLicenseNumber: licenseNumberController.text.trim(),
      qualification:        selectedQualification.value,
      hospitalName:         selectedHospitalName.value,
    );

    isLoading.value = false;

    if (result['success'] == true) {
      Get.dialog(
        AlertDialog(
          backgroundColor: const Color(0xFF161B22),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                  color: const Color(0xFF0EA5A0).withOpacity(0.3))),
          title: const Text('Registration Submitted! ✅',
              style: TextStyle(
                  color: Color(0xFFE6EDF3),
                  fontSize: 17,
                  fontWeight: FontWeight.w700)),
          content: const Text(
            'Your registration is under review.\n\n'
            'An admin will verify your details and activate '
            'your account. You will be notified once approved.',
            style: TextStyle(
                color: Color(0xFF7D8590), fontSize: 14, height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Get.back();
                Get.delete<NurseRegistrationController>(force: true);
                Get.offAllNamed('/login');
              },
              child: const Text('OK',
                  style: TextStyle(
                      color: Color(0xFF0EA5A0),
                      fontWeight: FontWeight.w600)),
            ),
          ],
        ),
        barrierDismissible: false,
      );
    } else {
      _showError(
          result['message'] ?? 'Something went wrong. Please try again.');
    }
  }

  void _showError(String message) {
    Get.snackbar(
      'Error',
      message,
      snackPosition:   SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFFEF4444).withOpacity(0.12),
      colorText:       const Color(0xFFEF4444),
      margin:          const EdgeInsets.all(16),
      borderRadius:    12,
      duration:        const Duration(seconds: 3),
    );
  }

  @override
  void onClose() => super.onClose();
}