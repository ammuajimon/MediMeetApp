import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:medimeet_app/viewmodels/edit_doctor_controller.dart';

// ── Brand colors ──────────────────────────────────────────────
const Color _bg          = Color(0xFFFFFFFF);
const Color _card        = Color(0xFFF6F8FA);
const Color _teal        = Color(0xFF0EA5A0);
const Color _border      = Color(0xFFD0D7DE);
const Color _textPrimary = Color(0xFF1A1F2E);
const Color _textSec     = Color(0xFF6E7781);

class EditDoctorProfileScreen extends StatelessWidget {
  EditDoctorProfileScreen({Key? key}) : super(key: key);

  final EditDoctorProfileController controller =
      Get.put(EditDoctorProfileController());

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        controller.discardChanges();
        return false;
      },
      child: Scaffold(
        backgroundColor: _bg,
        appBar: _buildAppBar(),
        body: Obx(() {
          if (controller.isLoading.value) {
            return const Center(
                child: CircularProgressIndicator(color: _teal));
          }
          return _buildBody(context);
        }),
      ),
    );
  }

  // ── APP BAR ───────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: _bg,
      elevation: 0,
      surfaceTintColor: _bg,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded,
            color: _textPrimary),
        onPressed: controller.discardChanges,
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
              child: controller.isSaving.value
                  ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: SizedBox(
                          width: 20, height: 20,
                          child: CircularProgressIndicator(
                              color: _teal, strokeWidth: 2)),
                    )
                  : TextButton(
                      onPressed: controller.hasChanges.value
                          ? controller.saveProfile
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

  // ── BODY ──────────────────────────────────────────────────────
  Widget _buildBody(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildAvatarSection(),            // ← fully rebuilt
          const SizedBox(height: 28),

          _sectionLabel('Personal Information'),
          const SizedBox(height: 12),
          _card_(children: [
            _textField(
              ctrl: controller.fullNameCtrl,
              label: 'Full Name',
              hint: 'Enter your full name',
              icon: Icons.person_rounded,
              caps: TextCapitalization.words,
            ),
            _gap(),
            _textField(
              ctrl: controller.specializationCtrl,
              label: 'Specialization',
              hint: 'e.g. Diabetologist, Cardiologist',
              icon: Icons.medical_services_rounded,
              caps: TextCapitalization.words,
            ),
            _gap(),
            _textField(
              ctrl: controller.hospitalNameCtrl,
              label: 'Hospital / Clinic Name',
              hint: 'Enter hospital or clinic name',
              icon: Icons.local_hospital_rounded,
              caps: TextCapitalization.words,
            ),
          ]),

          const SizedBox(height: 20),

          _sectionLabel('License & Verification'),
          const SizedBox(height: 12),
          _card_(children: [
            _textField(
              ctrl: controller.licenseNumberCtrl,
              label: 'License Number',
              hint: 'e.g. MED-12345',
              icon: Icons.verified_user_rounded,
            ),
          ]),

          const SizedBox(height: 20),

          _sectionLabel('Consultation Settings'),
          const SizedBox(height: 12),
          _card_(children: [
            _textField(
              ctrl: controller.consultationFeeCtrl,
              label: 'Consultation Fee (₹)',
              hint: 'e.g. 300',
              icon: Icons.currency_rupee_rounded,
              keyboard: TextInputType.number,
              formatters: [FilteringTextInputFormatter.digitsOnly],
            ),
            // _gap(),
            // _textField(
            //   ctrl: controller.slotDurationCtrl,
            //   label: 'Slot Duration (minutes)',
            //   hint: 'e.g. 10, 15, 30',
            //   icon: Icons.timelapse_rounded,
            //   keyboard: TextInputType.number,
            //   formatters: [FilteringTextInputFormatter.digitsOnly],
            //   maxLen: 3,
            // ),
            _gap(),
            _textField(
              ctrl: controller.maxAppointmentsCtrl,
              label: 'Max Appointments Per Day',
              hint: 'e.g. 20  (0 = unlimited)',
              icon: Icons.people_rounded,
              keyboard: TextInputType.number,
              formatters: [FilteringTextInputFormatter.digitsOnly],
              maxLen: 3,
            ),
          ]),

          const SizedBox(height: 20),

          _sectionLabel('Break Time'),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 10),
            child: Text('Optional — set your break window',
                style: TextStyle(
                    fontSize: 11,
                    color: _textSec.withOpacity(0.8))),
          ),
          _card_(children: [
            Row(children: [
              Expanded(
                child: _timePickerField(
                  context: context,
                  ctrl: controller.breakFromCtrl,
                  label: 'Break From',
                  icon: Icons.free_breakfast_rounded,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _timePickerField(
                  context: context,
                  ctrl: controller.breakToCtrl,
                  label: 'Break To',
                  icon: Icons.coffee_rounded,
                ),
              ),
            ]),
          ]),

          const SizedBox(height: 20),

          _sectionLabel('Account Information'),
          const SizedBox(height: 12),
          _buildReadOnlyCard(),

          const SizedBox(height: 28),
          _buildSaveButton(),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // AVATAR SECTION  ← fully rebuilt with real image support
  // ═══════════════════════════════════════════════════════════
  Widget _buildAvatarSection() {
    return Center(
      child: Column(
        children: [
          // ── Photo circle ─────────────────────────────────
          Obx(() {
            final imageUrl     = controller.displayImageUrl;
            final isUploading  = controller.isUploadingImage.value;
            final pickedFile   = controller.pickedImageFile.value;

            return Stack(
              children: [
                // ── Main circle ───────────────────────────
                GestureDetector(
                  onTap: isUploading
                      ? null
                      : controller.pickAndUploadImage,
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _teal.withOpacity(0.10),
                      border: Border.all(
                        color: imageUrl.isNotEmpty
                            ? _teal
                            : _teal.withOpacity(0.35),
                        width: 2.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                            color: _teal.withOpacity(0.15),
                            blurRadius: 20,
                            offset: const Offset(0, 6)),
                      ],
                    ),
                    child: ClipOval(
                      child: isUploading
                          // ── Uploading spinner ─────────────
                          ? const Center(
                              child: SizedBox(
                                width: 32,
                                height: 32,
                                child: CircularProgressIndicator(
                                    color: _teal, strokeWidth: 2.5),
                              ),
                            )
                          : pickedFile != null
                              // ── Local file preview ─────────
                              ? Image.file(
                                  pickedFile,
                                  width: 100,
                                  height: 100,
                                  fit: BoxFit.cover,
                                )
                              : imageUrl.isNotEmpty
                                  // ── Network image ──────────
                                  ? Image.network(
                                      imageUrl,
                                      width: 100,
                                      height: 100,
                                      fit: BoxFit.cover,
                                      loadingBuilder: (ctx, child, prog) {
                                        if (prog == null) return child;
                                        return const Center(
                                          child: SizedBox(
                                            width: 28,
                                            height: 28,
                                            child:
                                                CircularProgressIndicator(
                                                    color: _teal,
                                                    strokeWidth: 2),
                                          ),
                                        );
                                      },
                                      errorBuilder: (_, __, ___) =>
                                          _initialsWidget(),
                                    )
                                  // ── No photo → icon ─────────
                                  : _initialsWidget(),
                    ),
                  ),
                ),

                // ── Camera badge (bottom-right) ───────────
                if (!isUploading)
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: GestureDetector(
                      onTap: controller.pickAndUploadImage,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: _teal,
                          shape: BoxShape.circle,
                          border: Border.all(color: _bg, width: 2),
                        ),
                        child: const Icon(Icons.camera_alt_rounded,
                            color: Colors.white, size: 15),
                      ),
                    ),
                  ),

                // ── Remove badge (top-right) — only when a
                //    new image was just uploaded ─────────────
                if (!isUploading &&
                    controller.newProfileImageUrl.value.isNotEmpty)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: GestureDetector(
                      onTap: controller.clearNewImage,
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444),
                          shape: BoxShape.circle,
                          border: Border.all(color: _bg, width: 2),
                        ),
                        child: const Icon(Icons.close_rounded,
                            color: Colors.white, size: 13),
                      ),
                    ),
                  ),
              ],
            );
          }),

          const SizedBox(height: 10),

          // ── Upload status text ────────────────────────────
          Obx(() {
            if (controller.isUploadingImage.value) {
              return const Text('Uploading photo…',
                  style: TextStyle(fontSize: 11, color: _teal));
            }
            if (controller.newProfileImageUrl.value.isNotEmpty) {
              return const Text('✅ New photo ready — tap Save to apply',
                  style: TextStyle(
                      fontSize: 11,
                      color: Color(0xFF10B981),
                      fontWeight: FontWeight.w500));
            }
            return const Text('Tap photo to change',
                style: TextStyle(fontSize: 11, color: _textSec));
          }),

          const SizedBox(height: 8),

          // ── Doctor name & specialization live preview ─────
          Obx(() => Text(
                controller.liveFullName.value.trim().isEmpty
                    ? 'Doctor'
                    : 'Dr. ${controller.liveFullName.value.trim()}',
                style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: _textPrimary),
              )),
          const SizedBox(height: 4),
          Obx(() => Text(
                controller.liveSpecialization.value.trim(),
                style:
                    const TextStyle(fontSize: 12, color: _textSec),
              )),
          const SizedBox(height: 6),

          // ── Status badge ──────────────────────────────────
          Obx(() {
            final s     = controller.status.value;
            final color = s == 'approved'
                ? const Color(0xFF22C55E)
                : const Color(0xFFF59E0B);
            if (s.isEmpty) return const SizedBox.shrink();
            return Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 4),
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
        ],
      ),
    );
  }

  // ── Fallback initials/icon widget ─────────────────────────────
  Widget _initialsWidget() {
    return Obx(() {
      final name = controller.liveFullName.value.trim();
      if (name.isEmpty) {
        return const Icon(Icons.medical_services_outlined,
            color: _teal, size: 46);
      }
      return Center(
        child: Text(
          name[0].toUpperCase(),
          style: const TextStyle(
              fontSize: 38,
              fontWeight: FontWeight.w700,
              color: _teal),
        ),
      );
    });
  }

  // ── READ-ONLY CARD ────────────────────────────────────────────
  Widget _buildReadOnlyCard() {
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
        Obx(() => _readOnlyRow(
            icon: Icons.email_rounded,
            label: 'Email Address',
            value: controller.email.value.isEmpty
                ? '—' : controller.email.value,
            isVerified: true)),
        _roDiv(),
        Obx(() => _readOnlyRow(
            icon: Icons.fingerprint_rounded,
            label: 'Doctor UID',
            value: controller.uid.value.isEmpty
                ? '—' : controller.uid.value,
            isMonospace: true)),
        _roDiv(),
        Obx(() => _readOnlyRow(
            icon: Icons.toggle_on_rounded,
            label: 'Account Active',
            value: controller.isActive.value ? 'Yes' : 'No',
            valueColor: controller.isActive.value
                ? const Color(0xFF22C55E)
                : const Color(0xFFEF4444))),
        _roDiv(),
        Obx(() => _readOnlyRow(
            icon: Icons.badge_rounded,
            label: 'Role',
            value: controller.role.value.isEmpty
                ? '—'
                : controller.role.value[0].toUpperCase() +
                    controller.role.value.substring(1))),
        _roDiv(),
        Obx(() => _readOnlyRow(
            icon: Icons.calendar_today_rounded,
            label: 'Member Since',
            value: controller.createdAt.value.isEmpty
                ? '—' : controller.createdAt.value)),
        _roDiv(),
        Obx(() => _readOnlyRow(
            icon: Icons.verified_rounded,
            label: 'Approved At',
            value: controller.approvedAt.value.isEmpty
                ? '—' : controller.approvedAt.value,
            isLast: true,
            valueColor: const Color(0xFF22C55E))),
      ]),
    );
  }

  Widget _readOnlyRow({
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

  Widget _roDiv() => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Divider(height: 1, color: _border),
      );

  // ── SAVE BUTTON ───────────────────────────────────────────────
  Widget _buildSaveButton() {
    return Obx(() => SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            onPressed: controller.hasChanges.value &&
                    !controller.isSaving.value &&
                    !controller.isUploadingImage.value
                ? controller.saveProfile
                : null,
            icon: controller.isSaving.value
                ? const SizedBox(
                    width: 18, height: 18,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.save_rounded, size: 20),
            label: Text(
                controller.isSaving.value
                    ? 'Saving...'
                    : controller.isUploadingImage.value
                        ? 'Uploading photo…'
                        : 'Save Changes',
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

  // ── TEXT FIELD ────────────────────────────────────────────────
  Widget _textField({
    required TextEditingController ctrl,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboard,
    List<TextInputFormatter>? formatters,
    TextCapitalization caps = TextCapitalization.none,
    int? maxLen,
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
          maxLength: maxLen,
          style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: _textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            counterText: '',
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

  // ── TIME PICKER FIELD ─────────────────────────────────────────
  Widget _timePickerField({
    required BuildContext context,
    required TextEditingController ctrl,
    required String label,
    required IconData icon,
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
        GestureDetector(
          onTap: () => controller.pickTime(context, ctrl),
          child: AbsorbPointer(
            child: TextFormField(
              controller: ctrl,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: _textPrimary),
              decoration: InputDecoration(
                hintText: 'HH:MM',
                counterText: '',
                hintStyle: TextStyle(
                    fontSize: 13,
                    color: _textSec.withOpacity(0.6)),
                suffixIcon: const Icon(Icons.access_time_rounded,
                    size: 18, color: _teal),
                filled: true,
                fillColor: _bg,
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 13),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: _border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide:
                      const BorderSide(color: _teal, width: 1.8),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── HELPERS ───────────────────────────────────────────────────
  Widget _card_({required List<Widget> children}) {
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