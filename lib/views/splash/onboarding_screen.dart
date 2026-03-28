import 'package:flutter/material.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_instance/get_instance.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_obx_widget.dart';

import 'package:medimeet_app/viewmodels/onboarding_controllers.dart';

class OnboardingScreen extends StatelessWidget {
  OnboardingScreen({Key? key}) : super(key: key);

  final OnboardingController controller = Get.put(OnboardingController());
  final PageController pageController = PageController();

  // ── Brand colors (Light Theme) ────────────────────────────────
  static const Color _bg = Color(0xFFFFFFFF);
  static const Color _card = Color(0xFFF6F8FA);
  static const Color _teal = Color(0xFF0EA5A0);
  static const Color _tealLight = Color(0xFF1ECEC8);
  static const Color _border = Color(0xFFD0D7DE);
  static const Color _textPrimary = Color(0xFF1A1F2E);
  static const Color _textSecondary = Color(0xFF6E7781);

  // ── Page data ─────────────────────────────────────────────────
  static const List<_PageData> _pages = [
    _PageData(
      icon: Icons.medical_services_outlined,
      tag: 'WELCOME',
      title: 'Hello Care',
      subtitle: 'Smart appointment management for doctors and hospital staff',
      imagePath: 'assets/images/doctor1.png',
    ),
    _PageData(
      icon: Icons.calendar_month_outlined,
      tag: 'SCHEDULE',
      title: 'Manage Appointments',
      subtitle: 'View, update, and control your daily schedule in real time',
      imagePath: 'assets/images/doctor2.png',
    ),
    _PageData(
      icon: Icons.people_alt_outlined,
      tag: 'EFFICIENCY',
      title: 'Smarter & Faster Care',
      subtitle: 'Reduce waiting time and handle emergencies efficiently',
      imagePath: 'assets/images/doctor3.png',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Stack(
        children: [
          // ── Background glow orbs ──────────────────────────────
          Positioned(
            top: -60,
            right: -80,
            child: _GlowOrb(color: _teal.withOpacity(0.08), size: 280),
          ),
          Positioned(
            bottom: -80,
            left: -60,
            child: _GlowOrb(
                color: const Color(0xFF1D4ED8).withOpacity(0.05), size: 260),
          ),

          // ── Pages ─────────────────────────────────────────────
          PageView.builder(
            controller: pageController,
            itemCount: _pages.length,
            onPageChanged: controller.setPage,
            itemBuilder: (context, index) =>
                _buildPage(_pages[index]),
          ),

          // ── Bottom overlay: dots + button ─────────────────────
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding:
                  const EdgeInsets.fromLTRB(24, 28, 24, 44),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    _bg.withOpacity(0),
                    _bg.withOpacity(0.95),
                    _bg,
                  ],
                  stops: const [0, 0.3, 1],
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Dots
                  Obx(() => Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          _pages.length,
                          (i) => AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeOut,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: controller.currentPage.value == i ? 28 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: controller.currentPage.value == i
                                  ? _teal
                                  : _border,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      )),
                  const SizedBox(height: 24),
                  // Button
                  Obx(() => SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: () {
                            if (controller.currentPage.value ==
                                _pages.length - 1) {
                              controller.completeOnboarding();
                            } else {
                              pageController.nextPage(
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeInOut,
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _teal,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                controller.currentPage.value ==
                                        _pages.length - 1
                                    ? 'Get Started'
                                    : 'Next',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              if (controller.currentPage.value !=
                                  _pages.length - 1) ...[
                                const SizedBox(width: 8),
                                const Icon(Icons.arrow_forward_rounded,
                                    size: 18),
                              ],
                            ],
                          ),
                        ),
                      )),
                ],
              ),
            ),
          ),

          // ── Skip button (top right) ───────────────────────────
          Positioned(
            top: 52,
            right: 20,
            child: Obx(() => controller.currentPage.value < _pages.length - 1
                ? GestureDetector(
                    onTap: controller.completeOnboarding,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: _card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _border),
                      ),
                      child: const Text(
                        'Skip',
                        style: TextStyle(
                          color: _textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  )
                : const SizedBox.shrink()),
          ),
        ],
      ),
    );
  }

  Widget _buildPage(_PageData data) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 60, 24, 180),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // ── Illustration card ───────────────────────────────
            Container(
              width: double.infinity,
              height: 300,
              decoration: BoxDecoration(
                color: _card,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: _border),
                boxShadow: [
                  BoxShadow(
                    color: _teal.withOpacity(0.06),
                    blurRadius: 40,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Stack(
                  children: [
                    // Teal corner accent
                    Positioned(
                      top: 0,
                      left: 0,
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            colors: [
                              _teal.withOpacity(0.10),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Image or fallback icon
                    Center(
                      child: Image.asset(
                        data.imagePath,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        errorBuilder: (context, error, stackTrace) {
                          return Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 90,
                                height: 90,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _teal.withOpacity(0.10),
                                  border: Border.all(
                                      color: _teal.withOpacity(0.3), width: 1.5),
                                ),
                                child: Icon(data.icon,
                                    size: 40, color: _tealLight),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                data.tag,
                                style: const TextStyle(
                                  color: _teal,
                                  fontSize: 11,
                                  letterSpacing: 3,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 40),

            // ── Tag ────────────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(width: 16, height: 2, color: _teal),
                const SizedBox(width: 8),
                Text(
                  data.tag,
                  style: const TextStyle(
                    color: _teal,
                    fontSize: 11,
                    letterSpacing: 3,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 8),
                Container(width: 16, height: 2, color: _teal),
              ],
            ),

            const SizedBox(height: 14),

            // ── Title ──────────────────────────────────────────
            Text(
              data.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: _textPrimary,
                height: 1.2,
              ),
            ),

            const SizedBox(height: 12),

            // ── Subtitle ───────────────────────────────────────
            Text(
              data.subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                color: _textSecondary,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Data model ─────────────────────────────────────────────────
class _PageData {
  final IconData icon;
  final String tag;
  final String title;
  final String subtitle;
  final String imagePath;

  const _PageData({
    required this.icon,
    required this.tag,
    required this.title,
    required this.subtitle,
    required this.imagePath,
  });
}

// ── Decorative glow orb ────────────────────────────────────────
class _GlowOrb extends StatelessWidget {
  final Color color;
  final double size;
  const _GlowOrb({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, Colors.transparent],
        ),
      ),
    );
  }
}