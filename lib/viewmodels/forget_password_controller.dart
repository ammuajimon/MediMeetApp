import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ForgotPasswordController extends GetxController {
  // ── Form ──────────────────────────────────────────────────
  final emailCtrl = TextEditingController();

  // ── State ─────────────────────────────────────────────────
  var isLoading      = false.obs;
  var emailSent      = false.obs;
  var sentToEmail    = ''.obs;
  var resendCooldown = 0.obs;   // countdown seconds before resend allowed

  Timer? _cooldownTimer;

  // ════════════════════════════════════════════════════════
  // SEND RESET EMAIL
  // ════════════════════════════════════════════════════════
  Future<void> sendResetEmail() async {
    final email = emailCtrl.text.trim();

    if (email.isEmpty) {
      Get.snackbar('Missing Email', 'Please enter your email address.',
          snackPosition:   SnackPosition.BOTTOM,
          backgroundColor: Colors.red.shade100,
          colorText:       Colors.red.shade900,
          margin:          const EdgeInsets.all(16),
          borderRadius:    12);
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

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);

      sentToEmail.value = email;
      emailSent.value   = true;
      _startCooldown();   // 60s before resend allowed
    } on FirebaseAuthException catch (e) {
      Get.snackbar('Error', _errorMessage(e.code),
          snackPosition:   SnackPosition.BOTTOM,
          backgroundColor: Colors.red.shade100,
          colorText:       Colors.red.shade900,
          margin:          const EdgeInsets.all(16),
          borderRadius:    12,
          duration:        const Duration(seconds: 4));
    } catch (e) {
      Get.snackbar('Error', 'Something went wrong. Please try again.',
          snackPosition:   SnackPosition.BOTTOM,
          backgroundColor: Colors.red.shade100,
          colorText:       Colors.red.shade900,
          margin:          const EdgeInsets.all(16),
          borderRadius:    12);
    }

    isLoading.value = false;
  }

  // ════════════════════════════════════════════════════════
  // RESEND EMAIL
  // ════════════════════════════════════════════════════════
  Future<void> resendEmail() async {
    if (resendCooldown.value > 0) return;

    isLoading.value = true;
    try {
      await FirebaseAuth.instance
          .sendPasswordResetEmail(email: sentToEmail.value);

      _startCooldown();

      Get.snackbar('✅ Email Resent!',
          'Reset link sent to ${sentToEmail.value}',
          snackPosition:   SnackPosition.BOTTOM,
          backgroundColor: Colors.green.shade100,
          colorText:       Colors.green.shade900,
          margin:          const EdgeInsets.all(16),
          borderRadius:    12,
          duration:        const Duration(seconds: 3));
    } on FirebaseAuthException catch (e) {
      Get.snackbar('Error', _errorMessage(e.code),
          snackPosition:   SnackPosition.BOTTOM,
          backgroundColor: Colors.red.shade100,
          colorText:       Colors.red.shade900,
          margin:          const EdgeInsets.all(16),
          borderRadius:    12);
    } catch (_) {
      Get.snackbar('Error', 'Failed to resend. Try again.',
          snackPosition:   SnackPosition.BOTTOM,
          backgroundColor: Colors.red.shade100,
          colorText:       Colors.red.shade900,
          margin:          const EdgeInsets.all(16),
          borderRadius:    12);
    }
    isLoading.value = false;
  }

  // ── 60-second countdown timer ─────────────────────────────
  void _startCooldown() {
    resendCooldown.value = 60;
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (resendCooldown.value <= 1) {
        resendCooldown.value = 0;
        t.cancel();
      } else {
        resendCooldown.value--;
      }
    });
  }

  // ── Firebase error messages ───────────────────────────────
  String _errorMessage(String code) {
    switch (code) {
      case 'user-not-found':
        return 'No account found with this email address.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'No internet connection. Please check your network.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }

  @override
  void onClose() {
    emailCtrl.dispose();
    _cooldownTimer?.cancel();
    super.onClose();
  }
}