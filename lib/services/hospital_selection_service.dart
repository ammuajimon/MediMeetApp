// lib/services/hospital_selection_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HospitalSelectionService {
  static final HospitalSelectionService instance =
      HospitalSelectionService._();
  HospitalSelectionService._();

  final _firestore = FirebaseFirestore.instance;
  final _auth      = FirebaseAuth.instance;

  // ── In-memory cache ──────────────────────────────────────
  String _hospitalId   = '';
  String _hospitalName = '';

  String get selectedHospitalId   => _hospitalId;
  String get selectedHospitalName => _hospitalName;
  bool   get hasSelected          => _hospitalId.isNotEmpty;

  // ── Load from SharedPreferences (fast, offline) ──────────
  Future<void> loadFromLocal() async {
    final prefs = await SharedPreferences.getInstance();
    _hospitalId   = prefs.getString('selected_hospital_id')   ?? '';
    _hospitalName = prefs.getString('selected_hospital_name') ?? '';
  }

  // ── Save selected hospital locally + to Firestore ────────
  Future<void> saveSelectedHospital({
    required String hospitalId,
    required String hospitalName,
  }) async {
    _hospitalId   = hospitalId;
    _hospitalName = hospitalName;

    // Save locally
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selected_hospital_id',   hospitalId);
    await prefs.setString('selected_hospital_name', hospitalName);

    // Save to Firestore patient doc
    final uid = _auth.currentUser?.uid ?? '';
    if (uid.isNotEmpty) {
      await _firestore.collection('patient').doc(uid).update({
        'selectedHospitalId':   hospitalId,
        'selectedHospitalName': hospitalName,
        'hospitalUpdatedAt':    FieldValue.serverTimestamp(),
      });
    }
  }

  // ── Load from Firestore (on login) ───────────────────────
  Future<bool> loadFromFirestore() async {
    try {
      final uid = _auth.currentUser?.uid ?? '';
      if (uid.isEmpty) return false;

      final doc = await _firestore.collection('patient').doc(uid).get();
      if (!doc.exists) return false;

      final data = doc.data()!;
      _hospitalId   = data['selectedHospitalId']   ?? '';
      _hospitalName = data['selectedHospitalName'] ?? '';

      if (_hospitalId.isNotEmpty) {
        // Cache locally too
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('selected_hospital_id',   _hospitalId);
        await prefs.setString('selected_hospital_name', _hospitalName);
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  void clear() {
    _hospitalId   = '';
    _hospitalName = '';
  }
}