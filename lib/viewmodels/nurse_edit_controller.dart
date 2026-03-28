import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class EditNurseProfileController extends GetxController {
  final FirebaseAuth      _auth      = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ── Observable state ──────────────────────────────────────────────────────
  var isLoading    = true.obs;
  var isSaving     = false.obs;
  var hasChanges   = false.obs;
  var liveFullName = ''.obs;

  // ── Editable form controllers ─────────────────────────────────────────────
  final fullNameCtrl             = TextEditingController();
  final departmentCtrl           = TextEditingController();
  final qualificationCtrl        = TextEditingController();
  final nursingLicenseNumberCtrl = TextEditingController();

  // ── Shift dropdown ────────────────────────────────────────────────────────
  var selectedShift = ''.obs;
  final List<String> shiftOptions = [
    'Morning (6 AM - 2 PM)',
    'Afternoon (2 PM - 10 PM)',
    'Night (10 PM - 6 AM)',
    'General (9 AM - 5 PM)',
  ];

  // ── Read-only display values ──────────────────────────────────────────────
  var email          = ''.obs;
  var role           = ''.obs;
  var status         = ''.obs;
  var isActive       = false.obs;
  var uid            = ''.obs;
  var createdAt      = ''.obs;
  var approvedAt     = ''.obs;
  var lastAssignedAt = ''.obs;

  // ── Original snapshots for change-detection ───────────────────────────────
  String _origFullName             = '';
  String _origDepartment           = '';
  String _origQualification        = '';
  String _origNursingLicenseNumber = '';
  String _origShift                = '';

  String get _currentUid => _auth.currentUser?.uid ?? '';

  @override
  void onInit() {
    super.onInit();
    loadProfile();
    fullNameCtrl.addListener(_detectChanges);
    departmentCtrl.addListener(_detectChanges);
    qualificationCtrl.addListener(_detectChanges);
    nursingLicenseNumberCtrl.addListener(_detectChanges);
  }

  @override
  void onClose() {
    fullNameCtrl.dispose();
    departmentCtrl.dispose();
    qualificationCtrl.dispose();
    nursingLicenseNumberCtrl.dispose();
    super.onClose();
  }

  // ── Load ──────────────────────────────────────────────────────────────────
  Future<void> loadProfile() async {
    try {
      isLoading.value = true;
      if (_currentUid.isEmpty) {
        debugPrint('❌ loadNurseProfile: currentUid is empty');
        return;
      }

      debugPrint('🔍 Loading nurse profile for uid: $_currentUid');

      final doc = await _firestore
          .collection('nurse')
          .doc(_currentUid)
          .get();

      if (!doc.exists) {
        debugPrint('❌ loadNurseProfile: document does not exist');
        _showError('Profile not found. Please contact support.');
        return;
      }

      final data = doc.data() ?? {};
      debugPrint('✅ Nurse data loaded: ${data.keys.toList()}');

      // ── Editable fields ──────────────────────────────────────────────────
      final fn    = data['fullName']             as String? ?? '';
      final dept  = data['department']           as String? ?? '';
      final qual  = data['qualification']        as String? ?? '';
      final lic   = data['nursingLicenseNumber'] as String? ?? '';
      final shift = data['shift']                as String? ?? '';

      fullNameCtrl.text             = fn;
      departmentCtrl.text           = dept;
      qualificationCtrl.text        = qual;
      nursingLicenseNumberCtrl.text = lic;
      selectedShift.value = shiftOptions.contains(shift) ? shift : '';
      liveFullName.value  = fn;

      _origFullName             = fn;
      _origDepartment           = dept;
      _origQualification        = qual;
      _origNursingLicenseNumber = lic;
      _origShift                = shift;

      // ── Read-only fields ─────────────────────────────────────────────────
      email.value    = data['email']    as String? ?? '';
      role.value     = data['role']     as String? ?? '';
      status.value   = data['status']   as String? ?? '';
      isActive.value = data['isActive'] as bool?   ?? false;
      uid.value      = data['uid']      as String? ?? _currentUid;

      debugPrint('🔍 uid.value = ${uid.value}');
      debugPrint('🔍 email.value = ${email.value}');

      _parseTimestamp(data['createdAt'],      (s) => createdAt.value      = s);
      _parseTimestamp(data['approvedAt'],     (s) => approvedAt.value     = s);
      _parseTimestamp(data['lastAssignedAt'], (s) => lastAssignedAt.value = s);

      hasChanges.value = false;
    } catch (e) {
      debugPrint('❌ loadNurseProfile ERROR: $e');
      _showError('Failed to load profile. Please try again.');
    } finally {
      isLoading.value = false;
    }
  }

  void _parseTimestamp(dynamic ts, void Function(String) setter) {
    if (ts is Timestamp) {
      final dt = ts.toDate().toLocal();
      setter('${_monthName(dt.month)} ${dt.day}, ${dt.year}');
    }
  }

  // ── Change detection ──────────────────────────────────────────────────────
  void _detectChanges() {
    liveFullName.value = fullNameCtrl.text;
    hasChanges.value =
        fullNameCtrl.text.trim()             != _origFullName             ||
        departmentCtrl.text.trim()           != _origDepartment           ||
        qualificationCtrl.text.trim()        != _origQualification        ||
        nursingLicenseNumberCtrl.text.trim() != _origNursingLicenseNumber ||
        selectedShift.value                  != _origShift;
  }

  void onShiftChanged(String? val) {
    if (val != null) {
      selectedShift.value = val;
      _detectChanges();
    }
  }

  // ── Validate ──────────────────────────────────────────────────────────────
  String? _validate() {
    final name = fullNameCtrl.text.trim();
    if (name.isEmpty)    return 'Full name cannot be empty.';
    if (name.length < 2) return 'Name must be at least 2 characters.';
    return null;
  }

  // ── Save ──────────────────────────────────────────────────────────────────
  Future<void> saveProfile() async {
    final error = _validate();
    if (error != null) { _showError(error); return; }

    try {
      isSaving.value = true;

      final updates = <String, dynamic>{
        'fullName':             fullNameCtrl.text.trim(),
        'department':           departmentCtrl.text.trim(),
        'qualification':        qualificationCtrl.text.trim(),
        'nursingLicenseNumber': nursingLicenseNumberCtrl.text.trim(),
        'shift':                selectedShift.value,
        'updatedAt':            FieldValue.serverTimestamp(),
      };

      await _firestore
          .collection('nurse')
          .doc(_currentUid)
          .set(updates, SetOptions(merge: true));

      debugPrint('✅ Nurse profile saved');

      // Update original snapshots
      _origFullName             = fullNameCtrl.text.trim();
      _origDepartment           = departmentCtrl.text.trim();
      _origQualification        = qualificationCtrl.text.trim();
      _origNursingLicenseNumber = nursingLicenseNumberCtrl.text.trim();
      _origShift                = selectedShift.value;
      hasChanges.value          = false;

      Get.snackbar(
        '✅ Profile Updated',
        'Your changes have been saved successfully.',
        snackPosition:   SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF0EA5A0).withOpacity(0.12),
        colorText:       const Color(0xFF0EA5A0),
        margin:          const EdgeInsets.all(16),
        borderRadius:    12,
        duration:        const Duration(seconds: 2),
        icon: const Icon(Icons.check_circle_rounded,
            color: Color(0xFF0EA5A0)),
      );

      await Future.delayed(const Duration(milliseconds: 1800));
      Get.back();
    } catch (e) {
      debugPrint('❌ saveNurseProfile ERROR: $e');
      _showError('Could not save changes. Please try again.');
    } finally {
      isSaving.value = false;
    }
  }

  // ── Discard ───────────────────────────────────────────────────────────────
  void discardChanges() {
    if (!hasChanges.value) { Get.back(); return; }
    Get.dialog(AlertDialog(
      backgroundColor: const Color(0xFFFFFFFF),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Discard Changes?',
          style: TextStyle(
              fontSize: 16, fontWeight: FontWeight.w700,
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
    ));
  }

  // ── Helpers ───────────────────────────────────────────────────────────────
  void _showError(String msg) {
    Get.snackbar('Error', msg,
        snackPosition:   SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFEF4444).withOpacity(0.12),
        colorText:       const Color(0xFFEF4444),
        margin:          const EdgeInsets.all(16),
        borderRadius:    12,
        duration:        const Duration(seconds: 4),
        icon: const Icon(Icons.error_rounded, color: Color(0xFFEF4444)));
  }

  String _monthName(int m) => const [
        '', 'January', 'February', 'March', 'April', 'May', 'June',
        'July', 'August', 'September', 'October', 'November', 'December'
      ][m];
}