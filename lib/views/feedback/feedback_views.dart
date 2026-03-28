import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_obx_widget.dart';
import 'package:medimeet_app/viewmodels/feedback_controller.dart';

class FeedbackReviewScreen extends StatefulWidget {
  const FeedbackReviewScreen({Key? key}) : super(key: key);

  @override
  State<FeedbackReviewScreen> createState() => _FeedbackReviewScreenState();
}

class _FeedbackReviewScreenState extends State<FeedbackReviewScreen>
    with SingleTickerProviderStateMixin {
  late final FeedbackReviewController c;
  late final TabController _tabController;

  // ── Light-theme palette ───────────────────────────────────
  static const Color _bg          = Color(0xFFF8FAFC);
  static const Color _surface     = Color(0xFFFFFFFF);
  static const Color _teal        = Color(0xFF0EA5A0);
  static const Color _border      = Color(0xFFE2E8F0);
  static const Color _textPrimary = Color(0xFF1E293B);
  static const Color _textSec     = Color(0xFF64748B);
  static const Color _textMuted   = Color(0xFF94A3B8);
  static const Color _amber       = Color(0xFFF59E0B);
  static const Color _purple      = Color(0xFF8B5CF6);

  @override
  void initState() {
    super.initState();
    c = Get.put(FeedbackReviewController());
    // 3 tabs: Write Review | General Feedback | All Reviews
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: _textPrimary),
          onPressed: () => Get.back(),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _teal.withOpacity(0.10),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _teal.withOpacity(0.2)),
              ),
              child: const Icon(Icons.rate_review_rounded,
                  color: _teal, size: 18),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Feedback & Reviews',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: _textPrimary)),
                Text('Share your experience',
                    style: TextStyle(fontSize: 11, color: _textSec)),
              ],
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(49),
          child: Column(
            children: [
              Divider(height: 1, color: _border),
              TabBar(
                controller: _tabController,
                labelColor: _teal,
                unselectedLabelColor: _textSec,
                indicatorColor: _teal,
                indicatorWeight: 2.5,
                labelStyle: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w600),
                tabs: const [
                  Tab(text: 'Write a Review'),
                  Tab(text: 'General'),      // ✅ NEW
                  Tab(text: 'All Reviews'),  // ✅ NEW
                ],
              ),
            ],
          ),
        ),
      ),
      body: Obx(() {
        if (c.isLoading.value) {
          return const Center(
              child: CircularProgressIndicator(color: _teal));
        }
        return TabBarView(
          controller: _tabController,
          children: [
            _buildWriteReviewTab(),
            _buildGeneralFeedbackTab(), // ✅ NEW
            _buildAllReviewsTab(),      // ✅ NEW
          ],
        );
      }),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // TAB 1 — Write a Review (appointment-linked) — UNCHANGED
  // ═══════════════════════════════════════════════════════════
  Widget _buildWriteReviewTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoBanner(),
          const SizedBox(height: 16),
          _buildAppointmentPicker(),
          const SizedBox(height: 16),
          Obx(() => c.selectedAppointment.value != null
              ? Column(
                  children: [
                    _buildSelectedDoctorCard(),
                    const SizedBox(height: 16),
                    _buildStarRating(),
                    const SizedBox(height: 16),
                    _buildFeedbackField(),
                    const SizedBox(height: 20),
                    _buildSubmitButton(),
                    const SizedBox(height: 24),
                  ],
                )
              : const SizedBox.shrink()),
        ],
      ),
    );
  }

  Widget _buildInfoBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _teal.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _teal.withOpacity(0.18)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: _teal, size: 18),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'You can review completed appointments. Your feedback helps improve care quality.',
              style: TextStyle(fontSize: 12, color: _teal, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppointmentPicker() {
    return Obx(() {
      if (c.pastAppointments.isEmpty) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _border),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.event_available_rounded,
                    size: 36, color: _textMuted),
              ),
              const SizedBox(height: 12),
              const Text('No appointments to review',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: _textPrimary)),
              const SizedBox(height: 4),
              const Text(
                'Completed appointments that haven\'t been reviewed yet will appear here.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: _textSec),
              ),
              const SizedBox(height: 14),
              // Hint button to switch to General tab
              GestureDetector(
                onTap: () => _tabController.animateTo(1),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: _purple.withOpacity(0.07),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _purple.withOpacity(0.2)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.feedback_outlined,
                          size: 15, color: _purple),
                      SizedBox(width: 6),
                      Text('Give General Feedback instead',
                          style: TextStyle(
                              fontSize: 12,
                              color: _purple,
                              fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Select Appointment',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _textPrimary)),
          const SizedBox(height: 10),
          ...c.pastAppointments.map((apt) => _appointmentOption(apt)),
        ],
      );
    });
  }

  Widget _appointmentOption(Map<String, dynamic> apt) {
    return Obx(() {
      final isSelected = c.selectedAppointment.value?['id'] == apt['id'];
      return GestureDetector(
        onTap: () => c.selectAppointment(isSelected ? null : apt),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isSelected ? _teal.withOpacity(0.05) : _surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? _teal : _border,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: (isSelected ? _teal : _textMuted).withOpacity(0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.person_rounded,
                    color: isSelected ? _teal : _textMuted, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Dr. ${apt['doctorName']}',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: isSelected ? _teal : _textPrimary)),
                    const SizedBox(height: 2),
                    Text(apt['specialization'],
                        style:
                            const TextStyle(fontSize: 12, color: _textSec)),
                    const SizedBox(height: 3),
                    Row(children: [
                      const Icon(Icons.calendar_today_rounded,
                          size: 11, color: _textMuted),
                      const SizedBox(width: 4),
                      Text(
                          '${apt['date']}${apt['timeSlot'].isNotEmpty ? '  •  ${apt['timeSlot']}' : ''}',
                          style: const TextStyle(
                              fontSize: 11, color: _textMuted)),
                    ]),
                  ],
                ),
              ),
              if (isSelected)
                const Icon(Icons.check_circle_rounded,
                    color: _teal, size: 20),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildSelectedDoctorCard() {
    return Obx(() {
      final apt = c.selectedAppointment.value;
      if (apt == null) return const SizedBox.shrink();
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              _teal.withOpacity(0.08),
              _teal.withOpacity(0.03),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _teal.withOpacity(0.2)),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: _teal.withOpacity(0.15),
                shape: BoxShape.circle,
                border: Border.all(color: _teal.withOpacity(0.3), width: 2),
              ),
              child: const Icon(Icons.person_rounded,
                  color: _teal, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Dr. ${apt['doctorName']}',
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _textPrimary)),
                  const SizedBox(height: 3),
                  Text(apt['specialization'],
                      style:
                          const TextStyle(fontSize: 12, color: _textSec)),
                  const SizedBox(height: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF22C55E).withOpacity(0.10),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text('Completed',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF22C55E))),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildStarRating() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          const Text('Rate your experience',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _textPrimary)),
          const SizedBox(height: 16),
          Obx(() => Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final starIndex = i + 1;
                  final isFilled = starIndex <=
                      (c.hoverRating.value > 0
                          ? c.hoverRating.value
                          : c.selectedRating.value);
                  return GestureDetector(
                    onTap: () => c.selectedRating.value = starIndex,
                    child: MouseRegion(
                      onEnter: (_) => c.hoverRating.value = starIndex,
                      onExit: (_) => c.hoverRating.value = 0,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 120),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 4),
                        child: Icon(
                          isFilled
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: isFilled ? 44 : 38,
                          color: isFilled ? _amber : _border,
                        ),
                      ),
                    ),
                  );
                }),
              )),
          const SizedBox(height: 12),
          Obx(() => AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Text(
                  c.ratingLabel,
                  key: ValueKey(c.selectedRating.value),
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: c.ratingColor),
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildFeedbackField() {
    return Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Row(children: [
              const Icon(Icons.edit_note_rounded, size: 18, color: _teal),
              const SizedBox(width: 8),
              const Text('Your Feedback',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _textPrimary)),
            ]),
          ),
          TextField(
            controller: c.feedbackController,
            onChanged: (v) => c.feedbackText.value = v,
            maxLines: 5,
            maxLength: 500,
            style: const TextStyle(
                fontSize: 14, color: _textPrimary, height: 1.5),
            decoration: const InputDecoration(
              hintText:
                  'Describe your experience — how was the consultation, doctor\'s behaviour, waiting time, etc.',
              hintStyle: TextStyle(fontSize: 13, color: _textMuted),
              border: InputBorder.none,
              contentPadding: EdgeInsets.all(16),
              counterStyle: TextStyle(fontSize: 11, color: _textMuted),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Quick tags:',
                    style: TextStyle(fontSize: 11, color: _textMuted)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    'Great doctor',
                    'Very helpful',
                    'On time',
                    'Good explanation',
                    'Professional',
                    'Clean facility',
                  ].map((tag) => GestureDetector(
                        onTap: () {
                          final current = c.feedbackController.text;
                          final newText =
                              current.isEmpty ? tag : '$current, $tag';
                          c.feedbackController.text = newText;
                          c.feedbackText.value = newText;
                          c.feedbackController.selection =
                              TextSelection.fromPosition(
                                  TextPosition(offset: newText.length));
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: _teal.withOpacity(0.07),
                            borderRadius: BorderRadius.circular(20),
                            border:
                                Border.all(color: _teal.withOpacity(0.2)),
                          ),
                          child: Text(tag,
                              style: const TextStyle(
                                  fontSize: 11,
                                  color: _teal,
                                  fontWeight: FontWeight.w500)),
                        ),
                      )).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitButton() {
    return Obx(() => SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            onPressed: c.isSubmitting.value ? null : c.submitReview,
            icon: c.isSubmitting.value
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.send_rounded, size: 18),
            label: Text(c.isSubmitting.value
                ? 'Submitting...'
                : 'Submit Review'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _teal,
              foregroundColor: Colors.white,
              disabledBackgroundColor: _teal.withOpacity(0.4),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              elevation: 0,
              textStyle: const TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ),
        ));
  }

  // ═══════════════════════════════════════════════════════════
  // ✅ TAB 2 — General Feedback (no appointment needed)
  // ═══════════════════════════════════════════════════════════
  Widget _buildGeneralFeedbackTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Purple info banner
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _purple.withOpacity(0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _purple.withOpacity(0.18)),
            ),
            child: Row(
              children: [
                const Icon(Icons.feedback_outlined,
                    color: _purple, size: 18),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Share your overall experience with Medimeet — no appointment needed!',
                    style: TextStyle(
                        fontSize: 12, color: _purple, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Illustration card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  _purple.withOpacity(0.07),
                  _purple.withOpacity(0.02),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _purple.withOpacity(0.15)),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _purple.withOpacity(0.10),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.chat_bubble_outline_rounded,
                      color: _purple, size: 34),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Your voice matters!',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: _textPrimary),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Tell us about your overall experience with our app, service quality, or anything you\'d like us to improve.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 12, color: _textSec, height: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Star rating (general)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _border),
            ),
            child: Column(
              children: [
                const Text('Overall Rating',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: _textPrimary)),
                const SizedBox(height: 16),
                Obx(() => Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (i) {
                        final starIndex = i + 1;
                        final isFilled = starIndex <=
                            (c.generalHoverRating.value > 0
                                ? c.generalHoverRating.value
                                : c.generalSelectedRating.value);
                        return GestureDetector(
                          onTap: () =>
                              c.generalSelectedRating.value = starIndex,
                          child: MouseRegion(
                            onEnter: (_) =>
                                c.generalHoverRating.value = starIndex,
                            onExit: (_) =>
                                c.generalHoverRating.value = 0,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 120),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 4),
                              child: Icon(
                                isFilled
                                    ? Icons.star_rounded
                                    : Icons.star_outline_rounded,
                                size: isFilled ? 44 : 38,
                                color: isFilled ? _amber : _border,
                              ),
                            ),
                          ),
                        );
                      }),
                    )),
                const SizedBox(height: 12),
                Obx(() => AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: Text(
                        c.generalRatingLabel,
                        key: ValueKey(c.generalSelectedRating.value),
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: c.generalRatingColor),
                      ),
                    )),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Feedback text field (general)
          Container(
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: Row(children: [
                    const Icon(Icons.edit_note_rounded,
                        size: 18, color: _purple),
                    const SizedBox(width: 8),
                    const Text('Your Feedback',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: _textPrimary)),
                  ]),
                ),
                TextField(
                  controller: c.generalFeedbackController,
                  onChanged: (v) => c.generalFeedbackText.value = v,
                  maxLines: 5,
                  maxLength: 500,
                  style: const TextStyle(
                      fontSize: 14, color: _textPrimary, height: 1.5),
                  decoration: const InputDecoration(
                    hintText:
                        'Share your thoughts — app experience, service quality, suggestions...',
                    hintStyle:
                        TextStyle(fontSize: 13, color: _textMuted),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.all(16),
                    counterStyle:
                        TextStyle(fontSize: 11, color: _textMuted),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Quick tags:',
                          style:
                              TextStyle(fontSize: 11, color: _textMuted)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          'Great app',
                          'Easy to use',
                          'Fast service',
                          'Helpful staff',
                          'Needs improvement',
                          'Would recommend',
                        ].map((tag) => GestureDetector(
                              onTap: () {
                                final current =
                                    c.generalFeedbackController.text;
                                final newText = current.isEmpty
                                    ? tag
                                    : '$current, $tag';
                                c.generalFeedbackController.text = newText;
                                c.generalFeedbackText.value = newText;
                                c.generalFeedbackController.selection =
                                    TextSelection.fromPosition(
                                        TextPosition(
                                            offset: newText.length));
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: _purple.withOpacity(0.07),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                      color: _purple.withOpacity(0.2)),
                                ),
                                child: Text(tag,
                                    style: const TextStyle(
                                        fontSize: 11,
                                        color: _purple,
                                        fontWeight: FontWeight.w500)),
                              ),
                            )).toList(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Submit general feedback button
          Obx(() => SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: c.isSubmitting.value
                      ? null
                      : c.submitGeneralFeedback,
                  icon: c.isSubmitting.value
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.send_rounded, size: 18),
                  label: Text(c.isSubmitting.value
                      ? 'Submitting...'
                      : 'Submit Feedback'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _purple,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: _purple.withOpacity(0.4),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                    textStyle: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                ),
              )),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // ✅ TAB 3 — All Reviews (all users, shows name + content + rating)
  // ═══════════════════════════════════════════════════════════
  Widget _buildAllReviewsTab() {
    return Obx(() {
      if (c.allPublicReviews.isEmpty) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(40),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(Icons.reviews_outlined,
                      size: 48, color: _textMuted),
                ),
                const SizedBox(height: 16),
                const Text('No reviews yet',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: _textPrimary)),
                const SizedBox(height: 6),
                const Text(
                  'Be the first to share your experience!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: _textSec),
                ),
              ],
            ),
          ),
        );
      }

      return RefreshIndicator(
        onRefresh: c.loadAllPublicReviews,
        color: _teal,
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: c.allPublicReviews.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (_, i) =>
              _buildPublicReviewCard(c.allPublicReviews[i]),
        ),
      );
    });
  }

  // ✅ Public card: patient name + initial avatar + rating + content
  Widget _buildPublicReviewCard(Map<String, dynamic> review) {
    final rating      = review['rating'] as int;
    final patientName = review['patientName'] as String? ?? 'Patient';
    final isGeneral   = review['isGeneral'] as bool? ?? false;
    final isOwn       = review['isOwn'] as bool? ?? false;

    Color ratingBadgeColor;
    if (rating >= 5)      ratingBadgeColor = _teal;
    else if (rating >= 4) ratingBadgeColor = const Color(0xFF22C55E);
    else if (rating >= 3) ratingBadgeColor = _amber;
    else                  ratingBadgeColor = const Color(0xFFEF4444);

    final initial =
        patientName.isNotEmpty ? patientName[0].toUpperCase() : 'P';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: isOwn ? _teal.withOpacity(0.35) : _border),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: avatar + name + type + rating badge
          Row(
            children: [
              // Avatar with initial letter
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color:
                      (isGeneral ? _purple : _teal).withOpacity(0.12),
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: (isGeneral ? _purple : _teal)
                          .withOpacity(0.25),
                      width: 1.5),
                ),
                child: Center(
                  child: Text(
                    initial,
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: isGeneral ? _purple : _teal),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Patient name + "You" badge
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            patientName,
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: _textPrimary),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isOwn) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: _teal.withOpacity(0.10),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text('You',
                                style: TextStyle(
                                    fontSize: 10,
                                    color: _teal,
                                    fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    // General / Doctor label
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: (isGeneral ? _purple : _teal)
                            .withOpacity(0.08),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isGeneral
                            ? 'General Feedback'
                            : 'Dr. ${review['doctorName']}',
                        style: TextStyle(
                            fontSize: 11,
                            color: isGeneral ? _purple : _teal,
                            fontWeight: FontWeight.w500),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              // Star rating badge
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: ratingBadgeColor.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: ratingBadgeColor.withOpacity(0.25)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.star_rounded,
                        size: 14, color: ratingBadgeColor),
                    const SizedBox(width: 4),
                    Text('$rating / 5',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: ratingBadgeColor)),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Star row
          Row(
            children: List.generate(
              5,
              (i) => Icon(
                i < rating
                    ? Icons.star_rounded
                    : Icons.star_outline_rounded,
                size: 16,
                color: i < rating ? _amber : _border,
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Feedback content box
          if ((review['feedback'] as String).isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _border),
              ),
              child: Text(
                review['feedback'],
                style: const TextStyle(
                    fontSize: 13, color: _textSec, height: 1.5),
              ),
            ),

          const SizedBox(height: 10),

          // Footer: appointment date + reviewed date
          Row(
            children: [
              if (!isGeneral &&
                  (review['date'] as String).isNotEmpty) ...[
                const Icon(Icons.calendar_today_rounded,
                    size: 11, color: _textMuted),
                const SizedBox(width: 4),
                Text('Appt: ${review['date']}',
                    style: const TextStyle(
                        fontSize: 11, color: _textMuted)),
                const SizedBox(width: 10),
              ],
              if ((review['createdAt'] as String).isNotEmpty) ...[
                const Icon(Icons.access_time_rounded,
                    size: 11, color: _textMuted),
                const SizedBox(width: 4),
                Text(review['createdAt'],
                    style: const TextStyle(
                        fontSize: 11, color: _textMuted)),
              ],
            ],
          ),
        ],
      ),
    );
  }

  // ── Original My Reviews tab kept intact ──────────────────────
  Widget _buildMyReviewsTab() {
    return Obx(() {
      if (c.myReviews.isEmpty) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(40),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(Icons.rate_review_outlined,
                      size: 48, color: _textMuted),
                ),
                const SizedBox(height: 16),
                const Text('No reviews yet',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: _textPrimary)),
                const SizedBox(height: 6),
                const Text(
                  'Reviews you submit will appear here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: _textSec),
                ),
              ],
            ),
          ),
        );
      }

      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: c.myReviews.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, i) => _buildReviewCard(c.myReviews[i]),
      );
    });
  }

  Widget _buildReviewCard(Map<String, dynamic> review) {
    final rating    = review['rating'] as int;
    final isGeneral = review['isGeneral'] as bool? ?? false;

    Color ratingBadgeColor;
    if (rating >= 5)      ratingBadgeColor = _teal;
    else if (rating >= 4) ratingBadgeColor = const Color(0xFF22C55E);
    else if (rating >= 3) ratingBadgeColor = _amber;
    else                  ratingBadgeColor = const Color(0xFFEF4444);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color:
                      (isGeneral ? _purple : _teal).withOpacity(0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                    isGeneral
                        ? Icons.feedback_outlined
                        : Icons.person_rounded,
                    color: isGeneral ? _purple : _teal,
                    size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isGeneral
                          ? 'General Feedback'
                          : 'Dr. ${review['doctorName']}',
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _textPrimary),
                    ),
                    if (!isGeneral)
                      Text(review['specialization'],
                          style: const TextStyle(
                              fontSize: 12, color: _textSec)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: ratingBadgeColor.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: ratingBadgeColor.withOpacity(0.25)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.star_rounded,
                        size: 14, color: ratingBadgeColor),
                    const SizedBox(width: 4),
                    Text('$rating / 5',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: ratingBadgeColor)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: List.generate(
                5,
                (i) => Icon(
                      i < rating
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      size: 18,
                      color: i < rating ? _amber : _border,
                    )),
          ),
          const SizedBox(height: 10),
          if (review['feedback'].isNotEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _border),
              ),
              child: Text(
                review['feedback'],
                style: const TextStyle(
                    fontSize: 13, color: _textSec, height: 1.5),
              ),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (!isGeneral &&
                  (review['date'] as String).isNotEmpty) ...[
                const Icon(Icons.calendar_today_rounded,
                    size: 11, color: _textMuted),
                const SizedBox(width: 4),
                Text('Appointment: ${review['date']}',
                    style: const TextStyle(
                        fontSize: 11, color: _textMuted)),
                const SizedBox(width: 12),
              ],
              if ((review['createdAt'] as String).isNotEmpty) ...[
                const Icon(Icons.access_time_rounded,
                    size: 11, color: _textMuted),
                const SizedBox(width: 4),
                Text('Reviewed: ${review['createdAt']}',
                    style: const TextStyle(
                        fontSize: 11, color: _textMuted)),
              ],
            ],
          ),
        ],
      ),
    );
  }
}