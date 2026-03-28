import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ReferralController extends GetxController {
  final FirebaseFirestore _db   = FirebaseFirestore.instance;
  final FirebaseAuth      _auth = FirebaseAuth.instance;

  var currentStep        = 0.obs;
  var hospitals          = <Map<String, dynamic>>[].obs;
  var isLoadingHospitals = false.obs;
  var selectedHospital   = Rx<Map<String, dynamic>?>(null);
  var selectedReason     = ''.obs;
  var referralNotes      = ''.obs;
  var isSubmitting       = false.obs;

  static const List<String> referralReasons = [
    'Specialist consultation required',
    'Better equipment available',
    'Second opinion',
    'Patient preference',
    'Emergency care needed',
    'Follow-up with specialist',
    'Lab/diagnostic facilities',
    'Surgical intervention needed',
    'Other',
  ];

  String get _uid => _auth.currentUser?.uid ?? '';

  Future<void> loadHospitals({String? excludeHospitalId}) async {
    try {
      isLoadingHospitals.value = true;
      final snap = await _db
          .collection('hospital_admins')
          .where('isActive', isEqualTo: true)
          .get();

      final list = <Map<String, dynamic>>[];
      final seen = <String>{};
      for (final doc in snap.docs) {
        final d   = doc.data();
        final hid = (d['hospitalId'] ?? '').toString();
        if (excludeHospitalId != null && hid == excludeHospitalId) continue;
        if (!seen.add(hid)) continue;
        list.add({
          'hospitalId':   hid,
          'hospitalName': (d['hospitalName'] ?? '').toString(),
          'district':     (d['district']     ?? '').toString(),
        });
      }
      hospitals.value = list;
    } catch (e) {
      debugPrint('❌ loadHospitals: $e');
    } finally {
      isLoadingHospitals.value = false;
    }
  }

  // Creates referral doc with status='pending_admin'
  // Admin will assign doctor + date + confirm
  Future<bool> performReferral({
    required Map<String, dynamic> originalAppointment,
    required String               originalAppointmentId,
    required String               referringDoctorName,
    required String               referringHospitalName,
    required String               referringHospitalId,
  }) async {
    try {
      isSubmitting.value = true;

      final receivingHospital = selectedHospital.value!;
      final now               = Timestamp.now();

      final patientId    = (originalAppointment['patientId']    ?? '').toString();
      final patientName  = (originalAppointment['patientName']  ?? '').toString();
      final patientEmail = (originalAppointment['patientEmail'] ?? '').toString();
      final patientPhone = (originalAppointment['patientPhone'] ?? '').toString();

      // Create referral document — admin assigns doctor/date later
      final referralRef = await _db.collection('referrals').add({
        'patientId':              patientId,
        'patientName':            patientName,
        'patientEmail':           patientEmail,
        'patientPhone':           patientPhone,
        'referringDoctorId':      _uid,
        'referringDoctorName':    referringDoctorName,
        'referringHospitalId':    referringHospitalId,
        'referringHospitalName':  referringHospitalName,
        'receivingHospitalId':    receivingHospital['hospitalId'],
        'receivingHospitalName':  receivingHospital['hospitalName'],
        'originalAppointmentId':  originalAppointmentId,
        'reason':                 selectedReason.value,
        'notes':                  referralNotes.value.trim(),
        // Admin fills these:
        'receivingDoctorId':      '',
        'receivingDoctorName':    '',
        'assignedDate':           '',
        'tokenNumber':            0,
        // Status flow: pending_admin → accepted → completed
        'status':                 'pending_admin',
        'referredAt':             now,
        'updatedAt':              now,
      });

      // Notify patient
      if (patientId.isNotEmpty) {
        await _db
            .collection('patients')
            .doc(patientId)
            .collection('notifications')
            .add({
          'title':     '📋 You Have Been Referred',
          'body':      'Dr. $referringDoctorName has referred you to '
                       '${receivingHospital['hospitalName']}. '
                       'The hospital admin will confirm your appointment soon.',
          'type':      'referral_patient',
          'referralId': referralRef.id,
          'isRead':    false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      return true;
    } catch (e) {
      debugPrint('❌ performReferral: $e');
      Get.snackbar('Referral Failed', 'Something went wrong. Please try again.',
          snackPosition:   SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFFFEE2E2),
          colorText:       const Color(0xFF991B1B),
          margin:          const EdgeInsets.all(12),
          borderRadius:    12);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  void reset() {
    currentStep.value      = 0;
    selectedHospital.value = null;
    selectedReason.value   = '';
    referralNotes.value    = '';
    hospitals.clear();
  }
}