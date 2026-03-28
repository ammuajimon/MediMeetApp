import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:medimeet_app/viewmodels/forget_password_controller.dart';

class ForgotPasswordScreen extends StatelessWidget {
  const ForgotPasswordScreen({Key? key}) : super(key: key);

  // ── Brand colors ───────────────────────────────────────────
  static const Color _bg           = Color(0xFFFFFFFF);
  static const Color _card         = Color(0xFFF6F8FA);
  static const Color _teal         = Color(0xFF0EA5A0);
  static const Color _tealLight    = Color(0xFF1ECEC8);
  static const Color _border       = Color(0xFFD0D7DE);
  static const Color _textPrimary  = Color(0xFF1A1F2E);
  static const Color _textSec      = Color(0xFF6E7781);

  @override
  Widget build(BuildContext context) {
    final c = Get.put(ForgotPasswordController());

    return Scaffold(
      backgroundColor: _bg,
      body: Stack(
        children: [
          // ── Decorative blobs ─────────────────────────────
          Positioned(
            top: -80, right: -60,
            child: _GlowOrb(color: _teal.withOpacity(0.08), size: 260),
          ),
          Positioned(
            bottom: -100, left: -80,
            child: _GlowOrb(
                color: const Color(0xFF1D4ED8).withOpacity(0.05), size: 300),
          ),

          SafeArea(
            child: Column(
              children: [
                // ── Back button ──────────────────────────
                Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: GestureDetector(
                      onTap: () => Get.back(),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: _card,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _border),
                        ),
                        child: const Icon(Icons.arrow_back_rounded,
                            size: 20, color: _textPrimary),
                      ),
                    ),
                  ),
                ),

                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 16),
                      child: Obx(() => c.emailSent.value
                          ? _buildSuccessState(c)
                          : _buildFormState(c)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════
  // FORM STATE — enter email
  // ════════════════════════════════════════════════════════
  Widget _buildFormState(ForgotPasswordController c) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // ── Icon ──────────────────────────────────────────
        Container(
          width: 72, height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: _teal.withOpacity(0.5), width: 1.5),
            color: _teal.withOpacity(0.08),
          ),
          child: const Icon(Icons.lock_reset_rounded,
              color: _teal, size: 32),
        ),
        const SizedBox(height: 20),

        // ── Title ─────────────────────────────────────────
        const Text(
          'Forgot Password?',
          style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: _textPrimary),
        ),
        const SizedBox(height: 8),
        const Text(
          'Enter your registered email and we\'ll\nsend you a password reset link.',
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 14, color: _textSec, height: 1.6),
        ),
        const SizedBox(height: 36),

        // ── Card ──────────────────────────────────────────
        Container(
          width: double.infinity,
          constraints: const BoxConstraints(maxWidth: 420),
          decoration: BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 40,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Label
              Row(children: [
                Container(width: 18, height: 2, color: _teal),
                const SizedBox(width: 8),
                const Text('RESET PASSWORD',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2.5,
                        color: _teal)),
              ]),
              const SizedBox(height: 20),

              // Email field
              const Text('Email Address',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _textPrimary)),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _border),
                ),
                child: TextField(
                  controller: c.emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => c.sendResetEmail(),
                  style: const TextStyle(
                      fontSize: 15, color: _textPrimary),
                  decoration: InputDecoration(
                    hintText: 'your@email.com',
                    hintStyle: const TextStyle(
                        color: _textSec, fontSize: 15),
                    prefixIcon: const Padding(
                      padding: EdgeInsets.only(left: 4),
                      child: Icon(Icons.alternate_email_rounded,
                          color: _textSec, size: 19),
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 16),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Submit button
              Obx(() => SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: c.isLoading.value ? null : c.sendResetEmail,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _teal,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                    disabledBackgroundColor: _teal.withOpacity(0.4),
                  ),
                  child: c.isLoading.value
                      ? const SizedBox(
                          width: 20, height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              valueColor: AlwaysStoppedAnimation(Colors.white)))
                      : const Text('Send Reset Link',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700)),
                ),
              )),
            ],
          ),
        ),
        const SizedBox(height: 28),

        // Back to login
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Remember your password? ',
                style: TextStyle(color: _textSec, fontSize: 14)),
            GestureDetector(
              onTap: () => Get.back(),
              child: const Text('Back to Login',
                  style: TextStyle(
                      color: _teal,
                      fontSize: 14,
                      fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ],
    );
  }

  // ════════════════════════════════════════════════════════
  // SUCCESS STATE — email sent
  // ════════════════════════════════════════════════════════
  Widget _buildSuccessState(ForgotPasswordController c) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // ── Success icon with pulse ring ──────────────────
        Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 100, height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF10B981).withOpacity(0.08),
                border: Border.all(
                    color: const Color(0xFF10B981).withOpacity(0.3),
                    width: 2),
              ),
            ),
            Container(
              width: 72, height: 72,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFF10B981),
              ),
              child: const Icon(Icons.mark_email_read_rounded,
                  color: Colors.white, size: 34),
            ),
          ],
        ),
        const SizedBox(height: 28),

        const Text(
          'Check Your Email!',
          style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: _textPrimary),
        ),
        const SizedBox(height: 12),

        Obx(() => Text(
          'We\'ve sent a password reset link to\n${c.sentToEmail.value}',
          textAlign: TextAlign.center,
          style: const TextStyle(
              fontSize: 14, color: _textSec, height: 1.6),
        )),
        const SizedBox(height: 8),
        const Text(
          'Check your inbox (and spam folder).',
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 13,
              color: _textSec,
              fontStyle: FontStyle.italic),
        ),
        const SizedBox(height: 36),

        // ── Info box ──────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF10B981).withOpacity(0.06),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: const Color(0xFF10B981).withOpacity(0.2)),
          ),
          child: const Column(
            children: [
              _InfoRow(
                icon: Icons.schedule_rounded,
                text: 'Link expires in 1 hour',
                color: Color(0xFF10B981),
              ),
              SizedBox(height: 8),
              _InfoRow(
                icon: Icons.open_in_new_rounded,
                text: 'Open the link on the same device',
                color: Color(0xFF10B981),
              ),
              SizedBox(height: 8),
              _InfoRow(
                icon: Icons.lock_rounded,
                text: 'Create a strong new password',
                color: Color(0xFF10B981),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),

        // ── Resend option ─────────────────────────────────
        Obx(() {
          if (c.resendCooldown.value > 0) {
            return Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: _card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.timer_rounded,
                      size: 16, color: _textSec),
                  const SizedBox(width: 8),
                  Text(
                    'Resend in ${c.resendCooldown.value}s',
                    style: const TextStyle(
                        color: _textSec,
                        fontSize: 13,
                        fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            );
          }
          return GestureDetector(
            onTap: c.resendEmail,
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: _teal.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _teal.withOpacity(0.3)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.refresh_rounded, size: 16, color: _teal),
                  SizedBox(width: 8),
                  Text('Resend Email',
                      style: TextStyle(
                          color: _teal,
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 20),

        // ── Back to login ─────────────────────────────────
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: () => Get.back(),
            style: ElevatedButton.styleFrom(
              backgroundColor: _teal,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            child: const Text('Back to Login',
                style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }
}

// ── Small info row widget ──────────────────────────────────────
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String   text;
  final Color    color;
  const _InfoRow(
      {required this.icon, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 10),
        Text(text,
            style: TextStyle(
                fontSize: 12,
                color: color,
                fontWeight: FontWeight.w500)),
      ],
    );
  }
}

// ── Decorative glow orb ────────────────────────────────────────
class _GlowOrb extends StatelessWidget {
  final Color  color;
  final double size;
  const _GlowOrb({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, Colors.transparent],
          stops: const [0.0, 1.0],
        ),
      ),
    );
  }
}