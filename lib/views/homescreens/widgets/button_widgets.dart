import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:medimeet_app/viewmodels/dashboard_models/logout_controller.dart';

// ─────────────────────────────────────────────────────────────
// LogoutButton — drop this anywhere you need a logout button
//
// Usage examples:
//
//   1. In an AppBar action:
//      actions: [ LogoutButton() ]
//
//   2. As an icon only (e.g. top-right of a dashboard header):
//      LogoutButton(showLabel: false)
//
//   3. As a full-width button in a drawer or profile page:
//      LogoutButton(fullWidth: true)
// ─────────────────────────────────────────────────────────────

class LogoutButton extends StatelessWidget {
  final bool showLabel;
  final bool fullWidth;

  const LogoutButton({
    Key? key,
    this.showLabel = true,
    this.fullWidth = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Use Get.find if already put, otherwise put it fresh
    final LogoutController controller = Get.isRegistered<LogoutController>()
        ? Get.find<LogoutController>()
        : Get.put(LogoutController());

    if (fullWidth) {
      return _buildFullWidthButton(controller);
    }

    if (!showLabel) {
      return _buildIconButton(controller);
    }

    return _buildTextIconButton(controller);
  }

  // ── Icon only (for AppBar) ────────────────────────────────
  Widget _buildIconButton(LogoutController controller) {
    return IconButton(
      tooltip: 'Logout',
      onPressed: controller.confirmLogout,
      icon: const Icon(
        Icons.logout_rounded,
        color: Color(0xFFEF4444),
        size: 22,
      ),
    );
  }

  // ── Icon + Label (default) ────────────────────────────────
  Widget _buildTextIconButton(LogoutController controller) {
    return TextButton.icon(
      onPressed: controller.confirmLogout,
      icon: const Icon(
        Icons.logout_rounded,
        color: Color(0xFFEF4444),
        size: 18,
      ),
      label: const Text(
        'Logout',
        style: TextStyle(
          color: Color(0xFFEF4444),
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: Color(0xFFFEE2E2)),
        ),
        backgroundColor: const Color(0xFFFEF2F2),
      ),
    );
  }

  // ── Full width (for drawer / profile page) ────────────────
  Widget _buildFullWidthButton(LogoutController controller) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: controller.confirmLogout,
        icon: const Icon(Icons.logout_rounded, size: 20),
        label: const Text(
          'Logout',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFEF4444),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
      ),
    );
  }
}