import 'package:avatar_glow/avatar_glow.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:medimeet_app/viewmodels/bookappointment_controllers.dart';

class BookAppointmentScreen extends StatelessWidget {
  BookAppointmentScreen({Key? key}) : super(key: key);

  final BookAppointmentController controller =
      Get.put(BookAppointmentController());

  // ── Brand colors ──────────────────────────────────────────────
  static const Color _bg          = Color(0xFFFFFFFF);
  static const Color _card        = Color(0xFFF6F8FA);
  static const Color _teal        = Color(0xFF0EA5A0);
  static const Color _border      = Color(0xFFD0D7DE);
  static const Color _textPrimary = Color(0xFF1A1F2E);
  static const Color _textSec     = Color(0xFF6E7781);
  static const Color _fieldBg     = Color(0xFFFFFFFF);

  @override
  Widget build(BuildContext context) {
    final size     = MediaQuery.of(context).size;
    final isTablet = size.width > 600;

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: isTablet ? size.width * 0.15 : 16,
                  vertical: 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildStepCard(
                      step: '1',
                      title: 'Select Doctor',
                      child: _buildDoctorDropdown(),
                    ),
                    const SizedBox(height: 16),
                    _buildStepCard(
                      step: '2',
                      title: 'Choose Date',
                      child: _buildDatePicker(context),
                    ),
                    const SizedBox(height: 16),
                    // ── Step 3: TOKEN AVAILABILITY (replaces time-slot grid) ──
                    _buildStepCard(
                      step: '3',
                      title: 'Token Availability',
                      child: _buildTokenAvailabilityPanel(),
                    ),
                    const SizedBox(height: 16),
                    _buildStepCard(
                      step: '4',
                      title: 'Appointment Type',
                      child: _buildTypeDropdown(),
                    ),
                    const SizedBox(height: 16),
                    _buildStepCard(
                      step: '5',
                      title: 'Symptoms / Notes',
                      child: _buildVoiceNotesSection(),
                    ),
                    const SizedBox(height: 24),
                    _buildSummaryCard(),
                    const SizedBox(height: 24),
                    _buildConfirmButton(),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── HEADER ───────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      color: _card,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: _textPrimary),
            onPressed: () => Get.back(),
          ),
          const SizedBox(width: 4),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                  width: 4, height: 18,
                  decoration: BoxDecoration(
                      color: _teal,
                      borderRadius: BorderRadius.circular(2)),
                ),
                const SizedBox(width: 8),
                const Text('Book Appointment',
                    style: TextStyle(fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: _textPrimary)),
              ]),
              const SizedBox(height: 2),
              const Text('Fill in the details below',
                  style: TextStyle(fontSize: 12, color: _textSec)),
            ],
          ),
        ],
      ),
    );
  }

  // ── STEP CARD WRAPPER ─────────────────────────────────────────
  Widget _buildStepCard({
    required String step,
    required String title,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05),
              blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(children: [
            Container(
              width: 28, height: 28,
              decoration: BoxDecoration(
                color: _teal, shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: _teal.withOpacity(0.25),
                      blurRadius: 8, offset: const Offset(0, 2)),
                ],
              ),
              child: Center(child: Text(step,
                  style: const TextStyle(color: Colors.white,
                      fontSize: 13, fontWeight: FontWeight.w700))),
            ),
            const SizedBox(width: 10),
            Text(title,
                style: const TextStyle(fontSize: 15,
                    fontWeight: FontWeight.w600, color: _textPrimary)),
          ]),
          const SizedBox(height: 14),
          Divider(height: 1, color: _border),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  // ── DOCTOR DROPDOWN ───────────────────────────────────────────
  Widget _buildDoctorDropdown() {
    return Obx(() {
      if (controller.isDoctorsLoading.value) {
        return const Center(child: Padding(
          padding: EdgeInsets.all(16),
          child: CircularProgressIndicator(color: _teal),
        ));
      }
      if (controller.allDoctors.isEmpty) {
        return _infoBox(
          color: const Color(0xFFF59E0B),
          icon: Icons.info_outline_rounded,
          text: 'No approved doctors available.',
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (controller.selectedDoctor.value != null)
            _buildSelectedDoctorPreview(controller.selectedDoctor.value!),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
                color: _fieldBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _border)),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<Map<String, dynamic>>(
                value: controller.selectedDoctor.value,
                isExpanded: true,
                dropdownColor: Colors.white,
                hint: const Text('Choose a doctor...',
                    style: TextStyle(color: _textSec, fontSize: 14)),
                icon: const Icon(Icons.keyboard_arrow_down_rounded,
                    color: _teal),
                items: controller.allDoctors.map((doctor) {
                  return DropdownMenuItem<Map<String, dynamic>>(
                    value: doctor,
                    child: Row(children: [
                      // Profile image or initial
                      _buildDoctorAvatar(doctor, size: 36, radius: 8),
                      const SizedBox(width: 12),
                      Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Dr. ${doctor['fullName']}',
                              style: const TextStyle(fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: _textPrimary),
                              overflow: TextOverflow.ellipsis),
                          Text(
                            '${doctor['specialization']}'
                            '${(doctor['consultationFee'] ?? 0) > 0 ? '  •  ₹${(doctor['consultationFee'] as double).toStringAsFixed(0)}' : ''}',
                            style: const TextStyle(
                                fontSize: 12, color: _textSec),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      )),
                    ]),
                  );
                }).toList(),
                onChanged: controller.onDoctorSelected,
              ),
            ),
          ),
        ],
      );
    });
  }

  Widget _buildSelectedDoctorPreview(Map<String, dynamic> doctor) {
    final double fee = (doctor['consultationFee'] as double?) ?? 0.0;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _teal.withOpacity(0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _teal.withOpacity(0.3)),
      ),
      child: Row(children: [
        _buildDoctorAvatar(doctor, size: 48, radius: 12),
        const SizedBox(width: 12),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Dr. ${doctor['fullName']}',
                style: const TextStyle(fontSize: 15,
                    fontWeight: FontWeight.w700, color: _textPrimary)),
            Text(doctor['specialization'],
                style: const TextStyle(fontSize: 13, color: _teal)),
            if ((doctor['hospitalName'] ?? '').isNotEmpty)
              Text(doctor['hospitalName'],
                  style: const TextStyle(fontSize: 12, color: _textSec)),
          ],
        )),
        if (fee > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF22C55E).withOpacity(0.10),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                  color: const Color(0xFF22C55E).withOpacity(0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text('₹${fee.toStringAsFixed(0)}',
                    style: const TextStyle(fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF22C55E))),
                const Text('fee',
                    style: TextStyle(
                        fontSize: 10, color: Color(0xFF22C55E))),
              ],
            ),
          )
        else
          const Icon(Icons.check_circle_rounded, color: _teal, size: 20),
      ]),
    );
  }

  // ── Doctor avatar: photo or initial ───────────────────────────
  Widget _buildDoctorAvatar(Map<String, dynamic> doctor,
      {required double size, required double radius}) {
    final imageUrl = doctor['profileImageUrl'] as String? ?? '';
    final name     = doctor['fullName'] as String? ?? '';
    final initial  = name.isNotEmpty ? name[0].toUpperCase() : 'D';

    if (imageUrl.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Image.network(
          imageUrl,
          width: size, height: size, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              _initialAvatar(initial, size, radius),
          loadingBuilder: (ctx, child, progress) {
            if (progress == null) return child;
            return Container(
              width: size, height: size,
              decoration: BoxDecoration(
                color: _teal.withOpacity(0.1),
                borderRadius: BorderRadius.circular(radius),
              ),
              child: Center(
                child: SizedBox(
                  width: size * 0.35, height: size * 0.35,
                  child: const CircularProgressIndicator(
                      strokeWidth: 2, color: _teal),
                ),
              ),
            );
          },
        ),
      );
    }
    return _initialAvatar(initial, size, radius);
  }

  Widget _initialAvatar(String initial, double size, double radius) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
            colors: [_teal, _teal.withOpacity(0.6)]),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Center(child: Text(initial,
          style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: size * 0.38))),
    );
  }

  // ── DATE PICKER ───────────────────────────────────────────────
  Widget _buildDatePicker(BuildContext context) {
    return Obx(() => GestureDetector(
          onTap: () => controller.pickDate(context),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: controller.selectedDateStr.value.isEmpty
                  ? _fieldBg
                  : _teal.withOpacity(0.06),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: controller.selectedDateStr.value.isEmpty
                    ? _border
                    : _teal.withOpacity(0.4),
              ),
            ),
            child: Row(children: [
              Icon(Icons.calendar_month_rounded,
                  color: controller.selectedDateStr.value.isEmpty
                      ? _textSec : _teal,
                  size: 22),
              const SizedBox(width: 12),
              Expanded(child: Text(
                controller.selectedDateStr.value.isEmpty
                    ? 'Tap to select a date'
                    : controller.selectedDateStr.value,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: controller.selectedDateStr.value.isEmpty
                      ? FontWeight.normal : FontWeight.w600,
                  color: controller.selectedDateStr.value.isEmpty
                      ? _textSec : _textPrimary,
                ),
              )),
              const Icon(Icons.chevron_right_rounded,
                  color: _textSec, size: 20),
            ]),
          ),
        ));
  }

  // ═══════════════════════════════════════════════════════════
  // STEP 3: TOKEN AVAILABILITY PANEL
  // Replaces the old time-slot grid entirely.
  // ═══════════════════════════════════════════════════════════
  Widget _buildTokenAvailabilityPanel() {
    return Obx(() {
      // ── Guard: need doctor + date first ──────────────────
      if (controller.selectedDoctor.value == null ||
          controller.selectedDate.value == null) {
        return _slotHint(
          Icons.confirmation_number_outlined,
          'Select a doctor and date to see token availability',
        );
      }

      if (controller.isTokensLoading.value) {
        return const Center(child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(children: [
            CircularProgressIndicator(color: _teal),
            SizedBox(height: 10),
            Text('Checking token availability…',
                style: TextStyle(fontSize: 12, color: _textSec)),
          ]),
        ));
      }

      final issued = controller.tokensIssuedToday.value;
      final maxT   = controller.maxTokensPerDay.value;
      final doctor = controller.selectedDoctor.value!;
      final full   = maxT > 0 && issued >= maxT;

      // Capacity percentage for progress bar
      final double pct = maxT > 0
          ? (issued / maxT).clamp(0.0, 1.0)
          : 0.0;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          // ── Full / Available banner ─────────────────────
          if (full)
            _infoBox(
              color: const Color(0xFFEF4444),
              icon: Icons.block_rounded,
              text: 'No more tokens available for this date. '
                  'Please choose another day.',
            )
          else
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _teal.withOpacity(0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _teal.withOpacity(0.3)),
              ),
              child: Row(children: [
                Container(
                  width: 52, height: 52,
                  decoration: BoxDecoration(
                    color: _teal.withOpacity(0.12),
                    shape: BoxShape.circle,
                    border: Border.all(color: _teal.withOpacity(0.3)),
                  ),
                  child: const Icon(Icons.confirmation_number_rounded,
                      color: _teal, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Tokens Available',
                        style: TextStyle(fontSize: 11,
                            color: _textSec,
                            fontWeight: FontWeight.w500)),
                    const SizedBox(height: 4),
                    Text(
                      maxT > 0
                          ? '${maxT - issued} remaining'
                          : 'Open queue',
                      style: const TextStyle(fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: _teal),
                    ),
                    if (maxT > 0)
                      Text('$issued of $maxT tokens issued',
                          style: const TextStyle(
                              fontSize: 11, color: _textSec)),
                  ],
                )),
                // Your estimated token number preview
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(children: [
                    const Text('Your Token',
                        style: TextStyle(fontSize: 9,
                            color: Colors.white70)),
                    const SizedBox(height: 2),
                    Text('#${issued + 1}',
                        style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: -1)),
                  ]),
                ),
              ]),
            ),

          // ── Capacity bar (only when maxT is set) ────────
          if (maxT > 0) ...[
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Queue capacity',
                    style: const TextStyle(
                        fontSize: 11, color: _textSec)),
                Text('${(pct * 100).toStringAsFixed(0)}% filled',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: pct > 0.8
                            ? const Color(0xFFEF4444)
                            : pct > 0.5
                                ? const Color(0xFFF59E0B)
                                : const Color(0xFF10B981))),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 8,
                backgroundColor: const Color(0xFFE2E8F0),
                valueColor: AlwaysStoppedAnimation<Color>(
                  pct > 0.8
                      ? const Color(0xFFEF4444)
                      : pct > 0.5
                          ? const Color(0xFFF59E0B)
                          : const Color(0xFF10B981),
                ),
              ),
            ),
          ],

          // ── Stats row ────────────────────────────────────
          if (!full) ...[
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: _statTile(
                icon: Icons.people_rounded,
                label: 'Ahead of you',
                value: issued == 0 ? 'First!' : '$issued',
                color: issued == 0
                    ? const Color(0xFF10B981)
                    : const Color(0xFF64748B),
              )),
              const SizedBox(width: 10),
              Expanded(child: _statTile(
                icon: Icons.confirmation_number_rounded,
                label: 'Your Token',
                value: '#${issued + 1}',
                color: _teal,
              )),
            ]),

            // ── Info note ───────────────────────────────
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _teal.withOpacity(0.05),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _teal.withOpacity(0.2)),
              ),
              child:  Row(children: [
                Icon(Icons.info_outline_rounded,
                    size: 13, color: _teal),
                SizedBox(width: 8),
                Expanded(child: Text(
                  'You will get Token #${issued + 1}. '
                  'Track your live queue position in "My Bookings".',
                  style: TextStyle(fontSize: 11, color: _teal),
                )),
              ]),
            ),
          ],
        ],
      );
    });
  }

  Widget _statTile({
    required IconData icon,
    required String   label,
    required String   value,
    required Color    color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(height: 4),
        Text(value,
            style: TextStyle(fontSize: 14,
                fontWeight: FontWeight.w800, color: color)),
        const SizedBox(height: 2),
        Text(label,
            style: const TextStyle(fontSize: 10, color: _textSec),
            textAlign: TextAlign.center),
      ]),
    );
  }

  Widget _slotHint(IconData icon, String msg) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
          color: _fieldBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _border)),
      child: Column(children: [
        Icon(icon, color: _border, size: 32),
        const SizedBox(height: 8),
        Text(msg,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: _textSec)),
      ]),
    );
  }

  Widget _infoBox({
    required Color   color,
    required IconData icon,
    required String  text,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.3))),
      child: Row(children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 10),
        Expanded(child: Text(text,
            style: TextStyle(fontSize: 13, color: color))),
      ]),
    );
  }

  // ── APPOINTMENT TYPE ──────────────────────────────────────────
  Widget _buildTypeDropdown() {
    return Obx(() => Container(
          decoration: BoxDecoration(
              color: _fieldBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _border)),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: controller.appointmentType.value,
              isExpanded: true,
              dropdownColor: Colors.white,
              icon: const Icon(Icons.keyboard_arrow_down_rounded,
                  color: _teal),
              style: const TextStyle(fontSize: 14, color: _textPrimary),
              items: controller.appointmentTypes
                  .map((t) => DropdownMenuItem(
                      value: t,
                      child: Text(t,
                          style: const TextStyle(color: _textPrimary))))
                  .toList(),
              onChanged: (val) {
                if (val != null) controller.appointmentType.value = val;
              },
            ),
          ),
        ));
  }

  // ── VOICE / NOTES SECTION ─────────────────────────────────────
  Widget _buildVoiceNotesSection() {
    final vc = controller.voiceController;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Obx(() {
          final isMl = vc.isMalayalamSelected;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Recording Language',
                  style: TextStyle(fontSize: 12,
                      fontWeight: FontWeight.w500, color: _textSec)),
              const SizedBox(height: 8),
              Row(children: [
                _langPill(flag: '🇮🇳', label: 'English',
                    isSelected: !isMl, onTap: vc.switchToEnglish),
                const SizedBox(width: 8),
                _langPill(
                  flag: '🇮🇳', label: 'മലയാളം',
                  isSelected: isMl, isHighlighted: true,
                  onTap: vc.switchToMalayalam,
                  trailing: vc.isMalayalamAvailable.value
                      ? null
                      : const Icon(Icons.download_rounded,
                          size: 13, color: Color(0xFFF59E0B)),
                ),
              ]),
              if (!vc.isMalayalamAvailable.value) ...[
                const SizedBox(height: 8),
                _infoBox(
                  color: const Color(0xFFF59E0B),
                  icon: Icons.info_outline_rounded,
                  text: 'Malayalam speech not installed. '
                      'Tap മലയാളം to see how to install it.',
                ),
              ],
              if (vc.availableLocales.length > 3) ...[
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(color: _fieldBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _border)),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 4),
                  child: Row(children: [
                    const Icon(Icons.language_rounded,
                        size: 15, color: _textSec),
                    const SizedBox(width: 8),
                    Expanded(child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: vc.selectedLocale.value,
                        isExpanded: true,
                        dropdownColor: Colors.white,
                        style: const TextStyle(
                            fontSize: 12, color: _textPrimary),
                        isDense: true,
                        hint: const Text('Other languages...',
                            style: TextStyle(
                                fontSize: 12, color: _textSec)),
                        icon: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: _teal, size: 18),
                        items: vc.availableLocales.map((locale) {
                          final isCurrent =
                              locale.localeId == vc.selectedLocale.value;
                          return DropdownMenuItem(
                            value: locale.localeId,
                            child: Text(locale.name,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: isCurrent
                                        ? _teal : _textPrimary,
                                    fontWeight: isCurrent
                                        ? FontWeight.w600
                                        : FontWeight.normal)),
                          );
                        }).toList(),
                        onChanged: (id) {
                          if (id != null) vc.changeLocale(id);
                        },
                      ),
                    )),
                  ]),
                ),
              ],
            ],
          );
        }),

        const SizedBox(height: 16),

        Obx(() {
          final listening    = vc.isListening.value;
          final initializing = vc.isInitializing.value;
          final words        = vc.recognizedWords.value;
          final isMl         = vc.isMalayalamSelected;

          return Column(children: [
            Center(
              child: AvatarGlow(
                animate: listening,
                glowColor: listening
                    ? const Color(0xFFEF4444) : _teal,
                duration: const Duration(milliseconds: 2000),
                repeat: true,
                child: GestureDetector(
                  onTap: initializing ? null : vc.toggleListening,
                  child: Container(
                    width: 72, height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: listening
                          ? const Color(0xFFEF4444) : _teal,
                      boxShadow: [
                        BoxShadow(
                          color: (listening
                              ? const Color(0xFFEF4444)
                              : _teal).withOpacity(0.30),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: initializing
                        ? const Center(child: SizedBox(
                            width: 24, height: 24,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2)))
                        : Icon(
                            listening
                                ? Icons.stop_rounded
                                : Icons.mic_rounded,
                            color: Colors.white, size: 32),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _teal.withOpacity(0.08),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _teal.withOpacity(0.25)),
              ),
              child: Text(isMl ? '🇮🇳  മലയാളം' : '🇮🇳  English',
                  style: const TextStyle(fontSize: 11,
                      fontWeight: FontWeight.w600, color: _teal)),
            ),
            const SizedBox(height: 6),
            Text(
              initializing
                  ? 'Initializing microphone...'
                  : listening
                      ? isMl
                          ? '🔴  ശ്രദ്ധിക്കുന്നു — നിർത്താൻ ടാപ്പ് ചെയ്യുക'
                          : '🔴  Listening — tap to stop'
                      : isMl
                          ? 'ലക്ഷണങ്ങൾ പറയാൻ മൈക്ക് ടാപ്പ് ചെയ്യുക'
                          : 'Tap mic to record your symptoms',
              style: TextStyle(
                fontSize: 12,
                fontWeight:
                    listening ? FontWeight.w600 : FontWeight.normal,
                color: listening
                    ? const Color(0xFFEF4444) : _textSec,
              ),
              textAlign: TextAlign.center,
            ),
            if (listening && words.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _teal.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _teal.withOpacity(0.3)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.record_voice_over_rounded,
                        color: _teal, size: 16),
                    const SizedBox(width: 8),
                    Expanded(child: Text(words,
                        style: const TextStyle(fontSize: 13,
                            color: _textPrimary,
                            fontStyle: FontStyle.italic))),
                  ],
                ),
              ),
            ],
          ]);
        }),

        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Notes',
                style: TextStyle(fontSize: 13,
                    fontWeight: FontWeight.w500, color: _textPrimary)),
            TextButton.icon(
              onPressed: controller.voiceController.clearNotes,
              icon: const Icon(Icons.clear_rounded, size: 14),
              label: const Text('Clear',
                  style: TextStyle(fontSize: 12)),
              style: TextButton.styleFrom(
                foregroundColor: _textSec,
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 4),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
              color: _fieldBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _border)),
          child: TextField(
            controller: controller.notesController,
            maxLines: 4,
            maxLength: 500,
            style: const TextStyle(color: _textPrimary, fontSize: 13),
            decoration: InputDecoration(
              hintText:
                  'Type symptoms here or tap the mic to speak '
                  '(English / മലയാളം)...',
              hintStyle: const TextStyle(
                  color: _textSec, fontSize: 13),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.all(14),
              counterStyle: const TextStyle(
                  color: _textSec, fontSize: 11),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: _teal.withOpacity(0.05),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _teal.withOpacity(0.2)),
          ),
          child: const Row(children: [
            Icon(Icons.info_outline_rounded, size: 14, color: _teal),
            SizedBox(width: 8),
            Expanded(child: Text(
              'Switch between English and മലയാളം using the buttons above.',
              style: TextStyle(fontSize: 11, color: _teal),
            )),
          ]),
        ),
      ],
    );
  }

  Widget _langPill({
    required String flag,
    required String label,
    required bool isSelected,
    bool isHighlighted = false,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    final Color activeColor =
        isHighlighted ? const Color(0xFFF59E0B) : _teal;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? activeColor.withOpacity(0.12) : _fieldBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: isSelected ? activeColor : _border,
              width: isSelected ? 1.5 : 1),
          boxShadow: isSelected
              ? [BoxShadow(color: activeColor.withOpacity(0.12),
                  blurRadius: 8, offset: const Offset(0, 2))]
              : [],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(flag, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 6),
          Text(label,
              style: TextStyle(fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? activeColor : _textSec)),
          if (trailing != null) ...[
            const SizedBox(width: 4), trailing,
          ],
        ]),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // SUMMARY CARD — shows token # instead of time slot
  // ═══════════════════════════════════════════════════════════
  Widget _buildSummaryCard() {
    return Obx(() {
      final doctor  = controller.selectedDoctor.value;
      final date    = controller.selectedDateStr.value;
      final type    = controller.appointmentType.value;
      final notes   = controller.notesObs.value;
      final issued  = controller.tokensIssuedToday.value;
      final nextTok = issued + 1;

      if (doctor == null && date.isEmpty) return const SizedBox.shrink();

      final double fee       = (doctor?['consultationFee'] as double?) ?? 0.0;
      final double amountDue = fee / 2;

      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _teal.withOpacity(0.3)),
          boxShadow: [
            BoxShadow(color: _teal.withOpacity(0.05),
                blurRadius: 20, offset: const Offset(0, 6)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(width: 4, height: 16,
                  decoration: BoxDecoration(
                      color: _teal,
                      borderRadius: BorderRadius.circular(2))),
              const SizedBox(width: 8),
              const Text('Appointment Summary',
                  style: TextStyle(fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: _textPrimary)),
            ]),
            const SizedBox(height: 16),

            if (doctor != null)
              _summaryRow(Icons.person_rounded, 'Doctor',
                  'Dr. ${doctor['fullName']} • ${doctor['specialization']}'),

            if (date.isNotEmpty) ...[
              const SizedBox(height: 10),
              _summaryRow(Icons.calendar_today_rounded, 'Date', date),
            ],

            // Token number (replaces timeSlot)
            if (doctor != null && date.isNotEmpty) ...[
              const SizedBox(height: 10),
              _summaryRow(
                  Icons.confirmation_number_rounded, 'Token',
                  '#$nextTok (estimated — confirmed on booking)'),
            ],

            const SizedBox(height: 10),
            _summaryRow(Icons.medical_services_rounded, 'Type', type),

            if (notes.isNotEmpty) ...[
              const SizedBox(height: 10),
              _summaryRow(Icons.notes_outlined, 'Notes', notes),
            ],

            if (fee > 0) ...[
              const SizedBox(height: 16),
              Divider(height: 1, color: _border),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Consultation Fee',
                      style: TextStyle(fontSize: 12,
                          color: _textSec,
                          fontWeight: FontWeight.w500)),
                  Text('₹${fee.toStringAsFixed(0)}',
                      style: const TextStyle(fontSize: 13,
                          color: _textPrimary,
                          fontWeight: FontWeight.w600)),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: _teal.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: _teal.withOpacity(0.25)),
                ),
                child: Row(
                  mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Pay Now (50% advance)',
                        style: TextStyle(fontSize: 13,
                            color: _teal,
                            fontWeight: FontWeight.w700)),
                    Text('₹${amountDue.toStringAsFixed(0)}',
                        style: const TextStyle(fontSize: 16,
                            color: _teal,
                            fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Remaining at clinic',
                      style: TextStyle(
                          fontSize: 11, color: _textSec)),
                  Text('₹${amountDue.toStringAsFixed(0)}',
                      style: const TextStyle(fontSize: 12,
                          color: _textSec,
                          fontWeight: FontWeight.w500)),
                ],
              ),
            ],
          ],
        ),
      );
    });
  }

  Widget _summaryRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
              color: _teal.withOpacity(0.08),
              borderRadius: BorderRadius.circular(7)),
          child: Icon(icon, size: 14, color: _teal),
        ),
        const SizedBox(width: 10),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(fontSize: 11,
                    color: _textSec,
                    fontWeight: FontWeight.w500)),
            Text(value,
                style: const TextStyle(fontSize: 13,
                    color: _textPrimary,
                    fontWeight: FontWeight.w600)),
          ],
        )),
      ],
    );
  }

  // ── CONFIRM BUTTON ─────────────────────────────────────────────
  Widget _buildConfirmButton() {
    return Obx(() {
      final fee =
          (controller.selectedDoctor.value?['consultationFee']
              as double?) ?? 0.0;
      final amountDue = fee / 2;
      final full = controller.maxTokensPerDay.value > 0 &&
          controller.tokensIssuedToday.value >=
              controller.maxTokensPerDay.value;

      return Container(
        width: double.infinity,
        height: 54,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          boxShadow: full
              ? []
              : [
                  BoxShadow(color: _teal.withOpacity(0.25),
                      blurRadius: 16, offset: const Offset(0, 6)),
                ],
        ),
        child: ElevatedButton(
          onPressed: (controller.isBooking.value || full)
              ? null
              : controller.confirmBooking,
          style: ElevatedButton.styleFrom(
            backgroundColor: full
                ? const Color(0xFFEF4444) : _teal,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14)),
            elevation: 0,
            disabledBackgroundColor: full
                ? const Color(0xFFEF4444).withOpacity(0.5)
                : _teal.withOpacity(0.4),
          ),
          child: controller.isBooking.value
              ? const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(width: 20, height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white))),
                    SizedBox(width: 12),
                    Text('Processing…',
                        style: TextStyle(fontSize: 15,
                            fontWeight: FontWeight.w600)),
                  ],
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(full
                        ? Icons.block_rounded
                        : fee > 0
                            ? Icons.payment_rounded
                            : Icons.confirmation_number_rounded,
                        size: 20),
                    const SizedBox(width: 10),
                    Text(
                      full
                          ? 'No Tokens Available'
                          : fee > 0
                              ? 'Pay ₹${amountDue.toStringAsFixed(0)} & Get Token'
                              : 'Get Token (Free)',
                      style: const TextStyle(fontSize: 15,
                          fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
        ),
      );
    });
  }
}