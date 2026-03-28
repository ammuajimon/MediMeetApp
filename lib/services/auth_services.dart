import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// ─────────────────────────────────────────────────────────────
// AuthService  (main app — patient / doctor / nurse)
//
// Updated: registerDoctor and registerNurse now save hospitalId
// so the hospital admin dashboard can filter by hospitalId.
// ─────────────────────────────────────────────────────────────
class AuthService {
  // ── Singleton ─────────────────────────────────────────────
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final FirebaseAuth      _auth      = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User?             get currentUser       => _auth.currentUser;
  Stream<User?>     get authStateChanges  => _auth.authStateChanges();

  // ══════════════════════════════════════════════════════════
  // LOGIN
  // ══════════════════════════════════════════════════════════
  Future<Map<String, dynamic>> loginWithEmailPassword({
    required String email,
    required String password,
  }) async {
    try {
      final UserCredential cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(), password: password.trim(),
      );
      final User? user = cred.user;
      if (user == null) {
        return {'success': false, 'message': 'Login failed. Please try again.'};
      }

      final userData = await _getUserData(user.uid);
      if (userData == null) {
        await _auth.signOut();
        return {
          'success': false,
          'message': 'Account not found. Please register first.',
        };
      }

      final String role = userData['role'] ?? 'patient';

      if (role == 'doctor' || role == 'nurse') {
        final String status = userData['status'] ?? 'pending';
        if (status == 'pending') {
          await _auth.signOut();
          return {
            'success': false,
            'message': 'Your account is pending admin approval. Please wait.',
          };
        }
        if (status == 'rejected') {
          await _auth.signOut();
          return {
            'success': false,
            'message': 'Your registration was rejected. Contact support.',
          };
        }
      }

      if (role == 'patient') {
        final bool isBlocked = userData['isBlocked'] ?? false;
        if (isBlocked) {
          await _auth.signOut();
          return {
            'success': false,
            'message': 'Your account has been blocked. Contact support.',
          };
        }
      }

      return {
        'success': true,
        'role':    role,
        'uid':     user.uid,
        'email':   user.email,
        'name':    userData['fullName'] ?? '',
      };
    } on FirebaseAuthException catch (e) {
      print('❌ LOGIN AUTH ERROR: ${e.code} - ${e.message}');
      return {'success': false, 'message': _handleAuthError(e.code)};
    } catch (e) {
      print('❌ LOGIN ERROR: $e');
      return {'success': false, 'message': 'Something went wrong. Try again.'};
    }
  }

  // ══════════════════════════════════════════════════════════
  // REGISTER — PATIENT  (unchanged)
  // ══════════════════════════════════════════════════════════
  Future<Map<String, dynamic>> registerPatient({
    required String fullName,
    required String email,
    required String password,
    required int    age,
    required String gender,
    required String phone,
  }) async {
    UserCredential? cred;
    try {
      cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(), password: password.trim(),
      );
      final String uid = cred.user!.uid;

      await _firestore.collection('patient').doc(uid).set({
        'uid':           uid,
        'role':          'patient',
        'fullName':      fullName.trim(),
        'email':         email.trim(),
        'age':           age,
        'gender':        gender,
        'phone':         phone.trim(),
        'phoneVerified': false,
        'isBlocked':     false,
        'createdAt':     FieldValue.serverTimestamp(),
      });

      return {'success': true, 'uid': uid, 'role': 'patient'};
    } on FirebaseAuthException catch (e) {
      return {'success': false, 'message': _handleAuthError(e.code)};
    } on FirebaseException catch (e) {
      if (cred != null) await cred.user?.delete();
      return {'success': false, 'message': _handleFirestoreError(e.code)};
    } catch (e) {
      if (cred != null) await cred.user?.delete();
      return {'success': false, 'message': 'Registration failed. Try again.'};
    }
  }

  // ══════════════════════════════════════════════════════════
  // REGISTER — DOCTOR
  //
  // NEW: saves hospitalId so the hospital admin dashboard can
  // filter this doctor with .where('hospitalId', isEqualTo: hid)
  //
  // hospitalId is looked up from hospital_admins collection by
  // matching hospitalName. If no admin has registered for that
  // hospital yet, hospitalId is saved as '' — it can be
  // backfilled later via the migration script.
  // ══════════════════════════════════════════════════════════
  Future<Map<String, dynamic>> registerDoctor({
  required String       fullName,
  required String       email,
  required String       password,
  required String       specialization,
  required String       qualification,      // ← NEW
  required String       licenseNumber,
  required String       hospitalName,
  required List<String> workingDays,
  required String       workingHoursFrom,
  required String       workingHoursTo,
  required int          slotDuration,
  required double       consultationFee,
  String licenseUrl      = '',
  String profileImageUrl = '',
}) async {
  UserCredential? cred;
  try {
    cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(), password: password.trim(),
    );
    final String uid = cred.user!.uid;

    final String hospitalId = await _lookupHospitalId(hospitalName.trim());

    await _firestore.collection('doctors').doc(uid).set({
      'uid':              uid,
      'role':             'doctor',
      'fullName':         fullName.trim(),
      'email':            email.trim(),
      'specialization':   specialization.trim(),
      'qualification':    qualification.trim(),    // ← NEW
      'licenseNumber':    licenseNumber.trim(),
      'hospitalName':     hospitalName.trim(),
      'hospitalId':       hospitalId,
      'workingDays':      workingDays,
      'workingHoursFrom': workingHoursFrom,
      'workingHoursTo':   workingHoursTo,
      'slotDuration':     slotDuration,
      'consultationFee':  consultationFee,
      'licenseUrl':       licenseUrl,
      'profileImageUrl':  profileImageUrl,
      'status':           'pending',
      'isActive':         false,
      'createdAt':        FieldValue.serverTimestamp(),
    });

    return {
      'success':    true,
      'uid':        uid,
      'role':       'doctor',
      'hospitalId': hospitalId,
    };
  } on FirebaseAuthException catch (e) {
    return {'success': false, 'message': _handleAuthError(e.code)};
  } on FirebaseException catch (e) {
    if (cred != null) await cred.user?.delete();
    return {'success': false, 'message': _handleFirestoreError(e.code)};
  } catch (e) {
    if (cred != null) await cred.user?.delete();
    return {'success': false, 'message': 'Registration failed. Try again.'};
  }
}

  // ══════════════════════════════════════════════════════════
  // REGISTER — NURSE
  //
  // NEW: also saves hospitalId — matched via hospitalName
  // which is passed as an optional param (if your nurse
  // registration screen collects hospital name).
  // ══════════════════════════════════════════════════════════
  Future<Map<String, dynamic>> registerNurse({
    required String fullName,
    required String email,
    required String password,
    required String nursingLicenseNumber,
    required String qualification,
    String hospitalName = '',    // ← NEW optional param
  }) async {
    UserCredential? cred;
    try {
      cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(), password: password.trim(),
      );
      final String uid = cred.user!.uid;
      print('✅ Auth account created for nurse: $uid');

      // Look up hospitalId if hospitalName provided
      String hospitalId = '';
      if (hospitalName.trim().isNotEmpty) {
        hospitalId = await _lookupHospitalId(hospitalName.trim());
      }

      await _firestore.collection('nurse').doc(uid).set({
        'uid':                  uid,
        'role':                 'nurse',
        'fullName':             fullName.trim(),
        'email':                email.trim(),
        'nursingLicenseNumber': nursingLicenseNumber.trim(),
        'qualification':        qualification.trim(),
        'hospitalName':         hospitalName.trim(),
        'hospitalId':           hospitalId,      // ← NEW multi-tenancy field
        'status':               'pending',
        'isActive':             false,
        'createdAt':            FieldValue.serverTimestamp(),
      });

      print('✅ Nurse document written to Firestore: $uid');
      return {'success': true, 'uid': uid, 'role': 'nurse'};
    } on FirebaseAuthException catch (e) {
      print('❌ NURSE AUTH ERROR: ${e.code} - ${e.message}');
      return {'success': false, 'message': _handleAuthError(e.code)};
    } on FirebaseException catch (e) {
      print('❌ NURSE FIRESTORE ERROR: ${e.code} - ${e.message}');
      if (cred != null) {
        await cred.user?.delete();
        print('🧹 Orphaned auth account deleted');
      }
      return {'success': false, 'message': _handleFirestoreError(e.code)};
    } catch (e) {
      print('❌ NURSE REGISTRATION ERROR: $e');
      if (cred != null) await cred.user?.delete();
      return {'success': false, 'message': 'Registration failed. Try again.'};
    }
  }

  // ══════════════════════════════════════════════════════════
  // LOOK UP hospitalId FROM hospital_admins
  //
  // Queries hospital_admins where hospitalName == given name.
  // Returns the hospitalId string, or '' if not found.
  // ══════════════════════════════════════════════════════════
  Future<String> _lookupHospitalId(String hospitalName) async {
    try {
      if (hospitalName.isEmpty) return '';

      final snap = await _firestore
          .collection('hospital_admins')
          .where('hospitalName', isEqualTo: hospitalName)
          .limit(1)
          .get();

      if (snap.docs.isNotEmpty) {
        return (snap.docs.first.data()['hospitalId'] ?? '') as String;
      }
      return '';
    } catch (e) {
      print('❌ _lookupHospitalId error: $e');
      return '';
    }
  }

  // ══════════════════════════════════════════════════════════
  // ONE-TIME MIGRATION: backfill hospitalId for existing docs
  //
  // Call this once from a button in your admin panel or a
  // dedicated migration screen. It matches by hospitalName.
  // ══════════════════════════════════════════════════════════
  Future<void> migrateHospitalIds() async {
    try {
      print('🔄 Starting hospitalId migration…');

      // Get all hospital admins
      final admins = await _firestore.collection('hospital_admins').get();

      for (final admin in admins.docs) {
        final hospitalId   = (admin.data()['hospitalId']   ?? '') as String;
        final hospitalName = (admin.data()['hospitalName'] ?? '') as String;
        if (hospitalId.isEmpty || hospitalName.isEmpty) continue;

        int doctorCount = 0;
        int nurseCount  = 0;

        // ── Backfill doctors ──────────────────────────────
        final doctors = await _firestore
            .collection('doctors')
            .where('hospitalName', isEqualTo: hospitalName)
            .get();

        final docBatch = _firestore.batch();
        for (final doc in doctors.docs) {
          final existing = (doc.data()['hospitalId'] ?? '') as String;
          if (existing.isEmpty) {
            docBatch.update(doc.reference, {'hospitalId': hospitalId});
            doctorCount++;
          }
        }
        if (doctorCount > 0) await docBatch.commit();

        // ── Backfill nurses ───────────────────────────────
        final nurses = await _firestore
            .collection('nurse')
            .where('hospitalName', isEqualTo: hospitalName)
            .get();

        final nurseBatch = _firestore.batch();
        for (final doc in nurses.docs) {
          final existing = (doc.data()['hospitalId'] ?? '') as String;
          if (existing.isEmpty) {
            nurseBatch.update(doc.reference, {'hospitalId': hospitalId});
            nurseCount++;
          }
        }
        if (nurseCount > 0) await nurseBatch.commit();

        print('✅ $hospitalName → '
              '$doctorCount doctors, $nurseCount nurses updated');
      }

      print('✅ Migration complete');
    } catch (e) {
      print('❌ migrateHospitalIds error: $e');
    }
  }

  // ══════════════════════════════════════════════════════════
  // GET USER DATA  (unchanged)
  // ══════════════════════════════════════════════════════════
  Future<Map<String, dynamic>?> _getUserData(String uid) async {
    try {
      final doctorDoc = await _firestore.collection('doctors').doc(uid).get();
      if (doctorDoc.exists) {
        final data  = doctorDoc.data() as Map<String, dynamic>;
        data['role'] = 'doctor';
        return data;
      }
      final nurseDoc = await _firestore.collection('nurse').doc(uid).get();
      if (nurseDoc.exists) {
        final data  = nurseDoc.data() as Map<String, dynamic>;
        data['role'] = 'nurse';
        return data;
      }
      final patientDoc = await _firestore.collection('patient').doc(uid).get();
      if (patientDoc.exists) {
        final data  = patientDoc.data() as Map<String, dynamic>;
        data['role'] = 'patient';
        return data;
      }
    } catch (e) {
      print('❌ GET USER DATA ERROR: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> getCurrentUserData() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    return await _getUserData(user.uid);
  }

  Future<void> logout() async => await _auth.signOut();

  // ── Error handlers  (unchanged) ──────────────────────────
  String _handleAuthError(String code) {
    switch (code) {
      case 'user-not-found':         return 'No account found with this email.';
      case 'wrong-password':         return 'Incorrect password. Please try again.';
      case 'invalid-email':          return 'The email address is not valid.';
      case 'user-disabled':          return 'This account has been disabled.';
      case 'too-many-requests':      return 'Too many attempts. Please wait and try again.';
      case 'network-request-failed': return 'No internet connection. Please check your network.';
      case 'invalid-credential':     return 'Email or password is incorrect.';
      case 'email-already-in-use':   return 'An account with this email already exists.';
      case 'weak-password':          return 'Password must be at least 6 characters.';
      case 'operation-not-allowed':  return 'Email/password login is not enabled.';
      default:                       return 'Something went wrong. Please try again.';
    }
  }

  String _handleFirestoreError(String code) {
    switch (code) {
      case 'permission-denied': return 'Database permission denied. Please contact support.';
      case 'unavailable':       return 'Database unavailable. Check your internet connection.';
      case 'not-found':         return 'Database not found. Please contact support.';
      default:                  return 'Failed to save your data. Please try again. (Code: $code)';
    }
  }
}