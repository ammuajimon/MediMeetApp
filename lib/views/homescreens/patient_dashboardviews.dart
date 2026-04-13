import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:medimeet_app/services/hospital_selection_service.dart';
import 'package:medimeet_app/services/notification_services.dart';
import 'package:medimeet_app/viewmodels/dashboard_models/logout_controller.dart';
import 'package:medimeet_app/viewmodels/dashboard_models/patient_dashboard_controllers.dart';
import 'package:medimeet_app/viewmodels/reschedule_controller.dart';
import 'package:medimeet_app/views/feedback/feedback_views.dart';
import 'package:medimeet_app/views/homescreens/widgets/edit_patient_profile_screen.dart';
import 'package:medimeet_app/views/homescreens/widgets/reschedule_screen.dart';
import 'package:medimeet_app/views/nearby_hosptial_map_Screen.dart';
import 'package:url_launcher/url_launcher.dart';

class PatientDashboardScreen extends StatefulWidget {
  const PatientDashboardScreen({Key? key}) : super(key: key);

  @override
  State<PatientDashboardScreen> createState() => _PatientDashboardScreenState();
}

class _PatientDashboardScreenState extends State<PatientDashboardScreen>
    with RouteAware {
  late final PatientDashboardController controller;
  late final LogoutController logoutController;

  static const Color _bg = Color(0xFFFFFFFF);
  static const Color _card = Color(0xFFF6F8FA);
  static const Color _teal = Color(0xFF0EA5A0);
  static const Color _border = Color(0xFFD0D7DE);
  static const Color _textPrimary = Color(0xFF1A1F2E);
  static const Color _textSec = Color(0xFF6E7781);

  // ── Gate thresholds ───────────────────────────────────────
  static const int _rescheduleGateMinutes = 240; // 4 hours
  static const int _cancelGateMinutes = 120; // 2 hours

  @override
  void initState() {
    super.initState();
    controller = Get.put(PatientDashboardController());
    logoutController = Get.put(LogoutController());
  }

  // ══════════════════════════════════════════════════════════════════════════
  // NOTIFICATION PANEL
  // ══════════════════════════════════════════════════════════════════════════
  void _openNotificationPanel() {
    NotificationService.instance.markAllRead();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        minChildSize: 0.4,
        maxChildSize: 0.92,
        builder: (_, scrollController) {
          final notifs = NotificationService.instance.notifications;
          return Container(
            decoration: const BoxDecoration(
              color: Color(0xFFFFFFFF),
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 4),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 16, 8),
                  child: Row(
                    children: [
                      const Icon(Icons.notifications_rounded,
                          color: _teal, size: 22),
                      const SizedBox(width: 10),
                      const Text(
                        'Notifications',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: _textPrimary,
                        ),
                      ),
                      const Spacer(),
                      if (notifs.isNotEmpty)
                        TextButton(
                          onPressed: () {
                            NotificationService.instance.markAllRead();
                            Navigator.pop(context);
                          },
                          child: const Text('Clear all',
                              style: TextStyle(fontSize: 12, color: _teal)),
                        ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: Color(0xFFD0D7DE)),
                Expanded(
                  child: notifs.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.notifications_none_rounded,
                                  size: 52, color: _border),
                              const SizedBox(height: 12),
                              const Text('No notifications yet',
                                  style: TextStyle(
                                      fontSize: 14,
                                      color: _textSec,
                                      fontWeight: FontWeight.w500)),
                              const SizedBox(height: 4),
                              const Text(
                                'Booking confirmations and\nreminders will appear here',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: 12, color: Color(0xFF8B949E)),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          controller: scrollController,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: notifs.length,
                          separatorBuilder: (_, __) =>
                              const Divider(height: 1, indent: 72),
                          itemBuilder: (_, i) => _notifTile(notifs[i]),
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _notifTile(AppNotification n) {
    IconData icon;
    Color color;
    if (n.title.contains('Booked') || n.title.contains('🎉')) {
      icon = Icons.check_circle_rounded;
      color = const Color(0xFF10B981);
    } else if (n.title.contains('Tomorrow') || n.title.contains('📅')) {
      icon = Icons.calendar_today_rounded;
      color = _teal;
    } else if (n.title.contains('⏰') || n.title.contains('Reminder')) {
      icon = Icons.access_time_rounded;
      color = const Color(0xFFF59E0B);
    } else if (n.title.contains('Rescheduled') || n.title.contains('📅')) {
      icon = Icons.event_repeat_rounded;
      color = const Color(0xFF3B82F6);
    } else {
      icon = Icons.notifications_rounded;
      color = _teal;
    }

    final diff = DateTime.now().difference(n.time);
    String timeAgo;
    if (diff.inSeconds < 60) {
      timeAgo = 'Just now';
    } else if (diff.inMinutes < 60) {
      timeAgo = '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      timeAgo = '${diff.inHours}h ago';
    } else {
      timeAgo = '${diff.inDays}d ago';
    }

    return ListTile(
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Icon(icon, color: color, size: 22),
      ),
      title: Text(
        n.title,
        style: TextStyle(
          fontSize: 13,
          fontWeight: n.isRead ? FontWeight.w500 : FontWeight.w700,
          color: _textPrimary,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 3),
          Text(n.body,
              style: const TextStyle(fontSize: 12, color: _textSec),
              maxLines: 2,
              overflow: TextOverflow.ellipsis),
          const SizedBox(height: 4),
          Text(timeAgo,
              style:
                  const TextStyle(fontSize: 11, color: Color(0xFF8B949E))),
        ],
      ),
      trailing: !n.isRead
          ? Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                  color: _teal, shape: BoxShape.circle),
            )
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;

    return Scaffold(
      backgroundColor: _bg,
      drawer: _buildDrawer(context),
      body: Builder(
        builder: (scaffoldContext) => SafeArea(
          child: Obx(() {
            if (controller.isLoading.value) {
              return const Center(
                child: CircularProgressIndicator(color: _teal),
              );
            }
            return RefreshIndicator(
              onRefresh: controller.refresh,
              color: _teal,
              backgroundColor: _card,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Padding(
                  padding: EdgeInsets.all(isTablet ? 24 : 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeader(scaffoldContext),
                      const SizedBox(height: 8),
                      _buildHospitalBanner(),
                      const SizedBox(height: 16),
                      _buildGreeting(),
                      const SizedBox(height: 24),
                      _buildQuickActions(context, isTablet),
                      const SizedBox(height: 28),
                      _buildUpcomingAppointments(),
                      const SizedBox(height: 24),
                      _buildReports(),
                      const SizedBox(height: 24),
                      _buildMedicalHistory(),
                      const SizedBox(height: 24),
                      _buildFeedbackSection(),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildHospitalBanner() {
    return Obx(() {
      final name = controller.selectedHospitalName.value;
      if (name.isEmpty) return const SizedBox.shrink();
      return GestureDetector(
        onTap: () async {
          final changed = await Get.to(
            () => const NearbyHospitalMapScreen(isChanging: true),
            transition: Transition.upToDown,
          );
          if (changed == true) {
            controller.selectedHospitalId.value =
                HospitalSelectionService.instance.selectedHospitalId;
            controller.selectedHospitalName.value =
                HospitalSelectionService.instance.selectedHospitalName;
            controller.refresh();
          }
        },
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF0EA5A0).withOpacity(0.06),
            borderRadius: BorderRadius.circular(12),
            border:
                Border.all(color: const Color(0xFF0EA5A0).withOpacity(0.2)),
          ),
          child: Row(children: [
            const Icon(Icons.local_hospital_rounded,
                color: Color(0xFF0EA5A0), size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                name,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0EA5A0),
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFF0EA5A0).withOpacity(0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text('Change',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0EA5A0))),
            ),
          ]),
        ),
      );
    });
  }

  // ── DRAWER ────────────────────────────────────────────────
  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      backgroundColor: _card,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 52, 20, 24),
            decoration: BoxDecoration(
              color: _teal.withOpacity(0.08),
              border: Border(bottom: BorderSide(color: _border)),
            ),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: _teal, width: 2),
                    color: _teal.withOpacity(0.10),
                  ),
                  child: const Icon(Icons.person_rounded,
                      color: _teal, size: 30),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Obx(() => Text(
                            controller.userName.value.isEmpty
                                ? 'Patient'
                                : controller.userName.value,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: _textPrimary,
                            ),
                          )),
                      const SizedBox(height: 4),
                      const Text('Patient Account',
                          style: TextStyle(fontSize: 12, color: _textSec)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                const SizedBox(height: 4),
                _drawerItem(Icons.home_rounded, 'Home',
                    onTap: () => Get.back()),
                _drawerItem(Icons.edit_outlined, 'Edit Profile', onTap: () {
                  Get.back();
                  Get.to(() => EditProfileScreen())
                      ?.then((_) => controller.refresh());
                }),
                const SizedBox(height: 4),
                _drawerSectionLabel('SERVICES'),
                const SizedBox(height: 4),
                _drawerItem(Icons.calendar_today_rounded, 'Book Appointment',
                    accent: _teal, onTap: () {
                  Get.back();
                  controller.bookAppointment();
                }),
                _drawerItem(Icons.person_search_rounded, 'Find Doctor',
                    accent: const Color(0xFF3B82F6), onTap: () {
                  Get.back();
                  controller.findDoctor();
                }),
                _drawerItem(Icons.folder_shared_rounded, 'View Reports',
                    accent: const Color(0xFF22C55E), onTap: () {
                  Get.back();
                  controller.viewReports();
                }),
                _drawerItem(Icons.track_changes_rounded, 'Track Booking',
                    accent: const Color(0xFFEF4444), onTap: () {
                  Get.back();
                  controller.trackBooking();
                }),
                _drawerItem(Icons.rate_review_rounded, 'Feedback & Reviews',
                    accent: const Color(0xFFF59E0B), onTap: () {
                  Get.back();
                  Get.to(() => const FeedbackReviewScreen());
                }),
                const SizedBox(height: 4),
                Divider(color: _border, thickness: 1),
                const SizedBox(height: 4),
                _drawerItem(Icons.logout_rounded, 'Log Out',
                    color: const Color(0xFFEF4444),
                    onTap: logoutController.confirmLogout),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _drawerItem(IconData icon, String label,
      {VoidCallback? onTap, Color? color, Color? accent}) {
    final hasAccent = accent != null;
    final iconColor = color ?? (hasAccent ? accent : _teal);
    final textColor = color ?? _textPrimary;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: ListTile(
        onTap: onTap,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        leading: hasAccent
            ? Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: accent.withOpacity(0.2)),
                ),
                child: Icon(icon, color: accent, size: 19),
              )
            : Icon(icon, color: iconColor, size: 22),
        title: Text(label,
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: textColor)),
        trailing: hasAccent
            ? Icon(Icons.arrow_forward_ios_rounded, size: 13, color: _textSec)
            : null,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        hoverColor: (accent ?? _teal).withOpacity(0.06),
        splashColor: (accent ?? _teal).withOpacity(0.08),
      ),
    );
  }

  Widget _drawerSectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(left: 14, top: 6, bottom: 2),
      child: Row(
        children: [
          Container(width: 14, height: 2, color: _teal),
          const SizedBox(width: 8),
          Text(label,
              style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: _teal,
                  letterSpacing: 2)),
        ],
      ),
    );
  }

  // ── HEADER ───────────────────────────────────────────────
  Widget _buildHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            GestureDetector(
              onTap: () => Scaffold.of(context).openDrawer(),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _border),
                ),
                child: const Icon(Icons.menu_rounded,
                    size: 22, color: _textPrimary),
              ),
            ),
            const SizedBox(width: 12),
            Obx(() => Text(
                  controller.userName.value.isEmpty
                      ? 'Hello 👋'
                      : 'Hello, ${controller.userName.value} 👋',
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: _textPrimary),
                )),
          ],
        ),
        Row(
          children: [
            ValueListenableBuilder<int>(
              valueListenable: NotificationService.instance.unreadCount,
              builder: (_, count, __) {
                return GestureDetector(
                  onTap: _openNotificationPanel,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _card,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _border),
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        const Icon(Icons.notifications_outlined,
                            size: 20, color: _textSec),
                        if (count > 0)
                          Positioned(
                            top: -5,
                            right: -5,
                            child: Container(
                              width: 16,
                              height: 16,
                              decoration: const BoxDecoration(
                                color: Color(0xFFEF4444),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  count > 9 ? '9+' : '$count',
                                  style: const TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(width: 6),
            _iconBtn(Icons.logout_rounded, logoutController.confirmLogout,
                color: const Color(0xFFEF4444)),
          ],
        ),
      ],
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback onTap, {Color? color}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _border),
        ),
        child: Icon(icon, size: 20, color: color ?? _textSec),
      ),
    );
  }

  Widget _buildGreeting() {
    return Obx(() => Text(
          controller.userGreeting.value,
          style: const TextStyle(fontSize: 13, color: _textSec),
        ));
  }

  // ── QUICK ACTIONS ────────────────────────────────────────
  Widget _buildQuickActions(BuildContext context, bool isTablet) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Quick Actions'),
        const SizedBox(height: 14),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: isTablet ? 4 : 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.1,
          children: [
            _buildActionCard('Book\nAppointment', Icons.calendar_today_rounded,
                _teal, controller.bookAppointment),
            _buildActionCard('Find\nDoctor', Icons.person_search_rounded,
                const Color(0xFF3B82F6), controller.findDoctor),
            _buildActionCard('View\nReports', Icons.folder_shared_rounded,
                const Color(0xFF22C55E), controller.viewReports),
            _buildActionCard('Track Booking', Icons.track_changes_rounded,
                const Color(0xFFEF4444), controller.trackBooking),
          ],
        ),
      ],
    );
  }

  Widget _buildActionCard(
      String title, IconData icon, Color color, VoidCallback onTap) {
    return Container(
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
              color: color.withOpacity(0.08),
              blurRadius: 16,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          splashColor: color.withOpacity(0.1),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: color.withOpacity(0.25)),
                  ),
                  child: Icon(icon, color: color, size: 26),
                ),
                const SizedBox(height: 10),
                Text(title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _textPrimary,
                        height: 1.3)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // UPCOMING APPOINTMENTS
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildUpcomingAppointments() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeaderWithAction(
            'Upcoming Appointments', 'View All', controller.viewAppointments),
        const SizedBox(height: 12),
        Obx(() {
          if (controller.appointmentsLoading.value) return _loadingBox();
          if (controller.upcomingAppointments.isEmpty) {
            return _buildEmptyState(
              icon: Icons.calendar_today_outlined,
              message: 'No upcoming appointments',
              sub: 'Book one using the button above',
            );
          }
          return ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: controller.upcomingAppointments.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final apt = controller.upcomingAppointments[index];
              return _buildAppointmentCard(appointment: apt);
            },
          );
        }),
      ],
    );
  }

  ({Color bg, Color fg}) _statusColour(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
      case 'approved':
        return (
          bg: const Color(0xFF10B981).withOpacity(0.12),
          fg: const Color(0xFF10B981)
        );
      case 'completed':
        return (
          bg: const Color(0xFF3B82F6).withOpacity(0.12),
          fg: const Color(0xFF3B82F6)
        );
      case 'cancelled':
        return (
          bg: const Color(0xFFEF4444).withOpacity(0.12),
          fg: const Color(0xFFEF4444)
        );
      default:
        return (
          bg: const Color(0xFFF59E0B).withOpacity(0.12),
          fg: const Color(0xFFF59E0B)
        );
    }
  }

  // ──────────────────────────────────────────────────────────
  // APPOINTMENT CARD
  // Uses real-time minutesUntil computed fresh every build —
  // so the gate never goes stale while the app is open.
  // ──────────────────────────────────────────────────────────
  Widget _buildAppointmentCard({required Map<String, dynamic> appointment}) {
    final doctorName = appointment['doctorName'] as String? ?? 'Doctor';
    final specialization = appointment['specialization'] as String? ?? '';
    final date = appointment['date'] as String? ?? '';
    final time = (appointment['time'] as String?)?.isNotEmpty == true
        ? appointment['time'] as String
        : appointment['timeSlot'] as String? ?? '';
    final status = appointment['status'] as String? ?? 'pending';
    final refundStatus = appointment['refundStatus'] as String? ?? 'none';
    final amountPaid = (appointment['amountPaid'] ?? 0).toDouble();
    final appointmentId = appointment['id'] as String? ?? '';
    final dateRaw = appointment['dateRaw'] as String? ?? '';
    final timeSlot = appointment['timeSlot'] as String? ?? time;

    final colours = _statusColour(status);
    final label = status.isEmpty
        ? 'Pending'
        : status[0].toUpperCase() + status.substring(1);

    // ── Real-time gate computation ─────────────────────────
    // Called fresh every build so it never becomes stale.
    final minutesUntil =
        controller.minutesUntilAppointment(dateRaw, timeSlot);

    // Reschedule: allowed if status/count OK AND > 4 hours away
    final canReschedule = _quickCanReschedule(appointment);
    final rescheduleBlocked =
        canReschedule && minutesUntil >= 0 && minutesUntil <= _rescheduleGateMinutes;
    final rescheduleActive =
        canReschedule && minutesUntil > _rescheduleGateMinutes;

    // Cancel: allowed if not already cancelled/completed AND > 2 hours away
    final canCancel = _quickCanCancel(appointment);
    final cancelBlocked =
        canCancel && minutesUntil >= 0 && minutesUntil <= _cancelGateMinutes;
    final cancelActive =
        canCancel && minutesUntil > _cancelGateMinutes;

    final showActions = canReschedule || canCancel;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Doctor info row ──────────────────────────────
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _teal.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _teal.withOpacity(0.2)),
                ),
                child:
                    const Icon(Icons.person_rounded, color: _teal, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(doctorName,
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: _textPrimary)),
                    const SizedBox(height: 3),
                    Text(specialization,
                        style:
                            const TextStyle(fontSize: 12, color: _textSec)),
                    const SizedBox(height: 7),
                    Row(children: [
                      const Icon(Icons.calendar_today_rounded,
                          size: 12, color: _textSec),
                      const SizedBox(width: 4),
                      Text(date,
                          style:
                              const TextStyle(fontSize: 11, color: _textSec)),
                      const SizedBox(width: 10),
                      const Icon(Icons.access_time_rounded,
                          size: 12, color: _textSec),
                      const SizedBox(width: 4),
                      Text(time,
                          style:
                              const TextStyle(fontSize: 11, color: _textSec)),
                    ]),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: colours.bg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(label,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: colours.fg)),
              ),
            ],
          ),

          // ── Refund banners ───────────────────────────────
          if (refundStatus == 'requested') ...[
            const SizedBox(height: 12),
            _refundBanner(
              color: const Color(0xFFF59E0B),
              icon: Icons.currency_rupee,
              text:
                  'Refund of ₹${amountPaid.toStringAsFixed(0)} is being processed',
            ),
          ] else if (refundStatus == 'completed') ...[
            const SizedBox(height: 12),
            _refundBanner(
              color: const Color(0xFF22C55E),
              icon: Icons.check_circle_rounded,
              text:
                  '₹${amountPaid.toStringAsFixed(0)} refund has been credited to your account',
            ),
          ],

          // ── Gate Info Banner ─────────────────────────────
          // Shows a single informational bar when either action
          // is blocked due to time, so the patient always knows why.
          if ((rescheduleBlocked || cancelBlocked) &&
              minutesUntil >= 0) ...[
            const SizedBox(height: 12),
            _gateInfoBanner(minutesUntil),
          ],

          // ── Action Buttons ───────────────────────────────
          if (showActions) ...[
            const SizedBox(height: 14),
            const Divider(height: 1, color: Color(0xFFD0D7DE)),
            const SizedBox(height: 10),
            Row(
              children: [
                // ── CANCEL BUTTON ──────────────────────────
                if (canCancel) ...[
                  Expanded(
                    child: cancelActive
                        ? _cancelButton(appointment, appointmentId)
                        : _lockedButton(
                            icon: Icons.lock_clock_rounded,
                            label: cancelBlocked && minutesUntil <= 0
                                ? 'Time passed'
                                : 'Cancel locked',
                            tooltip:
                                'Cancellation locked within 2 hrs of appointment',
                            color: const Color(0xFFEF4444),
                          ),
                  ),
                  if (canReschedule) const SizedBox(width: 10),
                ],

                // ── RESCHEDULE BUTTON ──────────────────────
                if (canReschedule)
                  Expanded(
                    child: rescheduleActive
                        ? _rescheduleButton(appointment, appointmentId)
                        : _lockedButton(
                            icon: Icons.lock_clock_rounded,
                            label: rescheduleBlocked && minutesUntil <= 0
                                ? 'Time passed'
                                : 'Reschedule locked',
                            tooltip:
                                'Rescheduling locked within 4 hrs of appointment',
                            color: _teal,
                          ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ── Gate info banner (shown when ANY action is time-locked) ──────────────
  Widget _gateInfoBanner(int minutesUntil) {
    final h = minutesUntil ~/ 60;
    final m = minutesUntil % 60;
    final timeLabel =
        h > 0 ? '$h hr ${m > 0 ? '$m min' : ''}' : '$m min';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF59E0B).withOpacity(0.07),
        borderRadius: BorderRadius.circular(10),
        border:
            Border.all(color: const Color(0xFFF59E0B).withOpacity(0.25)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded,
              size: 15, color: Color(0xFFF59E0B)),
          const SizedBox(width: 8),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFB45309),
                    height: 1.4),
                children: [
                  const TextSpan(
                      text: 'Appointment in ',
                      style: TextStyle(fontWeight: FontWeight.w500)),
                  TextSpan(
                      text: timeLabel,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  const TextSpan(
                      text:
                          '. Cancellation is locked within 2 hrs · Rescheduling is locked within 4 hrs.'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Refund banner helper ──────────────────────────────────
  Widget _refundBanner(
      {required Color color,
      required IconData icon,
      required String text}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 8),
        Text(text,
            style: TextStyle(
                fontSize: 12, color: color, fontWeight: FontWeight.w600)),
      ]),
    );
  }

  // ── Locked (greyed) button ────────────────────────────────
  Widget _lockedButton({
    required IconData icon,
    required String label,
    required String tooltip,
    required Color color,
  }) {
    return Tooltip(
      message: tooltip,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF6E7781).withOpacity(0.07),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: const Color(0xFF6E7781).withOpacity(0.2)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: _textSec),
            const SizedBox(width: 6),
            Flexible(
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 12,
                      color: _textSec,
                      fontWeight: FontWeight.w500),
                  overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
    );
  }

  // ── Active cancel button ──────────────────────────────────
  Widget _cancelButton(
      Map<String, dynamic> appointment, String appointmentId) {
    return OutlinedButton.icon(
      onPressed: () => _onCancelPressed(appointment, appointmentId),
      icon: const Icon(Icons.cancel_outlined, size: 16),
      label: const Text('Cancel'),
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFFEF4444),
        side: const BorderSide(color: Color(0xFFEF4444), width: 1.5),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        padding: const EdgeInsets.symmetric(vertical: 10),
        textStyle:
            const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
    );
  }

  // ── Active reschedule button ──────────────────────────────
  Widget _rescheduleButton(
      Map<String, dynamic> appointment, String appointmentId) {
    return OutlinedButton.icon(
      onPressed: () => _onReschedulePressed(appointment, appointmentId),
      icon: const Icon(Icons.event_repeat_rounded, size: 16),
      label: const Text('Reschedule'),
      style: OutlinedButton.styleFrom(
        foregroundColor: _teal,
        side: const BorderSide(color: _teal, width: 1.5),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        padding: const EdgeInsets.symmetric(vertical: 10),
        textStyle:
            const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
    );
  }

  // ── Quick eligibility checks (status/count only, no time gate) ───────────
  // Time gate is handled separately in the UI above for UX clarity.
  bool _quickCanReschedule(Map<String, dynamic> apt) {
    final status = (apt['status'] as String? ?? '').toLowerCase();
    if (status == 'cancelled' ||
        status == 'completed' ||
        status == 'rescheduled') return false;
    final rescheduleCount = (apt['rescheduleCount'] ?? 0) as int;
    if (rescheduleCount >= RescheduleController.maxReschedules) return false;
    return true;
  }

  bool _quickCanCancel(Map<String, dynamic> apt) {
    final status = (apt['status'] as String? ?? '').toLowerCase();
    if (status == 'cancelled' || status == 'completed') return false;
    return true;
  }

  // ── Cancel pressed ────────────────────────────────────────
  Future<void> _onCancelPressed(
      Map<String, dynamic> apt, String appointmentId) async {
    final dateRaw  = apt['dateRaw']  as String? ?? apt['date']     as String? ?? '';
    final timeSlot = apt['timeSlot'] as String? ?? apt['time']     as String? ?? '';
    final minutesUntil = controller.minutesUntilAppointment(dateRaw, timeSlot);

    // ── Gate check ────────────────────────────────────────────
    final error = controller.cancellationEligibilityError(apt, minutesUntil);
    if (error != null) {
      _showBlockedDialog(
        icon:      Icons.lock_clock_rounded,
        iconColor: const Color(0xFFEF4444),
        title:     'Cannot Cancel',
        message:   error,
      );
      return;
    }

    final double amountPaid = apt['amountPaid'] as double? ?? 0;

    // ── Confirmation dialog — identical to TrackBookingScreen ─
    final confirmed = await Get.dialog<bool>(
      Dialog(
        backgroundColor: _card,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Circle icon — same as TrackBooking
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444).withOpacity(0.10),
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: const Color(0xFFEF4444).withOpacity(0.25)),
                ),
                child: const Icon(Icons.cancel_outlined,
                    color: Color(0xFFEF4444), size: 32),
              ),
              const SizedBox(height: 16),
              const Text(
                'Cancel Appointment?',
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: _textPrimary),
              ),
              const SizedBox(height: 10),
              Text(
                amountPaid > 0
                    ? 'Your token will be voided and a refund of '
                      '₹${amountPaid.toStringAsFixed(0)} will be processed '
                      'by the admin.'
                      'The admin will notify you once the refund is credited.'
                    : 'Are you sure you want to cancel this appointment?\n\n'
                      'This action cannot be undone.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 13, color: _textSec, height: 1.5),
              ),
              const SizedBox(height: 24),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Get.back(result: false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _textSec,
                      side: const BorderSide(color: _border),
                      padding:
                          const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Keep It',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Get.back(result: true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFEF4444),
                      foregroundColor: Colors.white,
                      padding:
                          const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      elevation: 0,
                    ),
                    child: const Text('Yes, Cancel',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );

    if (confirmed != true) return;

    // ── Perform cancellation ──────────────────────────────────
    final success = await controller.cancelAppointment(appointmentId);

    if (success) {
      Get.snackbar(
        '✅ Appointment Cancelled',
        amountPaid > 0
            ? 'Your appointment has been cancelled. The admin will notify '
              'you once your refund of ₹${amountPaid.toStringAsFixed(0)} is credited.'
            : 'Your appointment has been cancelled successfully.',
        snackPosition:   SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF22C55E).withOpacity(0.12),
        colorText:       const Color(0xFF22C55E),
        margin:          const EdgeInsets.all(16),
        borderRadius:    12,
        duration:        const Duration(seconds: 5),
        icon: const Icon(Icons.check_circle_rounded,
            color: Color(0xFF22C55E)),
      );
    } else {
      Get.snackbar(
        'Error',
        'Could not cancel appointment. Please try again.',
        snackPosition:   SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFEF4444).withOpacity(0.12),
        colorText:       const Color(0xFFEF4444),
        margin:          const EdgeInsets.all(16),
        borderRadius:    12,
      );
    }
  }

  // ── Reschedule pressed ────────────────────────────────────
  Future<void> _onReschedulePressed(
      Map<String, dynamic> apt, String appointmentId) async {
    final dateRaw = apt['dateRaw'] as String? ?? apt['date'] as String? ?? '';
    final timeSlot = apt['timeSlot'] as String? ?? apt['time'] as String? ?? '';
    final minutesUntil =
        controller.minutesUntilAppointment(dateRaw, timeSlot);

    // Full gate check
    final error =
        controller.rescheduleEligibilityError(apt, minutesUntil);
    if (error != null) {
      _showBlockedDialog(
        icon: Icons.lock_clock_rounded,
        iconColor: const Color(0xFFF59E0B),
        title: 'Cannot Reschedule',
        message: error,
      );
      return;
    }

    // Fetch full appointment doc from Firestore
    final fullAppt = await _fetchFullAppointment(appointmentId);
    if (fullAppt == null) return;

    Get.to(
      () => RescheduleScreen(
        appointment: fullAppt,
        appointmentId: appointmentId,
      ),
      transition: Transition.rightToLeft,
      duration: const Duration(milliseconds: 280),
    )?.then((_) => controller.refresh());
  }

  void _showBlockedDialog({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String message,
  }) {
    Get.dialog(AlertDialog(
      backgroundColor: _card,
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(children: [
        Icon(icon, color: iconColor, size: 22),
        const SizedBox(width: 10),
        Text(title,
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _textPrimary)),
      ]),
      content: Text(message,
          style: const TextStyle(
              fontSize: 13, color: _textSec, height: 1.5)),
      actions: [
        ElevatedButton(
          onPressed: () => Get.back(),
          style: ElevatedButton.styleFrom(
              backgroundColor: _teal,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10))),
          child: const Text('OK'),
        ),
      ],
    ));
  }

  Future<Map<String, dynamic>?> _fetchFullAppointment(String id) async {
    if (id.isEmpty) return null;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('appointments')
          .doc(id)
          .get();
      if (!doc.exists) return null;
      final data = doc.data()!;
      data['id'] = doc.id;
      return data;
    } catch (e) {
      debugPrint('❌ _fetchFullAppointment ERROR: $e');
      return null;
    }
  }

  // ── REPORTS ──────────────────────────────────────────────
  Widget _buildReports() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeaderWithAction(
            'My Reports', 'View All', controller.viewReports),
        const SizedBox(height: 12),
        Obx(() {
          if (controller.reportsLoading.value) return _loadingBox();
          if (controller.reports.isEmpty) {
            return _buildEmptyState(
              icon: Icons.folder_outlined,
              message: 'No reports yet',
              sub: 'Reports sent by your nurse will appear here',
            );
          }
          final preview = controller.reports.take(3).toList();
          return Container(
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _border),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: preview.length,
              separatorBuilder: (_, __) => Divider(height: 24, color: _border),
              itemBuilder: (context, index) =>
                  _buildReportTile(preview[index]),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildReportTile(Map<String, dynamic> report) {
    final fileType = report['fileType'] as String? ?? '';
    final icon = controller.getReportIcon(fileType);
    final color = controller.getReportColor(fileType);
    final fileUrl = report['fileUrl'] as String? ?? '';

    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withOpacity(0.2)),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(report['fileName'] ?? 'Report',
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: _textPrimary),
                  overflow: TextOverflow.ellipsis),
              const SizedBox(height: 2),
              Text(
                '${report['doctorName'].isNotEmpty ? 'Dr. ${report['doctorName']}' : ''}'
                '${report['uploadedAt'].isNotEmpty ? '  •  ${report['uploadedAt']}' : ''}',
                style: const TextStyle(fontSize: 12, color: _textSec),
              ),
            ],
          ),
        ),
        IconButton(
          icon: const Icon(Icons.open_in_new_rounded, size: 18, color: _teal),
          onPressed: () async {
            if (fileUrl.isNotEmpty) {
              try {
                final uri = Uri.parse(fileUrl);
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              } catch (_) {
                Get.dialog(AlertDialog(
                  backgroundColor: _card,
                  title: const Text('Open Report',
                      style: TextStyle(color: _textPrimary)),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Could not open browser automatically.\nCopy the link below:',
                        style: TextStyle(fontSize: 13, color: _textSec),
                      ),
                      const SizedBox(height: 12),
                      SelectableText(fileUrl,
                          style:
                              const TextStyle(fontSize: 12, color: _teal)),
                    ],
                  ),
                  actions: [
                    TextButton(
                        onPressed: () => Get.back(),
                        child: const Text('Close',
                            style: TextStyle(color: _teal))),
                  ],
                ));
              }
            }
          },
        ),
      ],
    );
  }

  // ── MEDICAL HISTORY ──────────────────────────────────────
  Widget _buildMedicalHistory() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeaderWithAction(
            'Medical History', 'View All', controller.viewMedicalHistory),
        const SizedBox(height: 12),
        Obx(() {
          if (controller.historyLoading.value) return _loadingBox();
          if (controller.medicalHistory.isEmpty) {
            return _buildEmptyState(
              icon: Icons.folder_outlined,
              message: 'No medical records yet',
              sub: 'Your records will appear here',
            );
          }
          return Container(
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _border),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: controller.medicalHistory.length,
              separatorBuilder: (_, __) => Divider(height: 24, color: _border),
              itemBuilder: (context, index) {
                final record = controller.medicalHistory[index];
                return _buildHistoryItem(
                  record['title'],
                  record['date'],
                  controller.getHistoryIcon(record['type']),
                );
              },
            ),
          );
        }),
      ],
    );
  }

  Widget _buildHistoryItem(String title, String date, IconData icon) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFF3B82F6).withOpacity(0.10),
            borderRadius: BorderRadius.circular(10),
            border:
                Border.all(color: const Color(0xFF3B82F6).withOpacity(0.2)),
          ),
          child: Icon(icon, color: const Color(0xFF3B82F6), size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: _textPrimary)),
              const SizedBox(height: 2),
              Text(date,
                  style: const TextStyle(fontSize: 12, color: _textSec)),
            ],
          ),
        ),
        IconButton(
          icon: const Icon(Icons.download_rounded, size: 18, color: _textSec),
          onPressed: () {},
        ),
      ],
    );
  }

  // ── FEEDBACK SECTION ─────────────────────────────────────
  Widget _buildFeedbackSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeaderWithAction(
          'Feedback & Reviews',
          'View All',
          () => Get.to(() => const FeedbackReviewScreen()),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _border),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 2)),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withOpacity(0.10),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color:
                              const Color(0xFFF59E0B).withOpacity(0.25)),
                    ),
                    child: const Icon(Icons.rate_review_rounded,
                        color: Color(0xFFF59E0B), size: 28),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Share Your Experience',
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _textPrimary),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Rate your doctors and help others make better health decisions.',
                          style: TextStyle(
                              fontSize: 12, color: _textSec, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  5,
                  (i) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Icon(
                      i < 4
                          ? Icons.star_rounded
                          : Icons.star_half_rounded,
                      color: const Color(0xFFF59E0B),
                      size: 28,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Average patient satisfaction · 4.2 / 5',
                style: TextStyle(
                    fontSize: 12,
                    color: _textSec,
                    fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () =>
                      Get.to(() => const FeedbackReviewScreen()),
                  icon: const Icon(Icons.edit_rounded, size: 16),
                  label: const Text('Write a Review'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF59E0B),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    textStyle: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── HELPERS ──────────────────────────────────────────────
  Widget _sectionTitle(String title) => Text(title,
      style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: _textPrimary));

  Widget _sectionHeaderWithAction(
      String title, String action, VoidCallback onTap) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _sectionTitle(title),
        GestureDetector(
          onTap: onTap,
          child: Text(action,
              style: const TextStyle(
                  fontSize: 13,
                  color: _teal,
                  fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }

  Widget _loadingBox() => const Center(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: CircularProgressIndicator(color: _teal),
        ),
      );

  Widget _buildEmptyState(
      {required IconData icon,
      required String message,
      required String sub}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 42, color: _border),
          const SizedBox(height: 10),
          Text(message,
              style: const TextStyle(
                  fontSize: 14,
                  color: _textSec,
                  fontWeight: FontWeight.w500)),
          const SizedBox(height: 4),
          Text(sub,
              style: const TextStyle(
                  fontSize: 12, color: Color(0xFF8B949E))),
        ],
      ),
    );
  }
}