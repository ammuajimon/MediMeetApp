import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:medimeet_app/viewmodels/doctor_schedule_controller.dart';

class DoctorFullScheduleScreen extends StatelessWidget {
  DoctorFullScheduleScreen({Key? key}) : super(key: key);

  final DoctorFullScheduleController controller =
      Get.put(DoctorFullScheduleController());

  // ── Light-theme palette ───────────────────────────────────────
  static const Color _bg          = Color(0xFFF8FAFC);
  static const Color _surface     = Color(0xFFFFFFFF);
  static const Color _teal        = Color(0xFF0EA5A0);
  static const Color _border      = Color(0xFFE2E8F0);
  static const Color _textPrimary = Color(0xFF1E293B);
  static const Color _textSec     = Color(0xFF64748B);
  static const Color _textMuted   = Color(0xFF94A3B8);

  @override
  Widget build(BuildContext context) {
    final size     = MediaQuery.of(context).size;
    final isTablet = size.width > 600;

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildFilterChips(),
            Expanded(child: _buildAppointmentsList(isTablet)),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────
  // HEADER
  // ─────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      color: _surface,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: _textPrimary, size: 20),
                onPressed: () => Get.back(),
              ),
              const SizedBox(width: 4),
              Row(children: [
                Container(
                  width: 4,
                  height: 20,
                  decoration: BoxDecoration(
                      color: _teal,
                      borderRadius: BorderRadius.circular(2)),
                ),
                const SizedBox(width: 10),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Full Schedule',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: _textPrimary)),
                    Text('All your appointments',
                        style: TextStyle(fontSize: 12, color: _textSec)),
                  ],
                ),
              ]),
              const Spacer(),
              Obx(() => _iconBtn(
                    controller.sortDescending.value
                        ? Icons.arrow_downward_rounded
                        : Icons.arrow_upward_rounded,
                    controller.toggleSort,
                  )),
              const SizedBox(width: 6),
              _iconBtn(Icons.refresh_rounded, controller.loadAllAppointments),
            ],
          ),
          const SizedBox(height: 4),
          Divider(height: 1, color: _border),
        ],
      ),
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _border),
        ),
        child: Icon(icon, size: 18, color: _textSec),
      ),
    );
  }

  // ─────────────────────────────────────────────────────
  // FILTER CHIPS
  // ─────────────────────────────────────────────────────
  Widget _buildFilterChips() {
    return Container(
      color: _surface,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Filter by:',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: _textMuted,
                  letterSpacing: 1)),
          const SizedBox(height: 10),
          Obx(() => SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    'All', 'Today', 'Upcoming', 'Past', 'Pending', 'Completed'
                  ].map((f) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _filterChip(
                          f,
                          controller.selectedFilter.value == f,
                          () => controller.setFilter(f),
                        ),
                      )).toList(),
                ),
              )),
        ],
      ),
    );
  }

  Widget _filterChip(String label, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? _teal : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? _teal : _border,
            width: isSelected ? 1.5 : 1,
          ),
          boxShadow: isSelected
              ? [BoxShadow(
                  color: _teal.withOpacity(0.20),
                  blurRadius: 8,
                  offset: const Offset(0, 2))]
              : [],
        ),
        child: Text(label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : _textSec,
            )),
      ),
    );
  }

  // ─────────────────────────────────────────────────────
  // APPOINTMENTS LIST
  // ─────────────────────────────────────────────────────
  Widget _buildAppointmentsList(bool isTablet) {
    return Obx(() {
      if (controller.isLoading.value) {
        return const Center(child: CircularProgressIndicator(color: _teal));
      }

      if (controller.filteredAppointments.isEmpty) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(48),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(Icons.calendar_today_outlined,
                      size: 40, color: _textMuted),
                ),
                const SizedBox(height: 16),
                Obx(() => Text(
                      'No ${controller.selectedFilter.value.toLowerCase()} appointments',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: _textPrimary))),
                const SizedBox(height: 6),
                const Text('Try selecting a different filter',
                    style: TextStyle(fontSize: 13, color: _textSec)),
              ],
            ),
          ),
        );
      }

      final grouped = controller.groupedAppointments;

      return RefreshIndicator(
        onRefresh: controller.loadAllAppointments,
        color: _teal,
        backgroundColor: _surface,
        child: ListView.builder(
          padding: EdgeInsets.symmetric(
            horizontal: isTablet ? 24 : 16,
            vertical: 16,
          ),
          itemCount: grouped.length,
          itemBuilder: (context, index) {
            final dateKey      = grouped.keys.elementAt(index);
            final appointments = grouped[dateKey]!;
            return _buildDateSection(dateKey, appointments);
          },
        ),
      );
    });
  }

  // ─────────────────────────────────────────────────────
  // DATE SECTION HEADER
  // ─────────────────────────────────────────────────────
  Widget _buildDateSection(
      String dateKey, List<Map<String, dynamic>> appointments) {
    final date       = DateTime.parse(dateKey);
    final now        = DateTime.now();
    final isToday    = _isSameDay(date, now);
    final isTomorrow = _isSameDay(date, now.add(const Duration(days: 1)));

    String label;
    if (isToday) {
      label = 'Today';
    } else if (isTomorrow) {
      label = 'Tomorrow';
    } else {
      label = DateFormat('EEEE, MMM dd, yyyy').format(date);
    }

    final Color badgeColor = isToday
        ? const Color(0xFF22C55E)
        : isTomorrow
            ? _teal
            : _textSec;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 12, top: 4),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: badgeColor.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: badgeColor.withOpacity(0.25)),
                ),
                child: Text(label,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: badgeColor)),
              ),
              const SizedBox(width: 10),
              Text(
                '${appointments.length} appointment${appointments.length == 1 ? '' : 's'}',
                style: const TextStyle(fontSize: 12, color: _textMuted),
              ),
            ],
          ),
        ),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: appointments.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (_, i) => _buildAppointmentCard(appointments[i]),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  // ─────────────────────────────────────────────────────
  // APPOINTMENT CARD  —  light theme + left accent bar
  // ─────────────────────────────────────────────────────
  Widget _buildAppointmentCard(Map<String, dynamic> apt) {
    final status = (apt['status'] as String? ?? 'pending').toLowerCase();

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
        statusColor = const Color(0xFF3B82F6);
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

    final isCompleted = status == 'completed';
    final isCancelled = status == 'cancelled';

    return Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 3)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: Stack(
          children: [
            // Left accent bar
            Positioned(
              left: 0, top: 0, bottom: 0,
              child: Container(width: 3, color: statusColor),
            ),

            // Card content
            Padding(
              padding: const EdgeInsets.fromLTRB(19, 16, 16, 16),
              child: Column(
                children: [

                  // Top row
                  Row(
                    children: [
                      // Time badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: _teal.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: _teal.withOpacity(0.2)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.access_time_rounded,
                                size: 12, color: _teal),
                            const SizedBox(width: 5),
                            Text(apt['time'] ?? '--:--',
                                style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: _teal)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Patient info
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(apt['patientName'] ?? 'Unknown Patient',
                                style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: _textPrimary)),
                            const SizedBox(height: 2),
                            Text(apt['type'] ?? 'General',
                                style: const TextStyle(
                                    fontSize: 12, color: _textSec)),
                          ],
                        ),
                      ),

                      // Status badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                              color: statusColor.withOpacity(0.20)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(statusIcon,
                                size: 12, color: statusColor),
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

                  // Notes preview
                  if ((apt['notes'] ?? '').isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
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

                  // Action buttons
                  if (!isCompleted && !isCancelled) ...[
                    const SizedBox(height: 12),
                    Divider(height: 1, color: _border),
                    const SizedBox(height: 10),
                    Row(
                      children: [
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
                              padding: const EdgeInsets.symmetric(
                                  vertical: 8),
                              textStyle:
                                  const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (status == 'pending')
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () =>
                                  controller.confirmAppointment(apt['id']),
                              icon: const Icon(Icons.verified_rounded,
                                  size: 14),
                              label: const Text('Confirm'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    const Color(0xFF3B82F6),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                    vertical: 8),
                                elevation: 0,
                                textStyle:
                                    const TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                        if (status == 'confirmed' ||
                            status == 'approved')
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () =>
                                  controller.markAsCompleted(apt['id']),
                              icon: const Icon(Icons.check_rounded,
                                  size: 14),
                              label: const Text('Complete'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    const Color(0xFF22C55E),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                    vertical: 8),
                                elevation: 0,
                                textStyle:
                                    const TextStyle(fontSize: 12),
                              ),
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
}