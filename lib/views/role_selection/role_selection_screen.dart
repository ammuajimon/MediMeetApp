import 'package:flutter/material.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_instance/get_instance.dart';
import 'package:medimeet_app/viewmodels/role_selection_controller.dart';

class RoleSelectionScreen extends StatelessWidget {
  RoleSelectionScreen({Key? key}) : super(key: key);

  final RoleSelectionController controller = Get.put(RoleSelectionController());

  // ── Brand colors (Light Theme) ────────────────────────────────
  static const Color _bg = Color(0xFFFFFFFF);
  static const Color _card = Color(0xFFF6F8FA);
  static const Color _teal = Color(0xFF0EA5A0);
  static const Color _tealLight = Color(0xFF1ECEC8);
  static const Color _border = Color(0xFFD0D7DE);
  static const Color _textPrimary = Color(0xFF1A1F2E);
  static const Color _textSecondary = Color(0xFF6E7781);

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;

    return Scaffold(
      backgroundColor: _bg,
      body: Stack(
        children: [
          // ── Background glow orbs ──────────────────────────────
          Positioned(
            top: -80,
            right: -60,
            child: _GlowOrb(color: _teal.withOpacity(0.08), size: 260),
          ),
          Positioned(
            bottom: -100,
            left: -80,
            child: _GlowOrb(
                color: const Color(0xFF1D4ED8).withOpacity(0.05), size: 300),
          ),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: isTablet ? size.width * 0.2 : 24,
                  vertical: 32,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildLogo(),
                    SizedBox(height: size.height * 0.04),
                    _buildTitle(),
                    SizedBox(height: size.height * 0.01),
                    _buildSubtitle(),
                    SizedBox(height: size.height * 0.06),
                    _buildRoleCard(
                      context: context,
                      title: 'Doctor',
                      subtitle: 'Medical professional',
                      icon: Icons.medical_services_outlined,
                      accentColor: const Color(0xFF0EA5A0),
                      onTap: () => controller.selectRole('doctor'),
                    ),
                    SizedBox(height: size.height * 0.02),
                    _buildRoleCard(
                      context: context,
                      title: 'Patient',
                      subtitle: 'Healthcare seeker',
                      icon: Icons.person_outline_rounded,
                      accentColor: const Color(0xFF22C55E),
                      onTap: () => controller.selectRole('patient'),
                    ),
                    SizedBox(height: size.height * 0.02),
                    _buildRoleCard(
                      context: context,
                      title: 'Nurse',
                      subtitle: 'Care provider',
                      icon: Icons.local_hospital_outlined,
                      accentColor: const Color(0xFFEC4899),
                      onTap: () => controller.selectRole('nurse'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: _teal.withOpacity(0.5), width: 1.5),
            color: _teal.withOpacity(0.08),
          ),
          child: Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 10,
                  height: 30,
                  decoration: BoxDecoration(
                    color: _tealLight,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                Container(
                  width: 30,
                  height: 10,
                  decoration: BoxDecoration(
                    color: _tealLight,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'HOSPITAL',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: _textPrimary,
            letterSpacing: 4,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'M E D I M E E T',
          style: TextStyle(
            fontSize: 10,
            letterSpacing: 5,
            color: _teal,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildTitle() {
    return const Text(
      'Register As',
      style: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        color: _textPrimary,
      ),
    );
  }

  Widget _buildSubtitle() {
    return const Text(
      'Choose your role to continue',
      style: TextStyle(fontSize: 14, color: _textSecondary),
    );
  }

  Widget _buildRoleCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;

    return Container(
      width: double.infinity,
      constraints: BoxConstraints(maxWidth: isTablet ? 400 : double.infinity),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: accentColor.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          splashColor: accentColor.withOpacity(0.08),
          highlightColor: accentColor.withOpacity(0.04),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
            child: Row(
              children: [
                // Icon container
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: accentColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: accentColor.withOpacity(0.25)),
                  ),
                  child: Icon(icon, color: accentColor, size: 26),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: _textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 13,
                          color: _textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: accentColor.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: accentColor,
                    size: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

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