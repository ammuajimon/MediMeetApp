import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:medimeet_app/viewmodels/nurse_registeration_controller.dart';
import 'package:medimeet_app/services/hospital_data.dart';

class NurseRegistrationScreen extends StatefulWidget {
  const NurseRegistrationScreen({Key? key}) : super(key: key);

  @override
  State<NurseRegistrationScreen> createState() =>
      _NurseRegistrationScreenState();
}

class _NurseRegistrationScreenState extends State<NurseRegistrationScreen> {
  late final NurseRegistrationController controller;

  late final TextEditingController _fullNameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _passwordCtrl;
  late final TextEditingController _licenseCtrl;
  late final TextEditingController _hospitalCtrl;

  // ── Brand colors ──────────────────────────────────────────────
  static const Color _bg            = Color(0xFFFFFFFF);
  static const Color _card          = Color(0xFFF6F8FA);
  static const Color _teal          = Color(0xFF0EA5A0);
  static const Color _border        = Color(0xFFD0D7DE);
  static const Color _fieldBg       = Color(0xFFFFFFFF);
  static const Color _textPrimary   = Color(0xFF1A1F2E);
  static const Color _textSecondary = Color(0xFF6E7781);
  static const Color _textLabel     = Color(0xFF57606A);
  static const Color _nurseAccent   = Color(0xFFEC4899);

  @override
  void initState() {
    super.initState();
    Get.delete<NurseRegistrationController>(force: true);
    controller = Get.put(NurseRegistrationController());

    _fullNameCtrl = TextEditingController();
    _emailCtrl    = TextEditingController();
    _passwordCtrl = TextEditingController();
    _licenseCtrl  = TextEditingController();
    _hospitalCtrl = TextEditingController();

    controller.fullNameController      = _fullNameCtrl;
    controller.emailController         = _emailCtrl;
    controller.passwordController      = _passwordCtrl;
    controller.licenseNumberController = _licenseCtrl;
    controller.hospitalController      = _hospitalCtrl;
  }

  @override
  void dispose() {
    _fullNameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _licenseCtrl.dispose();
    _hospitalCtrl.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final size     = MediaQuery.of(context).size;
    final isTablet = size.width > 600;

    // FIX: Top-level Obx switches between hospital picker and main form
    return Scaffold(
      backgroundColor: _bg,
      body: Obx(() {
        if (controller.showHospitalPicker.value) {
          return _NurseHospitalPickerOverlay(controller: controller);
        }
        return Stack(
          children: [
            Positioned(
              top: -60, right: -80,
              child: _GlowOrb(color: _nurseAccent.withOpacity(0.06), size: 240),
            ),
            Positioned(
              bottom: -80, left: -60,
              child: _GlowOrb(color: _teal.withOpacity(0.05), size: 220),
            ),
            SafeArea(
              child: Column(
                children: [
                  _buildHeader(),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal: isTablet ? size.width * 0.2 : 16,
                        vertical: 16,
                      ),
                      child: _buildRegistrationCard(isTablet),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }

  // ── HEADER ────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(children: [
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
            color: _nurseAccent.withOpacity(0.10),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _nurseAccent.withOpacity(0.3)),
          ),
          child: const Icon(Icons.local_hospital_outlined,
              color: _nurseAccent, size: 22),
        ),
        const SizedBox(width: 12),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Nurse Registration',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700,
                    color: _textPrimary)),
            Text('Join our nursing team',
                style: TextStyle(fontSize: 12, color: _textSecondary)),
          ],
        ),
      ]),
    );
  }

  // ── CARD ──────────────────────────────────────────────────────
  Widget _buildRegistrationCard(bool isTablet) {
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(maxWidth: isTablet ? 500 : double.infinity),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05),
              blurRadius: 24, offset: const Offset(0, 8)),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('PERSONAL INFORMATION'),
          const SizedBox(height: 14),
          _buildTextField('Full Name', _fullNameCtrl, 'Jane Smith'),
          const SizedBox(height: 16),
          _buildTextField('Email', _emailCtrl, 'nurse@hospital.com',
              keyboardType: TextInputType.emailAddress),
          const SizedBox(height: 16),
          _buildTextField('Password', _passwordCtrl,
              'Create a secure password', isPassword: true),
          const SizedBox(height: 22),

          _buildSectionTitle('PROFESSIONAL INFORMATION'),
          const SizedBox(height: 14),
          _buildTextField('Nursing License Number', _licenseCtrl, 'RN-12345'),
          const SizedBox(height: 16),
          _buildQualificationDropdown(),
          const SizedBox(height: 16),

          // ── Hospital Picker ──────────────────────────────────
          _buildHospitalPickerField(),

          const SizedBox(height: 32),
          _buildRegisterButton(),
        ],
      ),
    );
  }

  // ── HOSPITAL PICKER FIELD ─────────────────────────────────────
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
          return GestureDetector(
            onTap: controller.openHospitalPicker,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: _fieldBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: hasSelection ? _nurseAccent.withOpacity(0.5) : _border,
                  width: hasSelection ? 1.5 : 1.0,
                ),
              ),
              child: Row(children: [
                Icon(
                  hasSelection
                      ? Icons.local_hospital_rounded
                      : Icons.search_rounded,
                  size: 16,
                  color: hasSelection ? _nurseAccent : _textSecondary,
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
                          style: TextStyle(fontSize: 13, color: _textSecondary)),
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

  Widget _buildSectionTitle(String title) {
    return Row(children: [
      Container(width: 16, height: 2, color: _nurseAccent),
      const SizedBox(width: 8),
      Text(title,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700,
              color: _nurseAccent, letterSpacing: 2)),
    ]);
  }

  Widget _buildTextField(String label, TextEditingController ctrl, String hint,
      {bool isPassword = false,
       TextInputType keyboardType = TextInputType.text}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500,
                color: _textLabel)),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(color: _fieldBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _border)),
          child: TextField(
            controller:   ctrl,
            obscureText:  isPassword,
            keyboardType: keyboardType,
            style: const TextStyle(fontSize: 14, color: _textPrimary),
            decoration: InputDecoration(
              hintText:       hint,
              hintStyle:      const TextStyle(color: _textSecondary, fontSize: 14),
              border:         InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 12),
            ),
          ),
        ),
      ],
    );
  }

  // ── QUALIFICATION DROPDOWN ────────────────────────────────────
  // FIX: Obx only observes selectedQualification — qualifications list
  // is a plain List so it's read outside Obx
  Widget _buildQualificationDropdown() {
    final items = controller.qualifications; // plain list — read outside Obx
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Qualification',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500,
                color: _textLabel)),
        const SizedBox(height: 8),
        Obx(() {
          final currentValue = controller.selectedQualification.value.isEmpty
              ? null
              : controller.selectedQualification.value;
          return Container(
            decoration: BoxDecoration(color: _fieldBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _border)),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value:        currentValue,
                isExpanded:   true,
                dropdownColor: Colors.white,
                hint: const Text('Select qualification',
                    style: TextStyle(color: _textSecondary, fontSize: 14)),
                icon: const Icon(Icons.keyboard_arrow_down_rounded,
                    color: _textSecondary),
                style: const TextStyle(fontSize: 14, color: _textPrimary),
                items: items.map((v) => DropdownMenuItem(
                    value: v,
                    child: Text(v,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13, color: _textPrimary)))).toList(),
                onChanged: controller.setQualification,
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
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white)))
            : const Text('COMPLETE REGISTRATION',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700,
                    letterSpacing: 0.5)),
      ),
    ));
  }
}

// ═════════════════════════════════════════════════════════════
// HOSPITAL PICKER OVERLAY (nurse-themed — pink accent)
// ═════════════════════════════════════════════════════════════
class _NurseHospitalPickerOverlay extends StatelessWidget {
  const _NurseHospitalPickerOverlay({required this.controller});
  final NurseRegistrationController controller;

  static const Color _bg          = Color(0xFFFFFFFF);
  static const Color _card        = Color(0xFFF6F8FA);
  static const Color _accent      = Color(0xFFEC4899);  // nurse pink
  static const Color _border      = Color(0xFFD0D7DE);
  static const Color _textP       = Color(0xFF1A1F2E);
  static const Color _textS       = Color(0xFF6E7781);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withOpacity(0.4),
      child: SafeArea(
        child: Column(children: [
          // ── Header ──────────────────────────────────────────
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
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Select Your Hospital',
                        style: TextStyle(fontSize: 16,
                            fontWeight: FontWeight.w700, color: _textP)),
                    Text('Kerala hospital directory — 890 hospitals',
                        style: TextStyle(fontSize: 11, color: _textS)),
                  ],
                ),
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
                  prefixIcon: Icon(Icons.search_rounded,
                      color: _textS, size: 20),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                ),
              ),
            ),
          ),

          // ── District filter chips ──────────────────────────
          Container(
            color: _bg,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: SizedBox(
              height: 32,
              // FIX: districtList is plain list — read outside Obx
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
                          color: sel ? _accent : _bg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: sel ? _accent : _border),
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

          // ── Hospital list ──────────────────────────────────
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
                              color: _accent.withOpacity(0.10),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color: _accent.withOpacity(0.2)),
                            ),
                            child: const Icon(Icons.local_hospital_rounded,
                                color: _accent, size: 20),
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
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, Colors.transparent]),
      ),
    );
  }
}