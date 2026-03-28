import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:medimeet_app/services/auth_services.dart';

class PatientRegistrationController extends GetxController {
  // ── Text Controllers ──────────────────────────────────────
  final fullNameController = TextEditingController();
  final emailController    = TextEditingController();
  final passwordController = TextEditingController();
  final ageController      = TextEditingController();
  final phoneController    = TextEditingController();

  // ── Observable Variables ──────────────────────────────────
  var isLoading      = false.obs;
  var selectedGender = 'Male'.obs;

  // ── Gender options ────────────────────────────────────────
  final genderOptions = ['Male', 'Female', 'Other'];

  // ── Firebase Service ──────────────────────────────────────
  final AuthService _authService = AuthService();

  // ── Setter ────────────────────────────────────────────────
  void setGender(String gender) {
    selectedGender.value = gender;
  }

  // ── Validation ────────────────────────────────────────────
  bool validateForm() {
    if (fullNameController.text.isEmpty) {
      Get.snackbar('Error', 'Please enter your full name');
      return false;
    }
    if (emailController.text.isEmpty ||
        !GetUtils.isEmail(emailController.text)) {
      Get.snackbar('Error', 'Please enter a valid email');
      return false;
    }
    if (passwordController.text.isEmpty ||
        passwordController.text.length < 6) {
      Get.snackbar('Error', 'Password must be at least 6 characters');
      return false;
    }
    if (ageController.text.isEmpty) {
      Get.snackbar('Error', 'Please enter your age');
      return false;
    }
    if (phoneController.text.isEmpty || phoneController.text.length < 10) {
      Get.snackbar('Error', 'Please enter a valid phone number');
      return false;
    }
    return true;
  }

  // ── Register ──────────────────────────────────────────────
  Future<void> register() async {
    if (!validateForm()) return;

    isLoading.value = true;

    // ✅ FIX: Capture values BEFORE any async/navigation so we never
    //         read a disposed TextEditingController later.
    final String registeredName  = fullNameController.text.trim();
    final String registeredEmail = emailController.text.trim();
    final String password        = passwordController.text.trim();
    final int    age             = int.tryParse(ageController.text.trim()) ?? 0;
    final String gender          = selectedGender.value;
    final String phone           = phoneController.text.trim();

    final result = await _authService.registerPatient(
      fullName: registeredName,
      email:    registeredEmail,
      password: password,
      age:      age,
      gender:   gender,
      phone:    phone,
    );

    isLoading.value = false;

    if (result['success'] == true) {
      // ✅ FIX: Use the locally captured name — never touch controllers
      //         after this point to avoid "used after disposed" errors.
      Get.dialog(
        AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Registration Successful! 🎉'),
          content: Text(
            'Welcome to Medimeet, $registeredName!\n\n'
            'Your account has been created. Please login to continue.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                // ✅ FIX: Close dialog first, then navigate.
                //         Do NOT call Get.delete() manually — GetX disposes
                //         the controller automatically when the route is
                //         removed from the stack via Get.offAllNamed.
                Get.back();               // close dialog
                Get.offAllNamed('/login'); // clears stack → triggers onClose()
              },
              child: const Text(
                'Login Now',
                style: TextStyle(color: Color(0xFF8B5CF6)),
              ),
            ),
          ],
        ),
        barrierDismissible: false,
      );
    } else {
      Get.snackbar(
        'Registration Failed',
        result['message'] ?? 'Something went wrong. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade100,
        colorText: Colors.red.shade900,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        duration: const Duration(seconds: 3),
      );
    }
  }

  // ── Dispose ───────────────────────────────────────────────
  @override
  void onClose() {
    // ✅ FIX: onClose is called automatically by GetX when the controller
    //         is removed (e.g. when Get.offAllNamed clears the route).
    //         Disposing here is safe because the widget tree is already gone.
    fullNameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    ageController.dispose();
    phoneController.dispose();
    super.onClose();
  }
}