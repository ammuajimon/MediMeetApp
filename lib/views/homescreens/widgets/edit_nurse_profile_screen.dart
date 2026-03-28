import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:medimeet_app/viewmodels/nurse_edit_controller.dart';

// ── Brand colors ──────────────────────────────────────────────────────────
const Color _bg          = Color(0xFFFFFFFF);
const Color _card        = Color(0xFFF6F8FA);
const Color _teal        = Color(0xFF0EA5A0);
const Color _border      = Color(0xFFD0D7DE);
const Color _textPrimary = Color(0xFF1A1F2E);
const Color _textSec     = Color(0xFF6E7781);

// ─────────────────────────────────────────────────────────────────────────
// EDIT NURSE PROFILE SCREEN
// ─────────────────────────────────────────────────────────────────────────
class EditNurseProfileScreen extends StatelessWidget {
  EditNurseProfileScreen({Key? key}) : super(key: key);

  // ✅ FIX: Use Get.find with fallback to Get.put — same pattern as doctor screen
  EditNurseProfileController get controller {
    if (Get.isRegistered<EditNurseProfileController>()) {
      return Get.find<EditNurseProfileController>();
    }
    return Get.put(EditNurseProfileController());
  }

  @override
  Widget build(BuildContext context) {
    // ✅ FIX: Ensure controller is initialized before build
    final ctrl = controller;
    return WillPopScope(
      onWillPop: () async {
        ctrl.discardChanges();
        return false;
      },
      child: Scaffold(
        backgroundColor: _bg,
        appBar: _buildAppBar(ctrl),
        body: Obx(() {
          if (ctrl.isLoading.value) {
            return const Center(
                child: CircularProgressIndicator(color: _teal));
          }
          return _buildBody(context, ctrl);
        }),
      ),
    );
  }

  // ── APP BAR ───────────────────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar(EditNurseProfileController ctrl) {
    return AppBar(
      backgroundColor: _bg,
      elevation: 0,
      surfaceTintColor: _bg,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded,
            color: _textPrimary),
        onPressed: ctrl.discardChanges,
      ),
      title: Row(children: [
        Container(
          width: 4, height: 18,
          decoration: BoxDecoration(
              color: _teal, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 8),
        const Text('Edit Profile',
            style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 18,
                color: _textPrimary)),
      ]),
      actions: [
        Obx(() => Padding(
              padding: const EdgeInsets.only(right: 12),
              child: ctrl.isSaving.value
                  ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: SizedBox(
                          width: 20, height: 20,
                          child: CircularProgressIndicator(
                              color: _teal, strokeWidth: 2)),
                    )
                  : TextButton(
                      onPressed: ctrl.hasChanges.value
                          ? ctrl.saveProfile
                          : null,
                      style: TextButton.styleFrom(
                        foregroundColor: _teal,
                        disabledForegroundColor:
                            _textSec.withOpacity(0.4),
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
        child: Container(height: 1, color: _border),
      ),
    );
  }

  // ── BODY ──────────────────────────────────────────────────────────────────
  Widget _buildBody(BuildContext context, EditNurseProfileController ctrl) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildAvatarSection(ctrl),
          const SizedBox(height: 28),

          // ── Personal Info ────────────────────────────────────────────────
          _sectionLabel('Personal Information'),
          const SizedBox(height: 12),
          _cardBox(children: [
            _textField(
              ctrl: ctrl.fullNameCtrl,
              label: 'Full Name',
              hint: 'Enter your full name',
              icon: Icons.person_rounded,
              caps: TextCapitalization.words,
            ),
            _gap(),
            _textField(
              ctrl: ctrl.departmentCtrl,
              label: 'Department',
              hint: 'e.g. General Ward, ICU, Pediatrics',
              icon: Icons.local_hospital_rounded,
              caps: TextCapitalization.words,
            ),
            _gap(),
            _textField(
              ctrl: ctrl.qualificationCtrl,
              label: 'Qualification',
              hint: 'e.g. ANM, GNM, B.Sc Nursing',
              icon: Icons.school_rounded,
              caps: TextCapitalization.words,
            ),
          ]),

          const SizedBox(height: 20),

          // ── License ──────────────────────────────────────────────────────
          _sectionLabel('License & Verification'),
          const SizedBox(height: 12),
          _cardBox(children: [
            _textField(
              ctrl: ctrl.nursingLicenseNumberCtrl,
              label: 'Nursing License Number',
              hint: 'e.g. RN-15789',
              icon: Icons.verified_user_rounded,
            ),
          ]),

          const SizedBox(height: 20),

          // ── Shift ────────────────────────────────────────────────────────
          _sectionLabel('Shift Preference'),
          const SizedBox(height: 12),
          _cardBox(children: [
            Row(children: [
              const Icon(Icons.schedule_rounded, size: 13, color: _textSec),
              const SizedBox(width: 6),
              const Text('Shift',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _textSec)),
            ]),
            const SizedBox(height: 8),
            Obx(() => Container(
                  decoration: BoxDecoration(
                    color: _bg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _border),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: ctrl.selectedShift.value.isEmpty
                          ? null
                          : ctrl.selectedShift.value,
                      hint: Text('Select shift',
                          style: TextStyle(
                              fontSize: 13,
                              color: _textSec.withOpacity(0.6))),
                      isExpanded: true,
                      icon: const Icon(Icons.keyboard_arrow_down_rounded,
                          color: _teal),
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: _textPrimary),
                      dropdownColor: _card,
                      borderRadius: BorderRadius.circular(12),
                      items: ctrl.shiftOptions
                          .map((s) => DropdownMenuItem(
                                value: s,
                                child: Text(s),
                              ))
                          .toList(),
                      onChanged: ctrl.onShiftChanged,
                    ),
                  ),
                )),
          ]),

          const SizedBox(height: 20),

          // ── Account Info (read-only) ─────────────────────────────────────
          _sectionLabel('Account Information'),
          const SizedBox(height: 12),
          _buildReadOnlyCard(ctrl),

          const SizedBox(height: 28),
          _buildSaveButton(ctrl),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  // ── AVATAR ────────────────────────────────────────────────────────────────
  Widget _buildAvatarSection(EditNurseProfileController ctrl) {
    return Center(
      child: Column(children: [
        Stack(children: [
          Container(
            width: 96, height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _teal.withOpacity(0.10),
              border: Border.all(color: _teal, width: 2.5),
              boxShadow: [
                BoxShadow(
                    color: _teal.withOpacity(0.15),
                    blurRadius: 20,
                    offset: const Offset(0, 6)),
              ],
            ),
            child: const Icon(Icons.medical_information_outlined,
                color: _teal, size: 46),
          ),
          Positioned(
            bottom: 0, right: 0,
            child: Container(
              width: 30, height: 30,
              decoration: BoxDecoration(
                color: _teal,
                shape: BoxShape.circle,
                border: Border.all(color: _bg, width: 2),
              ),
              child: const Icon(Icons.camera_alt_rounded,
                  color: Colors.white, size: 15),
            ),
          ),
        ]),
        const SizedBox(height: 10),
        Obx(() => Text(
              ctrl.liveFullName.value.trim().isEmpty
                  ? 'Nurse'
                  : ctrl.liveFullName.value.trim(),
              style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: _textPrimary),
            )),
        const SizedBox(height: 4),
        Obx(() => Text(
              ctrl.selectedShift.value.isEmpty
                  ? 'No shift selected'
                  : ctrl.selectedShift.value,
              style: const TextStyle(fontSize: 12, color: _textSec),
            )),
        const SizedBox(height: 6),
        Obx(() {
          final s     = ctrl.status.value;
          final color = s == 'approved'
              ? const Color(0xFF22C55E)
              : const Color(0xFFF59E0B);
          if (s.isEmpty) return const SizedBox.shrink();
          return Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: color.withOpacity(0.10),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: color.withOpacity(0.3)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(
                s == 'approved'
                    ? Icons.verified_rounded
                    : Icons.pending_rounded,
                size: 13, color: color),
              const SizedBox(width: 5),
              Text(
                s[0].toUpperCase() + s.substring(1),
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: color),
              ),
            ]),
          );
        }),
      ]),
    );
  }

  // ── READ-ONLY CARD ────────────────────────────────────────────────────────
  Widget _buildReadOnlyCard(EditNurseProfileController ctrl) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Column(children: [
        Obx(() => _roRow(
            icon: Icons.email_rounded,
            label: 'Email Address',
            value: ctrl.email.value.isEmpty ? '—' : ctrl.email.value,
            isVerified: true)),
        _roDivider(),
        Obx(() => _roRow(
            icon: Icons.fingerprint_rounded,
            label: 'Nurse UID',
            value: ctrl.uid.value.isEmpty ? '—' : ctrl.uid.value,
            isMonospace: true)),
        _roDivider(),
        Obx(() => _roRow(
            icon: Icons.badge_rounded,
            label: 'Role',
            value: ctrl.role.value.isEmpty
                ? '—'
                : ctrl.role.value[0].toUpperCase() +
                    ctrl.role.value.substring(1))),
        _roDivider(),
        Obx(() => _roRow(
            icon: Icons.toggle_on_rounded,
            label: 'Account Active',
            value: ctrl.isActive.value ? 'Yes' : 'No',
            valueColor: ctrl.isActive.value
                ? const Color(0xFF22C55E)
                : const Color(0xFFEF4444))),
        _roDivider(),
        Obx(() => _roRow(
            icon: Icons.calendar_today_rounded,
            label: 'Member Since',
            value: ctrl.createdAt.value.isEmpty
                ? '—' : ctrl.createdAt.value)),
        _roDivider(),
        Obx(() => _roRow(
            icon: Icons.verified_rounded,
            label: 'Approved At',
            value: ctrl.approvedAt.value.isEmpty
                ? '—' : ctrl.approvedAt.value,
            valueColor: const Color(0xFF22C55E))),
        _roDivider(),
        Obx(() => _roRow(
            icon: Icons.access_time_rounded,
            label: 'Last Assigned At',
            value: ctrl.lastAssignedAt.value.isEmpty
                ? '—' : ctrl.lastAssignedAt.value,
            isLast: true)),
      ]),
    );
  }

  Widget _roRow({
    required IconData icon,
    required String label,
    required String value,
    bool isVerified  = false,
    bool isMonospace = false,
    bool isLast      = false,
    Color? valueColor,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34, height: 34,
            decoration: BoxDecoration(
              color: _teal.withOpacity(0.08),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: _teal.withOpacity(0.15)),
            ),
            child: Icon(icon, size: 16, color: _teal),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontSize: 11, color: _textSec)),
                const SizedBox(height: 3),
                Row(children: [
                  Expanded(
                    child: Text(value,
                        style: TextStyle(
                            fontSize: isMonospace ? 11 : 13,
                            fontWeight: FontWeight.w500,
                            color: valueColor ?? _textPrimary,
                            fontFamily:
                                isMonospace ? 'monospace' : null),
                        overflow: TextOverflow.ellipsis),
                  ),
                  if (isVerified)
                    Container(
                      margin: const EdgeInsets.only(left: 6),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF22C55E).withOpacity(0.10),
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
          const Icon(Icons.lock_outline_rounded,
              size: 14, color: Color(0xFFADB5C2)),
        ],
      ),
    );
  }

  Widget _roDivider() => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Divider(height: 1, color: _border),
      );

  // ── SAVE BUTTON ───────────────────────────────────────────────────────────
  Widget _buildSaveButton(EditNurseProfileController ctrl) {
    return Obx(() => SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            onPressed: ctrl.hasChanges.value && !ctrl.isSaving.value
                ? ctrl.saveProfile
                : null,
            icon: ctrl.isSaving.value
                ? const SizedBox(
                    width: 18, height: 18,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.save_rounded, size: 20),
            label: Text(
                ctrl.isSaving.value ? 'Saving...' : 'Save Changes',
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700)),
            style: ElevatedButton.styleFrom(
              backgroundColor: _teal,
              foregroundColor: Colors.white,
              disabledBackgroundColor: _border,
              disabledForegroundColor: _textSec,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ));
  }

  // ── TEXT FIELD ────────────────────────────────────────────────────────────
  Widget _textField({
    required TextEditingController ctrl,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboard,
    List<TextInputFormatter>? formatters,
    TextCapitalization caps = TextCapitalization.none,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Icon(icon, size: 13, color: _textSec),
          const SizedBox(width: 6),
          Text(label,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _textSec)),
        ]),
        const SizedBox(height: 8),
        TextFormField(
          controller: ctrl,
          keyboardType: keyboard,
          textCapitalization: caps,
          inputFormatters: formatters,
          style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: _textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
                fontSize: 13, color: _textSec.withOpacity(0.6)),
            filled: true,
            fillColor: _bg,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: _border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: _teal, width: 1.8),
            ),
          ),
        ),
      ],
    );
  }

  // ── HELPERS ───────────────────────────────────────────────────────────────
  Widget _cardBox({required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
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

  Widget _gap() => const SizedBox(height: 16);

  Widget _sectionLabel(String text) {
    return Row(children: [
      Container(
          width: 3, height: 14,
          decoration: BoxDecoration(
              color: _teal, borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 8),
      Text(text,
          style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: _textPrimary,
              letterSpacing: 0.3)),
    ]);
  }
}