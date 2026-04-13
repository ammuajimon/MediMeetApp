import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:medimeet_app/services/auth_services.dart';

class DoctorRegistrationController extends GetxController {
  // ── Text Controllers ──────────────────────────────────────
  TextEditingController fullNameController        = TextEditingController();
  TextEditingController emailController           = TextEditingController();
  TextEditingController passwordController        = TextEditingController();
  TextEditingController specializationController  = TextEditingController();
  TextEditingController licenseNumberController   = TextEditingController();
  TextEditingController hospitalController        = TextEditingController();
  TextEditingController slotDurationController    = TextEditingController(text: '10');
  TextEditingController consultationFeeController = TextEditingController(text: '0');
  TextEditingController qualificationController   = TextEditingController();

  // ── Hospital picker state ─────────────────────────────────
  var selectedHospitalName = ''.obs;
  var selectedDistrict     = ''.obs;
  var hospitalSearchQuery  = ''.obs;
  var districtFilter       = 'All'.obs;
  var showHospitalPicker   = false.obs;

  // ── Registered hospitals from Firestore ──────────────────
  var registeredHospitals  = <Map<String, dynamic>>[].obs;
  var isLoadingHospitals   = false.obs;
  var hospitalLoadError    = ''.obs;

  // ── Observable Variables ──────────────────────────────────
  var isLoading              = false.obs;
  var selectedWorkingDays    = <String>[].obs;
  var fromTime               = '09:00'.obs;
  var toTime                 = '17:00'.obs;
  var selectedSpecialization = ''.obs;

  // ── Image / Cloudinary observables ───────────────────────
  var isUploadingImage  = false.obs;
  var profileImageUrl   = ''.obs;
  final Rx<File?> selectedImageFile = Rx<File?>(null);

  // ── Cloudinary credentials ────────────────────────────────
  static const String _cloudinaryCloudName    = 'dkhatkqgs';
  static const String _cloudinaryUploadPreset = 'medimeet';

  final List<String> workingDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

  final AuthService        _authService = AuthService();
  final FirebaseFirestore  _firestore   = FirebaseFirestore.instance;

  static const Color _teal        = Color(0xFF0EA5A0);
  static const Color _textPrimary = Color(0xFF1A1F2E);
  static const Color _textSec     = Color(0xFF6E7781);
  static const Color _border      = Color(0xFFD0D7DE);

  @override
  void onInit() {
    super.onInit();
    _loadRegisteredHospitals();
  }

  // ══════════════════════════════════════════════════════════
  // LOAD REGISTERED HOSPITALS FROM FIRESTORE
  // Tries filtered query first; falls back to full collection
  // ══════════════════════════════════════════════════════════
  Future<void> _loadRegisteredHospitals() async {
    isLoadingHospitals.value = true;
    hospitalLoadError.value  = '';

    try {
      print('🏥 Loading hospitals from Firestore...');

      QuerySnapshot snap;

      try {
        // Primary: filtered query (requires isActive boolean field)
        snap = await _firestore
            .collection('hospital_admins')
            .where('isActive', isEqualTo: true)
            .get();
        print('✅ Filtered query returned ${snap.docs.length} doc(s)');
      } catch (filterError) {
        // Fallback: fetch ALL docs and filter in Dart
        // Handles: missing index, permission edge cases, field type mismatch
        print('⚠️ Filtered query failed ($filterError). Trying full fetch...');
        snap = await _firestore.collection('hospital_admins').get();
        print('✅ Full fetch returned ${snap.docs.length} doc(s)');
      }

      final List<Map<String, dynamic>> loaded = [];

      for (final d in snap.docs) {
        final data = d.data() as Map<String, dynamic>;

        // Safely parse isActive — handles bool true, string "true", missing field
        final dynamic rawActive = data['isActive'];
        final bool isActive = rawActive == true ||
            rawActive.toString().toLowerCase() == 'true';

        if (!isActive) {
          print('⏭ Skipping inactive hospital: ${data['hospitalName']}');
          continue;
        }

        loaded.add({
          'name':       (data['hospitalName'] ?? '').toString().trim(),
          'district':   (data['district']     ?? '').toString().trim(),
          'address':    (data['address']       ?? '').toString().trim(),
          'hospitalId': (data['hospitalId']   ?? d.id).toString().trim(),
        });
      }

      // Sort alphabetically by name
      loaded.sort((a, b) =>
          a['name']!.toString().toLowerCase()
              .compareTo(b['name']!.toString().toLowerCase()));

      registeredHospitals.value = loaded;
      print('✅ Total active hospitals loaded: ${loaded.length}');

      if (loaded.isEmpty) {
        print('⚠️ No active hospitals found. Check isActive field in Firestore.');
        hospitalLoadError.value =
            'No registered hospitals found. Please contact support.';
      }
    } on FirebaseException catch (e) {
      print('❌ FirebaseException: [${e.code}] ${e.message}');
      hospitalLoadError.value = _friendlyFirebaseError(e);

      // Show visible snackbar with the real error for debugging
      Get.snackbar(
        'Hospital Load Error',
        '[${e.code}] ${e.message ?? e.toString()}',
        snackPosition:   SnackPosition.TOP,
        backgroundColor: const Color(0xFFEF4444).withOpacity(0.12),
        colorText:       const Color(0xFFEF4444),
        duration:        const Duration(seconds: 10),
        margin:          const EdgeInsets.all(16),
        borderRadius:    12,
      );
    } catch (e) {
      print('❌ Unknown error loading hospitals: $e');
      hospitalLoadError.value = 'Could not load hospitals. Check your connection.';

      Get.snackbar(
        'Hospital Load Error',
        e.toString(),
        snackPosition:   SnackPosition.TOP,
        backgroundColor: const Color(0xFFEF4444).withOpacity(0.12),
        colorText:       const Color(0xFFEF4444),
        duration:        const Duration(seconds: 10),
        margin:          const EdgeInsets.all(16),
        borderRadius:    12,
      );
    } finally {
      isLoadingHospitals.value = false;
    }
  }

  /// Retry loading hospitals (exposed so the UI can offer a retry button)
  Future<void> retryLoadHospitals() => _loadRegisteredHospitals();

  String _friendlyFirebaseError(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'Permission denied. Ask your admin to update Firestore security rules.';
      case 'failed-precondition':
        return 'Missing Firestore index. Check the debug console for a link to create it.';
      case 'unavailable':
        return 'Firestore is unavailable. Check your internet connection.';
      default:
        return 'Firestore error [${e.code}]: ${e.message}';
    }
  }

  // ── Hospital picker helpers ───────────────────────────────
  List<Map<String, dynamic>> get filteredHospitals {
    final q    = hospitalSearchQuery.value.toLowerCase().trim();
    final dist = districtFilter.value;
    return registeredHospitals.where((h) {
      final matchName = q.isEmpty ||
          h['name']!.toString().toLowerCase().contains(q);
      final matchDist = dist == 'All' || h['district'] == dist;
      return matchName && matchDist;
    }).toList();
  }

  List<String> get districtList => [
    'All',
    ...{...registeredHospitals.map((h) => h['district'] ?? '')}
        .where((d) => d.isNotEmpty)
        .toList()..sort(),
  ];

  void openHospitalPicker()  => showHospitalPicker.value = true;
  void closeHospitalPicker() => showHospitalPicker.value = false;

  void selectHospital(Map<String, dynamic> h) {
    selectedHospitalName.value = h['name']     ?? '';
    selectedDistrict.value     = h['district'] ?? '';
    hospitalController.text    = h['name']     ?? '';
    showHospitalPicker.value   = false;
    hospitalSearchQuery.value  = '';
    districtFilter.value       = 'All';
  }

  // ═══════════════════════════════════════════════════════════
  // IMAGE PICKER + CLOUDINARY UPLOAD
  // ═══════════════════════════════════════════════════════════
  Future<void> pickAndUploadImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? picked = await picker.pickImage(
        source:       ImageSource.gallery,
        maxWidth:     800,
        maxHeight:    800,
        imageQuality: 85,
      );
      if (picked == null) return;

      final File imageFile = File(picked.path);
      selectedImageFile.value = imageFile;
      isUploadingImage.value  = true;
      profileImageUrl.value   = '';

      final url = Uri.parse(
        'https://api.cloudinary.com/v1_1/$_cloudinaryCloudName/image/upload',
      );
      final request = http.MultipartRequest('POST', url)
        ..fields['upload_preset'] = _cloudinaryUploadPreset
        ..fields['folder']        = 'medimeet/doctors/profiles'
        ..files.add(await http.MultipartFile.fromPath('file', imageFile.path));

      final streamedResponse = await request.send();
      final response         = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        profileImageUrl.value = data['secure_url'] as String;
        print('✅ Cloudinary upload success: ${profileImageUrl.value}');
      } else {
        print('❌ Cloudinary upload failed: ${response.statusCode} — ${response.body}');
        selectedImageFile.value = null;
        _showError('Image upload failed (${response.statusCode}). Please try again.');
      }
    } catch (e) {
      print('❌ Image pick/upload error: $e');
      selectedImageFile.value = null;
      _showError('Could not upload image. Check your connection.');
    } finally {
      isUploadingImage.value = false;
    }
  }

  void clearImage() {
    selectedImageFile.value = null;
    profileImageUrl.value   = '';
  }

  // ═══════════════════════════════════════════════════════════
  // WORKING DAYS
  // ═══════════════════════════════════════════════════════════
  void toggleWorkingDay(String day) {
    if (selectedWorkingDays.contains(day)) {
      selectedWorkingDays.remove(day);
    } else {
      selectedWorkingDays.add(day);
    }
  }

  void setFromTime(String time) => fromTime.value = time;
  void setToTime(String time)   => toTime.value   = time;

  // ═══════════════════════════════════════════════════════════
  // TIME PICKER
  // ═══════════════════════════════════════════════════════════
  Future<void> selectTime(BuildContext context, bool isFromTime) async {
    final TimeOfDay? picked = await showTimePicker(
      context:     context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) => Theme(
        data: ThemeData.light().copyWith(
          colorScheme: const ColorScheme.light(primary: _teal),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      final s =
          '${picked.hour.toString().padLeft(2, '0')}:'
          '${picked.minute.toString().padLeft(2, '0')}';
      if (isFromTime) setFromTime(s); else setToTime(s);
    }
  }

  // ═══════════════════════════════════════════════════════════
  // VALIDATION
  // ═══════════════════════════════════════════════════════════
  bool validateForm() {
    if (fullNameController.text.trim().isEmpty) {
      _showError('Please enter your full name'); return false;
    }
    if (emailController.text.trim().isEmpty ||
        !GetUtils.isEmail(emailController.text.trim())) {
      _showError('Please enter a valid email'); return false;
    }
    if (passwordController.text.isEmpty ||
        passwordController.text.length < 6) {
      _showError('Password must be at least 6 characters'); return false;
    }
    if (specializationController.text.trim().isEmpty) {
      _showError('Please select your specialization'); return false;
    }
    if (qualificationController.text.trim().isEmpty) {
      _showError('Please enter your qualification'); return false;
    }
    if (licenseNumberController.text.trim().isEmpty) {
      _showError('Please enter your medical license number'); return false;
    }
    if (selectedHospitalName.value.isEmpty) {
      _showError('Please select your hospital from the list'); return false;
    }
    if (selectedWorkingDays.isEmpty) {
      _showError('Please select at least one working day'); return false;
    }
    final int? slot = int.tryParse(slotDurationController.text.trim());
    if (slot == null || slot < 5 || slot > 120) {
      _showError('Please enter a valid slot duration (5–120 min)'); return false;
    }
    final double? fee =
        double.tryParse(consultationFeeController.text.trim());
    if (fee == null || fee < 0) {
      _showError('Please enter a valid consultation fee (0 for free)'); return false;
    }
    return true;
  }

  // ═══════════════════════════════════════════════════════════
  // REGISTER
  // ═══════════════════════════════════════════════════════════
  Future<void> register() async {
    if (!validateForm()) return;
    if (isUploadingImage.value) {
      _showError('Please wait for the image to finish uploading.');
      return;
    }

    isLoading.value = true;

    final result = await _authService.registerDoctor(
      fullName:         fullNameController.text.trim(),
      email:            emailController.text.trim(),
      password:         passwordController.text.trim(),
      specialization:   specializationController.text.trim(),
      qualification:    qualificationController.text.trim(),
      licenseNumber:    licenseNumberController.text.trim(),
      hospitalName:     selectedHospitalName.value,
      workingDays:      List<String>.from(selectedWorkingDays),
      workingHoursFrom: fromTime.value,
      workingHoursTo:   toTime.value,
      slotDuration:     int.parse(slotDurationController.text.trim()),
      consultationFee:  double.tryParse(consultationFeeController.text.trim()) ?? 0.0,
      profileImageUrl:  profileImageUrl.value,
    );

    isLoading.value = false;

    if (result['success'] == true) {
      Get.dialog(
        AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: _border),
          ),
          title: const Text(
            'Registration Submitted! ✅',
            style: TextStyle(
                color: _textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w700),
          ),
          content: const Text(
            'Your registration is under review.\n\n'
            'An admin will verify your medical license and activate '
            'your account. You will be notified once approved.',
            style: TextStyle(color: _textSec, fontSize: 14, height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Get.back();
                Get.delete<DoctorRegistrationController>();
                Get.offAllNamed('/login');
              },
              child: const Text('OK',
                  style: TextStyle(
                      color: _teal, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        barrierDismissible: false,
      );
    } else {
      _showError(
          result['message'] ?? 'Something went wrong. Please try again.');
    }
  }

  void _showError(String message) {
    Get.snackbar('Error', message,
        snackPosition:   SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFEF4444).withOpacity(0.10),
        colorText:       const Color(0xFFEF4444),
        margin:          const EdgeInsets.all(16),
        borderRadius:    12);
  }

  @override
  void onClose() {
    fullNameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    specializationController.dispose();
    licenseNumberController.dispose();
    hospitalController.dispose();
    slotDurationController.dispose();
    consultationFeeController.dispose();
    qualificationController.dispose();
    super.onClose();
  }
}