import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:medimeet_app/services/token_services.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:medimeet_app/viewmodels/voice_recorder_controller.dart';
import 'package:medimeet_app/viewmodels/dashboard_models/patient_dashboard_controllers.dart';
import 'package:medimeet_app/services/notification_services.dart';
import 'package:medimeet_app/services/hospital_selection_service.dart'; // ← ADD THIS

// ── Brand colors ──────────────────────────────────────────────
const Color _bg          = Color(0xFFFFFFFF);
const Color _card        = Color(0xFFF6F8FA);
const Color _teal        = Color(0xFF0EA5A0);
const Color _border      = Color(0xFFD0D7DE);
const Color _textPrimary = Color(0xFF1A1F2E);
const Color _textSec     = Color(0xFF6E7781);

class BookAppointmentController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth      _auth      = FirebaseAuth.instance;

  // ── Razorpay ──────────────────────────────────────────────
  late Razorpay _razorpay;
  static const String _razorpayKeyId = 'rzp_test_SJS37tOpzijpaz';

  // ── Voice recorder ────────────────────────────────────────
  late final VoiceRecorderController voiceController;

  // ── Selected hospital ─────────────────────────────────────
  var selectedHospitalId   = ''.obs;   // ← ADD
  var selectedHospitalName = ''.obs;   // ← ADD

  // ── Doctors dropdown ──────────────────────────────────────
  var allDoctors       = <Map<String, dynamic>>[].obs;
  var selectedDoctor   = Rx<Map<String, dynamic>?>(null);
  var isDoctorsLoading = true.obs;

  // ── Token availability ────────────────────────────────────
  var tokensIssuedToday = 0.obs;
  var maxTokensPerDay   = 0.obs;
  var isTokensLoading   = false.obs;

  // ── Date ──────────────────────────────────────────────────
  var selectedDate    = Rx<DateTime?>(null);
  var selectedDateStr = ''.obs;

  // ── Appointment type ──────────────────────────────────────
  var appointmentType = 'General Checkup'.obs;
  final List<String> appointmentTypes = [
    'General Checkup',
    'Follow-up',
    'Consultation',
    'Urgent Care',
    'Lab Results Review',
    'Prescription Renewal',
  ];

  // ── Notes ─────────────────────────────────────────────────
  final notesController = TextEditingController();
  var notesObs = ''.obs;

  // ── Booking / payment state ───────────────────────────────
  var isBooking        = false.obs;
  var isPaymentLoading = false.obs;

  Map<String, dynamic>? _pendingAppointmentData;
  String? _pendingAppointmentId;
  int _actualChargedPaise = 0;

  @override
  void onInit() {
    super.onInit();
    _initRazorpay();
    voiceController = Get.put(VoiceRecorderController());
    voiceController.targetController = notesController;
    notesController.addListener(() => notesObs.value = notesController.text);

    // ── Load selected hospital ─────────────────────────────
    selectedHospitalId.value   =
        HospitalSelectionService.instance.selectedHospitalId;
    selectedHospitalName.value =
        HospitalSelectionService.instance.selectedHospitalName;

    // ── Pre-select doctor from arguments if passed ─────────
    final args = Get.arguments;
    if (args != null && args is Map<String, dynamic>) {
      selectedDoctor.value = args;
    }

    loadApprovedDoctors();
  }

  void _initRazorpay() {
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _onPaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR,   _onPaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _onExternalWallet);
  }

  // ═══════════════════════════════════════════════════════════
  // LOAD DOCTORS — filtered by selected hospital
  // ═══════════════════════════════════════════════════════════
  Future<void> loadApprovedDoctors() async {
    try {
      isDoctorsLoading.value = true;

      final hid = selectedHospitalId.value;

      // Base query
      Query<Map<String, dynamic>> query = _firestore
          .collection('doctors')
          .where('status',   isEqualTo: 'approved')
          .where('isActive', isEqualTo: true);

      // Filter by hospitalId if patient has selected a hospital
      if (hid.isNotEmpty) {
        query = query.where('hospitalId', isEqualTo: hid);
      }

      final snap = await query.get();

      final list = <Map<String, dynamic>>[];
      for (final doc in snap.docs) {
        final d = doc.data();
        list.add({
          'uid':                   doc.id,
          'fullName':              d['fullName']               ?? 'Doctor',
          'specialization':        d['specialization']         ?? '',
          'hospitalName':          d['hospitalName']           ?? '',
          'hospitalId':            d['hospitalId']             ?? '',
          'workingDays':           d['workingDays']            ?? [],
          'email':                 d['email']                  ?? '',
          'consultationFee':       (d['consultationFee'] ?? 0).toDouble(),
          'slotDuration':          d['slotDuration']           ?? 10,
          'maxAppointmentsPerDay': d['maxAppointmentsPerDay']  ?? 30,
          'profileImageUrl':       d['profileImageUrl']        ?? '',
        });
      }

      allDoctors.value = list;

      debugPrint('✅ Loaded ${list.length} doctors for '
          'hospital: ${selectedHospitalName.value}');

      // Re-match selected doctor if came from arguments
      if (selectedDoctor.value != null) {
        final uid   = selectedDoctor.value!['uid'];
        final match = list.firstWhereOrNull((d) => d['uid'] == uid);
        if (match != null) {
          selectedDoctor.value = match;
        } else {
          // Doctor not in this hospital — clear selection
          selectedDoctor.value = null;
        }
      }
    } catch (e) {
      debugPrint('❌ loadApprovedDoctors ERROR: $e');
      _showError('Failed to load doctors.');
    } finally {
      isDoctorsLoading.value = false;
    }
  }

  // ═══════════════════════════════════════════════════════════
  // DOCTOR SELECTED
  // ═══════════════════════════════════════════════════════════
  void onDoctorSelected(Map<String, dynamic>? doctor) {
    selectedDoctor.value    = doctor;
    tokensIssuedToday.value = 0;
    if (selectedDate.value != null && doctor != null) {
      _loadTokenAvailability();
    }
  }

  // ═══════════════════════════════════════════════════════════
  // PICK DATE
  // ═══════════════════════════════════════════════════════════
  Future<void> pickDate(BuildContext context) async {
    if (selectedDoctor.value == null) {
      _warn('Please choose a doctor before picking a date.');
      return;
    }
    final now = DateTime.now();
    DateTime initial = now.add(const Duration(days: 1));
    for (int i = 0; i < 60; i++) {
      if (_isDoctorWorkingDay(initial)) break;
      initial = initial.add(const Duration(days: 1));
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now,
      lastDate: now.add(const Duration(days: 60)),
      selectableDayPredicate: _isDoctorWorkingDay,
      builder: (context, child) => Theme(
        data: ThemeData.light().copyWith(
          colorScheme: const ColorScheme.light(
            primary: _teal,
            onPrimary: Colors.white,
            surface: Color(0xFFF6F8FA),
            onSurface: Color(0xFF1A1F2E),
          ),
          dialogBackgroundColor: Colors.white,
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      selectedDate.value    = picked;
      selectedDateStr.value = DateFormat('EEEE, MMM dd, yyyy').format(picked);
      await _loadTokenAvailability();
    }
  }

  bool _isDoctorWorkingDay(DateTime day) {
    final days =
        selectedDoctor.value?['workingDays'] as List<dynamic>? ?? [];
    if (days.isEmpty) return true;
    const names = {
      1: 'Mon', 2: 'Tue', 3: 'Wed',
      4: 'Thu', 5: 'Fri', 6: 'Sat', 7: 'Sun'
    };
    return days.contains(names[day.weekday]);
  }

  // ═══════════════════════════════════════════════════════════
  // LOAD TOKEN AVAILABILITY
  // ═══════════════════════════════════════════════════════════
  Future<void> _loadTokenAvailability() async {
    final doctor = selectedDoctor.value;
    final date   = selectedDate.value;
    if (doctor == null || date == null) return;

    try {
      isTokensLoading.value = true;
      final dateKey = DateFormat('yyyy-MM-dd').format(date);

      final counter = await TokenService.instance
          .getCounter(doctor['uid'], dateKey);

      tokensIssuedToday.value =
          counter?['lastIssuedToken'] as int? ?? 0;
      maxTokensPerDay.value   =
          (doctor['maxAppointmentsPerDay'] as int?) ?? 30;
    } catch (e) {
      debugPrint('_loadTokenAvailability error: $e');
    } finally {
      isTokensLoading.value = false;
    }
  }

  // ═══════════════════════════════════════════════════════════
  // CONFIRM BOOKING
  // ═══════════════════════════════════════════════════════════
  Future<void> confirmBooking() async {
    if (selectedDoctor.value == null) {
      _warn('Please select a doctor.');
      return;
    }
    if (selectedDate.value == null) {
      _warn('Please select a date.');
      return;
    }

    final maxT   = maxTokensPerDay.value;
    final issued = tokensIssuedToday.value;
    if (maxT > 0 && issued >= maxT) {
      _warn('No more tokens available for this day. '
          'Please choose another date.');
      return;
    }

    final user = _auth.currentUser;
    if (user == null) { Get.offAllNamed('/login'); return; }

    final doctor  = selectedDoctor.value!;
    final fullFee = (doctor['consultationFee'] as double?) ?? 0.0;

    if (fullFee <= 0) {
      await _bookForFree(user, doctor);
      return;
    }

    Get.bottomSheet(
      _buildPaymentSheet(
        doctorName:     doctor['fullName'],
        specialization: doctor['specialization'],
        fullFee:        fullFee,
        amountToPay:    fullFee / 2,
        date:           selectedDateStr.value,
      ),
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // START PAYMENT
  // ═══════════════════════════════════════════════════════════
  Future<void> startPayment() async {
    Get.back();
    final user = _auth.currentUser;
    if (user == null) return;

    final doctor  = selectedDoctor.value!;
    final fullFee = (doctor['consultationFee'] as double?) ?? 0.0;
    final halfFee = fullFee / 2;

    try {
      isBooking.value = true;
      final dateKey =
          DateFormat('yyyy-MM-dd').format(selectedDate.value!);

      final tokenNumber = await TokenService.instance.issueToken(
        doctorId:           doctor['uid'],
        date:               dateKey,
        avgMinutesPerToken: (doctor['slotDuration'] as int? ?? 10),
      );

      String patientName = '', patientPhone = '';
      try {
        final pd = await _firestore
            .collection('patient')
            .doc(user.uid)
            .get();
        if (pd.exists) {
          patientName  = pd.data()?['fullName']    ?? '';
          patientPhone = pd.data()?['phoneNumber'] ?? '';
        }
      } catch (_) {}

      final apptData = <String, dynamic>{
        'patientId':         user.uid,
        'patientName':       patientName,
        'patientEmail':      user.email ?? '',
        'patientPhone':      patientPhone,
        'doctorId':          doctor['uid'],
        'doctorName':        doctor['fullName'],
        'doctorEmail':       doctor['email'],
        'specialization':    doctor['specialization'],
        'hospitalName':      doctor['hospitalName'],
        'hospitalId':        doctor['hospitalId'],        // ← ADD
        'date':              dateKey,
        'tokenNumber':       tokenNumber,
        'timeSlot':          'Token #$tokenNumber',
        'appointmentType':   appointmentType.value,
        'notes':             notesController.text.trim(),
        'status':            'payment_pending',
        'paymentStatus':     'unpaid',
        'tokenStatus':       'waiting',
        'requeued':          false,
        'consultationFee':   fullFee,
        'amountPaid':        0,
        'remainingAmount':   fullFee,
        'refundStatus':      'none',
        'refundAmount':      0,
        'paymentId':         '',
        'razorpayOrderId':   '',
        'razorpaySignature': '',
        'rescheduleCount':   0,
        'createdAt':         FieldValue.serverTimestamp(),
        'updatedAt':         FieldValue.serverTimestamp(),
      };

      final docRef =
          await _firestore.collection('appointments').add(apptData);
      _pendingAppointmentId   = docRef.id;
      _pendingAppointmentData = {
        ...apptData,
        'consultationFee': fullFee,
        'tokenNumber':     tokenNumber,
      };

      final paise    = (halfFee * 100).round();
      final minPaise = paise < 100 ? 100 : paise;
      _actualChargedPaise = minPaise;

      _razorpay.open({
        'key':         _razorpayKeyId,
        'amount':      minPaise,
        'name':        'MediMeet',
        'description': 'Token #$tokenNumber — '
            'Dr. ${doctor['fullName']} (50% advance)',
        'prefill': {
          'name':    patientName,
          'email':   user.email ?? '',
          'contact': patientPhone,
        },
        'notes': {
          'appointment_id': docRef.id,
          'token_number':   tokenNumber.toString(),
          'doctor_name':    doctor['fullName'],
          'patient_id':     user.uid,
        },
        'theme': {'color': '#0EA5A0'},
      });
    } catch (e) {
      isBooking.value     = false;
      _actualChargedPaise = 0;
      _showError('Could not initiate payment. Please try again.');
    }
  }

  // ═══════════════════════════════════════════════════════════
  // FREE BOOKING
  // ═══════════════════════════════════════════════════════════
  Future<void> _bookForFree(
      User user, Map<String, dynamic> doctor) async {
    try {
      isBooking.value = true;
      final dateKey =
          DateFormat('yyyy-MM-dd').format(selectedDate.value!);

      final tokenNumber = await TokenService.instance.issueToken(
        doctorId:           doctor['uid'],
        date:               dateKey,
        avgMinutesPerToken: (doctor['slotDuration'] as int? ?? 10),
      );

      String patientName = '';
      try {
        final pd = await _firestore
            .collection('patient')
            .doc(user.uid)
            .get();
        if (pd.exists) patientName = pd.data()?['fullName'] ?? '';
      } catch (_) {}

      final data = <String, dynamic>{
        'patientId':       user.uid,
        'patientName':     patientName,
        'patientEmail':    user.email ?? '',
        'doctorId':        doctor['uid'],
        'doctorName':      doctor['fullName'],
        'doctorEmail':     doctor['email'],
        'specialization':  doctor['specialization'],
        'hospitalName':    doctor['hospitalName'],
        'hospitalId':      doctor['hospitalId'],          // ← ADD
        'date':            dateKey,
        'tokenNumber':     tokenNumber,
        'timeSlot':        'Token #$tokenNumber',
        'appointmentType': appointmentType.value,
        'notes':           notesController.text.trim(),
        'status':          'pending',
        'paymentStatus':   'free',
        'tokenStatus':     'waiting',
        'requeued':        false,
        'consultationFee': 0,
        'amountPaid':      0,
        'remainingAmount': 0,
        'refundStatus':    'none',
        'refundAmount':    0,
        'rescheduleCount': 0,
        'createdAt':       FieldValue.serverTimestamp(),
        'updatedAt':       FieldValue.serverTimestamp(),
      };

      final docRef =
          await _firestore.collection('appointments').add(data);
      await _firestore
          .collection('patient')
          .doc(user.uid)
          .collection('appointments')
          .doc(docRef.id)
          .set({
        'appointmentId': docRef.id,
        'createdAt':     FieldValue.serverTimestamp(),
      });

      isBooking.value = false;

      Get.dialog(
        _buildSuccessDialog(
          doctorName:  doctor['fullName'],
          date:        selectedDateStr.value,
          tokenNumber: tokenNumber,
          type:        appointmentType.value,
          fullFee:     0,
          amountPaid:  0,
          remainingFee: 0,
          paymentId:   'FREE',
        ),
        barrierDismissible: false,
      );
    } catch (e) {
      isBooking.value = false;
      _showError('Booking failed. Please try again.');
    }
  }

  // ═══════════════════════════════════════════════════════════
  // PAYMENT CALLBACKS
  // ═══════════════════════════════════════════════════════════
  void _onPaymentSuccess(PaymentSuccessResponse response) async {
    try {
      isPaymentLoading.value = true;
      if (_pendingAppointmentData == null ||
          _pendingAppointmentId == null) {
        _showError(
            'Payment received but booking data lost. Contact support.');
        return;
      }

      final data        = _pendingAppointmentData!;
      final docId       = _pendingAppointmentId!;
      final fullFee     = (data['consultationFee'] as num).toDouble();
      final actualPaid  = _actualChargedPaise / 100.0;
      final remaining   = fullFee - actualPaid;
      final tokenNumber = data['tokenNumber'] as int;

      await _firestore
          .collection('appointments')
          .doc(docId)
          .update({
        'status':            'pending',
        'paymentStatus':     'half_paid',
        'paymentId':         response.paymentId ?? '',
        'razorpayOrderId':   response.orderId   ?? '',
        'razorpaySignature': response.signature ?? '',
        'amountPaid':        actualPaid,
        'remainingAmount':   remaining,
        'paidAt':            FieldValue.serverTimestamp(),
        'updatedAt':         FieldValue.serverTimestamp(),
        'refundStatus':      'none',
        'refundAmount':      0,
        'isTestPayment':     _actualChargedPaise == 100,
      });

      await _firestore
          .collection('patient')
          .doc(_auth.currentUser!.uid)
          .collection('appointments')
          .doc(docId)
          .set({
        'appointmentId': docId,
        'paymentId':     response.paymentId ?? '',
        'amountPaid':    actualPaid,
        'createdAt':     FieldValue.serverTimestamp(),
      });

      isPaymentLoading.value = false;
      isBooking.value        = false;

      Get.dialog(
        _buildSuccessDialog(
          doctorName:  data['doctorName'],
          date:        selectedDateStr.value,
          tokenNumber: tokenNumber,
          type:        appointmentType.value,
          fullFee:     fullFee,
          amountPaid:  actualPaid,
          remainingFee: remaining,
          paymentId:   response.paymentId ?? '',
        ),
        barrierDismissible: false,
      );

      _pendingAppointmentData = null;
      _pendingAppointmentId   = null;
      _actualChargedPaise     = 0;
    } catch (e) {
      isPaymentLoading.value = false;
      isBooking.value        = false;
      _showError(
          'Payment received but booking update failed. Contact support.');
    }
  }

  void _onPaymentError(PaymentFailureResponse response) async {
    isPaymentLoading.value = false;
    isBooking.value        = false;
    if (_pendingAppointmentId != null) {
      try {
        await _firestore
            .collection('appointments')
            .doc(_pendingAppointmentId)
            .delete();
      } catch (_) {}
      _pendingAppointmentId   = null;
      _pendingAppointmentData = null;
      _actualChargedPaise     = 0;
    }
    _showError(response.message ?? 'Payment failed. Please try again.');
  }

  void _onExternalWallet(ExternalWalletResponse response) {
    Get.snackbar('External Wallet', 'Using ${response.walletName}',
        snackPosition: SnackPosition.BOTTOM);
  }

  // ═══════════════════════════════════════════════════════════
  // PAYMENT BOTTOM SHEET — unchanged
  // ═══════════════════════════════════════════════════════════
  Widget _buildPaymentSheet({
    required String doctorName,
    required String specialization,
    required double fullFee,
    required double amountToPay,
    required String date,
  }) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                  color: _border,
                  borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 20),
          Row(children: [
            Container(
                width: 4, height: 20,
                decoration: BoxDecoration(
                    color: _teal,
                    borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 10),
            const Text('Payment Summary',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: _textPrimary)),
          ]),
          const SizedBox(height: 4),
          const Padding(
            padding: EdgeInsets.only(left: 14),
            child: Text('Pay 50% advance to confirm your token',
                style: TextStyle(fontSize: 12, color: _textSec)),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _teal.withOpacity(0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _teal.withOpacity(0.25)),
            ),
            child: Row(children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                      colors: [_teal, _teal.withOpacity(0.6)]),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                    child: Text(
                  doctorName.isNotEmpty
                      ? doctorName[0].toUpperCase()
                      : 'D',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700),
                )),
              ),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Dr. $doctorName',
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: _textPrimary)),
                  Text(specialization,
                      style: const TextStyle(
                          fontSize: 12, color: _textSec)),
                  const SizedBox(height: 2),
                  Row(children: [
                    const Icon(Icons.calendar_today_rounded,
                        size: 12, color: _textSec),
                    const SizedBox(width: 4),
                    Expanded(
                        child: Text(date,
                            style: const TextStyle(
                                fontSize: 11, color: _textSec),
                            overflow: TextOverflow.ellipsis)),
                  ]),
                ],
              )),
            ]),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF6F8FA),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _border),
            ),
            child: Column(children: [
              _feeRow('Consultation Fee',
                  '₹${fullFee.toStringAsFixed(0)}',
                  color: _textPrimary),
              Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Divider(height: 1, color: _border)),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: _teal.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                  border:
                      Border.all(color: _teal.withOpacity(0.25)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Pay Now (50% advance)',
                        style: TextStyle(
                            fontSize: 13,
                            color: _teal,
                            fontWeight: FontWeight.w700)),
                    Text('₹${amountToPay.toStringAsFixed(0)}',
                        style: const TextStyle(
                            fontSize: 16,
                            color: _teal,
                            fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              _feeRow('Remaining (pay at clinic)',
                  '₹${(fullFee - amountToPay).toStringAsFixed(0)}',
                  color: _textSec),
            ]),
          ),
          const SizedBox(height: 24),
          Obx(() => SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed:
                      isBooking.value ? null : startPayment,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _teal,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                    disabledBackgroundColor:
                        _teal.withOpacity(0.4),
                  ),
                  child: isBooking.value
                      ? const Row(
                          mainAxisAlignment:
                              MainAxisAlignment.center,
                          children: [
                            SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2.5)),
                            SizedBox(width: 10),
                            Text('Processing...',
                                style: TextStyle(
                                    fontSize: 15,
                                    fontWeight:
                                        FontWeight.w600)),
                          ])
                      : Row(
                          mainAxisAlignment:
                              MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.payment_rounded,
                                size: 20),
                            const SizedBox(width: 10),
                            Text(
                                'Pay ₹${amountToPay.toStringAsFixed(0)} via Razorpay',
                                style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight:
                                        FontWeight.w700)),
                          ]),
                ),
              )),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: TextButton(
              onPressed: () => Get.back(),
              child: const Text('Cancel',
                  style:
                      TextStyle(fontSize: 14, color: _textSec)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _feeRow(String label, String value,
      {Color color = _textPrimary}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontSize: 13, color: color)),
        Text(value,
            style: TextStyle(
                fontSize: 13,
                color: color,
                fontWeight: FontWeight.w600)),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════
  // SUCCESS DIALOG — unchanged
  // ═══════════════════════════════════════════════════════════
  Widget _buildSuccessDialog({
    required String doctorName,
    required String date,
    required int    tokenNumber,
    required String type,
    required double fullFee,
    required double amountPaid,
    required double remainingFee,
    required String paymentId,
  }) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: _teal.withOpacity(0.3))),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(
                color:
                    const Color(0xFF22C55E).withOpacity(0.10),
                shape: BoxShape.circle,
                border: Border.all(
                    color: const Color(0xFF22C55E)
                        .withOpacity(0.3)),
              ),
              child: const Icon(Icons.check_circle_rounded,
                  color: Color(0xFF22C55E), size: 44),
            ),
            const SizedBox(height: 16),
            const Text('Token Confirmed! 🎉',
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: _textPrimary)),
            const SizedBox(height: 6),
            const Text('Your token has been issued.',
                textAlign: TextAlign.center,
                style:
                    TextStyle(fontSize: 13, color: _textSec)),
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding:
                  const EdgeInsets.symmetric(vertical: 20),
              decoration: BoxDecoration(
                color: _teal.withOpacity(0.07),
                borderRadius: BorderRadius.circular(16),
                border:
                    Border.all(color: _teal.withOpacity(0.3)),
              ),
              child: Column(children: [
                const Text('Your Token Number',
                    style: TextStyle(
                        fontSize: 12, color: _textSec)),
                const SizedBox(height: 6),
                Text('#$tokenNumber',
                    style: const TextStyle(
                        fontSize: 52,
                        fontWeight: FontWeight.w900,
                        color: _teal,
                        letterSpacing: -2)),
                Text('Dr. $doctorName',
                    style: const TextStyle(
                        fontSize: 13, color: _textSec)),
                Text(date,
                    style: const TextStyle(
                        fontSize: 12, color: _textSec)),
              ]),
            ),
            const SizedBox(height: 16),
            if (fullFee > 0)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF22C55E)
                      .withOpacity(0.07),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: const Color(0xFF22C55E)
                          .withOpacity(0.25)),
                ),
                child: Column(children: [
                  Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Paid (50% advance)',
                            style: TextStyle(
                                fontSize: 13,
                                color: Color(0xFF22C55E),
                                fontWeight:
                                    FontWeight.w600)),
                        Text(
                            '₹${amountPaid.toStringAsFixed(0)}',
                            style: const TextStyle(
                                fontSize: 15,
                                color: Color(0xFF22C55E),
                                fontWeight:
                                    FontWeight.w700)),
                      ]),
                  const SizedBox(height: 6),
                  Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Due at clinic',
                            style: TextStyle(
                                fontSize: 12,
                                color: _textSec)),
                        Text(
                            '₹${remainingFee.toStringAsFixed(0)}',
                            style: const TextStyle(
                                fontSize: 13,
                                color: _textSec,
                                fontWeight:
                                    FontWeight.w600)),
                      ]),
                ]),
              ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  Get.back();
                  Get.delete<PatientDashboardController>(
                      force: true);
                  Get.offAllNamed('/patient-dashboard');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _teal,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: const Text('Go to Dashboard',
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15)),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                Get.back();
                resetForm();
              },
              child: const Text('Book Another',
                  style: TextStyle(color: _teal)),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // RESET
  // ═══════════════════════════════════════════════════════════
  void resetForm() {
    selectedDoctor.value    = null;
    selectedDate.value      = null;
    selectedDateStr.value   = '';
    tokensIssuedToday.value = 0;
    appointmentType.value   = 'General Checkup';
    notesController.clear();
    notesObs.value          = '';
    isBooking.value         = false;
    isPaymentLoading.value  = false;
    _pendingAppointmentData = null;
    _pendingAppointmentId   = null;
    _actualChargedPaise     = 0;
    voiceController.clearNotes();
  }

  void _warn(String msg) => Get.snackbar(
        'Missing Info', msg,
        snackPosition:   SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFF59E0B).withOpacity(0.12),
        colorText:       const Color(0xFFF59E0B),
        margin:          const EdgeInsets.all(16),
        borderRadius:    12,
      );

  void _showError(String msg) => Get.snackbar(
        'Error', msg,
        snackPosition:   SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFEF4444).withOpacity(0.12),
        colorText:       const Color(0xFFEF4444),
        margin:          const EdgeInsets.all(16),
        borderRadius:    12,
        duration:        const Duration(seconds: 5),
      );

  @override
  void onClose() {
    _razorpay.clear();
    notesController.dispose();
    super.onClose();
  }
}