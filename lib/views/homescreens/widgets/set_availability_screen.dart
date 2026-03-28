import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:medimeet_app/viewmodels/set_availability_controller.dart';

class SetAvailabilityScreen extends StatelessWidget {
  const SetAvailabilityScreen({Key? key}) : super(key: key);

  static const Color _bg          = Color(0xFFFFFFFF);
  static const Color _card        = Color(0xFFF6F8FA);
  static const Color _teal        = Color(0xFF0EA5A0);
  static const Color _border      = Color(0xFFD0D7DE);
  static const Color _textPrimary = Color(0xFF1A1F2E);
  static const Color _textSec     = Color(0xFF6E7781);

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(SetAvailabilityController());

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              size: 19, color: _textPrimary),
          onPressed: () => Get.back(),
        ),
        title: const Text('Set Availability',
            style: TextStyle(fontSize: 17,
                fontWeight: FontWeight.w700, color: _textPrimary)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: _border),
        ),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator(color: _teal));
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildWorkingDaysCard(controller),
              const SizedBox(height: 16),
              _buildWorkingHoursCard(context, controller),
              const SizedBox(height: 16),
              _buildBreakTimeCard(context, controller),
              const SizedBox(height: 16),
              _buildMaxAppointmentsCard(controller),
              const SizedBox(height: 28),
              _buildSaveButton(controller),
              const SizedBox(height: 24),
            ],
          ),
        );
      }),
    );
  }

  // ── SECTION CARD WRAPPER ─────────────────────────────────
  Widget _sectionCard({
    required String title,
    required Widget child,
    IconData? icon,
    Color? accent,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            if (icon != null) ...[
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: (accent ?? _teal).withOpacity(0.10),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 16, color: accent ?? _teal),
              ),
              const SizedBox(width: 10),
            ],
            Text(title,
                style: const TextStyle(fontSize: 14,
                    fontWeight: FontWeight.w700, color: _textPrimary)),
          ]),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  // ── WORKING DAYS ─────────────────────────────────────────
  Widget _buildWorkingDaysCard(SetAvailabilityController c) {
    return _sectionCard(
      title: 'Working Days',
      icon: Icons.calendar_month_rounded,
      child: Obx(() => Wrap(
            spacing: 10,
            runSpacing: 10,
            children: c.allDays.map((day) {
              final selected = c.selectedDays.contains(day);
              return GestureDetector(
                onTap: () => c.toggleDay(day),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: selected ? _teal : _bg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: selected ? _teal : _border,
                      width: selected ? 1.5 : 1,
                    ),
                    boxShadow: selected
                        ? [BoxShadow(color: _teal.withOpacity(0.18),
                            blurRadius: 8, offset: const Offset(0, 3))]
                        : [],
                  ),
                  child: Text(day,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : _textSec)),
                ),
              );
            }).toList(),
          )),
    );
  }

  // ── WORKING HOURS ────────────────────────────────────────
  Widget _buildWorkingHoursCard(
      BuildContext context, SetAvailabilityController c) {
    return _sectionCard(
      title: 'Working Hours',
      icon: Icons.access_time_rounded,
      child: Obx(() => Row(children: [
            Expanded(child: _timeTile(context,
                label: 'Start Time',
                time: c.fromTime.value,
                onTap: () async {
                  final p = await showTimePicker(
                    context: context,
                    initialTime: c.fromTime.value,
                    builder: (ctx, child) => _timePickerTheme(ctx, child),
                  );
                  if (p != null) c.fromTime.value = p;
                })),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Column(children: [
                const SizedBox(height: 18),
                Container(width: 28, height: 2,
                    decoration: BoxDecoration(
                        color: _border,
                        borderRadius: BorderRadius.circular(1))),
              ]),
            ),
            Expanded(child: _timeTile(context,
                label: 'End Time',
                time: c.toTime.value,
                onTap: () async {
                  final p = await showTimePicker(
                    context: context,
                    initialTime: c.toTime.value,
                    builder: (ctx, child) => _timePickerTheme(ctx, child),
                  );
                  if (p != null) c.toTime.value = p;
                })),
          ])),
    );
  }

  Widget _timeTile(BuildContext context,
      {required String label,
      required TimeOfDay time,
      required VoidCallback onTap}) {
    final c = Get.find<SetAvailabilityController>();
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
            color: _bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _border)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: const TextStyle(fontSize: 11, color: _textSec)),
          const SizedBox(height: 6),
          Row(children: [
            const Icon(Icons.schedule_rounded, size: 15, color: _teal),
            const SizedBox(width: 6),
            Text(c.formatTimeOfDay(time),
                style: const TextStyle(fontSize: 14,
                    fontWeight: FontWeight.w700, color: _textPrimary)),
          ]),
        ]),
      ),
    );
  }

  Widget _timePickerTheme(BuildContext context, Widget? child) {
    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: const ColorScheme.light(
          primary: _teal,
          surface: _card,
          onSurface: _textPrimary,
        ),
      ),
      child: child!,
    );
  }

  // ── BREAK TIME ───────────────────────────────────────────
  Widget _buildBreakTimeCard(
      BuildContext context, SetAvailabilityController c) {
    return _sectionCard(
      title: 'Break Time',
      icon: Icons.free_breakfast_rounded,
      accent: const Color(0xFFF59E0B),
      child: Obx(() => Column(children: [
            Row(children: [
              Obx(() => Switch.adaptive(
                    value: c.hasBreak.value,
                    onChanged: (v) => c.hasBreak.value = v,
                    activeColor: const Color(0xFFF59E0B),
                  )),
              const SizedBox(width: 8),
              Text(
                c.hasBreak.value ? 'Break enabled' : 'No break',
                style: const TextStyle(fontSize: 13,
                    color: _textSec, fontWeight: FontWeight.w500),
              ),
            ]),
            if (c.hasBreak.value) ...[
              const SizedBox(height: 14),
              Row(children: [
                Expanded(child: _breakTimeTile(context, c,
                    label: 'Break Start',
                    time: c.breakFromTime.value,
                    isFrom: true)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Container(width: 28, height: 2, color: _border),
                ),
                Expanded(child: _breakTimeTile(context, c,
                    label: 'Break End',
                    time: c.breakToTime.value,
                    isFrom: false)),
              ]),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withOpacity(0.06),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: const Color(0xFFF59E0B).withOpacity(0.2)),
                ),
                child: const Row(children: [
                  Icon(Icons.info_outline_rounded,
                      size: 13, color: Color(0xFFF59E0B)),
                  SizedBox(width: 8),
                  Expanded(child: Text(
                    'The nurse will announce the break to patients '
                    'from the Token Queue tab.',
                    style: TextStyle(
                        fontSize: 11, color: Color(0xFFF59E0B)),
                  )),
                ]),
              ),
            ],
          ])),
    );
  }

  Widget _breakTimeTile(
    BuildContext context,
    SetAvailabilityController c, {
    required String label,
    required TimeOfDay time,
    required bool isFrom,
  }) {
    return GestureDetector(
      onTap: () async {
        final p = await showTimePicker(
          context: context,
          initialTime: time,
          builder: (ctx, child) => _timePickerTheme(ctx, child),
        );
        if (p != null) {
          if (isFrom) c.breakFromTime.value = p;
          else        c.breakToTime.value   = p;
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
            color: _bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _border)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: const TextStyle(fontSize: 11, color: _textSec)),
          const SizedBox(height: 6),
          Row(children: [
            const Icon(Icons.schedule_rounded,
                size: 15, color: Color(0xFFF59E0B)),
            const SizedBox(width: 6),
            Text(c.formatTimeOfDay(time),
                style: const TextStyle(fontSize: 14,
                    fontWeight: FontWeight.w700, color: _textPrimary)),
          ]),
        ]),
      ),
    );
  }

  // ── MAX APPOINTMENTS ─────────────────────────────────────
  Widget _buildMaxAppointmentsCard(SetAvailabilityController c) {
    return _sectionCard(
      title: 'Max Appointments / Day',
      icon: Icons.people_alt_rounded,
      accent: const Color(0xFF22C55E),
      child: Obx(() => Column(children: [
            Row(children: [
              _counterBtn(Icons.remove_rounded, () {
                if (c.maxAppointments.value > 0) c.maxAppointments.value--;
              }),
              const SizedBox(width: 16),
              Expanded(child: Center(
                child: Text(
                  c.maxAppointments.value == 0
                      ? 'Unlimited'
                      : '${c.maxAppointments.value}',
                  style: const TextStyle(fontSize: 20,
                      fontWeight: FontWeight.w800, color: _textPrimary),
                ),
              )),
              const SizedBox(width: 16),
              _counterBtn(Icons.add_rounded, () {
                c.maxAppointments.value++;
              }),
            ]),
            const SizedBox(height: 8),
            Text(
              c.maxAppointments.value == 0
                  ? 'Set to 0 for unlimited appointments'
                  : 'Patients cannot book more than '
                    '${c.maxAppointments.value} slots per day',
              style: const TextStyle(fontSize: 11, color: _textSec),
              textAlign: TextAlign.center,
            ),
          ])),
    );
  }

  Widget _counterBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
            color: _bg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _border)),
        child: Icon(icon, size: 20, color: _textPrimary),
      ),
    );
  }

  // ── SAVE BUTTON ──────────────────────────────────────────
  Widget _buildSaveButton(SetAvailabilityController c) {
    return Obx(() => SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: c.isSaving.value ? null : c.saveAvailability,
            icon: c.isSaving.value
                ? const SizedBox(width: 16, height: 16,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.save_rounded, size: 18),
            label: Text(c.isSaving.value ? 'Saving…' : 'Save Availability'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _teal,
              foregroundColor: Colors.white,
              disabledBackgroundColor: _teal.withOpacity(0.5),
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              elevation: 0,
              textStyle: const TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
        ));
  }
}