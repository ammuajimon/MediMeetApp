import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:medimeet_app/viewmodels/dashboard_models/nurse_dashboard_controllers.dart';
import 'package:medimeet_app/viewmodels/dashboard_models/logout_controller.dart';
import 'package:medimeet_app/views/homescreens/widgets/edit_nurse_profile_screen.dart';

// ── Brand colors ──────────────────────────────────────────────
const Color _bg          = Color(0xFFFFFFFF);
const Color _card        = Color(0xFFF6F8FA);
const Color _teal        = Color(0xFF0EA5A0);
const Color _border      = Color(0xFFD0D7DE);
const Color _textPrimary = Color(0xFF1A1F2E);
const Color _textSec     = Color(0xFF6E7781);

// ── Shared date helper (used by multiple widgets in this file) ─
String _todayStr() {
  final n = DateTime.now();
  return '${n.year}-'
      '${n.month.toString().padLeft(2, '0')}-'
      '${n.day.toString().padLeft(2, '0')}';
}

// ══════════════════════════════════════════════════════════════
// ROOT SCREEN
// ══════════════════════════════════════════════════════════════
class NurseDashboardScreen extends StatelessWidget {
  NurseDashboardScreen({Key? key}) : super(key: key);

  final NurseDashboardController c = Get.put(NurseDashboardController());

  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.of(context).size.width > 600;
    return Scaffold(
      backgroundColor: _bg,
      drawer: _NurseDrawer(c: c),
      body: SafeArea(
        child: Column(
          children: [
            _NurseHeader(c: c),
            _AssignedDoctorBanner(c: c),
            _NurseTabBar(c: c),
            Expanded(child: _TabBody(c: c, isTablet: isTablet)),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// ASSIGNED DOCTOR BANNER
// ══════════════════════════════════════════════════════════════
class _AssignedDoctorBanner extends StatelessWidget {
  const _AssignedDoctorBanner({required this.c});
  final NurseDashboardController c;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<NurseDashboardController>(
      id: kIdAssignedDoc,
      builder: (c) {
        final doc      = c.assignedDoctorData;
        final docName  = (doc['fullName'] ?? doc['name'] ?? '').toString();
        final spec     = (doc['specialization'] ?? '').toString();
        final hospital = (doc['hospitalName']   ?? '').toString();
        final isActive = doc['isActive'] == true;

        if (c.assignedDoctorId.isEmpty && docName.isEmpty) {
          return const SizedBox.shrink();
        }

        return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFF3B82F6).withOpacity(0.06),
            border: Border(
              bottom: BorderSide(
                  color: const Color(0xFF3B82F6).withOpacity(0.15)),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(16, 9, 16, 9),
          child: Row(
            children: [
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFF3B82F6).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(
                      color: const Color(0xFF3B82F6).withOpacity(0.25)),
                ),
                child: const Icon(Icons.person_rounded,
                    color: Color(0xFF3B82F6), size: 19),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Text('Assigned to  ',
                          style: TextStyle(fontSize: 11, color: _textSec)),
                      Expanded(
                        child: Text(
                          docName.isNotEmpty ? 'Dr. $docName' : 'Loading…',
                          style: const TextStyle(fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF3B82F6)),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (docName.isNotEmpty)
                        _StatusBadge(
                          label: isActive ? 'Active' : 'Inactive',
                          color: isActive
                              ? const Color(0xFF22C55E)
                              : const Color(0xFFEF4444),
                        ),
                    ]),
                    if (spec.isNotEmpty || hospital.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Wrap(spacing: 6, runSpacing: 4, children: [
                        if (spec.isNotEmpty)
                          _InfoChip(Icons.biotech_outlined, spec,
                              const Color(0xFF8B5CF6)),
                        if (hospital.isNotEmpty)
                          _InfoChip(Icons.local_hospital_outlined,
                              hospital, _teal),
                      ]),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ══════════════════════════════════════════════════════════════
// DRAWER
// ══════════════════════════════════════════════════════════════
class _NurseDrawer extends StatelessWidget {
  const _NurseDrawer({required this.c});
  final NurseDashboardController c;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: _card,
      child: Column(children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 52, 20, 24),
          decoration: BoxDecoration(
            color: const Color(0xFFEC4899).withOpacity(0.07),
            border: const Border(bottom: BorderSide(color: _border)),
          ),
          child: Row(children: [
            Container(
              width: 56, height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                    color: const Color(0xFFEC4899), width: 2),
                color: const Color(0xFFEC4899).withOpacity(0.08),
              ),
              child: const Icon(Icons.local_hospital_outlined,
                  color: Color(0xFFEC4899), size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(child: GetBuilder<NurseDashboardController>(
              id: kIdHeader,
              builder: (c) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.nurseName,
                      style: const TextStyle(fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: _textPrimary)),
                  const SizedBox(height: 3),
                  Text(
                    '${c.department.isNotEmpty ? c.department : 'Nurse'} • ${c.shift}',
                    style: const TextStyle(fontSize: 12, color: _textSec),
                  ),
                  if (c.assignedDoctorName.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text('Dr. ${c.assignedDoctorName}',
                        style: const TextStyle(fontSize: 11,
                            color: Color(0xFF3B82F6),
                            fontWeight: FontWeight.w500)),
                  ],
                ],
              ),
            )),
          ]),
        ),
        const SizedBox(height: 12),
        Expanded(child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          children: [
            _drawerItem(context, Icons.home_rounded, 'Home',
                onTap: () => Get.back()),
            _drawerItem(context, Icons.edit_outlined, 'Edit Profile',
                onTap: () => Get.to(() => EditNurseProfileScreen())),
            _drawerItem(context, Icons.dashboard_rounded, 'Overview',
                onTap: () { c.setTab(0); Get.back(); }),
            _drawerItem(context, Icons.person_rounded, 'My Doctor',
                onTap: () { c.setTab(1); Get.back(); }),
            _drawerItem(context, Icons.person_search_rounded, 'Patients',
                onTap: () { c.setTab(2); Get.back(); }),
            _drawerItem(context, Icons.confirmation_number_rounded,
                'Token Queue',
                onTap: () { c.setTab(3); Get.back(); }),
            _drawerItem(context, Icons.info_outline_rounded, 'About Us',
                onTap: () {}),
            _drawerItem(context, Icons.mail_outline_rounded, 'Contact Us',
                onTap: () {}),
            const SizedBox(height: 8),
            const Divider(color: _border),
            const SizedBox(height: 8),
            _drawerItem(context, Icons.logout_rounded, 'Log Out',
                color: const Color(0xFFEF4444), onTap: () {
                  Get.back(); // close drawer first
                  final lc = Get.isRegistered<LogoutController>()
                      ? Get.find<LogoutController>()
                      : Get.put(LogoutController());
                  lc.confirmLogout();
                }),
          ],
        )),
      ]),
    );
  }

  Widget _drawerItem(BuildContext ctx, IconData icon, String label,
      {VoidCallback? onTap, Color? color}) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: color ?? _teal, size: 22),
      title: Text(label,
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500,
              color: color ?? _textPrimary)),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10)),
      splashColor: _teal.withOpacity(0.08),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// HEADER
// ══════════════════════════════════════════════════════════════
class _NurseHeader extends StatelessWidget {
  const _NurseHeader({required this.c});
  final NurseDashboardController c;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _card,
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
      child: Row(children: [
        GestureDetector(
          onTap: () => Scaffold.of(context).openDrawer(),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _bg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _border),
            ),
            child: const Icon(Icons.menu_rounded,
                size: 22, color: _textPrimary),
          ),
        ),
        const SizedBox(width: 12),
        Container(
          width: 40, height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFFEC4899).withOpacity(0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: const Color(0xFFEC4899).withOpacity(0.3)),
          ),
          child: const Icon(Icons.medical_services_outlined,
              color: Color(0xFFEC4899), size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(child: GetBuilder<NurseDashboardController>(
          id: kIdHeader,
          builder: (c) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(c.nurseName,
                  style: const TextStyle(fontSize: 16,
                      fontWeight: FontWeight.bold, color: _textPrimary)),
              Text(
                '${c.department.isNotEmpty ? '${c.department} • ' : ''}${c.shift}',
                style: const TextStyle(fontSize: 11, color: _textSec),
              ),
            ],
          ),
        )),
        _iconBtn(Icons.refresh_rounded, () async {
          await c.fetchAssignedDoctor();
          await c.fetchAppointments();
          await c.loadTokenQueue();
        }),
        const SizedBox(width: 6),
        _iconBtn(Icons.logout_rounded, () {
          final lc = Get.isRegistered<LogoutController>()
              ? Get.find<LogoutController>()
              : Get.put(LogoutController());
          lc.confirmLogout();
        }, color: const Color(0xFFEF4444)),
      ]),
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback onTap, {Color? color}) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
              color: _bg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _border)),
          child: Icon(icon, size: 19, color: color ?? _textSec),
        ),
      );
}

// ══════════════════════════════════════════════════════════════
// TAB BAR  (4 tabs now)
// ══════════════════════════════════════════════════════════════
class _NurseTabBar extends StatelessWidget {
  const _NurseTabBar({required this.c});
  final NurseDashboardController c;

  static const _tabs = [
    {'label': 'Overview',  'icon': Icons.dashboard_rounded},
    {'label': 'My Doctor', 'icon': Icons.person_rounded},
    {'label': 'Patients',  'icon': Icons.person_search_rounded},
    {'label': 'Tokens',    'icon': Icons.confirmation_number_rounded},
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _card,
      child: GetBuilder<NurseDashboardController>(
        id: kIdTabBar,
        builder: (c) => Row(
          children: List.generate(_tabs.length, (i) {
            final selected = c.selectedTab == i;
            // Highlight token tab with pink if there are waiting patients
            final isTokenTab = i == 3;
            final Color activeColor = isTokenTab
                ? const Color(0xFFEC4899) : _teal;
            return Expanded(
              child: GestureDetector(
                onTap: () => c.setTab(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: selected ? activeColor : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(_tabs[i]['icon'] as IconData,
                          size: 19,
                          color: selected ? activeColor : _textSec),
                      const SizedBox(height: 3),
                      Text(_tabs[i]['label'] as String,
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: selected
                                  ? FontWeight.w700 : FontWeight.normal,
                              color: selected ? activeColor : _textSec)),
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
}

// ══════════════════════════════════════════════════════════════
// TAB BODY
// ══════════════════════════════════════════════════════════════
class _TabBody extends StatelessWidget {
  const _TabBody({required this.c, required this.isTablet});
  final NurseDashboardController c;
  final bool isTablet;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<NurseDashboardController>(
      id: kIdTabBody,
      builder: (c) {
        switch (c.selectedTab) {
          case 1:  return _MyDoctorTab(c: c);
          case 2:  return _PatientsTab(c: c);
          case 3:  return _TokenQueueTab(c: c);
          default: return _OverviewTab(c: c, isTablet: isTablet);
        }
      },
    );
  }
}

// ══════════════════════════════════════════════════════════════
// OVERVIEW TAB
// ══════════════════════════════════════════════════════════════
class _OverviewTab extends StatelessWidget {
  const _OverviewTab({required this.c, required this.isTablet});
  final NurseDashboardController c;
  final bool isTablet;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _StatsGrid(c: c, isTablet: isTablet),
          const SizedBox(height: 24),
          _TodayPatientsList(c: c),
        ],
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.c, required this.isTablet});
  final NurseDashboardController c;
  final bool isTablet;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<NurseDashboardController>(
      id: kIdStats,
      builder: (c) => GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: isTablet ? 4 : 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.45,
        children: [
          _StatCard('Total Patients', '${c.totalAppointments}',
              Icons.people_alt_rounded, _teal),
          _StatCard('Confirmed', '${c.bookedSlots}',
              Icons.check_circle_rounded, const Color(0xFF22C55E)),
          _StatCard('Pending', '${c.pendingCount}',
              Icons.hourglass_empty_rounded, const Color(0xFFF59E0B)),
          _StatCard('Walk-ins', '${c.walkinPatients}',
              Icons.directions_walk_rounded, const Color(0xFFEC4899)),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard(this.title, this.value, this.icon, this.color);
  final String title, value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(color: color.withOpacity(0.07),
              blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: color.withOpacity(0.2)),
            ),
            child: Icon(icon, color: color, size: 19),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value,
                style: const TextStyle(fontSize: 22,
                    fontWeight: FontWeight.bold, color: _textPrimary)),
            const SizedBox(height: 2),
            Text(title,
                style: const TextStyle(fontSize: 11, color: _textSec),
                maxLines: 1, overflow: TextOverflow.ellipsis),
          ]),
        ],
      ),
    );
  }
}

class _TodayPatientsList extends StatelessWidget {
  const _TodayPatientsList({required this.c});
  final NurseDashboardController c;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        const Text("Today's Patients",
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700,
                color: _textPrimary)),
        GestureDetector(
          onTap: () => c.setTab(2),
          child: const Text('View All',
              style: TextStyle(fontSize: 13, color: _teal,
                  fontWeight: FontWeight.w600)),
        ),
      ]),
      const SizedBox(height: 12),
      GetBuilder<NurseDashboardController>(
        id: kIdRecentList,
        builder: (c) {
          if (c.isLoadingAppointments) {
            return const Center(child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(color: _teal)));
          }
          final today = _todayStr();
          final todayList = c.allAppointments
              .where((a) => (a['date'] ?? '') == today).toList();
          final display = todayList.isNotEmpty
              ? todayList
              : c.allAppointments
                  .where((a) =>
                      (a['date'] ?? '').toString().compareTo(today) >= 0)
                  .take(5).toList();

          if (display.isEmpty) {
            return const _EmptyState(
                msg: 'No patients scheduled today');
          }
          return ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: display.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) =>
                _AppointmentCard(c: c, appt: display[i], compact: true),
          );
        },
      ),
    ]);
  }
}

// ══════════════════════════════════════════════════════════════
// TOKEN QUEUE TAB  ← NEW
// ══════════════════════════════════════════════════════════════
class _TokenQueueTab extends StatelessWidget {
  const _TokenQueueTab({required this.c});
  final NurseDashboardController c;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<NurseDashboardController>(
      id: kIdTokenQueue,
      builder: (c) {
        if (c.isTokenQueueLoading) {
          return const Center(
              child: CircularProgressIndicator(color: _teal));
        }
        if (c.assignedDoctorId.isEmpty) {
          return const _EmptyState(
              msg: 'No doctor assigned.\nContact admin.');
        }

        // ── Resolve display date ─────────────────────────
        final today       = _todayStr();
        final displayDate = c.selectedTokenDate.isNotEmpty
            ? c.selectedTokenDate : today;
        final isToday     = displayDate == today;
        final isFuture    = displayDate.compareTo(today) > 0;

        // Pretty date label
        String dateLabel = 'Today';
        if (!isToday) {
          try {
            final dt = DateTime.parse(displayDate);
            dateLabel =
                '${dt.day.toString().padLeft(2, '0')}/'
                '${dt.month.toString().padLeft(2, '0')}/'
                '${dt.year}';
          } catch (_) {
            dateLabel = displayDate;
          }
        }

        final Color dateColor = isToday
            ? _teal
            : isFuture
                ? const Color(0xFF8B5CF6)
                : const Color(0xFF64748B);

        return Column(children: [
          // ── Date picker bar ─────────────────────────────
          Container(
            color: _card,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Row(children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => c.pickTokenQueueDate(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: dateColor.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: dateColor.withOpacity(0.30)),
                    ),
                    child: Row(children: [
                      Icon(Icons.calendar_month_rounded,
                          size: 16, color: dateColor),
                      const SizedBox(width: 8),
                      Text(
                        dateLabel,
                        style: TextStyle(fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: dateColor),
                      ),
                      if (!isToday) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: dateColor.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            isFuture ? 'Upcoming' : 'Past',
                            style: TextStyle(fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: dateColor),
                          ),
                        ),
                      ],
                      const Spacer(),
                      Icon(Icons.keyboard_arrow_down_rounded,
                          size: 18, color: dateColor),
                    ]),
                  ),
                ),
              ),
              // "Today" reset button — only when not already on today
              if (!isToday) ...[
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: c.clearTokenQueueDate,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _teal.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: _teal.withOpacity(0.25)),
                    ),
                    child: const Icon(Icons.today_rounded,
                        size: 18, color: _teal),
                  ),
                ),
              ],
            ]),
          ),

          // ── Counter bar (always shown) ─────────────────
          _TokenCounterBar(c: c, isToday: isToday),

          // ── Info banner for past / future dates ─────────
          if (!isToday)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: dateColor.withOpacity(0.07),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: dateColor.withOpacity(0.2)),
              ),
              child: Row(children: [
                Icon(
                  isFuture
                      ? Icons.event_available_rounded
                      : Icons.history_rounded,
                  size: 15, color: dateColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isFuture
                        ? 'Pre-booked tokens for $dateLabel. '
                          'Queue actions only available on the day.'
                        : 'Past token records for $dateLabel.',
                    style: TextStyle(
                        fontSize: 11, color: dateColor),
                  ),
                ),
              ]),
            ),

          // ── "Call Next" button (today only) ────────────
          if (isToday) _CallNextButton(c: c),

          // ── Token list ──────────────────────────────────
          Expanded(
            child: c.tokenQueueList.isEmpty
                ? _EmptyState(
                    msg: isToday
                        ? 'No tokens issued for today yet.'
                        : 'No tokens booked for $dateLabel.')
                : RefreshIndicator(
                    onRefresh: c.loadTokenQueue,
                    color: _teal,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      itemCount: c.tokenQueueList.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: 10),
                      itemBuilder: (ctx, i) => _TokenCard(
                        c:            c,
                        appt:         c.tokenQueueList[i],
                        currentToken: c.currentServingToken,
                        isToday:      isToday,
                      ),
                    ),
                  ),
          ),
        ]);
      },
    );
  }
}

// ── Counter bar at top of token queue ────────────────────────
class _TokenCounterBar extends StatelessWidget {
  const _TokenCounterBar({required this.c, this.isToday = true});
  final NurseDashboardController c;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0EA5A0), Color(0xFF0D8F8A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: _teal.withOpacity(0.25),
              blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Row(children: [
        // Now serving
        Expanded(child: Column(children: [
          Text(isToday ? 'Now Serving' : 'Served',
              style: const TextStyle(fontSize: 11, color: Colors.white70)),
          const SizedBox(height: 4),
          Text(
            c.currentServingToken == 0
                ? '—'
                : '#${c.currentServingToken}',
            style: const TextStyle(fontSize: 32,
                fontWeight: FontWeight.w900, color: Colors.white,
                letterSpacing: -1),
          ),
        ])),
        Container(width: 1, height: 50,
            color: Colors.white.withOpacity(0.3)),
        // Total issued
        Expanded(child: Column(children: [
          const Text('Total Issued',
              style: TextStyle(fontSize: 11, color: Colors.white70)),
          const SizedBox(height: 4),
          Text(
            '${c.lastIssuedToken}',
            style: const TextStyle(fontSize: 32,
                fontWeight: FontWeight.w900, color: Colors.white,
                letterSpacing: -1),
          ),
        ])),
        Container(width: 1, height: 50,
            color: Colors.white.withOpacity(0.3)),
        // Waiting
        Expanded(child: Column(children: [
          Text(isToday ? 'Waiting' : 'Booked',
              style: const TextStyle(fontSize: 11, color: Colors.white70)),
          const SizedBox(height: 4),
          Text(
            '${c.tokenQueueList.where((a) =>
                (a['tokenStatus'] ?? '') == 'waiting' &&
                ((a['tokenNumber'] is int ? a['tokenNumber'] : (a['tokenNumber'] as num?)?.toInt() ?? 0) as int) >
                    c.currentServingToken).length}',
            style: const TextStyle(fontSize: 32,
                fontWeight: FontWeight.w900, color: Colors.white,
                letterSpacing: -1),
          ),
        ])),
      ]),
    );
  }
}

// ── "Call Next Token" button ──────────────────────────────────
class _CallNextButton extends StatelessWidget {
  const _CallNextButton({required this.c});
  final NurseDashboardController c;

  @override
  Widget build(BuildContext context) {
    final nextToken  = c.currentServingToken + 1;
    final hasNext    = c.tokenQueueList.any((a) =>
        ((a['tokenNumber'] is int
            ? a['tokenNumber']
            : (a['tokenNumber'] as num?)?.toInt() ?? 0) as int) == nextToken);
    final isOnBreak   = c.isOnBreak;
    final isEmergency = c.isEmergency;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(children: [
        // ── Emergency banner (when emergency active) ──────
        if (isEmergency) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFEF4444).withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: const Color(0xFFEF4444).withOpacity(0.4)),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.emergency_rounded,
                    size: 16, color: Color(0xFFEF4444)),
                SizedBox(width: 8),
                Expanded(child: Text(
                  '🚨 Doctor away for emergency — consultation paused',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFEF4444)),
                )),
              ],
            ),
          ),
        ],

        // ── Break banner (when on break) ───────────────────
        if (isOnBreak) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B).withOpacity(0.10),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: const Color(0xFFF59E0B).withOpacity(0.4)),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.free_breakfast_rounded,
                    size: 16, color: Color(0xFFF59E0B)),
                SizedBox(width: 8),
                Text(
                  'Doctor is on a break — patients have been notified',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFF59E0B)),
                ),
              ],
            ),
          ),
        ],

        // ── Action buttons row ─────────────────────────────
        Row(children: [
          // Call Next Token button
          Expanded(
            flex: 3,
            child: SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                onPressed: (hasNext && !isOnBreak && !isEmergency)
                    ? c.callNextToken : null,
                icon: const Icon(Icons.campaign_rounded, size: 18),
                label: Text(
                  isEmergency
                      ? '🚨 Emergency'
                      : isOnBreak
                          ? 'On Break'
                          : hasNext
                              ? 'Call Next (#$nextToken)'
                              : 'No More Tokens',
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isEmergency
                      ? const Color(0xFFEF4444).withOpacity(0.12)
                      : isOnBreak
                          ? const Color(0xFFE2E8F0)
                          : hasNext
                              ? const Color(0xFFEC4899)
                              : const Color(0xFFE2E8F0),
                  foregroundColor: isEmergency
                      ? const Color(0xFFEF4444)
                      : isOnBreak || !hasNext
                          ? const Color(0xFF94A3B8)
                          : Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Break toggle button
          Expanded(
            flex: 2,
            child: SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                onPressed: isEmergency
                    ? null
                    : (isOnBreak ? c.endBreak : c.startBreak),
                icon: Icon(
                  isOnBreak
                      ? Icons.play_circle_rounded
                      : Icons.free_breakfast_rounded,
                  size: 16,
                ),
                label: Text(
                  isOnBreak ? 'Resume' : 'Break',
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isEmergency
                      ? const Color(0xFFE2E8F0)
                      : isOnBreak
                          ? const Color(0xFF10B981)
                          : const Color(0xFFF59E0B),
                  foregroundColor: isEmergency
                      ? const Color(0xFF94A3B8)
                      : Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Emergency toggle button
          Expanded(
            flex: 2,
            child: SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                onPressed: isOnBreak
                    ? null
                    : (isEmergency ? c.endEmergency : c.startEmergency),
                icon: Icon(
                  isEmergency
                      ? Icons.play_circle_rounded
                      : Icons.emergency_rounded,
                  size: 16,
                ),
                label: Text(
                  isEmergency ? 'Resolve' : 'Emergency',
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isOnBreak
                      ? const Color(0xFFE2E8F0)
                      : isEmergency
                          ? const Color(0xFF10B981)
                          : const Color(0xFFEF4444),
                  foregroundColor: isOnBreak
                      ? const Color(0xFF94A3B8)
                      : Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ),
        ]),
      ]),
    );
  }
}

// ── Individual token card ─────────────────────────────────────
class _TokenCard extends StatelessWidget {
  const _TokenCard({
    required this.c,
    required this.appt,
    required this.currentToken,
    this.isToday = true,
  });
  final NurseDashboardController c;
  final Map<String, dynamic>     appt;
  final int                      currentToken;
  final bool                     isToday;

  // Token status colors
  static Color _tokenColor(String s, int myToken, int current) {
    switch (s) {
      case 'called':   return const Color(0xFF0EA5A0);
      case 'serving':  return const Color(0xFF10B981);
      case 'done':     return const Color(0xFF64748B);
      case 'missed':   return const Color(0xFFEF4444);
      case 'requeued': return const Color(0xFF8B5CF6);
      default:
        if (myToken == current + 1) return const Color(0xFFF59E0B);
        if (myToken <= current && current > 0)
          return const Color(0xFFEF4444);
        return const Color(0xFF0EA5A0);
    }
  }

  static IconData _tokenIcon(String s) {
    switch (s) {
      case 'called':   return Icons.campaign_rounded;
      case 'serving':  return Icons.medical_services_rounded;
      case 'done':     return Icons.check_circle_rounded;
      case 'missed':   return Icons.person_off_rounded;
      case 'requeued': return Icons.refresh_rounded;
      default:         return Icons.hourglass_top_rounded;
    }
  }

  static String _tokenLabel(String s, int myToken, int current) {
    switch (s) {
      case 'called':   return 'Called';
      case 'serving':  return 'Serving';
      case 'done':     return 'Done';
      case 'missed':   return 'No-Show';
      case 'requeued': return 'Re-queued';
      default:
        if (myToken == current + 1) return 'Up Next';
        return 'Waiting';
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokenNumber = (appt['tokenNumber'] is int ? appt['tokenNumber'] as int : (appt['tokenNumber'] as num?)?.toInt() ?? 0);
    final tokenStatus = (appt['tokenStatus'] ?? 'waiting') as String;
    final patientName = (appt['patientName'] ?? 'Patient') as String;
    final apptId      = appt['appointmentId'] as String;

    final color = _tokenColor(tokenStatus, tokenNumber, currentToken);
    final isDone     = tokenStatus == 'done';
    final isMissed   = tokenStatus == 'missed';
    final isCalled   = tokenStatus == 'called';
    final isServing  = tokenStatus == 'serving';
    final isRequeued = tokenStatus == 'requeued';
    final isWaiting  = !isDone && !isMissed && !isCalled &&
        !isServing && !isRequeued;

    return Opacity(
      opacity: isDone ? 0.55 : 1.0,
      child: Container(
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isCalled || isServing
                ? color.withOpacity(0.5)
                : _border,
            width: isCalled || isServing ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
                color: color.withOpacity(isDone ? 0 : 0.08),
                blurRadius: 8,
                offset: const Offset(0, 2)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: Stack(children: [
            // Left accent bar
            Positioned(left: 0, top: 0, bottom: 0,
                child: Container(width: 4, color: color)),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Header ──────────────────────────────
                  Row(children: [
                    // Big token number
                    Container(
                      width: 52, height: 52,
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: color.withOpacity(0.3)),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('#$tokenNumber',
                              style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: color)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(patientName,
                            style: const TextStyle(fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: _textPrimary)),
                        const SizedBox(height: 2),
                        Text(
                          appt['patientEmail'] ?? '',
                          style: const TextStyle(
                              fontSize: 11, color: _textSec),
                          overflow: TextOverflow.ellipsis,
                        ),
                        if ((appt['appointmentType'] ?? '').isNotEmpty) ...[
                          const SizedBox(height: 3),
                          _InfoChip(Icons.category_rounded,
                              appt['appointmentType'],
                              const Color(0xFFEC4899)),
                        ],
                      ],
                    )),
                    // Status badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: color.withOpacity(0.3)),
                      ),
                      child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                        Icon(_tokenIcon(tokenStatus), size: 11,
                            color: color),
                        const SizedBox(width: 4),
                        Text(
                          _tokenLabel(tokenStatus, tokenNumber,
                              currentToken),
                          style: TextStyle(fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: color),
                        ),
                      ]),
                    ),
                  ]),

                  // ── Called banner ────────────────────────
                  if (isCalled) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: _teal.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: _teal.withOpacity(0.3)),
                      ),
                      child: const Row(
                        mainAxisAlignment:
                            MainAxisAlignment.center,
                        children: [
                          Icon(Icons.directions_walk_rounded,
                              size: 15, color: _teal),
                          SizedBox(width: 8),
                          Text(
                            'Patient has been notified — waiting to enter',
                            style: TextStyle(fontSize: 11,
                                color: _teal,
                                fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // ── Missed banner ────────────────────────
                  if (isMissed) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444)
                            .withOpacity(0.06),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: const Color(0xFFEF4444)
                                .withOpacity(0.2)),
                      ),
                      child: const Text(
                        '⚠️ Patient can re-queue from the app',
                        style: TextStyle(fontSize: 11,
                            color: Color(0xFFEF4444)),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],

                  // ── Action buttons (today only) ──────────
                  if (!isDone && isToday) ...[
                    const SizedBox(height: 12),
                    Divider(height: 1, color: _border),
                    const SizedBox(height: 10),
                    _ActionButtons(
                      c:            c,
                      apptId:       apptId,
                      tokenNumber:  tokenNumber,
                      patientName:  patientName,
                      tokenStatus:  tokenStatus,
                    ),
                  ],
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ── Action buttons row for each token card ────────────────────
class _ActionButtons extends StatelessWidget {
  const _ActionButtons({
    required this.c,
    required this.apptId,
    required this.tokenNumber,
    required this.patientName,
    required this.tokenStatus,
  });
  final NurseDashboardController c;
  final String apptId, patientName, tokenStatus;
  final int    tokenNumber;

  @override
  Widget build(BuildContext context) {
    final isWaiting  = tokenStatus == 'waiting' ||
        tokenStatus == 'requeued';
    final isCalled   = tokenStatus == 'called';
    final isServing  = tokenStatus == 'serving';
    final isMissed   = tokenStatus == 'missed';

    return Wrap(spacing: 8, runSpacing: 8, children: [

      // ── Call button (waiting/requeued) ────────────────
      if (isWaiting)
        _actionBtn(
          label: 'Call',
          icon:  Icons.campaign_rounded,
          color: _teal,
          onTap: () => c.callSpecificToken(
            appointmentId: apptId,
            tokenNumber:   tokenNumber,
            patientName:   patientName,
          ),
        ),

      // ── Entered Room / Serving (called state) ─────────
      if (isCalled)
        _actionBtn(
          label: 'Patient Entered',
          icon:  Icons.login_rounded,
          color: const Color(0xFF10B981),
          onTap: () => c.markServing(
            appointmentId: apptId,
            tokenNumber:   tokenNumber,
            patientName:   patientName,
          ),
        ),

      // ── No-Show (called state) ─────────────────────────
      if (isCalled)
        _actionBtn(
          label: 'No-Show',
          icon:  Icons.person_off_rounded,
          color: const Color(0xFFEF4444),
          onTap: () => c.markNoShow(
            appointmentId: apptId,
            tokenNumber:   tokenNumber,
            patientName:   patientName,
          ),
        ),

      // ── Serving state — doctor confirms done ────────────
      // ── Consultation Done (nurse confirms) ───────────────
      if (isServing)
        _actionBtn(
          label: 'Consultation Done',
          icon:  Icons.check_circle_rounded,
          color: const Color(0xFF10B981),
          onTap: () => c.markDone(
            appointmentId: apptId,
            tokenNumber:   tokenNumber,
            patientName:   patientName,
          ),
        ),

      // ── Re-call (missed) ──────────────────────────────
      if (isMissed)
        _actionBtn(
          label: 'Re-call',
          icon:  Icons.replay_rounded,
          color: const Color(0xFF8B5CF6),
          onTap: () => c.callSpecificToken(
            appointmentId: apptId,
            tokenNumber:   tokenNumber,
            patientName:   patientName,
          ),
        ),
    ]);
  }

  Widget _actionBtn({
    required String   label,
    required IconData icon,
    required Color    color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(label,
              style: TextStyle(fontSize: 12,
                  fontWeight: FontWeight.w700, color: color)),
        ]),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// MY DOCTOR TAB
// ══════════════════════════════════════════════════════════════
class _MyDoctorTab extends StatelessWidget {
  const _MyDoctorTab({required this.c});
  final NurseDashboardController c;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<NurseDashboardController>(
      id: kIdDoctorList,
      builder: (c) {
        if (c.isLoadingDoctor) {
          return const Center(
              child: CircularProgressIndicator(color: _teal));
        }
        if (c.assignedDoctorId.isEmpty) {
          return const _EmptyState(
              msg: 'No doctor assigned.\nContact admin.');
        }
        if (c.assignedDoctorData.isEmpty) {
          return _EmptyState(
              msg: 'Doctor not found.\nID: ${c.assignedDoctorId}');
        }
        final doc = c.assignedDoctorData;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DoctorDetailCard(doctor: doc),
              const SizedBox(height: 20),
              const Text('Appointment Statistics',
                  style: TextStyle(fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: _textPrimary)),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _MiniStatCard(
                    label: 'Total', value: '${c.totalAppointments}',
                    color: _teal, icon: Icons.people_alt_rounded)),
                const SizedBox(width: 10),
                Expanded(child: _MiniStatCard(
                    label: 'Confirmed', value: '${c.bookedSlots}',
                    color: const Color(0xFF22C55E),
                    icon: Icons.check_circle_rounded)),
                const SizedBox(width: 10),
                Expanded(child: _MiniStatCard(
                    label: 'Pending', value: '${c.pendingCount}',
                    color: const Color(0xFFF59E0B),
                    icon: Icons.hourglass_empty_rounded)),
              ]),
            ],
          ),
        );
      },
    );
  }
}

class _DoctorDetailCard extends StatelessWidget {
  const _DoctorDetailCard({required this.doctor});
  final Map<String, dynamic> doctor;

  @override
  Widget build(BuildContext context) {
    final isActive    = doctor['isActive'] == true;
    final workingDays =
        (doctor['workingDays'] as List?)?.join(', ') ?? '';
    final email     = (doctor['email']           ?? '').toString();
    final phone     = (doctor['phone'] ??
                       doctor['phoneNumber']      ?? '').toString();
    final hoursFrom = (doctor['workingHoursFrom'] ?? '').toString();
    final hoursTo   = (doctor['workingHoursTo']   ?? '').toString();
    final docName   = doctor['fullName'] ?? doctor['name'] ?? 'Unknown';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(color: const Color(0xFF3B82F6).withOpacity(0.07),
              blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [
        Row(children: [
          Container(
            width: 60, height: 60,
            decoration: BoxDecoration(
              color: const Color(0xFF3B82F6).withOpacity(0.10),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: const Color(0xFF3B82F6).withOpacity(0.2)),
            ),
            child: const Icon(Icons.person_rounded,
                color: Color(0xFF3B82F6), size: 32),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Dr. $docName',
                  style: const TextStyle(fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: _textPrimary)),
              if (doctor['specialization'] != null) ...[
                const SizedBox(height: 3),
                Text(doctor['specialization'].toString(),
                    style: const TextStyle(fontSize: 13,
                        color: Color(0xFF8B5CF6),
                        fontWeight: FontWeight.w500)),
              ],
              if (doctor['hospitalName'] != null) ...[
                const SizedBox(height: 2),
                Text(doctor['hospitalName'].toString(),
                    style: const TextStyle(
                        fontSize: 12, color: _textSec)),
              ],
            ],
          )),
          _StatusBadge(
            label: isActive ? 'Active' : 'Inactive',
            color: isActive
                ? const Color(0xFF22C55E)
                : const Color(0xFFEF4444),
          ),
        ]),
        const SizedBox(height: 14),
        const Divider(height: 1, color: _border),
        const SizedBox(height: 14),
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (hoursFrom.isNotEmpty && hoursTo.isNotEmpty)
            _InfoChip(Icons.access_time_rounded,
                '$hoursFrom – $hoursTo', const Color(0xFF3B82F6)),
          if (workingDays.isNotEmpty)
            _InfoChip(Icons.calendar_today_rounded, workingDays,
                const Color(0xFFF59E0B)),
          if (doctor['consultationFee'] != null)
            _InfoChip(Icons.payments_outlined,
                '₹${doctor['consultationFee']}',
                const Color(0xFF8B5CF6)),
        ]),
        if (email.isNotEmpty || phone.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Divider(height: 1, color: _border),
          const SizedBox(height: 12),
          if (email.isNotEmpty)
            Row(children: [
              const Icon(Icons.email_outlined, size: 14,
                  color: _textSec),
              const SizedBox(width: 8),
              Expanded(child: Text(email,
                  style: const TextStyle(
                      fontSize: 12, color: _textSec),
                  overflow: TextOverflow.ellipsis)),
            ]),
          if (phone.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(children: [
              const Icon(Icons.phone_outlined,
                  size: 14, color: _textSec),
              const SizedBox(width: 8),
              Text(phone,
                  style: const TextStyle(
                      fontSize: 12, color: _textSec)),
            ]),
          ],
        ],
      ]),
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  const _MiniStatCard({required this.label, required this.value,
      required this.color, required this.icon});
  final String label, value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 6),
        Text(value,
            style: TextStyle(fontSize: 20,
                fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 2),
        Text(label,
            style: const TextStyle(fontSize: 11, color: _textSec),
            textAlign: TextAlign.center),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// PATIENTS TAB
// ══════════════════════════════════════════════════════════════
class _PatientsTab extends StatelessWidget {
  const _PatientsTab({required this.c});
  final NurseDashboardController c;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      _PatientSearchField(c: c),
      _PatientStatusChips(c: c),
      _PatientDateChip(c: c),
      Expanded(child: _AppointmentList(c: c)),
    ]);
  }
}

class _PatientSearchField extends StatelessWidget {
  const _PatientSearchField({required this.c});
  final NurseDashboardController c;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _card,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Container(
        decoration: BoxDecoration(color: _bg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _border)),
        child: TextField(
          onChanged: c.setPatientSearch,
          style: const TextStyle(color: _textPrimary, fontSize: 14),
          decoration: const InputDecoration(
            hintText: 'Search patient name or email...',
            hintStyle: TextStyle(color: _textSec, fontSize: 14),
            prefixIcon: Icon(Icons.search_rounded,
                size: 20, color: _textSec),
            contentPadding: EdgeInsets.symmetric(vertical: 12),
            border: InputBorder.none,
          ),
        ),
      ),
    );
  }
}

class _PatientStatusChips extends StatelessWidget {
  const _PatientStatusChips({required this.c});
  final NurseDashboardController c;

  static const _options = [
    'All', 'pending', 'confirmed', 'completed', 'cancelled'
  ];

  static Color _color(String s) {
    switch (s) {
      case 'confirmed': return const Color(0xFF22C55E);
      case 'completed': return const Color(0xFF3B82F6);
      case 'cancelled': return const Color(0xFFEF4444);
      case 'pending':   return const Color(0xFFF59E0B);
      default:          return _teal;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<NurseDashboardController>(
      id: kIdPatStatus,
      builder: (c) => Container(
        color: _card,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: SizedBox(
          height: 32,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _options.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final s   = _options[i];
              final sel = c.selectedAppointmentStatus == s;
              return GestureDetector(
                onTap: () => c.setAppointmentStatus(s),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: sel ? _color(s) : _bg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: sel ? _color(s) : _border),
                  ),
                  child: Text(s[0].toUpperCase() + s.substring(1),
                      style: TextStyle(fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: sel ? Colors.white : _textSec)),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PatientDateChip extends StatelessWidget {
  const _PatientDateChip({required this.c});
  final NurseDashboardController c;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<NurseDashboardController>(
      id: kIdPatDate,
      builder: (c) {
        final hasDate = c.selectedDate.isNotEmpty;
        return Container(
          color: _card,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          alignment: Alignment.centerLeft,
          child: GestureDetector(
            onTap: () =>
                hasDate ? c.clearDate() : c.pickFilterDate(context),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: hasDate ? const Color(0xFF3B82F6) : _bg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: hasDate
                        ? const Color(0xFF3B82F6) : _border),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(
                  hasDate
                      ? Icons.close_rounded
                      : Icons.calendar_today_rounded,
                  size: 12,
                  color: hasDate ? Colors.white : _textSec,
                ),
                const SizedBox(width: 6),
                Text(
                  hasDate ? c.selectedDate : 'Filter by date',
                  style: TextStyle(fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: hasDate ? Colors.white : _textSec),
                ),
              ]),
            ),
          ),
        );
      },
    );
  }
}

class _AppointmentList extends StatelessWidget {
  const _AppointmentList({required this.c});
  final NurseDashboardController c;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<NurseDashboardController>(
      id: kIdApptList,
      builder: (c) {
        if (c.isLoadingAppointments) {
          return const Center(
              child: CircularProgressIndicator(color: _teal));
        }
        if (c.assignedDoctorId.isEmpty) {
          return const _EmptyState(
              msg: 'No doctor assigned.\nContact admin.');
        }
        if (c.filteredAppointments.isEmpty) {
          return const _EmptyState(msg: 'No patients found');
        }

        final today = _todayStr();
        final todayA    = c.filteredAppointments
            .where((a) => (a['date']??'')==today).toList();
        final upcomingA = c.filteredAppointments
            .where((a) =>
                (a['date']??'').toString().compareTo(today)>0).toList();
        final pastA     = c.filteredAppointments
            .where((a) =>
                (a['date']??'').toString().compareTo(today)<0).toList();

        final List<dynamic> items = [];
        if (todayA.isNotEmpty) {
          items.add(_SectionLabel(label:'Today', count:todayA.length,
              color:_teal, icon:Icons.today_rounded));
          items.addAll(todayA);
        }
        if (upcomingA.isNotEmpty) {
          items.add(_SectionLabel(label:'Upcoming',
              count:upcomingA.length,
              color:const Color(0xFF3B82F6),
              icon:Icons.event_rounded));
          items.addAll(upcomingA);
        }
        if (pastA.isNotEmpty) {
          items.add(_SectionLabel(label:'Past', count:pastA.length,
              color:_textSec, icon:Icons.history_rounded));
          items.addAll(pastA);
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16,12,16,16),
          itemCount: items.length,
          itemBuilder: (_, i) {
            final item = items[i];
            if (item is _SectionLabel) {
              return Padding(
                  padding: const EdgeInsets.only(top:4,bottom:10),
                  child: item);
            }
            return Padding(
              padding: const EdgeInsets.only(bottom:12),
              child: _AppointmentCard(
                  c: c, appt: item as Map<String,dynamic>),
            );
          },
        );
      },
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label, required this.count,
      required this.color, required this.icon});
  final String label;
  final int count;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal:10, vertical:5),
        decoration: BoxDecoration(
          color: color.withOpacity(0.10),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size:13, color:color),
          const SizedBox(width:5),
          Text(label, style: TextStyle(fontSize:12,
              fontWeight:FontWeight.w700, color:color)),
          const SizedBox(width:6),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal:6, vertical:1),
            decoration: BoxDecoration(color:color,
                borderRadius: BorderRadius.circular(10)),
            child: Text('$count', style: const TextStyle(
                fontSize:10, fontWeight:FontWeight.bold,
                color:Colors.white)),
          ),
        ]),
      ),
      const SizedBox(width:10),
      Expanded(child: Divider(color:_border, height:1)),
    ]);
  }
}

// ══════════════════════════════════════════════════════════════
// APPOINTMENT CARD (patients tab)
// ══════════════════════════════════════════════════════════════
class _AppointmentCard extends StatelessWidget {
  const _AppointmentCard({required this.c, required this.appt,
      this.compact = false});
  final NurseDashboardController c;
  final Map<String, dynamic> appt;
  final bool compact;

  static Color statusColor(String s) {
    switch (s.toLowerCase()) {
      case 'confirmed': return const Color(0xFF22C55E);
      case 'completed': return const Color(0xFF3B82F6);
      case 'cancelled': return const Color(0xFFEF4444);
      case 'pending':   return const Color(0xFFF59E0B);
      default:          return _textSec;
    }
  }

  static bool _isPast(Map<String, dynamic> appt) {
    final today = DateTime.now();
    final todayStr = '${today.year}-'
        '${today.month.toString().padLeft(2,'0')}-'
        '${today.day.toString().padLeft(2,'0')}';
    return (appt['date']??'').toString().compareTo(todayStr) < 0;
  }

  @override
  Widget build(BuildContext context) {
    final status    = (appt['status']          ?? 'pending').toString();
    final type      = (appt['appointmentType'] ?? '').toString();
    final apptId    = (appt['appointmentId']   ?? '').toString();
    final payStatus = (appt['paymentStatus']   ?? '').toString();
    final tokenNum  = (appt['tokenNumber'] is int ? appt['tokenNumber'] as int : (appt['tokenNumber'] as num?)?.toInt() ?? 0);
    final isPast    = _isPast(appt);

    return Opacity(
      opacity: isPast ? 0.65 : 1.0,
      child: Container(
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _border),
          boxShadow: isPast ? [] : [
            BoxShadow(color: statusColor(status).withOpacity(0.06),
                blurRadius: 10, offset: const Offset(0, 2)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: Stack(children: [
            Positioned(left: 0, top: 0, bottom: 0,
                child: Container(width: 3,
                    color: statusColor(status))),
            Padding(
              padding: const EdgeInsets.fromLTRB(19,16,16,16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(children: [
                    Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(
                        color: _teal.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: _teal.withOpacity(0.2)),
                      ),
                      child: const Icon(Icons.person_rounded,
                          color: _teal, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(appt['patientName'] ?? 'Unknown',
                            style: const TextStyle(fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: _textPrimary)),
                        Text(appt['patientEmail'] ?? '',
                            style: const TextStyle(
                                fontSize: 11, color: _textSec),
                            overflow: TextOverflow.ellipsis),
                      ],
                    )),
                    _StatusBadge(
                      label: status[0].toUpperCase() +
                          status.substring(1),
                      color: statusColor(status),
                    ),
                  ]),
                  const SizedBox(height: 10),
                  Wrap(spacing: 8, runSpacing: 6, children: [
                    if (tokenNum > 0)
                      _InfoChip(
                          Icons.confirmation_number_rounded,
                          'Token #$tokenNum',
                          _teal),
                    _InfoChip(Icons.schedule_rounded,
                        appt['date'] ?? '', _teal),
                    _InfoChip(Icons.local_hospital_outlined,
                        appt['hospitalName'] ?? 'N/A',
                        const Color(0xFFF59E0B)),
                    if (type.isNotEmpty)
                      _InfoChip(Icons.category_outlined, type,
                          const Color(0xFFEC4899)),
                    if ((appt['notes']??'').toString().isNotEmpty)
                      _InfoChip(Icons.notes_rounded,
                          appt['notes'].toString(),
                          const Color(0xFF6B7280)),
                  ]),
                  if (payStatus.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _PaymentRow(
                      payStatus: payStatus,
                      amtPaid: appt['amountPaid'],
                      remaining: appt['remainingAmount'],
                      totalFee: appt['consultationFee'],
                    ),
                  ],
                  if (!compact) ...[
                    const SizedBox(height: 12),
                    Divider(height: 1, color: _border),
                    const SizedBox(height: 10),
                    _ReportSection(c: c, appt: appt,
                        appointmentId: apptId),
                  ],
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// PAYMENT ROW / REPORT SECTION / ATOMS  (unchanged)
// ══════════════════════════════════════════════════════════════
class _PaymentRow extends StatelessWidget {
  const _PaymentRow({required this.payStatus, required this.amtPaid,
      required this.remaining, required this.totalFee});
  final String payStatus;
  final dynamic amtPaid, remaining, totalFee;

  static Color _c(String s) {
    switch (s.toLowerCase()) {
      case 'paid':      return const Color(0xFF22C55E);
      case 'half_paid': return const Color(0xFFF59E0B);
      case 'unpaid':    return const Color(0xFFEF4444);
      default:          return _textSec;
    }
  }
  static String _label(String s) {
    switch (s.toLowerCase()) {
      case 'paid':      return 'Paid';
      case 'half_paid': return 'Half Paid';
      case 'unpaid':    return 'Unpaid';
      default:          return s;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _c(payStatus);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal:10, vertical:7),
      decoration: BoxDecoration(
        color: color.withOpacity(0.06),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.15)),
      ),
      child: Row(children: [
        Icon(Icons.payments_outlined, size:13, color:color),
        const SizedBox(width:6),
        _StatusBadge(label:_label(payStatus), color:color),
        const Spacer(),
        if (amtPaid != null)
          Text('Paid: ₹$amtPaid', style: TextStyle(fontSize:11,
              color:color, fontWeight:FontWeight.w600)),
        if (remaining != null && remaining != 0) ...[
          const SizedBox(width:8),
          Text('Due: ₹$remaining', style: const TextStyle(
              fontSize:11, color:Color(0xFFEF4444),
              fontWeight:FontWeight.w500)),
        ],
        if (totalFee != null) ...[
          const SizedBox(width:6),
          Text('/ ₹$totalFee', style: const TextStyle(
              fontSize:11, color:_textSec)),
        ],
      ]),
    );
  }
}

class _ReportSection extends StatelessWidget {
  const _ReportSection({required this.c, required this.appt,
      required this.appointmentId});
  final NurseDashboardController c;
  final Map<String, dynamic> appt;
  final String appointmentId;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<NurseDashboardController>(
      id: kIdReport(appointmentId),
      builder: (c) {
        final reports   = c.uploadedReports[appointmentId] ?? [];
        final uploading = c.isUploadingReport;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
              Text('Reports (${reports.length})',
                  style: const TextStyle(fontSize:12,
                      fontWeight:FontWeight.w600, color:_textSec)),
              uploading
                  ? const SizedBox(width:20, height:20,
                      child:CircularProgressIndicator(
                          strokeWidth:2, color:_teal))
                  : TextButton.icon(
                      onPressed: () => c.uploadReport(appt),
                      icon: const Icon(
                          Icons.upload_file_rounded, size:15),
                      label: const Text('Upload'),
                      style: TextButton.styleFrom(
                        foregroundColor: _teal,
                        padding: const EdgeInsets.symmetric(
                            horizontal:12, vertical:6),
                        textStyle: const TextStyle(fontSize:12,
                            fontWeight:FontWeight.w600),
                        backgroundColor: _teal.withOpacity(0.08),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
            ]),
            if (reports.isNotEmpty) ...[
              const SizedBox(height:8),
              ...reports.map((r) => _ReportTile(report:r)),
            ],
          ],
        );
      },
    );
  }
}

class _ReportTile extends StatelessWidget {
  const _ReportTile({required this.report});
  final Map<String, dynamic> report;

  @override
  Widget build(BuildContext context) {
    final ext = (report['fileType']??'').toString().toLowerCase();
    final IconData icon;
    final Color color;
    if (ext=='pdf') {
      icon=Icons.picture_as_pdf_rounded; color=const Color(0xFFEF4444);
    } else if (['jpg','jpeg','png'].contains(ext)) {
      icon=Icons.image_rounded; color=const Color(0xFF3B82F6);
    } else {
      icon=Icons.insert_drive_file_rounded; color=_teal;
    }
    return Container(
      margin: const EdgeInsets.only(top:6),
      padding: const EdgeInsets.symmetric(horizontal:12, vertical:8),
      decoration: BoxDecoration(color:_bg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color:_border)),
      child: Row(children: [
        Icon(icon, color:color, size:17),
        const SizedBox(width:8),
        Expanded(child: Text(report['fileName']??'Report',
            style: const TextStyle(fontSize:12, color:_textPrimary),
            overflow: TextOverflow.ellipsis)),
        const SizedBox(width:8),
        Row(mainAxisSize:MainAxisSize.min, children: [
          _Badge('Doctor', const Color(0xFF3B82F6)),
          const SizedBox(width:4),
          _Badge('Patient', const Color(0xFF22C55E)),
        ]),
      ]),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip(this.icon, this.label, this.color);
  final IconData icon; final String label; final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal:8, vertical:4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(mainAxisSize:MainAxisSize.min, children: [
        Icon(icon, size:11, color:color),
        const SizedBox(width:4),
        Text(label, style:TextStyle(fontSize:11,
            fontWeight:FontWeight.w500, color:color)),
      ]),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.color});
  final String label; final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal:10, vertical:4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Text(label, style:TextStyle(fontSize:11,
          fontWeight:FontWeight.w600, color:color)),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.label, this.color);
  final String label; final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal:6, vertical:2),
      decoration: BoxDecoration(color: color.withOpacity(0.10),
          borderRadius: BorderRadius.circular(4)),
      child: Text(label, style:TextStyle(fontSize:9,
          fontWeight:FontWeight.w700, color:color)),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.msg});
  final String msg;

  @override
  Widget build(BuildContext context) {
    return Center(child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.inbox_rounded, size:60, color:_border),
        const SizedBox(height:12),
        Text(msg, style:const TextStyle(fontSize:14, color:_textSec),
            textAlign:TextAlign.center),
      ],
    ));
  }
}