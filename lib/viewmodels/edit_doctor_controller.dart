import 'dart:io';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:medimeet_app/viewmodels/dashboard_models/doctor_dashboard_controllers.dart';

class EditDoctorProfileController extends GetxController {
  final FirebaseAuth      _auth      = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const String _cloudName    = 'dkhatkqgs';
  static const String _uploadPreset = 'medimeet';

  // ── Observable state ──────────────────────────────────────────
  var isLoading        = true.obs;
  var isSaving         = false.obs;
  var hasChanges       = false.obs;
  var isUploadingImage = false.obs;
  var liveFullName       = ''.obs;
  var liveSpecialization = ''.obs;
  var liveBreakFrom      = ''.obs;
  var liveBreakTo        = ''.obs;

  // ── Image state ───────────────────────────────────────────────
  var profileImageUrl      = ''.obs;
  var newProfileImageUrl   = ''.obs;
  final Rx<File?> pickedImageFile = Rx<File?>(null);

  // ── Editable form controllers ─────────────────────────────────
  final fullNameCtrl        = TextEditingController();
  final hospitalNameCtrl    = TextEditingController();
  final specializationCtrl  = TextEditingController();
  final licenseNumberCtrl   = TextEditingController();
  final consultationFeeCtrl = TextEditingController();
  final maxAppointmentsCtrl = TextEditingController(); // ← token limit
  final breakFromCtrl       = TextEditingController();
  final breakToCtrl         = TextEditingController();
  // slotDurationCtrl REMOVED

  // ── Read-only display values ──────────────────────────────────
  var email      = ''.obs;
  var role       = ''.obs;
  var status     = ''.obs;
  var isActive   = false.obs;
  var licenseUrl = ''.obs;
  var uid        = ''.obs;
  var createdAt  = ''.obs;
  var approvedAt = ''.obs;

  // ── Original snapshots for change-detection ───────────────────
  String _origFullName        = '';
  String _origHospitalName    = '';
  String _origSpecialization  = '';
  String _origLicenseNumber   = '';
  String _origConsultationFee = '';
  String _origMaxAppointments = '';
  String _origBreakFrom       = '';
  String _origBreakTo         = '';
  // _origSlotDuration REMOVED

  String get _currentUid => _auth.currentUser?.uid ?? '';

  String get displayImageUrl =>
      newProfileImageUrl.value.isNotEmpty
          ? newProfileImageUrl.value
          : profileImageUrl.value;

  @override
  void onInit() {
    super.onInit();
    loadProfile();
    fullNameCtrl.addListener(_detectChanges);
    hospitalNameCtrl.addListener(_detectChanges);
    specializationCtrl.addListener(_detectChanges);
    licenseNumberCtrl.addListener(_detectChanges);
    consultationFeeCtrl.addListener(_detectChanges);
    maxAppointmentsCtrl.addListener(_detectChanges);
    breakFromCtrl.addListener(_detectChanges);
    breakToCtrl.addListener(_detectChanges);
  }

  @override
  void onClose() {
    fullNameCtrl.dispose();
    hospitalNameCtrl.dispose();
    specializationCtrl.dispose();
    licenseNumberCtrl.dispose();
    consultationFeeCtrl.dispose();
    maxAppointmentsCtrl.dispose();
    breakFromCtrl.dispose();
    breakToCtrl.dispose();
    super.onClose();
  }

  // ═══════════════════════════════════════════════════════════
  // LOAD PROFILE
  // ═══════════════════════════════════════════════════════════
  Future<void> loadProfile() async {
    try {
      isLoading.value = true;
      if (_currentUid.isEmpty) return;

      final doc  = await _firestore.collection('doctors').doc(_currentUid).get();
      final data = doc.data() ?? {};

      final fn   = data['fullName']               as String? ?? '';
      final hn   = data['hospitalName']           as String? ?? '';
      final sp   = data['specialization']         as String? ?? '';
      final ln   = data['licenseNumber']          as String? ?? '';
      final fee  = (data['consultationFee']       ?? '').toString();
      final max  = (data['maxAppointmentsPerDay'] ?? '').toString();
      final bf   = data['breakFrom']              as String? ?? '';
      final bt   = data['breakTo']               as String? ?? '';
      final img  = data['profileImageUrl']        as String? ?? '';
      // slotDuration REMOVED

      fullNameCtrl.text        = fn;
      hospitalNameCtrl.text    = hn;
      specializationCtrl.text  = sp;
      licenseNumberCtrl.text   = ln;
      consultationFeeCtrl.text = fee == '0' ? '' : fee;
      maxAppointmentsCtrl.text = max == '0' ? '' : max;
      breakFromCtrl.text       = bf;
      breakToCtrl.text         = bt;

      liveFullName.value       = fn;
      liveSpecialization.value = sp;
      liveBreakFrom.value      = bf;
      liveBreakTo.value        = bt;
      profileImageUrl.value    = img;

      _origFullName        = fn;
      _origHospitalName    = hn;
      _origSpecialization  = sp;
      _origLicenseNumber   = ln;
      _origConsultationFee = consultationFeeCtrl.text;
      _origMaxAppointments = maxAppointmentsCtrl.text;
      _origBreakFrom       = bf;
      _origBreakTo         = bt;

      email.value      = data['email']      as String? ?? '';
      role.value       = data['role']       as String? ?? '';
      status.value     = data['status']     as String? ?? '';
      isActive.value   = data['isActive']   as bool?   ?? false;
      licenseUrl.value = data['licenseUrl'] as String? ?? '';
      uid.value        = data['uid']        as String? ?? _currentUid;

      _parseTimestamp(data['createdAt'],  (s) => createdAt.value  = s);
      _parseTimestamp(data['approvedAt'], (s) => approvedAt.value = s);

      hasChanges.value = false;
    } catch (e) {
      debugPrint('❌ loadDoctorProfile ERROR: $e');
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

  // ═══════════════════════════════════════════════════════════
  // PICK & UPLOAD PROFILE IMAGE
  // ═══════════════════════════════════════════════════════════
  Future<void> pickAndUploadImage() async {
    try {
      final picker = ImagePicker();
      final XFile? picked = await picker.pickImage(
        source:       ImageSource.gallery,
        maxWidth:     800,
        maxHeight:    800,
        imageQuality: 85,
      );
      if (picked == null) return;

      pickedImageFile.value    = File(picked.path);
      isUploadingImage.value   = true;
      newProfileImageUrl.value = '';

      final uri = Uri.parse(
          'https://api.cloudinary.com/v1_1/$_cloudName/image/upload');

      final request = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = _uploadPreset
        ..fields['folder']        = 'medimeet/doctors/profiles'
        ..files.add(await http.MultipartFile.fromPath(
            'file', pickedImageFile.value!.path));

      final streamed = await request.send();
      final response = await http.Response.fromStream(streamed);

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        newProfileImageUrl.value = json['secure_url'] as String;
        hasChanges.value = true;
        debugPrint('✅ Cloudinary upload: ${newProfileImageUrl.value}');
      } else {
        pickedImageFile.value = null;
        _showError('Image upload failed. Please try again.');
      }
    } catch (e) {
      pickedImageFile.value = null;
      _showError('Could not upload image. Check your connection.');
    } finally {
      isUploadingImage.value = false;
    }
  }

  void clearNewImage() {
    pickedImageFile.value    = null;
    newProfileImageUrl.value = '';
    _detectChanges();
  }

  // ═══════════════════════════════════════════════════════════
  // CHANGE DETECTION
  // ═══════════════════════════════════════════════════════════
  void _detectChanges() {
    liveFullName.value       = fullNameCtrl.text;
    liveSpecialization.value = specializationCtrl.text;
    liveBreakFrom.value      = breakFromCtrl.text;
    liveBreakTo.value        = breakToCtrl.text;

    final fieldChanged =
        fullNameCtrl.text.trim()        != _origFullName        ||
        hospitalNameCtrl.text.trim()    != _origHospitalName    ||
        specializationCtrl.text.trim()  != _origSpecialization  ||
        licenseNumberCtrl.text.trim()   != _origLicenseNumber   ||
        consultationFeeCtrl.text.trim() != _origConsultationFee ||
        maxAppointmentsCtrl.text.trim() != _origMaxAppointments ||
        breakFromCtrl.text.trim()       != _origBreakFrom       ||
        breakToCtrl.text.trim()         != _origBreakTo;

    final imageChanged = newProfileImageUrl.value.isNotEmpty;
    hasChanges.value = fieldChanged || imageChanged;
  }

  // ═══════════════════════════════════════════════════════════
  // VALIDATE
  // ═══════════════════════════════════════════════════════════
  String? _validate() {
    final name = fullNameCtrl.text.trim();
    final fee  = consultationFeeCtrl.text.trim();
    final max  = maxAppointmentsCtrl.text.trim();
    // slot validation REMOVED

    if (name.isEmpty)    return 'Full name cannot be empty.';
    if (name.length < 2) return 'Name must be at least 2 characters.';
    if (fee.isNotEmpty) {
      final v = double.tryParse(fee);
      if (v == null || v < 0) return 'Enter a valid consultation fee.';
    }
    if (max.isNotEmpty) {
      final v = int.tryParse(max);
      if (v == null || v < 0) return 'Enter a valid max tokens value.';
    }
    if (isUploadingImage.value) {
      return 'Please wait for the image to finish uploading.';
    }
    return null;
  }

  // ═══════════════════════════════════════════════════════════
  // SAVE PROFILE
  // ═══════════════════════════════════════════════════════════
  Future<void> saveProfile() async {
    final error = _validate();
    if (error != null) { _showError(error); return; }

    try {
      isSaving.value = true;

      final updates = <String, dynamic>{
        'fullName':       fullNameCtrl.text.trim(),
        'hospitalName':   hospitalNameCtrl.text.trim(),
        'specialization': specializationCtrl.text.trim(),
        'licenseNumber':  licenseNumberCtrl.text.trim(),
        'breakFrom':      breakFromCtrl.text.trim(),
        'breakTo':        breakToCtrl.text.trim(),
        'updatedAt':      FieldValue.serverTimestamp(),
      };

      if (newProfileImageUrl.value.isNotEmpty) {
        updates['profileImageUrl'] = newProfileImageUrl.value;
      }

      final fee = consultationFeeCtrl.text.trim();
      final max = maxAppointmentsCtrl.text.trim();
      if (fee.isNotEmpty) updates['consultationFee']       = double.parse(fee);
      if (max.isNotEmpty) updates['maxAppointmentsPerDay'] = int.parse(max);
      // slotDuration REMOVED from save

      await _firestore
          .collection('doctors')
          .doc(_currentUid)
          .set(updates, SetOptions(merge: true));

      debugPrint('✅ Doctor profile saved');

      _origFullName        = fullNameCtrl.text.trim();
      _origHospitalName    = hospitalNameCtrl.text.trim();
      _origSpecialization  = specializationCtrl.text.trim();
      _origLicenseNumber   = licenseNumberCtrl.text.trim();
      _origConsultationFee = consultationFeeCtrl.text.trim();
      _origMaxAppointments = maxAppointmentsCtrl.text.trim();
      _origBreakFrom       = breakFromCtrl.text.trim();
      _origBreakTo         = breakToCtrl.text.trim();

      if (newProfileImageUrl.value.isNotEmpty) {
        profileImageUrl.value    = newProfileImageUrl.value;
        newProfileImageUrl.value = '';
        pickedImageFile.value    = null;
      }

      hasChanges.value = false;

      try {
        final dashCtrl = Get.find<DoctorDashboardController>();
        await dashCtrl.refresh();
      } catch (_) {}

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
      debugPrint('❌ saveDoctorProfile ERROR: $e');
      _showError('Could not save changes. Please try again.');
    } finally {
      isSaving.value = false;
    }
  }

  // ═══════════════════════════════════════════════════════════
  // TIME PICKER
  // ═══════════════════════════════════════════════════════════
  Future<void> pickTime(
      BuildContext context, TextEditingController ctrl) async {
    TimeOfDay? initial;
    try {
      if (ctrl.text.isNotEmpty) {
        final parts = ctrl.text.split(':');
        initial = TimeOfDay(
            hour: int.parse(parts[0]), minute: int.parse(parts[1]));
      }
    } catch (_) {}

    final picked = await showTimePicker(
      context: context,
      initialTime: initial ?? TimeOfDay.now(),
      builder: (ctx, child) => Theme(
        data: ThemeData.light().copyWith(
          colorScheme: const ColorScheme.light(
              primary: Color(0xFF0EA5A0)),
        ),
        child: child!,
      ),
    );

    if (picked != null) {
      ctrl.text =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      _detectChanges();
    }
  }

  // ═══════════════════════════════════════════════════════════
  // DISCARD
  // ═══════════════════════════════════════════════════════════
  void discardChanges() {
    if (!hasChanges.value) { Get.back(); return; }
    Get.dialog(AlertDialog(
      backgroundColor: const Color(0xFFFFFFFF),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
    ));
  }

  void _showError(String msg) {
    Get.snackbar('Error', msg,
        snackPosition:   SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFEF4444).withOpacity(0.12),
        colorText:       const Color(0xFFEF4444),
        margin:          const EdgeInsets.all(16),
        borderRadius:    12,
        duration:        const Duration(seconds: 4),
        icon: const Icon(Icons.error_rounded,
            color: Color(0xFFEF4444)));
  }

  String _monthName(int m) => const [
        '', 'January', 'February', 'March', 'April', 'May', 'June',
        'July', 'August', 'September', 'October', 'November', 'December'
      ][m];
}