import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:medimeet_app/viewmodels/edit_patient_controller.dart';

// ── Brand colors (matches dashboard) ─────────────────────────
const Color _epBg          = Color(0xFFFFFFFF);
const Color _epCard        = Color(0xFFF6F8FA);
const Color _epTeal        = Color(0xFF0EA5A0);
const Color _epBorder      = Color(0xFFD0D7DE);
const Color _epTextPrimary = Color(0xFF1A1F2E);
const Color _epTextSec     = Color(0xFF6E7781);

// ──────────────────────────────────────────────────────────────
// EDIT PROFILE SCREEN
// ──────────────────────────────────────────────────────────────
class EditProfileScreen extends StatelessWidget {
  EditProfileScreen({Key? key}) : super(key: key);

  final EditProfileController controller = Get.put(EditProfileController());

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        controller.discardChanges();
        return false; // We handle navigation ourselves
      },
      child: Scaffold(
        backgroundColor: _epBg,
        appBar: _buildAppBar(),
        body: Obx(() {
          if (controller.isLoading.value) {
            return const Center(
                child: CircularProgressIndicator(color: _epTeal));
          }
          return _buildBody();
        }),
      ),
    );
  }

  // ── APP BAR ───────────────────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: _epBg,
      elevation: 0,
      surfaceTintColor: _epBg,
      leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: _epTextPrimary),
            onPressed: controller.discardChanges,
          ),
      title: Row(children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
              color: _epTeal, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 8),
        const Text('Edit Profile',
            style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 18,
                color: _epTextPrimary)),
      ]),
      actions: [
        Obx(() => Padding(
              padding: const EdgeInsets.only(right: 12),
              child: controller.isSaving.value
                  ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: _epTeal, strokeWidth: 2)),
                    )
                  : TextButton(
                      onPressed: controller.hasChanges.value
                          ? controller.saveProfile
                          : null,
                      style: TextButton.styleFrom(
                        foregroundColor: _epTeal,
                        disabledForegroundColor:
                            _epTextSec.withOpacity(0.4),
                      ),
                      child: const Text('Save',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15)),
                    ),
            )),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: _epBorder),
      ),
    );
  }

  // ── BODY ──────────────────────────────────────────────────────────────────
  Widget _buildBody() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Avatar section ───────────────────────────────────────────────
          _buildAvatarSection(),
          const SizedBox(height: 28),

          // ── Editable fields ──────────────────────────────────────────────
          _sectionLabel('Personal Information'),
          const SizedBox(height: 12),
          _buildEditableCard([
            _buildTextField(
              controller: controller.fullNameCtrl,
              label: 'Full Name',
              hint: 'Enter your full name',
              icon: Icons.person_rounded,
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: controller.phoneCtrl,
              label: 'Phone Number',
              hint: 'Enter your phone number',
              icon: Icons.phone_rounded,
              keyboardType: TextInputType.phone,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              maxLength: 15,
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: controller.ageCtrl,
              label: 'Age',
              hint: 'Enter your age',
              icon: Icons.cake_rounded,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              maxLength: 3,
            ),
            const SizedBox(height: 16),
            _buildGenderDropdown(),
          ]),

          const SizedBox(height: 24),

          // ── Read-only account info ───────────────────────────────────────
          _sectionLabel('Account Information'),
          const SizedBox(height: 12),
          _buildReadOnlyCard(),

          const SizedBox(height: 28),

          // ── Save button (sticky at bottom) ───────────────────────────────
          _buildSaveButton(),

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  // ── AVATAR SECTION ────────────────────────────────────────────────────────
  Widget _buildAvatarSection() {
    return Center(
      child: Column(children: [
        Stack(
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _epTeal.withOpacity(0.10),
                border: Border.all(color: _epTeal, width: 2.5),
                boxShadow: [
                  BoxShadow(
                      color: _epTeal.withOpacity(0.15),
                      blurRadius: 20,
                      offset: const Offset(0, 6)),
                ],
              ),
              child: const Icon(Icons.person_rounded,
                  color: _epTeal, size: 52),
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: _epTeal,
                  shape: BoxShape.circle,
                  border: Border.all(color: _epBg, width: 2),
                ),
                child: const Icon(Icons.camera_alt_rounded,
                    color: Colors.white, size: 15),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Obx(() => Text(
              controller.liveFullName.value.trim().isEmpty
                  ? 'Your Name'
                  : controller.liveFullName.value,
              style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: _epTextPrimary),
            )),
        const SizedBox(height: 4),
        Obx(() => Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _epTeal.withOpacity(0.10),
                borderRadius: BorderRadius.circular(20),
                border:
                    Border.all(color: _epTeal.withOpacity(0.25)),
              ),
              child: Text(
                controller.role.value.isEmpty
                    ? 'Patient'
                    : controller.role.value[0].toUpperCase() +
                        controller.role.value.substring(1),
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: _epTeal),
              ),
            )),
      ]),
    );
  }

  // ── EDITABLE CARD WRAPPER ─────────────────────────────────────────────────
  Widget _buildEditableCard(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _epCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _epBorder),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children),
    );
  }

  // ── TEXT FIELD ────────────────────────────────────────────────────────────
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    TextCapitalization textCapitalization = TextCapitalization.none,
    int? maxLength,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Icon(icon, size: 14, color: _epTextSec),
          const SizedBox(width: 6),
          Text(label,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _epTextSec)),
        ]),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          textCapitalization: textCapitalization,
          inputFormatters: inputFormatters,
          maxLength: maxLength,
          style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: _epTextPrimary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
                fontSize: 13, color: _epTextSec.withOpacity(0.6)),
            counterText: '',
            filled: true,
            fillColor: _epBg,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: _epBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: _epTeal, width: 1.8),
            ),
          ),
        ),
      ],
    );
  }

  // ── GENDER DROPDOWN ───────────────────────────────────────────────────────
  Widget _buildGenderDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          const Icon(Icons.wc_rounded, size: 14, color: _epTextSec),
          const SizedBox(width: 6),
          const Text('Gender',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _epTextSec)),
        ]),
        const SizedBox(height: 8),
        Obx(() => DropdownButtonFormField<String>(
              value: controller.selectedGender.value.isEmpty
                  ? null
                  : controller.selectedGender.value,
              hint: Text('Select gender',
                  style: TextStyle(
                      fontSize: 13,
                      color: _epTextSec.withOpacity(0.6))),
              items: controller.genderOptions
                  .map((g) => DropdownMenuItem(
                        value: g,
                        child: Text(g,
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: _epTextPrimary)),
                      ))
                  .toList(),
              onChanged: controller.onGenderChanged,
              decoration: InputDecoration(
                filled: true,
                fillColor: _epBg,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: _epBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide:
                      const BorderSide(color: _epTeal, width: 1.8),
                ),
              ),
              dropdownColor: _epBg,
              borderRadius: BorderRadius.circular(12),
              icon: const Icon(Icons.keyboard_arrow_down_rounded,
                  color: _epTextSec),
            )),
      ],
    );
  }

  // ── READ-ONLY CARD ────────────────────────────────────────────────────────
  Widget _buildReadOnlyCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _epCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _epBorder),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Column(children: [
        // Email
        Obx(() => _readOnlyRow(
              icon: Icons.email_rounded,
              label: 'Email Address',
              value: controller.email.value.isEmpty
                  ? '—'
                  : controller.email.value,
              isVerified: true,
            )),
        _divider(),

        // UID
        Obx(() => _readOnlyRow(
              icon: Icons.fingerprint_rounded,
              label: 'User ID',
              value: controller.uid.value.isEmpty
                  ? '—'
                  : controller.uid.value,
              isMonospace: true,
            )),
        _divider(),

        // Phone verified
        Obx(() => _readOnlyRow(
              icon: Icons.phone_android_rounded,
              label: 'Phone Verified',
              value: controller.phoneVerified.value ? 'Yes' : 'No',
              valueColor: controller.phoneVerified.value
                  ? const Color(0xFF22C55E)
                  : const Color(0xFFEF4444),
            )),
        _divider(),

        // Account status
        Obx(() => _readOnlyRow(
              icon: Icons.verified_user_rounded,
              label: 'Account Status',
              value: controller.isBlocked.value ? 'Blocked' : 'Active',
              valueColor: controller.isBlocked.value
                  ? const Color(0xFFEF4444)
                  : const Color(0xFF22C55E),
            )),
        _divider(),

        // Member since
        Obx(() => _readOnlyRow(
              icon: Icons.calendar_today_rounded,
              label: 'Member Since',
              value: controller.createdAt.value.isEmpty
                  ? '—'
                  : controller.createdAt.value,
              isLast: true,
            )),
      ]),
    );
  }

  Widget _readOnlyRow({
    required IconData icon,
    required String label,
    required String value,
    bool isVerified   = false,
    bool isMonospace  = false,
    bool isLast       = false,
    Color? valueColor,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _epTeal.withOpacity(0.08),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: _epTeal.withOpacity(0.15)),
            ),
            child: Icon(icon, size: 16, color: _epTeal),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontSize: 11, color: _epTextSec)),
                const SizedBox(height: 3),
                Row(children: [
                  Expanded(
                    child: Text(
                      value,
                      style: TextStyle(
                          fontSize: isMonospace ? 11 : 13,
                          fontWeight: FontWeight.w500,
                          color: valueColor ?? _epTextPrimary,
                          fontFamily:
                              isMonospace ? 'monospace' : null),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isVerified)
                    Container(
                      margin: const EdgeInsets.only(left: 6),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF22C55E)
                            .withOpacity(0.10),
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                            color: const Color(0xFF22C55E)
                                .withOpacity(0.25)),
                      ),
                      child: const Text('Verified',
                          style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF22C55E))),
                    ),
                ]),
              ],
            ),
          ),
          // Lock icon to indicate non-editable
          const Icon(Icons.lock_outline_rounded,
              size: 14, color: Color(0xFFADB5C2)),
        ],
      ),
    );
  }

  Widget _divider() => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Divider(height: 1, color: _epBorder),
      );

  // ── SAVE BUTTON ───────────────────────────────────────────────────────────
  Widget _buildSaveButton() {
    return Obx(() => SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            onPressed: controller.hasChanges.value && !controller.isSaving.value
                ? controller.saveProfile
                : null,
            icon: controller.isSaving.value
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.save_rounded, size: 20),
            label: Text(
                controller.isSaving.value ? 'Saving...' : 'Save Changes',
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700)),
            style: ElevatedButton.styleFrom(
              backgroundColor: _epTeal,
              foregroundColor: Colors.white,
              disabledBackgroundColor: _epBorder,
              disabledForegroundColor: _epTextSec,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ));
  }

  Widget _sectionLabel(String text) {
    return Row(children: [
      Container(
          width: 3,
          height: 14,
          decoration: BoxDecoration(
              color: _epTeal, borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 8),
      Text(text,
          style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: _epTextPrimary,
              letterSpacing: 0.3)),
    ]);
  }
}