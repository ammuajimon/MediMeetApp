import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:medimeet_app/viewmodels/referal_controller.dart';

class ReferralScreen extends StatefulWidget {
  final Map<String, dynamic> appointment;
  final String               appointmentId;
  final String               referringDoctorName;
  final String               referringHospitalName;
  final String               referringHospitalId;

  const ReferralScreen({
    Key? key,
    required this.appointment,
    required this.appointmentId,
    required this.referringDoctorName,
    required this.referringHospitalName,
    required this.referringHospitalId,
  }) : super(key: key);

  @override
  State<ReferralScreen> createState() => _ReferralScreenState();
}

class _ReferralScreenState extends State<ReferralScreen> {
  late final ReferralController  _ctrl;
  final TextEditingController    _notesCtrl = TextEditingController();

  static const Color _bg          = Color(0xFFFFFFFF);
  static const Color _card        = Color(0xFFF6F8FA);
  static const Color _teal        = Color(0xFF0EA5A0);
  static const Color _purple      = Color(0xFF8B5CF6);
  static const Color _border      = Color(0xFFD0D7DE);
  static const Color _textPrimary = Color(0xFF1A1F2E);
  static const Color _textSec     = Color(0xFF6E7781);
  static const Color _green       = Color(0xFF22C55E);
  static const Color _amber       = Color(0xFFF59E0B);

  @override
  void initState() {
    super.initState();
    _ctrl = Get.put(ReferralController());
    _ctrl.reset();
    _ctrl.loadHospitals(
        excludeHospitalId: widget.referringHospitalId.isNotEmpty
            ? widget.referringHospitalId
            : null);
    _notesCtrl.addListener(() => _ctrl.referralNotes.value = _notesCtrl.text);
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  String get _patientName => widget.appointment['patientName'] ?? 'Patient';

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
        title: const Text('Refer Patient',
            style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: _textPrimary)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: _border, height: 1),
        ),
      ),
      body: Obx(() {
        if (_ctrl.isSubmitting.value) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(color: _teal),
                SizedBox(height: 16),
                Text('Sending referral…',
                    style: TextStyle(fontSize: 14, color: _textSec)),
              ],
            ),
          );
        }
        return Column(
          children: [
            _buildStepIndicator(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildPatientCard(),
                    const SizedBox(height: 20),
                    _buildCurrentStep(),
                  ],
                ),
              ),
            ),
            _buildBottomBar(),
          ],
        );
      }),
    );
  }

  // ── Step indicator (3 steps) ──────────────────────────────
  Widget _buildStepIndicator() {
    const steps = ['Hospital', 'Reason', 'Confirm'];
    return Container(
      color: _card,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Obx(() {
        final current = _ctrl.currentStep.value;
        return Row(
          children: List.generate(steps.length, (i) {
            final isDone   = i < current;
            final isActive = i == current;
            return Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          width: 30, height: 30,
                          decoration: BoxDecoration(
                            color: isDone ? _green : isActive ? _teal : _border,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: isDone
                                ? const Icon(Icons.check_rounded,
                                    size: 16, color: Colors.white)
                                : Text('${i + 1}',
                                    style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: isActive
                                            ? Colors.white
                                            : _textSec)),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(steps[i],
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: isActive
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                                color: isActive ? _teal : _textSec)),
                      ],
                    ),
                  ),
                  if (i < steps.length - 1)
                    Expanded(
                      child: Container(
                        height: 2,
                        margin: const EdgeInsets.only(bottom: 18),
                        color: i < current ? _green : _border,
                      ),
                    ),
                ],
              ),
            );
          }),
        );
      }),
    );
  }

  // ── Patient card ─────────────────────────────────────────
  Widget _buildPatientCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _purple.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _purple.withOpacity(0.25)),
      ),
      child: Row(children: [
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(
            color: _purple.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.person_rounded, color: _purple, size: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('REFERRING PATIENT',
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: _purple,
                    letterSpacing: 1)),
            const SizedBox(height: 3),
            Text(_patientName,
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _textPrimary)),
            const SizedBox(height: 2),
            Text(
              'From: Dr. ${widget.referringDoctorName} · '
              '${widget.referringHospitalName}',
              style: const TextStyle(fontSize: 11, color: _textSec),
              overflow: TextOverflow.ellipsis,
            ),
          ]),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: _purple.withOpacity(0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text('Referral',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: _purple)),
        ),
      ]),
    );
  }

  Widget _buildCurrentStep() {
    return Obx(() {
      switch (_ctrl.currentStep.value) {
        case 0:  return _buildStepHospital();
        case 1:  return _buildStepReason();
        case 2:  return _buildStepConfirm();
        default: return _buildStepHospital();
      }
    });
  }

  // ── Step 0: Hospital ──────────────────────────────────────
  Widget _buildStepHospital() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepLabel('Select Receiving Hospital'),
        const SizedBox(height: 4),
        const Text(
          'Choose the hospital to refer this patient to. '
          'The hospital admin will assign a doctor and date.',
          style: TextStyle(fontSize: 12, color: _textSec),
        ),
        const SizedBox(height: 16),
        if (_ctrl.isLoadingHospitals.value)
          const Center(
              child: Padding(
                  padding: EdgeInsets.all(32),
                  child: CircularProgressIndicator(color: _teal)))
        else if (_ctrl.hospitals.isEmpty)
          _emptyBox(Icons.local_hospital_outlined, 'No other hospitals found.')
        else
          ...(_ctrl.hospitals.map((h) {
            final isSelected =
                _ctrl.selectedHospital.value?['hospitalId'] == h['hospitalId'];
            return GestureDetector(
              onTap: () => _ctrl.selectedHospital.value = h,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isSelected ? _teal.withOpacity(0.06) : _card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? _teal : _border,
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Row(children: [
                  Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? _teal.withOpacity(0.12)
                          : _border.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.local_hospital_rounded,
                        color: isSelected ? _teal : _textSec, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(h['hospitalName'],
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: isSelected ? _teal : _textPrimary)),
                        if ((h['district'] as String).isNotEmpty)
                          Text(h['district'],
                              style: const TextStyle(
                                  fontSize: 11, color: _textSec)),
                      ],
                    ),
                  ),
                  if (isSelected)
                    const Icon(Icons.check_circle_rounded,
                        color: _teal, size: 20),
                ]),
              ),
            );
          }).toList()),
      ],
    );
  }

  // ── Step 1: Reason ────────────────────────────────────────
  Widget _buildStepReason() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepLabel('Reason for Referral'),
        const SizedBox(height: 12),
        Obx(() => Container(
              decoration: BoxDecoration(
                color: _card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _border),
              ),
              child: Column(
                children: ReferralController.referralReasons.map((reason) {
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
                          size: 20,
                          color: isSelected ? _teal : _textSec,
                        ),
                        const SizedBox(width: 12),
                        Text(reason,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color:
                                  isSelected ? _textPrimary : _textSec,
                            )),
                      ]),
                    ),
                  );
                }).toList(),
              ),
            )),
        const SizedBox(height: 20),
        _stepLabel('Clinical Notes (Optional)'),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _border),
          ),
          child: TextField(
            controller: _notesCtrl,
            maxLines: 4,
            maxLength: 500,
            style: const TextStyle(fontSize: 13, color: _textPrimary),
            decoration: const InputDecoration(
              hintText:
                  'Add clinical notes, diagnosis, or any important information...',
              hintStyle: TextStyle(color: _textSec, fontSize: 13),
              border: InputBorder.none,
              contentPadding: EdgeInsets.all(14),
              counterStyle: TextStyle(color: _textSec, fontSize: 11),
            ),
          ),
        ),
      ],
    );
  }

  // ── Step 2: Confirm ───────────────────────────────────────
  Widget _buildStepConfirm() {
    final hospital = _ctrl.selectedHospital.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Summary card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _teal.withOpacity(0.04),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _teal.withOpacity(0.25)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('REFERRAL SUMMARY',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _teal,
                      letterSpacing: 1)),
              const SizedBox(height: 12),
              _summaryRow(Icons.person_rounded, 'Patient', _patientName),
              const SizedBox(height: 8),
              _summaryRow(Icons.local_hospital_rounded, 'Receiving Hospital',
                  hospital?['hospitalName'] ?? ''),
              const SizedBox(height: 8),
              _summaryRow(Icons.swap_horiz_rounded, 'Referred From',
                  'Dr. ${widget.referringDoctorName} · ${widget.referringHospitalName}'),
              const SizedBox(height: 8),
              _summaryRow(Icons.info_outline_rounded, 'Reason',
                  _ctrl.selectedReason.value),
              if (_ctrl.referralNotes.value.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                _summaryRow(Icons.note_outlined, 'Notes',
                    _ctrl.referralNotes.value.trim()),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Admin will handle notice
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _amber.withOpacity(0.07),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _amber.withOpacity(0.25)),
          ),
          child: Row(children: [
            const Icon(Icons.admin_panel_settings_rounded,
                color: _amber, size: 16),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'The receiving hospital admin will assign a doctor and '
                'appointment date. The patient will be notified once confirmed.',
                style: TextStyle(fontSize: 12, color: _amber),
              ),
            ),
          ]),
        ),
      ],
    );
  }

  Widget _summaryRow(IconData icon, String label, String value) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, size: 15, color: _teal),
      const SizedBox(width: 8),
      Expanded(
        child: RichText(
          text: TextSpan(
            style: const TextStyle(fontSize: 12, color: _textSec),
            children: [
              TextSpan(text: '$label: '),
              TextSpan(
                  text: value,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, color: _textPrimary)),
            ],
          ),
        ),
      ),
    ]);
  }

  // ── Bottom bar ────────────────────────────────────────────
  Widget _buildBottomBar() {
    return Obx(() {
      final step       = _ctrl.currentStep.value;
      final isLastStep = step == 2;
      final canProceed = _canProceed(step);

      return Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        decoration: BoxDecoration(
          color: _bg,
          border: Border(top: BorderSide(color: _border)),
        ),
        child: Row(children: [
          if (step > 0)
            Expanded(
              flex: 1,
              child: OutlinedButton.icon(
                onPressed: () => _ctrl.currentStep.value = step - 1,
                icon: const Icon(Icons.arrow_back_rounded, size: 16),
                label: const Text('Back'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _textSec,
                  side: BorderSide(color: _border),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          if (step > 0) const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              onPressed: canProceed
                  ? (isLastStep ? _onConfirm : _onNext)
                  : null,
              icon: Icon(
                  isLastStep
                      ? Icons.send_rounded
                      : Icons.arrow_forward_rounded,
                  size: 18),
              label: Text(isLastStep ? 'Send Referral' : 'Next'),
              style: ElevatedButton.styleFrom(
                backgroundColor: isLastStep ? _purple : _teal,
                foregroundColor: Colors.white,
                disabledBackgroundColor: _border,
                disabledForegroundColor: _textSec,
                padding: const EdgeInsets.symmetric(vertical: 13),
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                textStyle: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ]),
      );
    });
  }

  bool _canProceed(int step) {
    switch (step) {
      case 0:  return _ctrl.selectedHospital.value != null;
      case 1:  return _ctrl.selectedReason.value.isNotEmpty;
      case 2:  return true;
      default: return false;
    }
  }

  void _onNext() => _ctrl.currentStep.value++;

  Future<void> _onConfirm() async {
    final confirmed = await Get.dialog<bool>(AlertDialog(
      backgroundColor: _bg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _purple.withOpacity(0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.send_rounded, color: _purple, size: 20),
        ),
        const SizedBox(width: 10),
        const Text('Confirm Referral',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _textPrimary)),
      ]),
      content: Text(
        'Refer $_patientName to '
        '${_ctrl.selectedHospital.value?['hospitalName']}?\n\n'
        'The hospital admin will assign a doctor and date.',
        style: const TextStyle(fontSize: 13, color: _textSec, height: 1.5),
      ),
      actions: [
        TextButton(
          onPressed: () => Get.back(result: false),
          child: const Text('Cancel', style: TextStyle(color: _textSec)),
        ),
        ElevatedButton(
          onPressed: () => Get.back(result: true),
          style: ElevatedButton.styleFrom(
            backgroundColor: _purple,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
          child: const Text('Send Referral',
              style: TextStyle(fontWeight: FontWeight.w700)),
        ),
      ],
    ));

    if (confirmed != true) return;

    final success = await _ctrl.performReferral(
      originalAppointment:   widget.appointment,
      originalAppointmentId: widget.appointmentId,
      referringDoctorName:   widget.referringDoctorName,
      referringHospitalName: widget.referringHospitalName,
      referringHospitalId:   widget.referringHospitalId,
    );

    if (success) {
      Get.back();
      Get.snackbar(
        '✅ Referral Sent!',
        '$_patientName has been referred to '
        '${_ctrl.selectedHospital.value?['hospitalName']}. '
        'The admin will confirm the appointment soon.',
        snackPosition:   SnackPosition.BOTTOM,
        backgroundColor: _purple.withOpacity(0.1),
        colorText:       _purple,
        duration:        const Duration(seconds: 5),
        margin:          const EdgeInsets.all(16),
        borderRadius:    12,
      );
    }
  }

  Widget _stepLabel(String label) => Text(label,
      style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: _textPrimary));

  Widget _emptyBox(IconData icon, String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      child: Column(children: [
        Icon(icon, size: 36, color: _border),
        const SizedBox(height: 10),
        Text(text,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: _textSec)),
      ]),
    );
  }
}