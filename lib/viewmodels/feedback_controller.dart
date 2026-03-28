import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

// ══════════════════════════════════════════════════════════════════════════════
// CONTROLLER
// ══════════════════════════════════════════════════════════════════════════════
class FeedbackReviewController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth      _auth      = FirebaseAuth.instance;

  String get _uid => _auth.currentUser?.uid ?? '';

  // ── State ─────────────────────────────────────────────────
  var isLoading         = true.obs;
  var isSubmitting      = false.obs;
  var pastAppointments  = <Map<String, dynamic>>[].obs;
  var myReviews         = <Map<String, dynamic>>[].obs;
  var allPublicReviews  = <Map<String, dynamic>>[].obs;

  // ── Form state ────────────────────────────────────────────
  var selectedAppointment = Rxn<Map<String, dynamic>>();
  var hoverRating         = 0.obs;
  var selectedRating      = 0.obs;
  var feedbackText        = ''.obs;
  final TextEditingController feedbackController = TextEditingController();

  // ── General feedback (no appointment needed) ──────────────
  var generalHoverRating    = 0.obs;
  var generalSelectedRating = 0.obs;
  var generalFeedbackText   = ''.obs;
  final TextEditingController generalFeedbackController = TextEditingController();

  // ── Cached patient name ───────────────────────────────────
  String _patientName = '';

  @override
  void onInit() {
    super.onInit();
    loadData();
  }

  // ── Load all data — each future is isolated so one failure won't crash others
  Future<void> loadData() async {
    try {
      isLoading.value = true;
      await _loadPatientName();
      await Future.wait([
        loadPastAppointments().catchError((_) {}),
        loadMyReviews().catchError((_) {}),
        loadAllPublicReviews().catchError((_) {}),
      ]);
    } finally {
      isLoading.value = false;
    }
  }

  // ── Load patient name — queries by uid field (doc ID may differ from auth UID)
  Future<void> _loadPatientName() async {
    if (_uid.isEmpty) return;
    try {
      // First try: doc ID == auth UID (common pattern)
      final docById = await _firestore.collection('patients').doc(_uid).get();
      if (docById.exists && docById.data() != null) {
        _patientName = docById.data()!['fullName'] ??
                       docById.data()!['name']     ??
                       _auth.currentUser?.displayName ??
                       'Patient';
        debugPrint('✅ Patient name (by doc ID): $_patientName');
        return;
      }

      // Second try: query by uid field inside the document
      debugPrint('⚠️ No doc at patients/$_uid — querying by uid field');
      final snap = await _firestore
          .collection('patients')
          .where('uid', isEqualTo: _uid)
          .limit(1)
          .get();

      if (snap.docs.isNotEmpty) {
        final data = snap.docs.first.data();
        _patientName = data['fullName']    ??
                       data['name']        ??
                       data['displayName'] ??
                       _auth.currentUser?.displayName ??
                       'Patient';
        debugPrint('✅ Patient name (by uid field): $_patientName');
        return;
      }

      // Third try: 'users' collection by doc ID
      debugPrint('⚠️ Not found in patients — trying users collection');
      final userDoc = await _firestore.collection('users').doc(_uid).get();
      if (userDoc.exists && userDoc.data() != null) {
        _patientName = userDoc.data()!['fullName']    ??
                       userDoc.data()!['name']        ??
                       userDoc.data()!['displayName'] ??
                       _auth.currentUser?.displayName ??
                       'Patient';
        debugPrint('✅ Patient name (from users): $_patientName');
        return;
      }

      // Final fallback
      _patientName = _auth.currentUser?.displayName ?? 'Patient';
      debugPrint('⚠️ No doc found anywhere — fallback: $_patientName');
    } catch (e) {
      debugPrint('❌ _loadPatientName error: $e');
      _patientName = _auth.currentUser?.displayName ?? 'Patient';
    }
  }

  // ── Load completed appointments not yet reviewed
  Future<void> loadPastAppointments() async {
    if (_uid.isEmpty) return;
    final snap = await _firestore
        .collection('appointments')
        .where('patientId', isEqualTo: _uid)
        .where('status', isEqualTo: 'completed')
        .orderBy('date', descending: true)
        .get();

    final List<Map<String, dynamic>> list = [];
    for (final doc in snap.docs) {
      final data = doc.data();
      // Skip if already reviewed
      final reviewSnap = await _firestore
          .collection('reviews')
          .where('appointmentId', isEqualTo: doc.id)
          .where('patientId', isEqualTo: _uid)
          .limit(1)
          .get();
      if (reviewSnap.docs.isEmpty) {
        list.add({
          'id':             doc.id,
          'doctorName':     data['doctorName']     ?? 'Unknown Doctor',
          'doctorId':       data['doctorId']        ?? '',
          'specialization': data['specialization']  ?? '',
          'date':           data['date']            ?? '',
          'timeSlot':       data['timeSlot']        ?? '',
        });
      }
    }
    pastAppointments.value = list;
  }

  // ── Load current user's own reviews
  Future<void> loadMyReviews() async {
    if (_uid.isEmpty) return;
    final snap = await _firestore
        .collection('reviews')
        .where('patientId', isEqualTo: _uid)
        .orderBy('createdAt', descending: true)
        .get();

    final List<Map<String, dynamic>> list = [];
    for (final doc in snap.docs) {
      final data = doc.data();
      String dateStr = '';
      final ts = data['createdAt'];
      if (ts is Timestamp) {
        dateStr = DateFormat('MMM d, yyyy').format(ts.toDate());
      }
      list.add({
        'id':             doc.id,
        'patientName':    data['patientName']    ?? 'Patient',
        'doctorName':     data['doctorName']     ?? '',
        'specialization': data['specialization'] ?? '',
        'rating':         (data['rating'] ?? 0).toInt(),
        'feedback':       data['feedback']       ?? '',
        'date':           data['date']           ?? '',
        'createdAt':      dateStr,
        'isGeneral':      data['isGeneral']      ?? false,
      });
    }
    myReviews.value = list;
  }

  // ── Load ALL reviews from all patients (public display)
  Future<void> loadAllPublicReviews() async {
    try {
      final snap = await _firestore
          .collection('reviews')
          .orderBy('createdAt', descending: true)
          .limit(50)
          .get();

      final List<Map<String, dynamic>> list = [];
      for (final doc in snap.docs) {
        final data = doc.data();
        String dateStr = '';
        final ts = data['createdAt'];
        if (ts is Timestamp) {
          dateStr = DateFormat('MMM d, yyyy').format(ts.toDate());
        }
        list.add({
          'id':             doc.id,
          'patientName':    data['patientName']    ?? 'Anonymous',
          'doctorName':     data['doctorName']     ?? '',
          'specialization': data['specialization'] ?? '',
          'rating':         (data['rating'] ?? 0).toInt(),
          'feedback':       data['feedback']       ?? '',
          'date':           data['date']           ?? '',
          'createdAt':      dateStr,
          'isGeneral':      data['isGeneral']      ?? false,
          'isOwn':          data['patientId']      == _uid,
        });
      }
      allPublicReviews.value = list;
    } catch (e) {
      debugPrint('❌ loadAllPublicReviews error: $e');
    }
  }

  void selectAppointment(Map<String, dynamic>? apt) {
    selectedAppointment.value = apt;
    selectedRating.value = 0;
    hoverRating.value    = 0;
    feedbackController.clear();
    feedbackText.value = '';
  }

  // ── Appointment-linked review submit ──────────────────────
  Future<void> submitReview() async {
    if (selectedAppointment.value == null) {
      Get.snackbar('Error', 'Please select an appointment to review',
          snackPosition: SnackPosition.BOTTOM);
      return;
    }
    if (selectedRating.value == 0) {
      Get.snackbar('Error', 'Please select a star rating',
          snackPosition: SnackPosition.BOTTOM);
      return;
    }
    if (feedbackText.value.trim().isEmpty) {
      Get.snackbar('Error', 'Please write your feedback',
          snackPosition: SnackPosition.BOTTOM);
      return;
    }

    isSubmitting.value = true;
    try {
      // Ensure patient name is loaded
      if (_patientName.isEmpty || _patientName == 'Patient') {
        await _loadPatientName();
      }

      final apt = selectedAppointment.value!;
      await _firestore.collection('reviews').add({
        'patientId':      _uid,
        'patientName':    _patientName,
        'doctorId':       apt['doctorId'],
        'doctorName':     apt['doctorName'],
        'specialization': apt['specialization'],
        'appointmentId':  apt['id'],
        'date':           apt['date'],
        'rating':         selectedRating.value,
        'feedback':       feedbackText.value.trim(),
        'isGeneral':      false,
        'createdAt':      FieldValue.serverTimestamp(),
      });

      await _updateDoctorRating(apt['doctorId']);

      // ✅ Show success snackbar BEFORE loadData
      Get.snackbar(
        'Review Submitted ✅',
        'Thank you, $_patientName! Your feedback helps improve care quality.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF22C55E).withOpacity(0.15),
        colorText: const Color(0xFF15803D),
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        duration: const Duration(seconds: 3),
      );

      selectAppointment(null);
      isSubmitting.value = false;

      // ✅ Isolated reload — errors won't trigger error snackbar
      try {
        await loadData();
      } catch (_) {}
    } catch (e) {
      debugPrint('❌ submitReview error: $e');
      isSubmitting.value = false;
      Get.snackbar('Error', 'Failed to submit review. Please try again.',
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  // ── General feedback submit (no appointment needed) ───────
  Future<void> submitGeneralFeedback() async {
    if (generalSelectedRating.value == 0) {
      Get.snackbar('Error', 'Please select a star rating',
          snackPosition: SnackPosition.BOTTOM);
      return;
    }
    if (generalFeedbackText.value.trim().isEmpty) {
      Get.snackbar('Error', 'Please write your feedback',
          snackPosition: SnackPosition.BOTTOM);
      return;
    }

    isSubmitting.value = true;
    try {
      // Ensure patient name is loaded before submitting
      if (_patientName.isEmpty || _patientName == 'Patient') {
        await _loadPatientName();
      }

      await _firestore.collection('reviews').add({
        'patientId':      _uid,
        'patientName':    _patientName,
        'doctorId':       '',
        'doctorName':     '',
        'specialization': '',
        'appointmentId':  '',
        'date':           '',
        'rating':         generalSelectedRating.value,
        'feedback':       generalFeedbackText.value.trim(),
        'isGeneral':      true,
        'createdAt':      FieldValue.serverTimestamp(),
      });

      // ✅ Show success snackbar BEFORE loadData so errors below can't override it
      Get.snackbar(
        'Feedback Submitted ✅',
        'Thank you, $_patientName! Your feedback means a lot.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF22C55E).withOpacity(0.15),
        colorText: const Color(0xFF15803D),
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        duration: const Duration(seconds: 3),
      );

      // Reset general form
      generalSelectedRating.value = 0;
      generalHoverRating.value    = 0;
      generalFeedbackController.clear();
      generalFeedbackText.value = '';

      isSubmitting.value = false;

      // ✅ Isolated reload — index errors or other failures won't trigger error snackbar
      try {
        await loadData();
      } catch (_) {}
    } catch (e) {
      debugPrint('❌ submitGeneralFeedback error: $e');
      isSubmitting.value = false;
      Get.snackbar('Error', 'Failed to submit feedback. Please try again.',
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  // ── Update doctor's average rating after a review is submitted
  Future<void> _updateDoctorRating(String doctorId) async {
    if (doctorId.isEmpty) return;
    try {
      final snap = await _firestore
          .collection('reviews')
          .where('doctorId', isEqualTo: doctorId)
          .get();
      if (snap.docs.isEmpty) return;
      final ratings =
          snap.docs.map((d) => (d['rating'] ?? 0) as num).toList();
      final avg = ratings.reduce((a, b) => a + b) / ratings.length;
      await _firestore.collection('doctors').doc(doctorId).update({
        'averageRating': double.parse(avg.toStringAsFixed(1)),
        'totalReviews':  ratings.length,
      });
    } catch (e) {
      debugPrint('❌ _updateDoctorRating error: $e');
    }
  }

  // ── Rating label helpers (appointment review) ─────────────
  String get ratingLabel {
    switch (selectedRating.value) {
      case 1: return 'Poor';
      case 2: return 'Fair';
      case 3: return 'Good';
      case 4: return 'Very Good';
      case 5: return 'Excellent';
      default: return 'Tap a star to rate';
    }
  }

  Color get ratingColor {
    switch (selectedRating.value) {
      case 1: return const Color(0xFFEF4444);
      case 2: return const Color(0xFFF97316);
      case 3: return const Color(0xFFF59E0B);
      case 4: return const Color(0xFF22C55E);
      case 5: return const Color(0xFF0EA5A0);
      default: return const Color(0xFF94A3B8);
    }
  }

  // ── Rating label helpers (general feedback) ───────────────
  String get generalRatingLabel {
    switch (generalSelectedRating.value) {
      case 1: return 'Poor';
      case 2: return 'Fair';
      case 3: return 'Good';
      case 4: return 'Very Good';
      case 5: return 'Excellent';
      default: return 'Tap a star to rate';
    }
  }

  Color get generalRatingColor {
    switch (generalSelectedRating.value) {
      case 1: return const Color(0xFFEF4444);
      case 2: return const Color(0xFFF97316);
      case 3: return const Color(0xFFF59E0B);
      case 4: return const Color(0xFF22C55E);
      case 5: return const Color(0xFF0EA5A0);
      default: return const Color(0xFF94A3B8);
    }
  }

  @override
  void onClose() {
    feedbackController.dispose();
    generalFeedbackController.dispose();
    super.onClose();
  }
}