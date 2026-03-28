import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:medimeet_app/services/auth_services.dart';
import 'package:medimeet_app/services/hospital_selection_service.dart';
import 'package:medimeet_app/views/forget_password_screen.dart';
import 'package:medimeet_app/views/nearby_hosptial_map_Screen.dart';

class LoginController extends GetxController {
  // ── Text Controllers ──────────────────────────────────────
  final emailController    = TextEditingController();
  final passwordController = TextEditingController();

  // ── Observable State ──────────────────────────────────────
  var isPasswordVisible = false.obs;
  var isLoading         = false.obs;

  final AuthService _authService = AuthService();

  // ── Toggle Password Visibility ────────────────────────────
  void togglePasswordVisibility() {
    isPasswordVisible.value = !isPasswordVisible.value;
  }

  // ── Login ─────────────────────────────────────────────────
  Future<void> login() async {
    final email    = emailController.text.trim();
    final password = passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      Get.snackbar('Missing Fields', 'Please enter your email and password.',
          snackPosition:   SnackPosition.BOTTOM,
          backgroundColor: Colors.red.shade100,
          colorText:       Colors.red.shade900,
          margin:          const EdgeInsets.all(16),
          borderRadius:    12,
          duration:        const Duration(seconds: 3));
      return;
    }

    if (!GetUtils.isEmail(email)) {
      Get.snackbar('Invalid Email', 'Please enter a valid email address.',
          snackPosition:   SnackPosition.BOTTOM,
          backgroundColor: Colors.red.shade100,
          colorText:       Colors.red.shade900,
          margin:          const EdgeInsets.all(16),
          borderRadius:    12);
      return;
    }

    isLoading.value = true;

    final result = await _authService.loginWithEmailPassword(
      email: email, password: password,
    );

    isLoading.value = false;

    if (result['success'] == true) {
      final String role = result['role'] ?? 'patient';
      final String name = result['name'] ?? '';

      Get.snackbar('Welcome back! 👋', 'Hello $name',
          snackPosition:   SnackPosition.BOTTOM,
          backgroundColor: Colors.green.shade100,
          colorText:       Colors.green.shade900,
          margin:          const EdgeInsets.all(16),
          borderRadius:    12,
          duration:        const Duration(seconds: 2));

      await Future.delayed(const Duration(milliseconds: 500));
      _navigateByRole(role);
    } else {
      Get.snackbar('Login Failed', result['message'] ?? 'Something went wrong.',
          snackPosition:   SnackPosition.BOTTOM,
          backgroundColor: Colors.red.shade100,
          colorText:       Colors.red.shade900,
          margin:          const EdgeInsets.all(16),
          borderRadius:    12,
          duration:        const Duration(seconds: 3));
    }
  }

  // ── Navigate by Role ──────────────────────────────────────
  void _navigateByRole(String role) async {
    switch (role.toLowerCase()) {
      case 'doctor':
        Get.offAllNamed('/doctor-dashboard');
        break;
      case 'nurse':
        Get.offAllNamed('/nurse-dashboard');
        break;
      case 'admin':
        Get.offAllNamed('/admin-dashboard');
        break;
      case 'patient':
      default:
        await HospitalSelectionService.instance.loadFromLocal();
        if (!HospitalSelectionService.instance.hasSelected) {
          Get.offAll(() => const NearbyHospitalMapScreen(isChanging: false));
        } else {
          Get.offAllNamed('/patient-dashboard');
        }
        break;
    }
  }

  // ── Navigate to Register ──────────────────────────────────
  void navigateToRegister() {
    Get.toNamed('/role-selection');
  }

  // ── Forgot Password — navigates to ForgotPasswordScreen ──
  void forgotPassword() {
    Get.to(
      () => const ForgotPasswordScreen(),
      transition: Transition.rightToLeft,
      duration:   const Duration(milliseconds: 280),
    );
  }

  @override
  void onClose() {
    emailController.dispose();
    passwordController.dispose();
    super.onClose();
  }
}