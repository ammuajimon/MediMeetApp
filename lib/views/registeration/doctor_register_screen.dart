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
    _qualificationCtrl   = TextEditingController();

    controller.fullNameController        = _fullNameCtrl;
    controller.emailController           = _emailCtrl;
    controller.passwordController        = _passwordCtrl;
    controller.licenseNumberController   = _licenseCtrl;
    controller.hospitalController        = _hospitalCtrl;
    controller.consultationFeeController = _consultationFeeCtrl;
    controller.slotDurationController    = _slotDurationCtrl;
    controller.qualificationController   = _qualificationCtrl;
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
    _qualificationCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size     = MediaQuery.of(context).size;
    final isTablet = size.width > 600;

    return Scaffold(
      backgroundColor: _bg,
      body: Obx(() {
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
          _buildSectionTitle('PROFILE PHOTO'),
          const SizedBox(height: 14),
          _buildProfileImagePicker(),
          const SizedBox(height: 22),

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

          _buildSectionTitle('PROFESSIONAL INFORMATION'),
          const SizedBox(height: 14),
          _buildResponsiveRow(context,
            _buildSpecializationDropdown(),
            _buildTextField('Medical License Number', _licenseCtrl, 'MED-12345'),
          ),
          const SizedBox(height: 14),
          _buildTextField('Qualification', _qualificationCtrl,
              'e.g. MBBS, MD, MS, DNB…'),
          const SizedBox(height: 14),
          _buildHospitalPickerField(),

          const SizedBox(height: 22),
          _buildSectionTitle('CONSULTATION FEE'),
          const SizedBox(height: 14),
          _buildTextField(
            'Consultation Fee (₹)', _consultationFeeCtrl,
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
          final selected     = controller.selectedHospitalName.value;
          final district     = controller.selectedDistrict.value;
          final hasSelection = selected.isNotEmpty;
          final isLoading    = controller.isLoadingHospitals.value;
          final hasError     = controller.hospitalLoadError.value.isNotEmpty;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: isLoading ? null : controller.openHospitalPicker,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: _fieldBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: hasError
                          ? const Color(0xFFEF4444).withOpacity(0.5)
                          : hasSelection
                              ? _teal.withOpacity(0.5)
                              : _border,
                      width: hasSelection ? 1.5 : 1.0,
                    ),
                  ),
                  child: Row(children: [
                    isLoading
                        ? const SizedBox(
                            width: 16, height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(_teal)),
                          )
                        : Icon(
                            hasError
                                ? Icons.error_outline_rounded
                                : hasSelection
                                    ? Icons.local_hospital_rounded
                                    : Icons.search_rounded,
                            size: 16,
                            color: hasError
                                ? const Color(0xFFEF4444)
                                : hasSelection
                                    ? _teal
                                    : _textSecondary,
                          ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: isLoading
                          ? const Text('Loading registered hospitals…',
                              style: TextStyle(
                                  fontSize: 13, color: _textSecondary))
                          : hasSelection
                              ? Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(selected,
                                        style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: _textPrimary),
                                        overflow: TextOverflow.ellipsis),
                                    if (district.isNotEmpty)
                                      Text(district,
                                          style: const TextStyle(
                                              fontSize: 11,
                                              color: _textSecondary)),
                                  ],
                                )
                              : Text(
                                  hasError
                                      ? 'Tap to retry loading hospitals'
                                      : 'Select your registered hospital',
                                  style: TextStyle(
                                      fontSize: 13,
                                      color: hasError
                                          ? const Color(0xFFEF4444)
                                          : _textSecondary),
                                ),
                    ),
                    if (!isLoading && hasSelection)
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
                    else if (!isLoading && hasError)
                      GestureDetector(
                        onTap: controller.retryLoadHospitals,
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(Icons.refresh_rounded,
                              size: 16, color: _teal),
                        ),
                      )
                    else if (!isLoading)
                      const Icon(Icons.keyboard_arrow_down_rounded,
                          size: 18, color: _textSecondary),
                  ]),
                ),
              ),

              // Error hint below the field
              if (hasError && !isLoading)
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 4),
                  child: Text(
                    controller.hospitalLoadError.value,
                    style: const TextStyle(
                        fontSize: 11, color: Color(0xFFEF4444)),
                  ),
                ),
            ],
          );
        }),
      ],
    );
  }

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
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(_teal)),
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

  Widget _buildWorkingDays() {
    final days = controller.workingDays;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Working Days', style: TextStyle(fontSize: 13,
            fontWeight: FontWeight.w500, color: _textLabel)),
        const SizedBox(height: 10),
        Obx(() {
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
                  child: const Icon(Icons.close_rounded,
                      color: _textP, size: 18),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Obx(() => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Select Your Hospital',
                        style: TextStyle(fontSize: 16,
                            fontWeight: FontWeight.w700, color: _textP)),
                    Text(
                      controller.isLoadingHospitals.value
                          ? 'Loading…'
                          : '${controller.registeredHospitals.length} registered hospital(s)',
                      style: const TextStyle(fontSize: 11, color: _textS),
                    ),
                  ],
                )),
              ),
              // Retry button in header
              Obx(() {
                if (controller.isLoadingHospitals.value) {
                  return const SizedBox(
                    width: 20, height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(_teal)),
                  );
                }
                if (controller.hospitalLoadError.value.isNotEmpty ||
                    controller.registeredHospitals.isEmpty) {
                  return GestureDetector(
                    onTap: controller.retryLoadHospitals,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _teal.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: _teal.withOpacity(0.3)),
                      ),
                      child: const Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.refresh_rounded, size: 14, color: _teal),
                        SizedBox(width: 4),
                        Text('Retry', style: TextStyle(
                            fontSize: 12, color: _teal,
                            fontWeight: FontWeight.w600)),
                      ]),
                    ),
                  );
                }
                return const SizedBox.shrink();
              }),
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
                onChanged: (v) =>
                    controller.hospitalSearchQuery.value = v,
                style: const TextStyle(color: _textP, fontSize: 14),
                decoration: const InputDecoration(
                  hintText:   'Search hospital name…',
                  hintStyle:  TextStyle(color: _textS, fontSize: 14),
                  prefixIcon: Icon(Icons.search_rounded,
                      color: _textS, size: 20),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                ),
              ),
            ),
          ),

          // ── District filter chips ─────────────────────────
          Obx(() {
            final districts = controller.districtList;
            if (districts.length <= 1) return const SizedBox.shrink();
            return Container(
              color: _bg,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: SizedBox(
                height: 32,
                child: Obx(() {
                  final currentFilter = controller.districtFilter.value;
                  return ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: districts.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final d   = districts[i];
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
            );
          }),

          Container(height: 1, color: _border),

          // ── Hospital list ─────────────────────────────────
          Expanded(
            child: Container(
              color: _bg,
              child: Obx(() {
                // Loading state
                if (controller.isLoadingHospitals.value) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(
                            valueColor:
                                AlwaysStoppedAnimation<Color>(_teal)),
                        SizedBox(height: 16),
                        Text('Loading registered hospitals…',
                            style: TextStyle(
                                fontSize: 13, color: _textS)),
                      ],
                    ),
                  );
                }

                // Error state
                if (controller.hospitalLoadError.value.isNotEmpty &&
                    controller.registeredHospitals.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.cloud_off_rounded,
                              size: 48, color: Color(0xFFEF4444)),
                          const SizedBox(height: 12),
                          Text(
                            controller.hospitalLoadError.value,
                            style: const TextStyle(
                                fontSize: 13, color: _textS),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),
                          GestureDetector(
                            onTap: controller.retryLoadHospitals,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 10),
                              decoration: BoxDecoration(
                                color: _teal.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                    color: _teal.withOpacity(0.3)),
                              ),
                              child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.refresh_rounded,
                                        size: 16, color: _teal),
                                    SizedBox(width: 8),
                                    Text('Try Again',
                                        style: TextStyle(
                                            fontSize: 13,
                                            color: _teal,
                                            fontWeight: FontWeight.w600)),
                                  ]),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final hospitals = controller.filteredHospitals;

                // Empty state
                if (hospitals.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.local_hospital_outlined,
                            size: 48, color: Color(0xFFD0D7DE)),
                        const SizedBox(height: 12),
                        Text(
                          controller.registeredHospitals.isEmpty
                              ? 'No hospitals have registered yet.'
                              : 'No hospitals match your search.',
                          style: const TextStyle(
                              fontSize: 14, color: _textS),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                }

                // Hospital list
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  itemCount: hospitals.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final h        = hospitals[i];
                    final name     = h['name']     ?? '';
                    final district = h['district'] ?? '';
                    final address  = h['address']  ?? '';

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
                            child: const Icon(
                                Icons.local_hospital_rounded,
                                color: _teal, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(name,
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: _textP),
                                  overflow: TextOverflow.ellipsis),
                              const SizedBox(height: 3),
                              Row(children: [
                                const Icon(Icons.location_on_rounded,
                                    size: 11, color: _textS),
                                const SizedBox(width: 3),
                                Expanded(child: Text(
                                  district +
                                      (address.isNotEmpty
                                          ? ' • $address' : ''),
                                  style: const TextStyle(
                                      fontSize: 11, color: _textS),
                                  overflow: TextOverflow.ellipsis,
                                )),
                              ]),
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