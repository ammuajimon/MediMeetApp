import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:medimeet_app/services/auth_services.dart';
import 'package:medimeet_app/services/notification_services.dart';
import 'package:medimeet_app/views/bookappointment/book_appointment.dart';
import 'package:medimeet_app/views/doctor_report_screen.dart';
import 'package:medimeet_app/views/finddoctor/find_doctors_view.dart';
import 'package:medimeet_app/views/homescreens/doctor_dashboardviews.dart';
import 'package:medimeet_app/views/homescreens/nurse_dashboardviews.dart';
import 'package:medimeet_app/views/homescreens/patient_dashboardviews.dart';
import 'package:medimeet_app/views/homescreens/widgets/trackbooking_screen.dart';
import 'package:medimeet_app/views/patient_report/patient_report_screen.dart';
import 'package:medimeet_app/views/registeration/doctor_register_screen.dart';
import 'package:medimeet_app/views/registeration/nurse_register_screen.dart';
import 'package:medimeet_app/views/registeration/patient_register_screen.dart';
import 'package:medimeet_app/views/role_selection/role_selection_screen.dart';
import 'package:medimeet_app/views/schedule/appointment_schedule_view.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:medimeet_app/views/splash/onboarding_screen.dart';
import 'package:medimeet_app/views/auth/login_screen.dart';

// ── Placeholder screen for routes not yet built ──────────
// Replace each one with your real screen when ready.
// This prevents "route not found" crashes when the doctor
// taps Set Availability / View Schedule / Settings / etc.
class _PlaceholderScreen extends StatelessWidget {
  final String title;
  final IconData icon;
  const _PlaceholderScreen({
    required this.title,
    this.icon = Icons.construction_rounded,
  });

  // ── Brand colors (Light Theme) ────────────────────────────
  static const Color _bg          = Color(0xFFFFFFFF);
  static const Color _card        = Color(0xFFF6F8FA);
  static const Color _teal        = Color(0xFF0EA5A0);
  static const Color _border      = Color(0xFFD0D7DE);
  static const Color _textPrimary = Color(0xFF1A1F2E);
  static const Color _textSec     = Color(0xFF6E7781);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        foregroundColor: _textPrimary,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: _textPrimary, size: 20),
          onPressed: () => Get.back(),
        ),
        title: Row(
          children: [
            Container(
              width: 4,
              height: 18,
              decoration: BoxDecoration(
                  color: _teal,
                  borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(width: 10),
            Text(
              title,
              style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: _textPrimary),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: _border),
        ),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: _card,
                shape: BoxShape.circle,
                border: Border.all(color: _border, width: 1.5),
                boxShadow: [
                  BoxShadow(
                      color: _teal.withOpacity(0.10),
                      blurRadius: 24,
                      offset: const Offset(0, 8)),
                ],
              ),
              child: Icon(icon, size: 52, color: _teal.withOpacity(0.6)),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: _textPrimary),
            ),
            const SizedBox(height: 8),
            const Text(
              'This screen is coming soon',
              style: TextStyle(fontSize: 14, color: _textSec),
            ),
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: _teal.withOpacity(0.08),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _teal.withOpacity(0.25)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.rocket_launch_rounded,
                      size: 14, color: _teal),
                  const SizedBox(width: 8),
                  Text(
                    'We\'re working on it',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _teal),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
// ─────────────────────────────────────────────────────────
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ── Step 1: Initialize Firebase ──────────────────────────
  await Firebase.initializeApp();

  // ── Step 2: Initialize local notifications ───────────────  ← ADD THIS
  await NotificationService.instance.init();                  // ← ADD THIS

  // ── Step 3: Check onboarding status ──────────────────────
  final prefs = await SharedPreferences.getInstance();
  final bool hasSeenOnboarding = prefs.getBool('hasSeenOnboarding') ?? false;

  // ── Step 3: Check if user is already logged in ───────────
  final User? currentUser = FirebaseAuth.instance.currentUser;

  Widget startScreen;

  if (!hasSeenOnboarding) {
    startScreen = OnboardingScreen();
  } else if (currentUser != null) {
    startScreen = await _getStartScreenForUser(currentUser.uid);
  } else {
    startScreen = LoginScreen();
  }

  runApp(MedimeetApp(startScreen: startScreen));
}

// ── Fetch user role and route to correct dashboard ────────
Future<Widget> _getStartScreenForUser(String uid) async {
  try {
    final userData = await AuthService().getCurrentUserData();

    if (userData != null) {
      final String role   = userData['role']   ?? 'patient';
      final String status = userData['status'] ?? 'pending';

      // Doctor/Nurse must be approved before accessing dashboard
      if ((role == 'doctor' || role == 'nurse') && status != 'approved') {
        await FirebaseAuth.instance.signOut();
        return LoginScreen();
      }

      switch (role) {
        case 'doctor':
          return DoctorDashboardScreen();
        case 'nurse':
          return NurseDashboardScreen();
        case 'patient':
        default:
          return PatientDashboardScreen();
      }
    }
  } catch (_) {}

  await FirebaseAuth.instance.signOut();
  return LoginScreen();
}

// ─────────────────────────────────────────────────────────
class MedimeetApp extends StatelessWidget {
  final Widget startScreen;
  const MedimeetApp({Key? key, required this.startScreen}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Medimeet',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.purple,
        scaffoldBackgroundColor: const Color(0xFFF5F3FF),
        fontFamily: 'Poppins',
      ),
      home: startScreen,
      getPages: [

        // ── Splash & Onboarding ───────────────────────────
        GetPage(
          name: '/onboarding',
          page: () => OnboardingScreen(),
        ),

        // ── Auth ──────────────────────────────────────────
        GetPage(
          name: '/login',
          page: () => LoginScreen(),
        ),
        GetPage(
          name: '/role-selection',
          page: () => RoleSelectionScreen(),
        ),

        // ── Registration ───────────────────────────────────
        GetPage(
          name: '/doctor-registration',
          page: () => DoctorRegistrationScreen(),
        ),
        GetPage(
          name: '/patient-registration',
          page: () => PatientRegistrationScreen(),
        ),
        GetPage(
          name: '/nurse-registration',
          page: () => NurseRegistrationScreen(),
        ),

        // ── Dashboards ─────────────────────────────────────
        GetPage(
          name: '/doctor-dashboard',
          page: () => DoctorDashboardScreen(),
        ),
        GetPage(
          name: '/patient-dashboard',
          page: () => PatientDashboardScreen(),
        ),
        GetPage(
          name: '/nurse-dashboard',
          page: () => NurseDashboardScreen(),
        ),

        // ── Appointments ───────────────────────────────────
        GetPage(
          name: '/find-doctor',
          page: () => FindDoctorScreen(),
        ),
        GetPage(
          name: '/book-appointment',
          page: () => BookAppointmentScreen(),
        ),

        // ── Doctor sub-screens ─────────────────────────────
        // These are called from DoctorDashboardController.
        // Replace _PlaceholderScreen with your real screens.

       GetPage(
  name: '/patient-reports',
  page: () => PatientReportsScreen(),
),
GetPage(name: '/doctor-reports', page: () => DoctorReportsScreen()),
GetPage(
  name: '/track-booking',
  page: () => TrackBookingScreen(),
),
        GetPage(
          name: '/doctor-availability',
          page: () => const _PlaceholderScreen(
            title: 'Set Availability',
            icon: Icons.event_available_rounded,
          ),
        ),
        GetPage(
          name: '/consultation-settings',
          page: () => const _PlaceholderScreen(
            title: 'Consultation Settings',
            icon: Icons.settings_rounded,
          ),
        ),
       GetPage(
        name: '/doctor-full-schedule',
         page: () => DoctorFullScheduleScreen()
         ),
      ],
    );
  }
}