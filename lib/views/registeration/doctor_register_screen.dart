import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:medimeet_app/viewmodels/doctor_registeration_controllers.dart';

class DoctorRegistrationScreen extends StatefulWidget {
  const DoctorRegistrationScreen({Key? key}) : super(key: key);

  @override
  State<DoctorRegistrationScreen> createState() =>
      _DoctorRegistrationScreenState();
}

class _DoctorRegistrationScreenState extends State<DoctorRegistrationScreen> {
  late final DoctorRegistrationController controller;

  late final TextEditingController _fullNameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _passwordCtrl;
  late final TextEditingController _licenseCtrl;
  late final TextEditingController _hospitalCtrl;
  late final TextEditingController _consultationFeeCtrl;
  late final TextEditingController _slotDurationCtrl;
  late final TextEditingController _qualificationCtrl;

  // ── Brand colors ──────────────────────────────────────────
  static const Color _bg            = Color(0xFFFFFFFF);
  static const Color _card          = Color(0xFFF6F8FA);
  static const Color _teal          = Color(0xFF0EA5A0);
  static const Color _border        = Color(0xFFD0D7DE);
  static const Color _fieldBg       = Color(0xFFFFFFFF);
  static const Color _textPrimary   = Color(0xFF1A1F2E);
  static const Color _textSecondary = Color(0xFF6E7781);
  static const Color _textLabel     = Color(0xFF57606A);

  final List<String> _specializations = [
    'Allergist / Immunologist', 'Anesthesiologist', 'Cardiologist',
    'Cardiothoracic Surgeon', 'Colorectal Surgeon', 'Dentist',
    'Dermatologist', 'Diabetologist', 'Emergency Medicine Physician',
    'Endocrinologist', 'Family Medicine Physician', 'Gastroenterologist',
    'General Practitioner', 'General Surgeon', 'Geriatrician',
    'Gynecologist', 'Hematologist', 'Hepatologist',
    'Infectious Disease Specialist', 'Internal Medicine Physician',
    'Interventional Radiologist', 'Nephrologist', 'Neurologist',
    'Neurosurgeon', 'Obstetrician', 'Oncologist', 'Ophthalmologist',
    'Oral & Maxillofacial Surgeon', 'Orthopedic Surgeon',
    'Otolaryngologist (ENT)', 'Palliative Care Specialist', 'Pathologist',
    'Pediatric Cardiologist', 'Pediatric Neurologist', 'Pediatric Surgeon',
    'Pediatrician', 'Physiatrist', 'Plastic & Reconstructive Surgeon',
    'Podiatrist', 'Psychiatrist', 'Pulmonologist', 'Radiologist',
    'Rheumatologist', 'Sleep Medicine Specialist', 'Sports Medicine Physician',
    'Thoracic Surgeon', 'Transplant Surgeon', 'Urologist', 'Vascular Surgeon',
  ];

 @override
void initState() {
  super.initState();
  Get.delete<DoctorRegistrationController>(force: true);
  controller = Get.put(DoctorRegistrationController());

  _fullNameCtrl        = TextEditingController();
  _emailCtrl           = TextEditingController();
  _passwordCtrl        = TextEditingController();
  _licenseCtrl         = TextEditingController();
  _hospitalCtrl        = TextEditingController();
  _consultationFeeCtrl = TextEditingController();
  _slotDurationCtrl    = TextEditingController();
  _qualificationCtrl   = TextEditingController(); // ← NEW

  controller.fullNameController         = _fullNameCtrl;
  controller.emailController            = _emailCtrl;
  controller.passwordController         = _passwordCtrl;
  controller.licenseNumberController    = _licenseCtrl;
  controller.hospitalController         = _hospitalCtrl;
  controller.consultationFeeController  = _consultationFeeCtrl;
  controller.slotDurationController     = _slotDurationCtrl;
  controller.qualificationController    = _qualificationCtrl; // ← NEW
}

 @override
void dispose() {
  _fullNameCtrl.dispose();
  _emailCtrl.dispose();
  _passwordCtrl.dispose();
  _licenseCtrl.dispose();
  _hospitalCtrl.dispose();
  _consultationFeeCtrl.dispose();
  _slotDurationCtrl.dispose();
  _qualificationCtrl.dispose(); // ← NEW
  super.dispose();
}
  // ─────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final size     = MediaQuery.of(context).size;
    final isTablet = size.width > 600;

    return Scaffold(
      backgroundColor: _bg,
      // ── FIX: Use Stack only for the glow orb decoration.
      // The hospital picker overlay is shown as a full-screen
      // dialog using Get.dialog() from the controller, OR
      // placed as a child of the scaffold using Obx at the TOP
      // level inside the body with a proper structure.
      body: Obx(() {
        // Show hospital picker overlay on top of everything
        if (controller.showHospitalPicker.value) {
          return _HospitalPickerOverlay(controller: controller);
        }
        return Stack(
          children: [
            Positioned(
              top: -60, right: -80,
              child: _GlowOrb(color: _teal.withOpacity(0.06), size: 240),
            ),
            SafeArea(
              child: SingleChildScrollView(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isTablet ? size.width * 0.15 : 16,
                    vertical:   16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeader(),
                      const SizedBox(height: 20),
                      _buildRegistrationCard(context, isTablet),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildHeader() {
    return Row(children: [
      Container(
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _border),
        ),
        child: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: _textPrimary),
          onPressed: () => Get.back(),
        ),
      ),
      const SizedBox(width: 12),
      Container(
        width: 44, height: 44,
        decoration: BoxDecoration(
          color: _teal.withOpacity(0.10),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _teal.withOpacity(0.3)),
        ),
        child: const Icon(Icons.medical_services_outlined,
            color: _teal, size: 22),
      ),
      const SizedBox(width: 12),
      const Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Doctor Registration',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700,
                    color: _textPrimary)),
            Text('Join our network of healthcare professionals',
                style: TextStyle(fontSize: 12, color: _textSecondary),
                overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    ]);
  }

  Widget _buildRegistrationCard(BuildContext context, bool isTablet) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05),
              blurRadius: 24, offset: const Offset(0, 8)),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Profile photo
          _buildSectionTitle('PROFILE PHOTO'),
          const SizedBox(height: 14),
          _buildProfileImagePicker(),
          const SizedBox(height: 22),

          // Basic info
          _buildSectionTitle('BASIC INFORMATION'),
          const SizedBox(height: 14),
          _buildResponsiveRow(context,
            _buildTextField('Full Name', _fullNameCtrl, 'Dr. John Smith'),
            _buildTextField('Email', _emailCtrl, 'doctor@hospital.com',
                keyboardType: TextInputType.emailAddress),
          ),
          const SizedBox(height: 14),
          _buildTextField('Password', _passwordCtrl,
              'Create a secure password', isPassword: true),
          const SizedBox(height: 22),

          // Professional info
          _buildSectionTitle('PROFESSIONAL INFORMATION'),
          const SizedBox(height: 14),
          _buildResponsiveRow(context,
            _buildSpecializationDropdown(),
            _buildTextField('Medical License Number', _licenseCtrl,
                'MED-12345'),
          ),
          const SizedBox(height: 14),
          _buildTextField(
  'Qualification',
  _qualificationCtrl,
  'e.g. MBBS, MD, MS, DNB…',
),          const SizedBox(height: 14),

          // Hospital picker
          _buildHospitalPickerField(),

          // Consultation fee
          const SizedBox(height: 22),
          _buildSectionTitle('CONSULTATION FEE'),
          const SizedBox(height: 14),
          _buildTextField(
            'Consultation Fee (₹)',
            _consultationFeeCtrl,
            'e.g. 300  (enter 0 for free consultation)',
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF0EA5A0).withOpacity(0.06),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _teal.withOpacity(0.25)),
            ),
            child: const Row(children: [
              Icon(Icons.info_outline, size: 14, color: _teal),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Patients will pay 50% advance when booking. '
                  'Remaining 50% is collected at the clinic.',
                  style: TextStyle(fontSize: 11, color: _teal),
                ),
              ),
            ]),
          ),

          // Availability
          const SizedBox(height: 22),
          _buildSectionTitle('AVAILABILITY'),
          const SizedBox(height: 14),
          _buildWorkingDays(),
          const SizedBox(height: 14),
          _buildTimeAndDuration(context),
          const SizedBox(height: 28),
          _buildRegisterButton(),
        ],
      ),
    );
  }

  // ── Hospital picker field ─────────────────────────────────
  Widget _buildHospitalPickerField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Hospital / Clinic',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500,
                color: _textLabel)),
        const SizedBox(height: 6),
        Obx(() {
          final selected    = controller.selectedHospitalName.value;
          final district    = controller.selectedDistrict.value;
          final hasSelection = selected.isNotEmpty;
          return GestureDetector(
            onTap: controller.openHospitalPicker,
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: _fieldBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: hasSelection ? _teal.withOpacity(0.5) : _border,
                  width: hasSelection ? 1.5 : 1.0,
                ),
              ),
              child: Row(children: [
                Icon(
                  hasSelection
                      ? Icons.local_hospital_rounded
                      : Icons.search_rounded,
                  size: 16,
                  color: hasSelection ? _teal : _textSecondary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: hasSelection
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(selected,
                                style: const TextStyle(fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: _textPrimary),
                                overflow: TextOverflow.ellipsis),
                            if (district.isNotEmpty)
                              Text(district,
                                  style: const TextStyle(
                                      fontSize: 11, color: _textSecondary)),
                          ],
                        )
                      : const Text(
                          'Select your hospital from Kerala directory',
                          style: TextStyle(
                              fontSize: 13, color: _textSecondary)),
                ),
                if (hasSelection)
                  GestureDetector(
                    onTap: () {
                      controller.selectedHospitalName.value = '';
                      controller.selectedDistrict.value     = '';
                      controller.hospitalController.text    = '';
                    },
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(Icons.close_rounded,
                          size: 16, color: _textSecondary),
                    ),
                  )
                else
                  const Icon(Icons.keyboard_arrow_down_rounded,
                      size: 18, color: _textSecondary),
              ]),
            ),
          );
        }),
      ],
    );
  }

  // ── Profile image picker ──────────────────────────────────
  Widget _buildProfileImagePicker() {
    return Obx(() {
      final isUploading = controller.isUploadingImage.value;
      final imageFile   = controller.selectedImageFile.value;
      final uploadedUrl = controller.profileImageUrl.value;

      return Row(children: [
        GestureDetector(
          onTap: isUploading ? null : controller.pickAndUploadImage,
          child: Stack(children: [
            Container(
              width: 88, height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _teal.withOpacity(0.08),
                border: Border.all(
                  color: uploadedUrl.isNotEmpty ? _teal : _border,
                  width: uploadedUrl.isNotEmpty ? 2.5 : 1.5,
                ),
              ),
              child: ClipOval(
                child: isUploading
                    ? const Center(
                        child: SizedBox(width: 28, height: 28,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              valueColor: AlwaysStoppedAnimation<Color>(_teal)),
                        ))
                    : imageFile != null
                        ? Image.file(imageFile,
                            fit: BoxFit.cover, width: 88, height: 88)
                        : uploadedUrl.isNotEmpty
                            ? Image.network(uploadedUrl,
                                fit: BoxFit.cover, width: 88, height: 88)
                            : const Icon(Icons.person_rounded,
                                size: 40, color: _teal),
              ),
            ),
            if (!isUploading)
              Positioned(
                bottom: 0, right: 0,
                child: Container(
                  width: 26, height: 26,
                  decoration: BoxDecoration(
                    color: _teal, shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(Icons.camera_alt_rounded,
                      size: 13, color: Colors.white),
                ),
              ),
          ]),
        ),
        const SizedBox(width: 16),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Profile Photo',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600,
                    color: _textPrimary)),
            const SizedBox(height: 4),
            Text(
              uploadedUrl.isNotEmpty
                  ? '✅ Photo uploaded successfully'
                  : isUploading
                      ? 'Uploading to Cloudinary…'
                      : 'Tap the avatar to pick a photo.\nJPG, PNG — max 5 MB',
              style: TextStyle(fontSize: 12,
                  color: uploadedUrl.isNotEmpty
                      ? const Color(0xFF10B981) : _textSecondary,
                  height: 1.4),
            ),
            const SizedBox(height: 8),
            if (!isUploading && uploadedUrl.isEmpty)
              GestureDetector(
                onTap: controller.pickAndUploadImage,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: _teal.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _teal.withOpacity(0.3)),
                  ),
                  child: const Text('Choose Photo',
                      style: TextStyle(fontSize: 12,
                          fontWeight: FontWeight.w600, color: _teal)),
                ),
              ),
            if (uploadedUrl.isNotEmpty)
              GestureDetector(
                onTap: controller.clearImage,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444).withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: const Color(0xFFEF4444).withOpacity(0.3)),
                  ),
                  child: const Text('Remove Photo',
                      style: TextStyle(fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFEF4444))),
                ),
              ),
          ],
        )),
      ]);
    });
  }

  Widget _buildResponsiveRow(BuildContext context, Widget left, Widget right) {
    if (MediaQuery.of(context).size.width < 420) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [left, const SizedBox(height: 14), right]);
    }
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(child: left),
      const SizedBox(width: 12),
      Expanded(child: right),
    ]);
  }

  Widget _buildSectionTitle(String title) {
    return Row(children: [
      Container(width: 16, height: 2, color: _teal),
      const SizedBox(width: 8),
      Text(title, style: const TextStyle(fontSize: 11,
          fontWeight: FontWeight.w700, color: _teal, letterSpacing: 2)),
    ]);
  }

  Widget _buildSpecializationDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Specialization',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500,
                color: _textLabel)),
        const SizedBox(height: 6),
        // FIX: Obx only wraps the dropdown value — not the static items list
        Obx(() {
          final currentValue = controller.selectedSpecialization.value.isEmpty
              ? null
              : controller.selectedSpecialization.value;
          return Container(
            decoration: BoxDecoration(
              color: _fieldBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _border),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                isExpanded:    true,
                dropdownColor: Colors.white,
                value:         currentValue,
                hint: const Text('Select Specialization',
                    style: TextStyle(color: _textSecondary, fontSize: 13)),
                icon: const Icon(Icons.keyboard_arrow_down_rounded,
                    color: _textSecondary, size: 20),
                style: const TextStyle(fontSize: 14, color: _textPrimary),
                borderRadius: BorderRadius.circular(10),
                items: _specializations.map((String s) =>
                    DropdownMenuItem<String>(
                      value: s,
                      child: Text(s, style: const TextStyle(
                          fontSize: 13, color: _textPrimary)),
                    )).toList(),
                onChanged: (String? value) {
                  if (value != null) {
                    controller.selectedSpecialization.value = value;
                    controller.specializationController.text = value;
                  }
                },
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildTextField(String label, TextEditingController textController,
      String hint,
      {bool isPassword = false,
       TextInputType keyboardType = TextInputType.text}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: const TextStyle(fontSize: 13,
            fontWeight: FontWeight.w500, color: _textLabel)),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(color: _fieldBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _border)),
          child: TextField(
            controller:   textController,
            obscureText:  isPassword,
            keyboardType: keyboardType,
            style: const TextStyle(fontSize: 14, color: _textPrimary),
            decoration: InputDecoration(
              hintText:       hint,
              hintStyle:      const TextStyle(
                  color: _textSecondary, fontSize: 13),
              border:         InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 12),
            ),
          ),
        ),
      ],
    );
  }

  // FIX: _buildWorkingDays — Obx only reads selectedWorkingDays (observable).
  // controller.workingDays is a plain List so it must NOT be read inside Obx.
  Widget _buildWorkingDays() {
    final days = controller.workingDays; // read OUTSIDE Obx — plain list
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Working Days', style: TextStyle(fontSize: 13,
            fontWeight: FontWeight.w500, color: _textLabel)),
        const SizedBox(height: 10),
        Obx(() {
          // Only selectedWorkingDays is observed here
          final selected = controller.selectedWorkingDays.toList();
          return Wrap(
            spacing: 8, runSpacing: 8,
            children: days.map((day) {
              final isSelected = selected.contains(day);
              return GestureDetector(
                onTap: () => controller.toggleWorkingDay(day),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 46, height: 46,
                  decoration: BoxDecoration(
                    color: isSelected ? _teal : _fieldBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: isSelected ? _teal : _border),
                  ),
                  child: Center(
                    child: Text(day,
                        style: TextStyle(fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? Colors.white : _textSecondary)),
                  ),
                ),
              );
            }).toList(),
          );
        }),
      ],
    );
  }

  Widget _buildTimeAndDuration(BuildContext context) {
    return Row(children: [
      Expanded(child: _buildTimeField(context, 'From', true)),
      const SizedBox(width: 10),
      Expanded(child: _buildTimeField(context, 'To', false)),
      const SizedBox(width: 10),
      Expanded(child: _buildTextField('Slot (min)', _slotDurationCtrl, '10',
          keyboardType: TextInputType.number)),
    ]);
  }

  Widget _buildTimeField(BuildContext context, String label, bool isFrom) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: const TextStyle(fontSize: 13,
            fontWeight: FontWeight.w500, color: _textLabel)),
        const SizedBox(height: 6),
        Obx(() {
          final timeStr = isFrom
              ? controller.fromTime.value
              : controller.toTime.value;
          return GestureDetector(
            onTap: () => controller.selectTime(context, isFrom),
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 12),
              decoration: BoxDecoration(color: _fieldBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _border)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(timeStr,
                      style: const TextStyle(
                          fontSize: 13, color: _textPrimary)),
                  const Icon(Icons.access_time_rounded,
                      size: 16, color: _textSecondary),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildRegisterButton() {
    return Obx(() => SizedBox(
      width: double.infinity, height: 52,
      child: ElevatedButton(
        onPressed: controller.isLoading.value ? null : controller.register,
        style: ElevatedButton.styleFrom(
          backgroundColor: _teal,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
          elevation: 0,
          disabledBackgroundColor: _teal.withOpacity(0.4),
        ),
        child: controller.isLoading.value
            ? const SizedBox(height: 20, width: 20,
                child: CircularProgressIndicator(strokeWidth: 2,
                    valueColor:
                        AlwaysStoppedAnimation<Color>(Colors.white)))
            : const Text('COMPLETE REGISTRATION',
                style: TextStyle(fontSize: 14,
                    fontWeight: FontWeight.w700, letterSpacing: 0.5)),
      ),
    ));
  }
}

// ═════════════════════════════════════════════════════════════
// HOSPITAL PICKER OVERLAY
// ═════════════════════════════════════════════════════════════
class _HospitalPickerOverlay extends StatelessWidget {
  const _HospitalPickerOverlay({required this.controller});
  final DoctorRegistrationController controller;

  static const Color _bg     = Color(0xFFFFFFFF);
  static const Color _card   = Color(0xFFF6F8FA);
  static const Color _teal   = Color(0xFF0EA5A0);
  static const Color _border = Color(0xFFD0D7DE);
  static const Color _textP  = Color(0xFF1A1F2E);
  static const Color _textS  = Color(0xFF6E7781);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withOpacity(0.4),
      // FIX: Use a Column that fills the screen properly so no overflow
      child: SafeArea(
        child: Column(children: [
          // ── Header ────────────────────────────────────────
          Container(
            color: _bg,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Row(children: [
              GestureDetector(
                onTap: controller.closeHospitalPicker,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _card,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _border),
                  ),
                  child: const Icon(Icons.close_rounded, color: _textP, size: 18),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text('Select Your Hospital',
                      style: TextStyle(fontSize: 16,
                          fontWeight: FontWeight.w700, color: _textP)),
                  Text('Kerala hospital directory — 890 hospitals',
                      style: TextStyle(fontSize: 11, color: _textS)),
                ]),
              ),
            ]),
          ),

          // ── Search bar ────────────────────────────────────
          Container(
            color: _bg,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Container(
              decoration: BoxDecoration(
                color: _card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _border),
              ),
              child: TextField(
                autofocus: true,
                onChanged: (v) => controller.hospitalSearchQuery.value = v,
                style: const TextStyle(color: _textP, fontSize: 14),
                decoration: const InputDecoration(
                  hintText:   'Search hospital name…',
                  hintStyle:  TextStyle(color: _textS, fontSize: 14),
                  prefixIcon: Icon(Icons.search_rounded, color: _textS, size: 20),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                ),
              ),
            ),
          ),

          // ── District filter chips ─────────────────────────
          Container(
            color: _bg,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            // FIX: Obx only reads districtFilter (observable).
            // districtList is a plain list — read outside Obx.
            child: SizedBox(
              height: 32,
              child: Obx(() {
                final currentFilter = controller.districtFilter.value;
                return ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: controller.districtList.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final d   = controller.districtList[i];
                    final sel = currentFilter == d;
                    return GestureDetector(
                      onTap: () => controller.districtFilter.value = d,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: sel ? _teal : _bg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: sel ? _teal : _border),
                        ),
                        child: Text(d,
                            style: TextStyle(fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: sel ? Colors.white : _textS)),
                      ),
                    );
                  },
                );
              }),
            ),
          ),

          Container(height: 1, color: _border),

          // ── Hospital list ─────────────────────────────────
          Expanded(
            child: Container(
              color: _bg,
              child: Obx(() {
                final hospitals = controller.filteredHospitals;
                if (hospitals.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off_rounded,
                            size: 48, color: Color(0xFFD0D7DE)),
                        SizedBox(height: 12),
                        Text('No hospitals found',
                            style: TextStyle(fontSize: 14, color: _textS)),
                      ],
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  itemCount: hospitals.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final h = hospitals[i];
                    return GestureDetector(
                      onTap: () => controller.selectHospital(h),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _card,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _border),
                        ),
                        child: Row(children: [
                          Container(
                            width: 40, height: 40,
                            decoration: BoxDecoration(
                              color: _teal.withOpacity(0.10),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color: _teal.withOpacity(0.2)),
                            ),
                            child: const Icon(Icons.local_hospital_rounded,
                                color: _teal, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(h.name,
                                  style: const TextStyle(fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: _textP),
                                  overflow: TextOverflow.ellipsis),
                              const SizedBox(height: 3),
                              Row(children: [
                                const Icon(Icons.location_on_rounded,
                                    size: 11, color: _textS),
                                const SizedBox(width: 3),
                                Expanded(child: Text(
                                  h.district +
                                      (h.address.isNotEmpty
                                          ? ' • ${h.address}' : ''),
                                  style: const TextStyle(
                                      fontSize: 11, color: _textS),
                                  overflow: TextOverflow.ellipsis,
                                )),
                              ]),
                              if (h.pincode.isNotEmpty && h.pincode != '0')
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text('PIN: ${h.pincode}',
                                      style: const TextStyle(
                                          fontSize: 10,
                                          color: Color(0xFF94A3B8))),
                                ),
                            ],
                          )),
                          const Icon(Icons.chevron_right_rounded,
                              color: _textS, size: 18),
                        ]),
                      ),
                    );
                  },
                );
              }),
            ),
          ),
        ]),
      ),
    );
  }
}

// ── Glow orb decoration ───────────────────────────────────────
class _GlowOrb extends StatelessWidget {
  final Color color;
  final double size;
  const _GlowOrb({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        shape:    BoxShape.circle,
        gradient: RadialGradient(colors: [color, Colors.transparent]),
      ),
    );
  }
}