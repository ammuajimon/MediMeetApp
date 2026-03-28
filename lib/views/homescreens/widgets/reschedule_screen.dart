import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:medimeet_app/viewmodels/reschedule_controller.dart';

class RescheduleScreen extends StatefulWidget {
  final Map<String, dynamic> appointment;
  final String               appointmentId;

  const RescheduleScreen({
    Key? key,
    required this.appointment,
    required this.appointmentId,
  }) : super(key: key);

  @override
  State<RescheduleScreen> createState() => _RescheduleScreenState();
}

class _RescheduleScreenState extends State<RescheduleScreen> {
  late final RescheduleController _ctrl;

  static const Color _bg          = Color(0xFFFFFFFF);
  static const Color _card        = Color(0xFFF6F8FA);
  static const Color _teal        = Color(0xFF0EA5A0);
  static const Color _border      = Color(0xFFD0D7DE);
  static const Color _textPrimary = Color(0xFF1A1F2E);
  static const Color _textSec     = Color(0xFF6E7781);
  static const Color _amber       = Color(0xFFF59E0B);
  static const Color _green       = Color(0xFF22C55E);
  static const Color _red         = Color(0xFFEF4444);

  @override
  void initState() {
    super.initState();
    _ctrl = Get.put(RescheduleController());
    _ctrl.reset();
  }

  // ── Getters ───────────────────────────────────────────────────────────────
  String get _doctorName     => widget.appointment['doctorName']     ?? 'Doctor';
  String get _specialization => widget.appointment['specialization'] ?? '';
  String get _doctorId       => widget.appointment['doctorId']       ?? '';
  String get _oldDate        => widget.appointment['date']           ?? '';
  int    get _oldToken       => (widget.appointment['tokenNumber'] is int
      ? widget.appointment['tokenNumber'] as int
      : (widget.appointment['tokenNumber'] as num?)?.toInt() ?? 0);
  int    get _rescheduleCount =>
      (widget.appointment['rescheduleCount'] ?? 0) as int;
  int    get _remaining =>
      RescheduleController.maxReschedules - _rescheduleCount - 1;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded,
              size: 18, color: _textPrimary),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          'Reschedule Appointment',
          style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: _textPrimary),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: _border, height: 1),
        ),
      ),
      body: Obx(() {
        if (_ctrl.isLoading.value) {
          return const Center(
              child: CircularProgressIndicator(color: _teal));
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildCurrentApptCard(),
              const SizedBox(height: 8),
              _buildRescheduleCountBadge(),
              const SizedBox(height: 8),
              _buildRescheduleInfoBanner(),
              const SizedBox(height: 24),
              _buildSectionLabel('1', 'Choose a New Date'),
              const SizedBox(height: 12),
              _buildDatePicker(),
              const SizedBox(height: 24),
              // ── STEP 2: TOKEN AVAILABILITY (replaces time-slot picker) ──
              _buildSectionLabel('2', 'Token Availability'),
              const SizedBox(height: 12),
              _buildTokenAvailabilityPanel(),
              const SizedBox(height: 24),
              _buildSectionLabel('3', 'Reason for Rescheduling'),
              const SizedBox(height: 12),
              _buildReasonPicker(),
              const SizedBox(height: 32),
              _buildConfirmButton(),
              const SizedBox(height: 24),
            ],
          ),
        );
      }),
    );
  }

  // ── Reschedule info banner ────────────────────────────────────────────────
  Widget _buildRescheduleInfoBanner() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _teal.withOpacity(0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _teal.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.info_outline_rounded, size: 15, color: _teal),
            const SizedBox(width: 8),
            const Text('Reschedule Rules',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _teal)),
          ]),
          const SizedBox(height: 8),
          _ruleRow(
              'Maximum ${RescheduleController.maxReschedules} reschedules '
              'per appointment'),
          _ruleRow(
              'Cannot reschedule within '
              '${RescheduleController.blockBeforeHours} hours '
              'of the appointment date'),
          _ruleRow('A new token will be issued for the new date'),
          _ruleRow('Doctor will be notified of the reschedule'),
        ],
      ),
    );
  }

  Widget _ruleRow(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('•  ', style: TextStyle(color: _teal, fontSize: 12)),
        Expanded(
            child: Text(text,
                style: const TextStyle(fontSize: 12, color: _textSec))),
      ]),
    );
  }

  // ── Current appointment card ──────────────────────────────────────────────
  Widget _buildCurrentApptCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _teal.withOpacity(0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _teal.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'CURRENT APPOINTMENT',
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: _teal,
                letterSpacing: 1),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: _teal.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _teal.withOpacity(0.2)),
              ),
              child: const Icon(Icons.person_rounded,
                  color: _teal, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Dr. $_doctorName',
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: _textPrimary)),
                  const SizedBox(height: 2),
                  Text(_specialization,
                      style: const TextStyle(
                          fontSize: 12, color: _textSec)),
                ],
              ),
            ),
          ]),
          const SizedBox(height: 12),
          // ── Show date + token (not time slot) ────────────────────────────
          Row(children: [
            _infoChip(Icons.calendar_today_rounded, _oldDate),
            const SizedBox(width: 8),
            _infoChip(Icons.confirmation_number_rounded,
                'Token #$_oldToken'),
          ]),
        ],
      ),
    );
  }

  Widget _infoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _border),
      ),
      child: Row(children: [
        Icon(icon, size: 12, color: _textSec),
        const SizedBox(width: 5),
        Text(label,
            style: const TextStyle(fontSize: 12, color: _textPrimary)),
      ]),
    );
  }

  // ── Reschedule count badge ────────────────────────────────────────────────
  Widget _buildRescheduleCountBadge() {
    final used  = _rescheduleCount;
    final max   = RescheduleController.maxReschedules;
    final color = _remaining > 0 ? _amber : _red;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(children: [
        Icon(Icons.info_outline_rounded, size: 16, color: color),
        const SizedBox(width: 8),
        Text(
          'Reschedules used: $used / $max  '
          '(${_remaining > 0 ? "$_remaining remaining" : "No more allowed"})',
          style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color),
        ),
      ]),
    );
  }

  // ── Step label ────────────────────────────────────────────────────────────
  Widget _buildSectionLabel(String step, String label) {
    return Row(children: [
      Container(
        width: 24, height: 24,
        decoration: const BoxDecoration(color: _teal, shape: BoxShape.circle),
        child: Center(
          child: Text(step,
              style: const TextStyle(
                  fontSize: 12,
                  color: Colors.white,
                  fontWeight: FontWeight.w700)),
        ),
      ),
      const SizedBox(width: 10),
      Text(label,
          style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _textPrimary)),
    ]);
  }

  // ── Date Picker ───────────────────────────────────────────────────────────
  Widget _buildDatePicker() {
    final now     = DateTime.now().toUtc()
        .add(const Duration(hours: 5, minutes: 30));
    final minDate = DateTime(now.year, now.month, now.day + 1);
    final maxDate = minDate.add(const Duration(days: 60));

    return Obx(() {
      final selected = _ctrl.selectedDate.value;
      return Container(
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _border),
        ),
        child: CalendarDatePicker(
          initialDate:   selected ?? minDate,
          firstDate:     minDate,
          lastDate:      maxDate,
          onDateChanged: (date) async {
            _ctrl.selectedDate.value  = date;
            _ctrl.selectedReason.value = '';
            // Load token availability for the chosen date
            await _ctrl.loadTokenAvailability(
              doctorId: _doctorId,
              date:     date,
            );
          },
        ),
      );
    });
  }

  // ════════════════════════════════════════════════════════════════════════════
  // STEP 2: TOKEN AVAILABILITY PANEL
  // Shows tokens issued / remaining for the selected date.
  // Mirrors the BookAppointmentScreen token panel exactly.
  // ════════════════════════════════════════════════════════════════════════════
  Widget _buildTokenAvailabilityPanel() {
    return Obx(() {
      // ── Guard: date not selected yet ─────────────────────────────────────
      if (_ctrl.selectedDate.value == null) {
        return _hintBox(
          Icons.confirmation_number_outlined,
          'Please select a date to see token availability',
        );
      }

      // ── Loading ───────────────────────────────────────────────────────────
      if (_ctrl.isTokensLoading.value) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(children: [
              CircularProgressIndicator(color: _teal),
              SizedBox(height: 10),
              Text('Checking token availability…',
                  style: TextStyle(fontSize: 12, color: _textSec)),
            ]),
          ),
        );
      }

      // ── Not loaded yet ───────────────────────────────────────────────────
      if (!_ctrl.tokenAvailabilityLoaded.value) {
        return _hintBox(Icons.confirmation_number_outlined,
            'Checking availability…');
      }

      final issued    = _ctrl.tokensIssuedForDate.value;
      final maxT      = _ctrl.maxTokensPerDay.value;
      final remaining = _ctrl.tokensRemaining;
      final full      = _ctrl.isFull;
      final nextTok   = _ctrl.estimatedNewToken;
      final pct       = _ctrl.capacityPercent;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          // ── Full / Available banner ───────────────────────────────────────
          if (full)
            _infoBoxColored(
              color: _red,
              icon:  Icons.block_rounded,
              text:  'No more tokens available for this date. '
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
                    color:  _teal.withOpacity(0.12),
                    shape:  BoxShape.circle,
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
                        style: TextStyle(
                            fontSize: 11,
                            color: _textSec,
                            fontWeight: FontWeight.w500)),
                    const SizedBox(height: 4),
                    Text(
                      maxT > 0
                          ? '$remaining remaining'
                          : 'Open queue',
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: _teal),
                    ),
                    if (maxT > 0)
                      Text('$issued of $maxT tokens issued',
                          style: const TextStyle(
                              fontSize: 11, color: _textSec)),
                  ],
                )),
                // Your estimated new token number
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(children: [
                    const Text('New Token',
                        style: TextStyle(
                            fontSize: 9, color: Colors.white70)),
                    const SizedBox(height: 2),
                    Text(
                      '#$nextTok',
                      style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: -1),
                    ),
                  ]),
                ),
              ]),
            ),

          // ── Capacity bar ──────────────────────────────────────────────────
          if (maxT > 0 && !full) ...[
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Queue capacity',
                    style: TextStyle(fontSize: 11, color: _textSec)),
                Text(
                  '${(pct * 100).toStringAsFixed(0)}% filled',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: pct > 0.8
                          ? _red
                          : pct > 0.5
                              ? _amber
                              : _green),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value:           pct,
                minHeight:       8,
                backgroundColor: const Color(0xFFE2E8F0),
                valueColor: AlwaysStoppedAnimation<Color>(
                  pct > 0.8
                      ? _red
                      : pct > 0.5
                          ? _amber
                          : _green,
                ),
              ),
            ),
          ],

          // ── Stats row ─────────────────────────────────────────────────────
          if (!full) ...[
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: _statTile(
                icon:  Icons.people_rounded,
                label: 'Ahead of you',
                value: issued == 0 ? 'First!' : '$issued',
                color: issued == 0 ? _green : const Color(0xFF64748B),
              )),
              const SizedBox(width: 10),
              Expanded(child: _statTile(
                icon:  Icons.confirmation_number_rounded,
                label: 'Your New Token',
                value: '#$nextTok',
                color: _teal,
              )),
            ]),

            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _teal.withOpacity(0.05),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _teal.withOpacity(0.2)),
              ),
              child: Row(children: [
                const Icon(Icons.info_outline_rounded,
                    size: 13, color: _teal),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'You will get Token #$nextTok on '
                    '${DateFormat('EEE, MMM d').format(_ctrl.selectedDate.value!)}. '
                    'Track your queue position in "My Bookings".',
                    style:
                        const TextStyle(fontSize: 11, color: _teal),
                  ),
                ),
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
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: color)),
        const SizedBox(height: 2),
        Text(label,
            style: const TextStyle(fontSize: 10, color: _textSec),
            textAlign: TextAlign.center),
      ]),
    );
  }

  // ── Reason Picker ─────────────────────────────────────────────────────────
  Widget _buildReasonPicker() {
    return Obx(() => Container(
          decoration: BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _border),
          ),
          child: Column(
            children:
                RescheduleController.rescheduleReasons.map((reason) {
              final isSelected = _ctrl.selectedReason.value == reason;
              return InkWell(
                onTap: () => _ctrl.selectedReason.value = reason,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 13),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? _teal.withOpacity(0.06)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(children: [
                    Icon(
                      isSelected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size:  20,
                      color: isSelected ? _teal : _textSec,
                    ),
                    const SizedBox(width: 12),
                    Text(reason,
                        style: TextStyle(
                          fontSize:   14,
                          fontWeight: isSelected
                              ? FontWeight.w600 : FontWeight.w400,
                          color: isSelected ? _textPrimary : _textSec,
                        )),
                  ]),
                ),
              );
            }).toList(),
          ),
        ));
  }

  // ── Confirm Button ────────────────────────────────────────────────────────
  Widget _buildConfirmButton() {
    return Obx(() {
      final dateSelected   = _ctrl.selectedDate.value != null;
      final reasonSelected = _ctrl.selectedReason.value.isNotEmpty;
      final loaded         = _ctrl.tokenAvailabilityLoaded.value;
      final full           = _ctrl.isFull;

      final canConfirm = dateSelected && reasonSelected && loaded && !full;

      return Column(
        children: [
          // ── Summary card (shown when ready to confirm) ──────────────────
          if (canConfirm) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: _teal.withOpacity(0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _teal.withOpacity(0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('RESCHEDULE SUMMARY',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _teal,
                          letterSpacing: 1)),
                  const SizedBox(height: 10),
                  _summaryRow(
                    Icons.calendar_today_rounded,
                    DateFormat('EEE, MMM d yyyy')
                        .format(_ctrl.selectedDate.value!),
                  ),
                  const SizedBox(height: 6),
                  _summaryRow(
                    Icons.confirmation_number_rounded,
                    'New Token #${_ctrl.estimatedNewToken} '
                    '(confirmed on booking)',
                  ),
                  const SizedBox(height: 6),
                  _summaryRow(
                    Icons.info_outline_rounded,
                    _ctrl.selectedReason.value,
                  ),
                  const SizedBox(height: 8),
                  Row(children: [
                    const Icon(Icons.notifications_active_rounded,
                        size: 13, color: _teal),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Text(
                        'Dr. will be notified of your reschedule',
                        style: TextStyle(fontSize: 11, color: _teal),
                      ),
                    ),
                  ]),
                ],
              ),
            ),
          ],

          // ── Full warning ────────────────────────────────────────────────
          if (loaded && full) ...[
            _infoBoxColored(
              color: _red,
              icon:  Icons.block_rounded,
              text:  'No tokens available for the selected date. '
                     'Please pick a different date.',
            ),
            const SizedBox(height: 16),
          ],

          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: canConfirm ? _onConfirm : null,
              icon: const Icon(
                  Icons.check_circle_outline_rounded, size: 18),
              label: Text(
                full
                    ? 'No Tokens Available — Choose Another Date'
                    : 'Confirm Reschedule',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor:         _teal,
                foregroundColor:         Colors.white,
                disabledBackgroundColor: _border,
                disabledForegroundColor: _textSec,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13)),
                textStyle: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      );
    });
  }

  Widget _summaryRow(IconData icon, String text) {
    return Row(children: [
      Icon(icon, size: 14, color: _teal),
      const SizedBox(width: 8),
      Expanded(
          child: Text(text,
              style: const TextStyle(
                  fontSize: 13,
                  color: _textPrimary,
                  fontWeight: FontWeight.w500))),
    ]);
  }

  Widget _hintBox(IconData icon, String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      child: Column(children: [
        Icon(icon, size: 32, color: _border),
        const SizedBox(height: 8),
        Text(text,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: _textSec)),
      ]),
    );
  }

  Widget _infoBoxColored({
    required Color    color,
    required IconData icon,
    required String   text,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 10),
        Expanded(
            child: Text(text,
                style: TextStyle(fontSize: 13, color: color))),
      ]),
    );
  }

  // ── Confirm reschedule ────────────────────────────────────────────────────
  Future<void> _onConfirm() async {
    final ok = await Get.dialog<bool>(
      AlertDialog(
        backgroundColor: _bg,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: const Text('Confirm Reschedule',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _textPrimary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your current appointment (Token #$_oldToken) will be '
              'cancelled and a new token #${_ctrl.estimatedNewToken} '
              'will be issued for '
              '${DateFormat('EEE, MMM d').format(_ctrl.selectedDate.value!)}.\n\n'
              'Proceed?',
              style: const TextStyle(fontSize: 13, color: _textSec),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _teal.withOpacity(0.06),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _teal.withOpacity(0.2)),
              ),
              child: const Row(children: [
                Icon(Icons.notifications_active_rounded,
                    size: 13, color: _teal),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Dr. will be notified of this reschedule.',
                    style: TextStyle(fontSize: 11, color: _teal),
                  ),
                ),
              ]),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Get.back(result: false),
              child: const Text('Cancel',
                  style: TextStyle(color: _textSec))),
          ElevatedButton(
              onPressed: () => Get.back(result: true),
              style: ElevatedButton.styleFrom(
                backgroundColor: _teal,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Yes, Reschedule')),
        ],
      ),
    );

    if (ok != true) return;

    final success = await _ctrl.performReschedule(
      oldAppointment:   widget.appointment,
      oldAppointmentId: widget.appointmentId,
      newDate:          _ctrl.selectedDate.value!,
      reason:           _ctrl.selectedReason.value,
    );

    if (success) {
      Get.back();
      Get.snackbar(
        '✅ Rescheduled!',
        'Your appointment has been rescheduled. '
        'New token #${_ctrl.estimatedNewToken} issued. '
        'Dr. $_doctorName has been notified.',
        snackPosition:   SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF10B981).withOpacity(0.1),
        colorText:       const Color(0xFF10B981),
        duration:        const Duration(seconds: 4),
        margin:          const EdgeInsets.all(16),
        borderRadius:    12,
      );
    }
  }
}