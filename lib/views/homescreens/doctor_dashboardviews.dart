import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_instance/get_instance.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_obx_widget.dart';
import 'package:medimeet_app/viewmodels/dashboard_models/doctor_dashboard_controllers.dart';
import 'package:intl/intl.dart';
import 'package:medimeet_app/viewmodels/dashboard_models/logout_controller.dart';
import 'package:medimeet_app/views/homescreens/widgets/edit_doctor_profile_screen.dart';

class DoctorDashboardScreen extends StatelessWidget {
  DoctorDashboardScreen({Key? key}) : super(key: key);

  final DoctorDashboardController controller =
      Get.put(DoctorDashboardController());
  final LogoutController logoutController = Get.put(LogoutController());

  // ── Brand colors ──────────────────────────────────────────────
  static const Color _bg          = Color(0xFFFFFFFF);
  static const Color _card        = Color(0xFFF6F8FA);
  static const Color _teal        = Color(0xFF0EA5A0);
  static const Color _border      = Color(0xFFD0D7DE);
  static const Color _textPrimary = Color(0xFF1A1F2E);
  static const Color _textSec     = Color(0xFF6E7781);
  static const Color _purple      = Color(0xFF8B5CF6); // referral color

  DateTime get _nowIST =>
      DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));

  String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final size     = MediaQuery.of(context).size;
    final isTablet = size.width > 600;

    return Scaffold(
      backgroundColor: _bg,
      drawer: _buildDrawer(context),
      body: Builder(
        builder: (scaffoldContext) => SafeArea(
          child: Obx(() {
            if (controller.isLoading.value) {
              return const Center(
                  child: CircularProgressIndicator(color: _teal));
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
                      const SizedBox(height: 24),
                      _buildTokenQueueSection(),
                      const SizedBox(height: 24),
                      _buildStatsCards(isTablet),
                      const SizedBox(height: 24),
                      _buildScheduleSection(scaffoldContext),
                      const SizedBox(height: 24),
                      _buildQuickActions(isTablet),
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

  // ═══════════════════════════════════════════════════════════
  // TOKEN QUEUE SECTION
  // ═══════════════════════════════════════════════════════════
  Widget _buildTokenQueueSection() {
    return Obx(() {
      if (!controller.tokenDocExists.value) {
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _border),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _teal.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.confirmation_number_outlined,
                    color: _teal, size: 22),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Today's Queue",
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _textPrimary)),
                  const SizedBox(height: 3),
                  const Text("No token session started yet",
                      style: TextStyle(fontSize: 12, color: _textSec)),
                ],
              ),
            ],
          ),
        );
      }

      final current   = controller.currentToken.value;
      final issued    = controller.lastIssuedToken.value;
      final done      = controller.tokensDone;
      final remaining = controller.tokensRemaining;
      final onBreak   = controller.isOnBreak.value;
      final double progress =
          issued > 0 ? (done / issued).clamp(0.0, 1.0) : 0.0;

      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _border),
          boxShadow: [
            BoxShadow(
                color: _teal.withOpacity(0.07),
                blurRadius: 16,
                offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _teal.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: _teal.withOpacity(0.2)),
                    ),
                    child: const Icon(Icons.confirmation_number_outlined,
                        color: _teal, size: 18),
                  ),
                  const SizedBox(width: 10),
                  const Text("Today's Consultation Queue",
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _textPrimary)),
                  const Spacer(),
                  Row(
                    children: [
                      _LiveDot(color: onBreak
                          ? const Color(0xFFF59E0B)
                          : const Color(0xFF22C55E)),
                      const SizedBox(width: 5),
                      Text(
                        onBreak ? 'On Break' : 'Live',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: onBreak
                              ? const Color(0xFFF59E0B)
                              : const Color(0xFF22C55E),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Divider(height: 1, color: _border),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: 18, horizontal: 12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            _teal.withOpacity(0.12),
                            _teal.withOpacity(0.05),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _teal.withOpacity(0.25)),
                      ),
                      child: Column(
                        children: [
                          const Text('Now Serving',
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: _textSec)),
                          const SizedBox(height: 6),
                          Text(
                            current > 0 ? '#$current' : '--',
                            style: const TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.w900,
                              color: _teal,
                              height: 1.0,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text('Token',
                              style: TextStyle(
                                  fontSize: 11, color: _textSec)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: Column(
                      children: [
                        _tokenStatRow(
                          icon: Icons.check_circle_rounded,
                          color: const Color(0xFF22C55E),
                          label: 'Done',
                          value: done.toString(),
                        ),
                        const SizedBox(height: 10),
                        _tokenStatRow(
                          icon: Icons.hourglass_top_rounded,
                          color: const Color(0xFFF59E0B),
                          label: 'Remaining',
                          value: remaining.toString(),
                        ),
                        const SizedBox(height: 10),
                        _tokenStatRow(
                          icon: Icons.confirmation_number_rounded,
                          color: const Color(0xFF3B82F6),
                          label: 'Total Issued',
                          value: issued.toString(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Progress',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: _textSec)),
                      Text('${(progress * 100).toStringAsFixed(0)}%',
                          style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _teal)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: _border,
                      valueColor:
                          const AlwaysStoppedAnimation<Color>(_teal),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _tokenStatRow({
    required IconData icon,
    required Color color,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.18)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 8),
          Text(label,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: color.withOpacity(0.85))),
          const Spacer(),
          Text(value,
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: color)),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // DRAWER
  // ═══════════════════════════════════════════════════════════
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
                  width: 56, height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: _teal, width: 2),
                    color: _teal.withOpacity(0.10),
                  ),
                  child: const Icon(Icons.medical_services_outlined,
                      color: _teal, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Obx(() => Text(
                            controller.doctorName.value.isEmpty
                                ? 'Doctor'
                                : 'Dr. ${controller.doctorName.value}',
                            style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: _textPrimary),
                          )),
                      const SizedBox(height: 4),
                      Obx(() => Text(
                            controller.specialization.value,
                            style: const TextStyle(
                                fontSize: 12, color: _textSec),
                          )),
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
                _drawerItem(Icons.edit_outlined, 'Edit Profile',
                    onTap: () {
                      Get.back();
                      Get.to(() => EditDoctorProfileScreen())
                          ?.then((_) => controller.refresh());
                    }),
                _drawerItem(Icons.calendar_month_outlined, 'Schedule',
                    onTap: controller.viewSchedule),
                _drawerItem(Icons.folder_shared_rounded, 'Patient Reports',
                    onTap: controller.viewReports),
                _drawerItem(
                    Icons.event_available_outlined, 'Set Availability',
                    onTap: controller.setAvailability),
                const SizedBox(height: 8),
                Divider(color: _border),
                const SizedBox(height: 8),
                _drawerItem(Icons.logout_rounded, 'Log Out',
                    color: const Color(0xFFEF4444),
                    onTap: logoutController.confirmLogout),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _drawerItem(IconData icon, String label,
      {VoidCallback? onTap, Color? color}) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: color ?? _teal, size: 22),
      title: Text(label,
          style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: color ?? _textPrimary)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      splashColor: _teal.withOpacity(0.08),
    );
  }

  // ── HEADER ───────────────────────────────────────────────────
  Widget _buildHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Row(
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Obx(() => Text(
                          controller.doctorName.value.isEmpty
                              ? 'Welcome, Doctor'
                              : 'Dr. ${controller.doctorName.value}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: _textPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        )),
                    Obx(() => Text(
                          controller.specialization.value.isEmpty
                              ? ''
                              : controller.specialization.value,
                          style: const TextStyle(
                              fontSize: 12, color: _textSec),
                          overflow: TextOverflow.ellipsis,
                        )),
                  ],
                ),
              ),
            ],
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _iconBtn(Icons.notifications_outlined, () {}),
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
        child: Icon(icon, size: 19, color: color ?? _textSec),
      ),
    );
  }

  // ── STATS CARDS ──────────────────────────────────────────────
  Widget _buildStatsCards(bool isTablet) {
    return Obx(() {
      final selected   = controller.selectedDate.value;
      final istNow     = _nowIST;
      final isToday    = _fmtDate(selected) == _fmtDate(istNow);
      final isUpcoming = selected
          .isAfter(DateTime(istNow.year, istNow.month, istNow.day));

      String dateLabel;
      if (isToday) {
        dateLabel = "Today's";
      } else if (isUpcoming) {
        dateLabel = 'Upcoming';
      } else {
        dateLabel = DateFormat('MMM dd').format(selected);
      }

      return GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: isTablet ? 4 : 2,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: isTablet ? 1.3 : 1.4,
        children: [
          _buildStatCard(
            '$dateLabel Appointments',
            controller.selectedDateAppointments.value.toString(),
            Icons.calendar_today_rounded,
            const Color(0xFF3B82F6),
          ),
          _buildStatCard(
            'Weekly Total',
            controller.weeklyAppointments.value.toString(),
            Icons.event_note_rounded,
            _teal,
          ),
          _buildStatCard(
            'Completed',
            controller.completedSelected.value.toString(),
            Icons.check_circle_rounded,
            const Color(0xFF22C55E),
          ),
          _buildStatCard(
            'Pending',
            controller.pendingSelected.value.toString(),
            Icons.pending_rounded,
            const Color(0xFFF59E0B),
          ),
        ],
      );
    });
  }

  Widget _buildStatCard(
      String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
              color: color.withOpacity(0.07),
              blurRadius: 16,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: color.withOpacity(0.2)),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(value,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: _textPrimary,
                      height: 1.1,
                    )),
                const SizedBox(height: 2),
                Text(title,
                    style: const TextStyle(fontSize: 11, color: _textSec),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── SCHEDULE SECTION ─────────────────────────────────────────
  Widget _buildScheduleSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text('Schedule',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: _textPrimary)),
            const Spacer(),
            GestureDetector(
              onTap: () => _showFullCalendar(context),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _teal.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _teal.withOpacity(0.3)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.calendar_month_rounded, size: 14, color: _teal),
                    SizedBox(width: 5),
                    Text('Pick Date',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _teal)),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _buildCalendarCard(context),
        const SizedBox(height: 16),
        _buildDateLabel(),
        const SizedBox(height: 12),
        _buildAppointmentsList(),
      ],
    );
  }

  Widget _buildCalendarCard(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          _buildCalendarHeader(context),
          Divider(height: 1, color: _border),
          _buildWeekStrip(),
        ],
      ),
    );
  }

  Widget _buildCalendarHeader(BuildContext context) {
    return Obx(() {
      final selected  = controller.selectedDate.value;
      final monthYear = DateFormat('MMMM yyyy').format(selected);
      final weekStart =
          selected.subtract(Duration(days: selected.weekday - 1));

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            const Icon(Icons.calendar_month_rounded, color: _teal, size: 17),
            const SizedBox(width: 8),
            Text(monthYear,
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _textPrimary)),
            const Spacer(),
            _weekNavBtn(Icons.chevron_left_rounded, () {
              controller.loadAppointmentsForDate(
                  weekStart.subtract(const Duration(days: 7)));
            }),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => controller.loadAppointmentsForDate(_nowIST),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _teal.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: _teal.withOpacity(0.3)),
                ),
                child: const Text('Today',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _teal)),
              ),
            ),
            const SizedBox(width: 8),
            _weekNavBtn(Icons.chevron_right_rounded, () {
              controller.loadAppointmentsForDate(
                  weekStart.add(const Duration(days: 7)));
            }),
          ],
        ),
      );
    });
  }

  Widget _weekNavBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: _bg,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: _border),
        ),
        child: Icon(icon, size: 17, color: _textSec),
      ),
    );
  }

  Widget _buildWeekStrip() {
    return Obx(() {
      final selected  = controller.selectedDate.value;
      final istNow    = _nowIST;
      final todayStr  = _fmtDate(istNow);
      final weekStart =
          selected.subtract(Duration(days: selected.weekday - 1));

      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(7, (i) {
            final day        = weekStart.add(Duration(days: i));
            final dayStr     = _fmtDate(day);
            final selStr     = _fmtDate(selected);
            final isSelected = dayStr == selStr;
            final isToday    = dayStr == todayStr;
            final isPast     = day.isBefore(
                DateTime(istNow.year, istNow.month, istNow.day));

            return GestureDetector(
              onTap: () => controller.loadAppointmentsForDate(day),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    DateFormat('E').format(day).substring(0, 2),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: isSelected
                          ? _teal
                          : isPast
                              ? _border
                              : _textSec,
                    ),
                  ),
                  const SizedBox(height: 6),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? _teal
                          : isToday
                              ? _teal.withOpacity(0.10)
                              : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      border: isToday && !isSelected
                          ? Border.all(color: _teal, width: 1.5)
                          : null,
                    ),
                    child: Center(
                      child: Text(
                        '${day.day}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: isSelected
                              ? Colors.white
                              : isPast
                                  ? _border
                                  : isToday
                                      ? _teal
                                      : _textPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      );
    });
  }

  void _showFullCalendar(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: _border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Select a Date',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: _textPrimary)),
            const SizedBox(height: 12),
            Theme(
              data: ThemeData.light().copyWith(
                colorScheme: const ColorScheme.light(
                  primary: _teal,
                  surface: _card,
                ),
              ),
              child: CalendarDatePicker(
                initialDate: controller.selectedDate.value,
                firstDate: DateTime(2024),
                lastDate: DateTime(2027),
                onDateChanged: (date) {
                  controller.loadAppointmentsForDate(date);
                  Navigator.pop(ctx);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateLabel() {
    return Obx(() {
      final selected   = controller.selectedDate.value;
      final istNow     = _nowIST;
      final isToday    = _fmtDate(selected) == _fmtDate(istNow);
      final isUpcoming = selected
          .isAfter(DateTime(istNow.year, istNow.month, istNow.day));

      String label;
      Color  badgeColor;
      if (isToday) {
        label      = 'Today';
        badgeColor = const Color(0xFF22C55E);
      } else if (isUpcoming) {
        label      = 'Upcoming';
        badgeColor = const Color(0xFF3B82F6);
      } else {
        label      = 'Past';
        badgeColor = _textSec;
      }

      return Row(
        children: [
          Text(DateFormat('EEEE, MMM dd').format(selected),
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _textPrimary)),
          const SizedBox(width: 10),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: badgeColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(label,
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: badgeColor)),
          ),
          const Spacer(),
          Obx(() => Text(
                '${controller.selectedDateAppointments.value} appt'
                '${controller.selectedDateAppointments.value == 1 ? '' : 's'}',
                style: const TextStyle(fontSize: 12, color: _textSec))),
        ],
      );
    });
  }

  // ── APPOINTMENTS LIST ────────────────────────────────────────
  Widget _buildAppointmentsList() {
    return Obx(() {
      if (controller.isAppointmentLoading.value) {
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _border),
          ),
          child: const Center(
              child: CircularProgressIndicator(color: _teal)),
        );
      }

      if (controller.appointments.isEmpty) {
        final selected   = controller.selectedDate.value;
        final istNow     = _nowIST;
        final isUpcoming = selected
            .isAfter(DateTime(istNow.year, istNow.month, istNow.day));

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _border),
          ),
          child: Column(
            children: [
              Icon(
                isUpcoming
                    ? Icons.event_available_outlined
                    : Icons.calendar_today_outlined,
                size: 44,
                color: _border,
              ),
              const SizedBox(height: 12),
              Text(
                isUpcoming
                    ? 'No appointments scheduled\nfor this date yet'
                    : 'No appointments found\nfor this date',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 14,
                    color: _textSec,
                    fontWeight: FontWeight.w500),
              ),
            ],
          ),
        );
      }

      return ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: controller.appointments.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, i) =>
            _buildAppointmentCard(controller.appointments[i]),
      );
    });
  }

  // ════════════════════════════════════════════════════════════
  // APPOINTMENT CARD
  // ════════════════════════════════════════════════════════════
  Widget _buildAppointmentCard(Map<String, dynamic> apt) {
    final status     = (apt['status'] as String? ?? 'pending').toLowerCase();
    final isReferral = apt['isReferral'] == true;

    Color    statusColor;
    String   statusLabel;
    IconData statusIcon;

    switch (status) {
      case 'completed':
        statusColor = const Color(0xFF22C55E);
        statusLabel = 'Completed';
        statusIcon  = Icons.check_circle_outline_rounded;
        break;
      case 'confirmed':
      case 'approved':
        statusColor = _teal;
        statusLabel = 'Confirmed';
        statusIcon  = Icons.verified_rounded;
        break;
      case 'cancelled':
        statusColor = const Color(0xFFEF4444);
        statusLabel = 'Cancelled';
        statusIcon  = Icons.cancel_outlined;
        break;
      default:
        statusColor = const Color(0xFFF59E0B);
        statusLabel = 'Pending';
        statusIcon  = Icons.schedule_rounded;
    }

    return Container(
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
              color: statusColor.withOpacity(0.06),
              blurRadius: 12,
              offset: const Offset(0, 4)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: Stack(
          children: [
            Positioned(
              left: 0, top: 0, bottom: 0,
              child: Container(width: 3, color: statusColor),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(19, 16, 16, 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: _teal.withOpacity(0.10),
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(color: _teal.withOpacity(0.2)),
                        ),
                        child: Text(
                          apt['time'].isEmpty ? '--:--' : apt['time'],
                          style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: _teal),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Expanded(
                                child: Text(apt['patientName'],
                                    style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: _textPrimary),
                                    overflow: TextOverflow.ellipsis),
                              ),
                              // ── Referral badge ───────────────────
                              if (isReferral) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: _purple.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                        color: _purple.withOpacity(0.3)),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.swap_horiz_rounded,
                                          size: 10, color: _purple),
                                      SizedBox(width: 3),
                                      Text('Referral',
                                          style: TextStyle(
                                              fontSize: 9,
                                              fontWeight: FontWeight.w700,
                                              color: _purple)),
                                    ],
                                  ),
                                ),
                              ],
                            ]),
                            const SizedBox(height: 2),
                            Text(apt['type'],
                                style: const TextStyle(
                                    fontSize: 12, color: _textSec)),
                            // ── Show referred-from if referral ────
                            if (isReferral &&
                                (apt['referringDoctorName'] as String)
                                    .isNotEmpty)
                              Text(
                                'From: Dr. ${apt['referringDoctorName']}',
                                style: const TextStyle(
                                    fontSize: 11, color: _purple),
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.10),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(statusIcon, size: 12, color: statusColor),
                            const SizedBox(width: 4),
                            Text(statusLabel,
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: statusColor)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if ((apt['notes'] ?? '').isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: _bg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: _border),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.note_outlined,
                              size: 14, color: _textSec),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(apt['notes'],
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 12, color: _textSec)),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (status != 'completed' && status != 'cancelled') ...[
                    const SizedBox(height: 12),
                    Divider(height: 1, color: _border),
                    const SizedBox(height: 10),
                    // ════════════════════════════════════════════
                    // ACTION BUTTONS ROW (View / Confirm / Complete / Refer)
                    // ════════════════════════════════════════════
                    Row(
                      children: [
                        // View button
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                controller.viewPatientRecord(apt['id']),
                            icon: const Icon(
                                Icons.folder_open_rounded, size: 14),
                            label: const Text('View'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _textSec,
                              side: BorderSide(color: _border),
                              padding:
                                  const EdgeInsets.symmetric(vertical: 8),
                              textStyle: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Confirm button (pending only)
                        if (status == 'pending')
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () =>
                                  controller.confirmAppointment(apt['id']),
                              icon: const Icon(
                                  Icons.verified_rounded, size: 14),
                              label: const Text('Confirm'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _teal,
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                                elevation: 0,
                                textStyle: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                        // Complete button (confirmed only)
                        if (status == 'confirmed' || status == 'approved')
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () =>
                                  controller.markAsCompleted(apt['id']),
                              icon: const Icon(Icons.check_rounded, size: 14),
                              label: const Text('Complete'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF22C55E),
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                                elevation: 0,
                                textStyle: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                        const SizedBox(width: 8),
                        // ── REFER PATIENT BUTTON ────────────────
                        // Shown for confirmed/approved appointments.
                        // Purple to visually distinguish from other actions.
                        if (status == 'confirmed' ||
                            status == 'approved'   ||
                            status == 'pending')
                          ElevatedButton.icon(
                            onPressed: () => controller.referPatient(apt),
                            icon: const Icon(Icons.swap_horiz_rounded,
                                size: 14),
                            label: const Text('Refer'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _purple,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  vertical: 8, horizontal: 12),
                              elevation: 0,
                              textStyle: const TextStyle(fontSize: 12),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── QUICK ACTIONS ────────────────────────────────────────────
  Widget _buildQuickActions(bool isTablet) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Quick Actions',
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: _textPrimary)),
        const SizedBox(height: 14),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: isTablet ? 4 : 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 2.2,
          children: [
            _buildActionBtn('Set Availability',
                Icons.event_available_rounded, _teal,
                controller.setAvailability),
            _buildActionBtn('View Schedule',
                Icons.calendar_month_rounded,
                const Color(0xFF3B82F6),
                controller.viewSchedule),
            _buildActionBtn('Patient Reports',
                Icons.folder_shared_rounded,
                const Color(0xFF22C55E),
                controller.viewReports),
          ],
        ),
      ],
    );
  }

  Widget _buildActionBtn(
      String title, IconData icon, Color color, VoidCallback onTap) {
    return Container(
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
              color: color.withOpacity(0.07),
              blurRadius: 12,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color, size: 18),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(title,
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _textPrimary),
                      overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// LIVE DOT WIDGET
// ═══════════════════════════════════════════════════════════
class _LiveDot extends StatefulWidget {
  final Color color;
  const _LiveDot({required this.color});

  @override
  State<_LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<_LiveDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.4, end: 1.0).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Container(
        width: 8, height: 8,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: widget.color.withOpacity(_anim.value),
        ),
      ),
    );
  }
}