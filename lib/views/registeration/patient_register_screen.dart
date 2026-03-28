import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:medimeet_app/viewmodels/patient_registeration_controller.dart';

// ✅ FIX: Changed to StatefulWidget so the controller is retrieved once and
//         held for the lifetime of this widget. A StatelessWidget can be
//         rebuilt after the controller has already been cleaned up, which
//         triggers the "TextEditingController used after disposed" crash.
class PatientRegistrationScreen extends StatefulWidget {
  const PatientRegistrationScreen({Key? key}) : super(key: key);

  @override
  State<PatientRegistrationScreen> createState() =>
      _PatientRegistrationScreenState();
}

class _PatientRegistrationScreenState
    extends State<PatientRegistrationScreen> {
  // ✅ FIX: Controller is fetched once in initState and stored as a field.
  //         This prevents the widget from trying to access a disposed
  //         controller during a late rebuild triggered by navigation.
  late final PatientRegistrationController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.put(PatientRegistrationController());
  }

  // ── Brand colors (Light Theme) ────────────────────────────────
  static const Color _bg            = Color(0xFFFFFFFF);
  static const Color _card          = Color(0xFFF6F8FA);
  static const Color _teal          = Color(0xFF0EA5A0);
  static const Color _border        = Color(0xFFD0D7DE);
  static const Color _fieldBg       = Color(0xFFFFFFFF);
  static const Color _textPrimary   = Color(0xFF1A1F2E);
  static const Color _textSecondary = Color(0xFF6E7781);
  static const Color _textLabel     = Color(0xFF57606A);
  static const Color _patientAccent = Color(0xFF22C55E);

  @override
  Widget build(BuildContext context) {
    final size     = MediaQuery.of(context).size;
    final isTablet = size.width > 600;

    return Scaffold(
      backgroundColor: _bg,
      body: Stack(
        children: [
          Positioned(
            top: -60,
            right: -80,
            child: _GlowOrb(
                color: _patientAccent.withOpacity(0.06), size: 240),
          ),
          Positioned(
            bottom: -80,
            left: -60,
            child:
                _GlowOrb(color: _teal.withOpacity(0.05), size: 220),
          ),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal:
                            isTablet ? size.width * 0.2 : 16,
                        vertical: 16,
                      ),
                      child:
                          _buildRegistrationCard(context, isTablet),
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

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _border),
            ),
            child: IconButton(
              icon: const Icon(Icons.arrow_back_rounded,
                  color: _textPrimary),
              onPressed: () => Get.back(),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _patientAccent.withOpacity(0.10),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: _patientAccent.withOpacity(0.3)),
            ),
            child: const Icon(
              Icons.person_outline_rounded,
              color: _patientAccent,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Patient Registration',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: _textPrimary,
                ),
              ),
              Text(
                'Create your patient account',
                style:
                    TextStyle(fontSize: 12, color: _textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRegistrationCard(
      BuildContext context, bool isTablet) {
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(
          maxWidth: isTablet ? 500 : double.infinity),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('PERSONAL INFORMATION'),
          const SizedBox(height: 14),
          _buildTextField(
            'Full Name',
            controller.fullNameController,
            'John Doe',
          ),
          const SizedBox(height: 16),
          _buildTextField(
            'Email',
            controller.emailController,
            'johndoe@example.com',
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 16),
          _buildTextField(
            'Password',
            controller.passwordController,
            'Create a secure password',
            isPassword: true,
          ),
          const SizedBox(height: 16),
          _buildAgeGenderRow(context),
          const SizedBox(height: 16),
          _buildTextField(
            'Phone Number',
            controller.phoneController,
            '+1 (555) 123-4567',
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 32),
          _buildRegisterButton(),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Row(
      children: [
        Container(width: 16, height: 2, color: _patientAccent),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: _patientAccent,
            letterSpacing: 2,
          ),
        ),
      ],
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController textController,
    String hint, {
    bool isPassword = false,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: _textLabel,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: _fieldBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _border),
          ),
          // ✅ FIX: Renamed parameter to `textController` to avoid
          //         shadowing the class-level `controller` field.
          child: TextField(
            controller: textController,
            obscureText: isPassword,
            keyboardType: keyboardType,
            style: const TextStyle(
                fontSize: 14, color: _textPrimary),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(
                  color: _textSecondary, fontSize: 14),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAgeGenderRow(BuildContext context) {
    final size = MediaQuery.of(context).size;
    if (size.width < 400) {
      return Column(
        children: [
          _buildTextField(
            'Age',
            controller.ageController,
            '25',
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 16),
          _buildGenderDropdown(),
        ],
      );
    }
    return Row(
      children: [
        Expanded(
          child: _buildTextField(
            'Age',
            controller.ageController,
            '25',
            keyboardType: TextInputType.number,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(child: _buildGenderDropdown()),
      ],
    );
  }

  Widget _buildGenderDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Gender',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: _textLabel,
          ),
        ),
        const SizedBox(height: 8),
        Obx(() => Container(
              decoration: BoxDecoration(
                color: _fieldBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _border),
              ),
              padding:
                  const EdgeInsets.symmetric(horizontal: 16),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: controller.selectedGender.value,
                  isExpanded: true,
                  dropdownColor: Colors.white,
                  icon: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: _textSecondary),
                  style: const TextStyle(
                      fontSize: 14, color: _textPrimary),
                  items: controller.genderOptions
                      .map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value,
                          style: const TextStyle(
                              color: _textPrimary)),
                    );
                  }).toList(),
                  onChanged: (String? newValue) {
                    if (newValue != null) {
                      controller.setGender(newValue);
                    }
                  },
                ),
              ),
            )),
      ],
    );
  }

  Widget _buildRegisterButton() {
    return Obx(() => SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: controller.isLoading.value
                ? null
                : controller.register,
            style: ElevatedButton.styleFrom(
              backgroundColor: _teal,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
              disabledBackgroundColor:
                  _teal.withOpacity(0.4),
            ),
            child: controller.isLoading.value
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                          Colors.white),
                    ),
                  )
                : const Text(
                    'COMPLETE REGISTRATION',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
          ),
        ));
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