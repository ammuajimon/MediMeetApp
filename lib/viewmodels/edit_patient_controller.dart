import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:medimeet_app/viewmodels/dashboard_models/patient_dashboard_controllers.dart';

class EditProfileController extends GetxController {
  final FirebaseAuth      _auth      = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ── Observable state ──────────────────────────────────────────────────────
  var isLoading    = true.obs;
  var isSaving     = false.obs;
  var hasChanges   = false.obs;
  // Mirrors fullNameCtrl.text as a proper observable for Obx avatar preview
  var liveFullName = ''.obs;

  // ── Form controllers ──────────────────────────────────────────────────────
  final fullNameCtrl = TextEditingController();
  final phoneCtrl    = TextEditingController();
  final ageCtrl      = TextEditingController();

  // ── Dropdown value ────────────────────────────────────────────────────────
  var selectedGender = ''.obs;

  // ── Read-only display values ──────────────────────────────────────────────
  var email         = ''.obs;
  var role          = ''.obs;
  var isBlocked     = false.obs;
  var phoneVerified = false.obs;
  var createdAt     = ''.obs;
  var uid           = ''.obs;

  // ── Internal: which collection the doc actually lives in ─────────────────
  String _resolvedCollection = 'patients'; // updated by _findDoc()

  // ── Original snapshot (for change-detection) ─────────────────────────────
  String _origFullName = '';
  String _origPhone    = '';
  String _origAge      = '';
  String _origGender   = '';

  String get _currentUid => _auth.currentUser?.uid ?? '';

  // ── Gender options ────────────────────────────────────────────────────────
  final List<String> genderOptions = ['Male', 'Female', 'Other'];

  @override
  void onInit() {
    super.onInit();
    loadProfile();
    fullNameCtrl.addListener(_detectChanges);
    phoneCtrl.addListener(_detectChanges);
    ageCtrl.addListener(_detectChanges);
  }

  @override
  void onClose() {
    fullNameCtrl.dispose();
    phoneCtrl.dispose();
    ageCtrl.dispose();
    super.onClose();
  }

  // ── Find the correct Firestore document ───────────────────────────────────
  // Tries ['patients', 'users'] in order — whichever has the doc wins.
  Future<DocumentSnapshot<Map<String, dynamic>>?> _findDoc() async {
    const collections = ['patients', 'users'];
    for (final col in collections) {
      try {
        final snap = await _firestore.collection(col).doc(_currentUid).get();
        if (snap.exists) {
          _resolvedCollection = col;
          debugPrint('✅ Profile found in collection: $col');
          return snap;
        }
      } catch (_) {}
    }
    // Not found anywhere — default to 'patients', set+merge will create it
    _resolvedCollection = 'patients';
    debugPrint('⚠️ Profile doc not found, will create in: $_resolvedCollection');
    return null;
  }

  // ── Load profile ──────────────────────────────────────────────────────────
  Future<void> loadProfile() async {
    try {
      isLoading.value = true;
      if (_currentUid.isEmpty) return;

      final snap = await _findDoc();
      final data = snap?.data() ?? {};

      // Editable fields
      final name   = data['fullName'] as String? ?? '';
      final phone  = data['phone']    as String? ?? '';
      final age    = (data['age'])?.toString()   ?? '';
      final gender = data['gender']   as String? ?? '';

      fullNameCtrl.text    = name;
      phoneCtrl.text       = phone;
      ageCtrl.text         = age;
      selectedGender.value = genderOptions.contains(gender) ? gender : '';
      liveFullName.value   = name;

      _origFullName = name;
      _origPhone    = phone;
      _origAge      = age;
      _origGender   = gender;

      // Read-only fields
      email.value         = data['email']         as String? ?? '';
      role.value          = data['role']          as String? ?? '';
      isBlocked.value     = data['isBlocked']     as bool?   ?? false;
      phoneVerified.value = data['phoneVerified'] as bool?   ?? false;
      uid.value           = data['uid']           as String? ?? _currentUid;

      final ts = data['createdAt'];
      if (ts is Timestamp) {
        final dt = ts.toDate().toLocal();
        createdAt.value = '${_monthName(dt.month)} ${dt.day}, ${dt.year}';
      }

      hasChanges.value = false;
    } catch (e) {
      debugPrint('❌ loadProfile ERROR: $e');
      _showError('Failed to load profile. Please try again.');
    } finally {
      isLoading.value = false;
    }
  }

  // ── Detect unsaved changes ────────────────────────────────────────────────
  void _detectChanges() {
    liveFullName.value = fullNameCtrl.text;
    hasChanges.value   =
        fullNameCtrl.text.trim() != _origFullName ||
        phoneCtrl.text.trim()    != _origPhone    ||
        ageCtrl.text.trim()      != _origAge      ||
        selectedGender.value     != _origGender;
  }

  void onGenderChanged(String? val) {
    if (val != null) {
      selectedGender.value = val;
      _detectChanges();
    }
  }

  // ── Validate ──────────────────────────────────────────────────────────────
  String? _validate() {
    final name  = fullNameCtrl.text.trim();
    final phone = phoneCtrl.text.trim();
    final age   = ageCtrl.text.trim();

    if (name.isEmpty)    return 'Full name cannot be empty.';
    if (name.length < 2) return 'Name must be at least 2 characters.';
    if (phone.isNotEmpty &&
        (phone.length < 10 || !RegExp(r'^\d+$').hasMatch(phone))) {
      return 'Enter a valid phone number (digits only, min 10).';
    }
    if (age.isNotEmpty) {
      final ageInt = int.tryParse(age);
      if (ageInt == null || ageInt < 1 || ageInt > 120) {
        return 'Enter a valid age between 1 and 120.';
      }
    }
    return null;
  }

  // ── Save profile ──────────────────────────────────────────────────────────
  // Uses set() with SetOptions(merge: true) instead of update() —
  // works whether the document already exists or not. Never throws not-found.
  Future<void> saveProfile() async {
    final error = _validate();
    if (error != null) { _showError(error); return; }

    try {
      isSaving.value = true;

      final updates = <String, dynamic>{
        'fullName':  fullNameCtrl.text.trim(),
        'phone':     phoneCtrl.text.trim(),
        'gender':    selectedGender.value,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      final ageText = ageCtrl.text.trim();
      if (ageText.isNotEmpty) updates['age'] = int.parse(ageText);

      // set + merge: safe whether doc exists or not
      await _firestore
          .collection(_resolvedCollection)
          .doc(_currentUid)
          .set(updates, SetOptions(merge: true));

      debugPrint('✅ Profile saved to $_resolvedCollection/$_currentUid');

      // Reset change-detection snapshots
      _origFullName    = fullNameCtrl.text.trim();
      _origPhone       = phoneCtrl.text.trim();
      _origAge         = ageCtrl.text.trim();
      _origGender      = selectedGender.value;
      hasChanges.value = false;

      // Refresh dashboard so name/greeting updates immediately
      try {
        final dashCtrl = Get.find<PatientDashboardController>();
        await dashCtrl.refresh();
      } catch (_) {
        // Dashboard controller not in memory yet — no-op
      }

      Get.snackbar(
        '✅ Profile Updated',
        'Your changes have been saved successfully.',
        snackPosition:   SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF0EA5A0).withOpacity(0.12),
        colorText:       const Color(0xFF0EA5A0),
        margin:          const EdgeInsets.all(16),
        borderRadius:    12,
        duration:        const Duration(seconds: 3),
        icon: const Icon(Icons.check_circle_rounded,
            color: Color(0xFF0EA5A0)),
      );

      Get.back();
    } catch (e) {
      debugPrint('❌ saveProfile ERROR: $e');
      _showError('Could not save changes. Please try again.');
    } finally {
      isSaving.value = false;
    }
  }

  // ── Discard changes ───────────────────────────────────────────────────────
  void discardChanges() {
    if (!hasChanges.value) { Get.back(); return; }
    Get.dialog(
      AlertDialog(
        backgroundColor: const Color(0xFFFFFFFF),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: const Text('Discard Changes?',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1A1F2E))),
        content: const Text(
          'You have unsaved changes. Are you sure you want to go back?',
          style: TextStyle(fontSize: 13, color: Color(0xFF6E7781)),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Get.back(),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFFD0D7DE)),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Keep Editing',
                style: TextStyle(color: Color(0xFF6E7781))),
          ),
          ElevatedButton(
            onPressed: () { Get.back(); Get.back(); },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────
  void _showError(String msg) {
    Get.snackbar(
      'Error', msg,
      snackPosition:   SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFFEF4444).withOpacity(0.12),
      colorText:       const Color(0xFFEF4444),
      margin:          const EdgeInsets.all(16),
      borderRadius:    12,
      duration:        const Duration(seconds: 4),
      icon: const Icon(Icons.error_rounded, color: Color(0xFFEF4444)),
    );
  }

  String _monthName(int m) => const [
        '', 'January', 'February', 'March', 'April', 'May', 'June',
        'July', 'August', 'September', 'October', 'November', 'December'
      ][m];
}