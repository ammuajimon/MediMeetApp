import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:medimeet_app/services/token_services.dart';
import 'package:medimeet_app/viewmodels/tracking_booking_controller.dart';

// ── Brand colors ──────────────────────────────────────────────
const Color _tbBg          = Color(0xFFF4F6F9);
const Color _tbCard        = Color(0xFFFFFFFF);
const Color _tbTeal        = Color(0xFF0EA5A0);
const Color _tbBorder      = Color(0xFFE2E8F0);
const Color _tbTextPrimary = Color(0xFF0F172A);
const Color _tbTextSec     = Color(0xFF64748B);
const Color _tbPurple      = Color(0xFF8B5CF6); // referral accent

// ══════════════════════════════════════════════════════════════
// TRACK BOOKING SCREEN
// ══════════════════════════════════════════════════════════════
class TrackBookingScreen extends StatelessWidget {
  TrackBookingScreen({Key? key}) : super(key: key);

  final TrackBookingController controller = Get.put(TrackBookingController());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _tbBg,
      appBar: AppBar(
        backgroundColor: _tbCard,
        elevation: 0,
        surfaceTintColor: _tbCard,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: _tbTextPrimary),
          onPressed: () => Get.back(),
        ),
        title: Row(children: [
          Container(
              width: 4,
              height: 18,
              decoration: BoxDecoration(
                  color: _tbTeal,
                  borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 8),
          const Text('Track Bookings',
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  color: _tbTextPrimary)),
        ]),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: _tbBorder),
        ),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(
              child: CircularProgressIndicator(color: _tbTeal));
        }
        if (controller.bookings.isEmpty) {
          return _emptyState();
        }
        return RefreshIndicator(
          onRefresh: controller.refresh,
          color: _tbTeal,
          backgroundColor: _tbCard,
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: controller.bookings.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final b = controller.bookings[index];
              return _BookingCard(booking: b, controller: controller);
            },
          ),
        );
      }),
    );
  }

  Widget _emptyState() {
    return Center(
      child:
          Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.confirmation_number_outlined,
            size: 64, color: _tbBorder),
        const SizedBox(height: 16),
        const Text('No bookings found',
            style: TextStyle(fontSize: 16, color: _tbTextSec)),
        const SizedBox(height: 6),
        const Text('Your appointments will appear here',
            style:
                TextStyle(fontSize: 13, color: Color(0xFFADB5C2))),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// BOOKING CARD
// ══════════════════════════════════════════════════════════════
class _BookingCard extends StatelessWidget {
  final Map<String, dynamic>   booking;
  final TrackBookingController controller;

  const _BookingCard(
      {required this.booking, required this.controller});

  bool get _isToday {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    return (booking['date'] as String) == today;
  }

  bool get _isActive {
    final s = (booking['status'] as String? ?? '').toLowerCase();
    return s != 'cancelled' && s != 'completed';
  }

  bool get _isReferral => booking['isReferral'] == true;

  @override
  Widget build(BuildContext context) {
    final statusC     = controller.statusColour(booking['status']);
    final payC        = controller.paymentColour(booking['paymentStatus']);
    final statusLabel = _capitalize(booking['status']);
    final tokenNumber = _safeInt(booking['tokenNumber']);

    String dateLabel = booking['date'];
    try {
      final dt = DateTime.parse(booking['date']);
      dateLabel = DateFormat('MMM d, yyyy').format(dt);
    } catch (_) {}

    if (_isToday && _isActive) {
      controller.subscribeToCounter(
          booking['id'], booking['doctorId'], booking['date']);
    }

    return GestureDetector(
      onTap: () => Get.to(() => BookingDetailScreen(
          booking: booking, controller: controller)),
      child: Container(
        decoration: BoxDecoration(
          color: _tbCard,
          borderRadius: BorderRadius.circular(14),
          // Referral appointments get a purple left-accent border
          border: _isReferral
              ? Border.all(color: _tbPurple.withOpacity(0.3), width: 1.5)
              : Border.all(color: _tbBorder),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 2))
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: Stack(
            children: [
              // Left accent stripe — purple for referral, status color otherwise
              Positioned(
                left: 0, top: 0, bottom: 0,
                child: Container(
                    width: 3,
                    color: _isReferral ? _tbPurple : statusC.fg),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(19, 16, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Doctor row ────────────────────────────
                    Row(children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: _isReferral
                              ? _tbPurple.withOpacity(0.10)
                              : _tbTeal.withOpacity(0.10),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: _isReferral
                                  ? _tbPurple.withOpacity(0.2)
                                  : _tbTeal.withOpacity(0.2)),
                        ),
                        child: Icon(Icons.person_rounded,
                            color:
                                _isReferral ? _tbPurple : _tbTeal,
                            size: 26),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                          child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Expanded(
                              child: Text(booking['doctorName'],
                                  style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: _tbTextPrimary)),
                            ),
                            // Referral badge
                            if (_isReferral)
                              Container(
                                margin: const EdgeInsets.only(left: 6),
                                padding:
                                    const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 3),
                                decoration: BoxDecoration(
                                  color: _tbPurple.withOpacity(0.10),
                                  borderRadius:
                                      BorderRadius.circular(6),
                                  border: Border.all(
                                      color: _tbPurple
                                          .withOpacity(0.3)),
                                ),
                                child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.swap_horiz_rounded,
                                          size: 10,
                                          color: _tbPurple),
                                      SizedBox(width: 3),
                                      Text('Referral',
                                          style: TextStyle(
                                              fontSize: 9,
                                              fontWeight:
                                                  FontWeight.w700,
                                              color: _tbPurple)),
                                    ]),
                              ),
                          ]),
                          Text(booking['specialization'],
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: _tbTextSec)),
                        ],
                      )),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                            color: statusC.bg,
                            borderRadius:
                                BorderRadius.circular(8)),
                        child: Text(statusLabel,
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: statusC.fg)),
                      ),
                    ]),

                    const SizedBox(height: 12),
                    Divider(height: 1, color: _tbBorder),
                    const SizedBox(height: 12),

                    // ── Token + date row ──────────────────────
                    Row(children: [
                      _tokenBadge(tokenNumber,
                          requeued: booking['requeued'] == true,
                          pending: tokenNumber == 0),
                      const SizedBox(width: 14),
                      _infoChip(
                          Icons.calendar_today_rounded, dateLabel),
                    ]),

                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        _infoChip(Icons.local_hospital_rounded,
                            booking['appointmentType']),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                              color: payC.bg,
                              borderRadius:
                                  BorderRadius.circular(6)),
                          child: Text(
                              controller.paymentLabel(
                                  booking['paymentStatus']),
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: payC.fg)),
                        ),
                      ],
                    ),

                    // ── REFERRAL MINI BANNER (card level) ─────
                    if (_isReferral) ...[
                      const SizedBox(height: 10),
                      _ReferralMiniBanner(booking: booking),
                    ],

                    // ── LIVE TOKEN PANEL (today only) ─────────
                    if (_isToday && _isActive) ...[
                      const SizedBox(height: 12),
                      _LiveTokenPanel(
                        booking:    booking,
                        controller: controller,
                      ),
                    ],

                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: const [
                        Text('View Details',
                            style: TextStyle(
                                fontSize: 12,
                                color: _tbTeal,
                                fontWeight: FontWeight.w600)),
                        SizedBox(width: 4),
                        Icon(Icons.arrow_forward_ios_rounded,
                            size: 11, color: _tbTeal),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tokenBadge(int token,
      {bool requeued = false, bool pending = false}) {
    final Color color = pending
        ? const Color(0xFFF59E0B)
        : requeued
            ? const Color(0xFF8B5CF6)
            : _tbTeal;
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(
          pending
              ? Icons.hourglass_top_rounded
              : Icons.confirmation_number_rounded,
          size: 13,
          color: color,
        ),
        const SizedBox(width: 5),
        Text(
          pending ? 'Token Pending' : 'Token #$token',
          style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: color),
        ),
        if (requeued) ...[
          const SizedBox(width: 4),
          Text('(re-queued)',
              style: TextStyle(fontSize: 10, color: color)),
        ],
      ]),
    );
  }

  Widget _infoChip(IconData icon, String label) {
    return Row(children: [
      Icon(icon, size: 13, color: _tbTextSec),
      const SizedBox(width: 4),
      Text(label,
          style: const TextStyle(fontSize: 12, color: _tbTextSec)),
    ]);
  }

  String _capitalize(String s) {
    if (s.isEmpty) return 'Pending';
    return s[0].toUpperCase() + s.substring(1);
  }
}

// ══════════════════════════════════════════════════════════════
// REFERRAL MINI BANNER  (shown inside booking card)
// ══════════════════════════════════════════════════════════════
class _ReferralMiniBanner extends StatelessWidget {
  final Map<String, dynamic> booking;
  const _ReferralMiniBanner({required this.booking});

  @override
  Widget build(BuildContext context) {
    final fromDoctor   = booking['referringDoctorName']   as String? ?? '';
    final fromHospital = booking['referringHospitalName'] as String? ?? '';
    final reason       = booking['referralReason']        as String? ?? '';

    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: _tbPurple.withOpacity(0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _tbPurple.withOpacity(0.25)),
      ),
      child: Row(children: [
        const Icon(Icons.swap_horiz_rounded,
            size: 15, color: _tbPurple),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (fromDoctor.isNotEmpty)
                Text(
                  'Referred by Dr. $fromDoctor'
                  '${fromHospital.isNotEmpty ? ' · $fromHospital' : ''}',
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: _tbPurple),
                  overflow: TextOverflow.ellipsis,
                ),
              if (reason.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(reason,
                    style: const TextStyle(
                        fontSize: 10, color: _tbPurple),
                    overflow: TextOverflow.ellipsis),
              ],
            ],
          ),
        ),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// REFERRAL INFO CARD  (full card shown in detail screen)
// ══════════════════════════════════════════════════════════════
class _ReferralInfoCard extends StatelessWidget {
  final Map<String, dynamic> booking;
  const _ReferralInfoCard({required this.booking});

  @override
  Widget build(BuildContext context) {
    final fromDoctor   = booking['referringDoctorName']   as String? ?? '';
    final fromHospital = booking['referringHospitalName'] as String? ?? '';
    final reason       = booking['referralReason']        as String? ?? '';
    final referredAt   = booking['referredAt']            as String? ?? '';
    final toHospital   = booking['hospitalName']          as String? ?? '';
    final toDoctor     = booking['doctorName']            as String? ?? '';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _tbPurple.withOpacity(0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _tbPurple.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(
              color: _tbPurple.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, 3))
        ],
      ),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
        // Header
        Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _tbPurple.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.swap_horiz_rounded,
                color: _tbPurple, size: 18),
          ),
          const SizedBox(width: 10),
          const Text('Referral Information',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: _tbPurple)),
          const Spacer(),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: _tbPurple.withOpacity(0.10),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text('Referral',
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: _tbPurple)),
          ),
        ]),
        const SizedBox(height: 14),
        const Divider(height: 1, color: Color(0xFFE2E8F0)),
        const SizedBox(height: 14),

        // Referred from
        _referralRow(Icons.person_rounded, 'Referred by',
            fromDoctor.isNotEmpty
                ? 'Dr. $fromDoctor'
                : 'Unknown'),
        if (fromHospital.isNotEmpty) ...[
          const SizedBox(height: 10),
          _referralRow(Icons.local_hospital_rounded,
              'From Hospital', fromHospital),
        ],

        // Referred to
        const SizedBox(height: 10),
        _referralRow(Icons.medical_services_rounded,
            'Referred to',
            toDoctor.isNotEmpty ? 'Dr. $toDoctor' : '—'),
        const SizedBox(height: 10),
        _referralRow(
            Icons.local_hospital_rounded, 'To Hospital',
            toHospital.isNotEmpty ? toHospital : '—'),

        // Reason
        if (reason.isNotEmpty) ...[
          const SizedBox(height: 10),
          _referralRow(
              Icons.info_outline_rounded, 'Reason', reason),
        ],

        // Date referred
        if (referredAt.isNotEmpty) ...[
          const SizedBox(height: 10),
          _referralRow(Icons.schedule_rounded,
              'Date Referred', referredAt),
        ],

        // Info note
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: _tbPurple.withOpacity(0.07),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Row(children: [
            Icon(Icons.info_rounded, size: 14, color: _tbPurple),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'This appointment was created via referral. '
                'Payment is to be made at the receiving hospital separately.',
                style: TextStyle(
                    fontSize: 11,
                    color: _tbPurple,
                    height: 1.4),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _referralRow(IconData icon, String label, String value) {
    return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
      Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: _tbPurple.withOpacity(0.10),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 15, color: _tbPurple),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 11, color: _tbTextSec)),
          const SizedBox(height: 2),
          Text(value.isEmpty ? '—' : value,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: _tbTextPrimary)),
        ]),
      ),
    ]);
  }
}

// ── Safe int parser ───────────────────────────────────────────
int _safeInt(dynamic v, [int fallback = 0]) {
  if (v == null)   return fallback;
  if (v is int)    return v;
  if (v is double) return v.toInt();
  if (v is String) return int.tryParse(v) ?? fallback;
  return fallback;
}

// ══════════════════════════════════════════════════════════════
// BREAK TIME HELPERS (unchanged)
// ══════════════════════════════════════════════════════════════
int _parseTimeToMinutes(String raw) {
  if (raw.isEmpty) return -1;
  try {
    final s     = raw.trim().toUpperCase();
    final isPm  = s.contains('PM');
    final isAm  = s.contains('AM');
    final clean = s
        .replaceAll('AM', '')
        .replaceAll('PM', '')
        .trim();
    final parts = clean.split(':');
    int h = int.parse(parts[0]);
    int m = parts.length > 1 ? int.parse(parts[1]) : 0;
    if (isPm && h != 12) h += 12;
    if (isAm && h == 12) h = 0;
    return h * 60 + m;
  } catch (_) {
    return -1;
  }
}

bool _isDoctorOnBreak(String breakFrom, String breakTo) {
  if (breakFrom.isEmpty || breakTo.isEmpty) return false;
  final now     = TimeOfDay.now();
  final nowMin  = now.hour * 60 + now.minute;
  final fromMin = _parseTimeToMinutes(breakFrom);
  final toMin   = _parseTimeToMinutes(breakTo);
  if (fromMin < 0 || toMin < 0) return false;
  return nowMin >= fromMin && nowMin < toMin;
}

String _formatBreakRange(String breakFrom, String breakTo) {
  String _fmt(String raw) {
    final min = _parseTimeToMinutes(raw);
    if (min < 0) return raw;
    final h      = min ~/ 60;
    final m      = min % 60;
    final suffix = h >= 12 ? 'PM' : 'AM';
    final hour12 = h > 12 ? h - 12 : (h == 0 ? 12 : h);
    return '$hour12:${m.toString().padLeft(2, '0')} $suffix';
  }
  return '${_fmt(breakFrom)} – ${_fmt(breakTo)}';
}

// ══════════════════════════════════════════════════════════════
// LIVE TOKEN PANEL (unchanged from original)
// ══════════════════════════════════════════════════════════════
class _LiveTokenPanel extends StatelessWidget {
  final Map<String, dynamic>   booking;
  final TrackBookingController controller;

  const _LiveTokenPanel(
      {required this.booking, required this.controller});

  @override
  Widget build(BuildContext context) {
    final appointmentId = booking['id']          as String;
    final doctorId      = booking['doctorId']    as String;
    final date          = booking['date']        as String;
    final myToken       = _safeInt(booking['tokenNumber']);
    final tokenStatus   = booking['tokenStatus'] as String? ?? 'waiting';
    final breakFrom     = (booking['breakFrom']  as String? ?? '');
    final breakTo       = (booking['breakTo']    as String? ?? '');

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: TokenService.instance.counterStream(doctorId, date),
      builder: (context, snap) {
        int  currentToken    = 0;
        int  lastIssuedToken = 0;
        int  avgMin          = 10;

        bool   isOnBreak        = false;
        bool   isEmergency      = false;
        String breakStartedAt   = '';
        String emergencyStartAt = '';

        if (snap.hasData && snap.data!.exists) {
          final d = snap.data!.data()!;
          currentToken     = _safeInt(d['currentToken']);
          lastIssuedToken  = _safeInt(d['lastIssuedToken']);
          avgMin           = _safeInt(d['avgMinutesPerToken'], 10);
          isOnBreak        = d['isOnBreak']   == true;
          isEmergency      = d['isEmergency'] == true;
          breakStartedAt   = (d['breakStartedAt']     ?? '').toString();
          emergencyStartAt = (d['emergencyStartedAt'] ?? '').toString();
        }

        if (myToken == 0) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B).withOpacity(0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: const Color(0xFFF59E0B).withOpacity(0.3)),
            ),
            child: Row(children: [
              const Icon(Icons.hourglass_top_rounded,
                  size: 16, color: Color(0xFFF59E0B)),
              const SizedBox(width: 10),
              Expanded(
                  child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Token Not Yet Assigned',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFF59E0B))),
                  const SizedBox(height: 3),
                  Text(
                    currentToken > 0
                        ? 'Queue active — currently serving #$currentToken. '
                          'Your token will be assigned when confirmed.'
                        : 'Your appointment is pending confirmation. '
                          'Token will be assigned soon.',
                    style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFFF59E0B),
                        height: 1.4),
                  ),
                ],
              )),
            ]),
          );
        }

        final isMissed  = myToken <= currentToken &&
            currentToken > 0 &&
            tokenStatus == 'waiting';
        final isNext    = myToken - currentToken == 1;
        final isCalled  = tokenStatus == 'called';
        final waitAhead = (myToken - currentToken).clamp(0, 999);
        final waitMin   = TokenService.instance.estimatedWaitMinutes(
            myToken: myToken,
            currentToken: currentToken,
            avgMinutesPerToken: avgMin);

        final statusMsg = isCalled
            ? '🔔 Your token is being called!'
            : TokenService.statusLabel(
                tokenStatus, myToken, currentToken);
        final statusColor = isCalled
            ? const Color(0xFF0EA5A0)
            : TokenService.statusColor(
                tokenStatus, myToken, currentToken);

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isMissed
                ? const Color(0xFFEF4444).withOpacity(0.05)
                : isCalled
                    ? const Color(0xFF0EA5A0).withOpacity(0.06)
                    : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isMissed
                  ? const Color(0xFFEF4444).withOpacity(0.3)
                  : isCalled
                      ? const Color(0xFF0EA5A0).withOpacity(0.4)
                      : const Color(0xFFE2E8F0),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(
                  isCalled
                      ? Icons.campaign_rounded
                      : isMissed
                          ? Icons.warning_amber_rounded
                          : Icons.live_tv_rounded,
                  size: 14,
                  color: statusColor,
                ),
                const SizedBox(width: 6),
                Text('Live Queue',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: statusColor)),
                const Spacer(),
                if (!isMissed) _PulseDot(color: statusColor),
              ]),
              const SizedBox(height: 12),

              Row(children: [
                Expanded(
                  flex: 2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        vertical: 12, horizontal: 10),
                    decoration: BoxDecoration(
                      color: currentToken == 0
                          ? const Color(0xFFE2E8F0)
                          : const Color(0xFF10B981).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: currentToken == 0
                            ? const Color(0xFFCBD5E1)
                            : const Color(0xFF10B981)
                                .withOpacity(0.35),
                      ),
                    ),
                    child: Column(children: [
                      Row(
                          mainAxisAlignment:
                              MainAxisAlignment.center,
                          children: [
                        Icon(Icons.medical_services_rounded,
                            size: 11,
                            color: currentToken == 0
                                ? _tbTextSec
                                : const Color(0xFF10B981)),
                        const SizedBox(width: 4),
                        Text('Now Serving',
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: currentToken == 0
                                    ? _tbTextSec
                                    : const Color(0xFF10B981))),
                      ]),
                      const SizedBox(height: 4),
                      Text(
                        currentToken == 0
                            ? 'Not started'
                            : '#$currentToken',
                        style: TextStyle(
                            fontSize: currentToken == 0 ? 13 : 28,
                            fontWeight: FontWeight.w900,
                            color: currentToken == 0
                                ? _tbTextSec
                                : const Color(0xFF10B981),
                            letterSpacing: -1),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: Column(children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          vertical: 8, horizontal: 10),
                      decoration: BoxDecoration(
                        color: isMissed
                            ? const Color(0xFFEF4444)
                                .withOpacity(0.10)
                            : isCalled
                                ? _tbTeal.withOpacity(0.10)
                                : const Color(0xFF0F172A)
                                    .withOpacity(0.05),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isMissed
                              ? const Color(0xFFEF4444)
                                  .withOpacity(0.3)
                              : isCalled
                                  ? _tbTeal.withOpacity(0.35)
                                  : const Color(0xFFCBD5E1),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Your Token',
                              style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: isMissed
                                      ? const Color(0xFFEF4444)
                                      : isCalled
                                          ? _tbTeal
                                          : _tbTextSec)),
                          Text('#$myToken',
                              style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: isMissed
                                      ? const Color(0xFFEF4444)
                                      : isCalled
                                          ? _tbTeal
                                          : _tbTextPrimary,
                                  letterSpacing: -1)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          vertical: 8, horizontal: 10),
                      decoration: BoxDecoration(
                        color: isMissed
                            ? const Color(0xFFEF4444)
                                .withOpacity(0.06)
                            : isNext
                                ? const Color(0xFFF59E0B)
                                    .withOpacity(0.08)
                                : const Color(0xFF0F172A)
                                    .withOpacity(0.04),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isMissed
                              ? const Color(0xFFEF4444)
                                  .withOpacity(0.2)
                              : isNext
                                  ? const Color(0xFFF59E0B)
                                      .withOpacity(0.3)
                                  : const Color(0xFFCBD5E1),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            isMissed ? 'Missed by' : 'Ahead of you',
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: isMissed
                                    ? const Color(0xFFEF4444)
                                    : isNext
                                        ? const Color(0xFFF59E0B)
                                        : _tbTextSec),
                          ),
                          Text(
                            isMissed
                                ? '${currentToken - myToken}'
                                : (waitAhead == 0
                                    ? '0'
                                    : '$waitAhead'),
                            style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: isMissed
                                    ? const Color(0xFFEF4444)
                                    : isNext
                                        ? const Color(0xFFF59E0B)
                                        : _tbTextSec,
                                letterSpacing: -1),
                          ),
                        ],
                      ),
                    ),
                  ]),
                ),
              ]),

              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(statusMsg,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: statusColor)),
              ),

              if (!isMissed &&
                  !isCalled &&
                  tokenStatus == 'waiting' &&
                  waitMin > 0) ...[
                const SizedBox(height: 8),
                Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                  const Icon(Icons.schedule_rounded,
                      size: 12, color: _tbTextSec),
                  const SizedBox(width: 4),
                  Text('~$waitMin min estimated wait',
                      style: const TextStyle(
                          fontSize: 11, color: _tbTextSec)),
                ]),
              ],

              if (isEmergency) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color:
                        const Color(0xFFEF4444).withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: const Color(0xFFEF4444)
                            .withOpacity(0.45)),
                  ),
                  child: Row(children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444)
                            .withOpacity(0.15),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: const Icon(Icons.emergency_rounded,
                          size: 22,
                          color: Color(0xFFEF4444)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '🚨  Doctor Away for Emergency',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFEF4444)),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          emergencyStartAt.isNotEmpty
                              ? 'Emergency since $emergencyStartAt. '
                                'Consultation is paused. Please wait.'
                              : 'Consultation is temporarily paused. '
                                'Please wait for the doctor to return.',
                          style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFFEF4444),
                              height: 1.5),
                        ),
                      ],
                    )),
                  ]),
                ),
              ],

              if (isOnBreak) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color:
                        const Color(0xFFF59E0B).withOpacity(0.10),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: const Color(0xFFF59E0B)
                            .withOpacity(0.45)),
                  ),
                  child: Row(children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B)
                            .withOpacity(0.18),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: const Icon(
                          Icons.free_breakfast_rounded,
                          size: 22,
                          color: Color(0xFFF59E0B)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '☕  Doctor is on a Break',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFF59E0B)),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          breakStartedAt.isNotEmpty
                              ? 'Break started at $breakStartedAt. '
                                'Consultation will resume shortly.'
                              : 'Consultation will resume shortly. '
                                'Please wait.',
                          style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFFF59E0B),
                              height: 1.5),
                        ),
                      ],
                    )),
                  ]),
                ),
              ],

              if (isMissed) ...[
                const SizedBox(height: 12),
                const Divider(
                    height: 1, color: Color(0xFFE2E8F0)),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color:
                        const Color(0xFFEF4444).withOpacity(0.06),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Token #$myToken was called but you weren\'t present. '
                    'You can re-join the queue and get a new token at the end.',
                    style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFFEF4444),
                        height: 1.4),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 40,
                  child: ElevatedButton.icon(
                    onPressed: () => controller.requeueToken(
                      appointmentId: appointmentId,
                      doctorId:      doctorId,
                      date:          date,
                      originalToken: myToken,
                      patientName:
                          booking['patientName'] ?? '',
                    ),
                    icon: const Icon(Icons.refresh_rounded,
                        size: 16),
                    label: const Text('Re-queue as Next',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          const Color(0xFF8B5CF6),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],

              if (isCalled) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _tbTeal.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: _tbTeal.withOpacity(0.35)),
                  ),
                  child: const Column(children: [
                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.center,
                      children: [
                        Icon(Icons.campaign_rounded,
                            size: 18, color: _tbTeal),
                        SizedBox(width: 8),
                        Text(
                          'Your token is called!',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: _tbTeal),
                        ),
                      ],
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Please proceed to the consultation room now. '
                      'The nurse will confirm your entry.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 11,
                          color: _tbTeal,
                          height: 1.4),
                    ),
                  ]),
                ),
              ],

              if (isNext && tokenStatus == 'waiting') ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color:
                        const Color(0xFFF59E0B).withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: const Color(0xFFF59E0B)
                            .withOpacity(0.4)),
                  ),
                  child: const Row(
                      mainAxisAlignment:
                          MainAxisAlignment.center,
                      children: [
                    Icon(Icons.directions_run_rounded,
                        size: 18,
                        color: Color(0xFFF59E0B)),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'You are next! '
                        'Please be ready to enter the room.',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFF59E0B)),
                      ),
                    ),
                  ]),
                ),
              ],

              if (tokenStatus == 'serving') ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981)
                        .withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: const Color(0xFF10B981)
                            .withOpacity(0.35)),
                  ),
                  child: const Row(
                      mainAxisAlignment:
                          MainAxisAlignment.center,
                      children: [
                    Icon(Icons.medical_services_rounded,
                        size: 16,
                        color: Color(0xFF10B981)),
                    SizedBox(width: 8),
                    Expanded(
                        child: Text(
                      'You are currently with the doctor. '
                      'The nurse will confirm when done.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF10B981)),
                    )),
                  ]),
                ),
              ],

              if (tokenStatus == 'done') ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981)
                        .withOpacity(0.10),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: const Color(0xFF10B981)
                            .withOpacity(0.4)),
                  ),
                  child: const Column(children: [
                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_circle_rounded,
                            size: 20,
                            color: Color(0xFF10B981)),
                        SizedBox(width: 8),
                        Text(
                          '✅ Consultation Completed!',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF10B981)),
                        ),
                      ],
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Your appointment is done. Thank you for visiting!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFF10B981),
                          height: 1.4),
                    ),
                  ]),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

// ── Pulsing dot ───────────────────────────────────────────────
class _PulseDot extends StatefulWidget {
  final Color color;
  const _PulseDot({required this.color});
  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ac;
  late final Animation<double>   _anim;

  @override
  void initState() {
    super.initState();
    _ac = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.4, end: 1.0).animate(
        CurvedAnimation(parent: _ac, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ac.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _anim,
      child: Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
              color: widget.color, shape: BoxShape.circle)),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// BOOKING DETAIL SCREEN
// ══════════════════════════════════════════════════════════════
class BookingDetailScreen extends StatelessWidget {
  final Map<String, dynamic>   booking;
  final TrackBookingController controller;

  const BookingDetailScreen(
      {Key? key, required this.booking, required this.controller})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final String appointmentId = booking['id'] ?? '';

    return Scaffold(
      backgroundColor: _tbBg,
      appBar: AppBar(
        backgroundColor: _tbCard,
        elevation: 0,
        surfaceTintColor: _tbCard,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: _tbTextPrimary),
          onPressed: () => Get.back(),
        ),
        title: Row(children: [
          Container(
              width: 4,
              height: 18,
              decoration: BoxDecoration(
                  color: _tbTeal,
                  borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 8),
          const Text('Booking Details',
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  color: _tbTextPrimary)),
        ]),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: _tbBorder),
        ),
      ),
      body: Obx(() {
        final liveBooking = controller.bookings.firstWhere(
          (b) => b['id'] == appointmentId,
          orElse: () => booking,
        );

        final statusC     = controller.statusColour(liveBooking['status']);
        final statusLabel = _capitalize(liveBooking['status']);
        final tokenNumber = _safeInt(liveBooking['tokenNumber']);
        final isToday     = liveBooking['date'] ==
            DateFormat('yyyy-MM-dd').format(DateTime.now());
        final isActive    = !['cancelled', 'completed']
            .contains((liveBooking['status'] as String).toLowerCase());
        final isReferral  = liveBooking['isReferral'] == true;

        String dateLabel = liveBooking['date'];
        try {
          dateLabel = DateFormat('MMM d, yyyy')
              .format(DateTime.parse(liveBooking['date']));
        } catch (_) {}

        final double consultationFee =
            (liveBooking['consultationFee'] as double?) ?? 0;
        final double amountPaid =
            (liveBooking['amountPaid'] as double?) ?? 0;
        final double remaining =
            (liveBooking['remainingAmount'] as double?) ?? 0;
        final String paymentStatus =
            liveBooking['paymentStatus'] ?? 'unpaid';
        final String refundStatus =
            liveBooking['refundStatus'] ?? 'none';
        final bool isCancelled =
            (liveBooking['status'] as String? ?? '').toLowerCase() ==
                'cancelled';

        if (isToday && isActive) {
          controller.subscribeToCounter(
              appointmentId,
              liveBooking['doctorId'],
              liveBooking['date']);
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            _statusCard(statusC, statusLabel, dateLabel,
                tokenNumber, liveBooking['requeued'] == true,
                liveBooking),
            const SizedBox(height: 16),

            // ── REFERRAL INFO CARD (referral appointments only) ──
            if (isReferral) ...[
              _ReferralInfoCard(booking: liveBooking),
              const SizedBox(height: 16),
            ],

            // ── Live token panel ──────────────────────────────
            if (isToday && isActive) ...[
              _LiveTokenPanel(
                  booking: liveBooking, controller: controller),
              const SizedBox(height: 16),
            ],

            // ── Doctor break schedule card ────────────────────
            if ((liveBooking['breakFrom'] as String? ?? '')
                .isNotEmpty) ...[
              _breakScheduleCard(
                breakFrom: liveBooking['breakFrom'] as String,
                breakTo:   liveBooking['breakTo']   as String,
              ),
              const SizedBox(height: 16),
            ],

            _trackingTimeline(
                liveBooking['status'], refundStatus),
            const SizedBox(height: 16),

            _sectionCard('Doctor Information', [
              _detailRow(Icons.person_rounded, 'Doctor',
                  liveBooking['doctorName']),
              _detailRow(
                  Icons.medical_services_rounded,
                  'Specialization',
                  liveBooking['specialization']),
              _detailRow(Icons.local_hospital_rounded, 'Hospital',
                  liveBooking['hospitalName']),
              _detailRow(Icons.email_rounded, 'Email',
                  liveBooking['doctorEmail']),
            ]),
            const SizedBox(height: 16),

            _sectionCard('Appointment Information', [
              _detailRow(
                  Icons.confirmation_number_rounded,
                  'Token Number',
                  tokenNumber == 0
                      ? 'Pending assignment'
                      : '#$tokenNumber'),
              if (liveBooking['originalToken'] != null)
                _detailRow(Icons.history_rounded,
                    'Original Token',
                    '#${liveBooking['originalToken']}'),
              _detailRow(Icons.calendar_today_rounded, 'Date',
                  dateLabel),
              _detailRow(Icons.category_rounded, 'Type',
                  liveBooking['appointmentType']),
              if ((liveBooking['notes'] as String).isNotEmpty)
                _detailRow(Icons.notes_rounded, 'Notes',
                    liveBooking['notes']),
              _detailRow(
                  Icons.confirmation_number_rounded,
                  'Booking ID',
                  liveBooking['id']),
              if ((liveBooking['createdAt'] as String).isNotEmpty)
                _detailRow(Icons.schedule_rounded, 'Booked On',
                    liveBooking['createdAt']),
            ]),
            const SizedBox(height: 16),

            _paymentCard(
              controller:        controller,
              consultationFee:   consultationFee,
              amountPaid:        amountPaid,
              remaining:         remaining,
              paymentStatus:     paymentStatus,
              paymentId:         liveBooking['paymentId'],
              paidAt:            liveBooking['paidAt'],
              refundStatus:      refundStatus,
              refundAmount:
                  (liveBooking['refundAmount'] as double?) ?? 0,
              bookingId:         appointmentId,
              isCancelled:       isCancelled,
              tokenStatus:
                  liveBooking['tokenStatus'] ?? 'waiting',
              appointmentStatus:
                  liveBooking['status'] ?? '',
            ),
            const SizedBox(height: 24),
          ]),
        );
      }),
    );
  }

  Widget _statusCard(
    ({Color bg, Color fg}) statusC,
    String statusLabel,
    String dateLabel,
    int    tokenNumber,
    bool   requeued,
    Map<String, dynamic> liveBooking,
  ) {
    final isReferral = liveBooking['isReferral'] == true;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _tbCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: isReferral
                ? _tbPurple.withOpacity(0.3)
                : _tbTeal.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 20,
              offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
        Row(children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: isReferral
                  ? _tbPurple.withOpacity(0.12)
                  : _tbTeal.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: isReferral
                      ? _tbPurple.withOpacity(0.25)
                      : _tbTeal.withOpacity(0.25)),
            ),
            child: Icon(Icons.person_rounded,
                color: isReferral ? _tbPurple : _tbTeal,
                size: 30),
          ),
          const SizedBox(width: 16),
          Expanded(
              child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(liveBooking['doctorName'],
                  style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: _tbTextPrimary)),
              const SizedBox(height: 3),
              Text(liveBooking['specialization'],
                  style: const TextStyle(
                      fontSize: 13, color: _tbTextSec)),
            ],
          )),
          Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: statusC.bg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: statusC.fg.withOpacity(0.3)),
              ),
              child: Text(statusLabel,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: statusC.fg)),
            ),
            if (isReferral) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _tbPurple.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                  Icon(Icons.swap_horiz_rounded,
                      size: 11, color: _tbPurple),
                  SizedBox(width: 4),
                  Text('Referral',
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: _tbPurple)),
                ]),
              ),
            ],
          ]),
        ]),
        const SizedBox(height: 16),
        Divider(height: 1, color: _tbBorder),
        const SizedBox(height: 12),
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: requeued
                  ? const Color(0xFF8B5CF6).withOpacity(0.10)
                  : isReferral
                      ? _tbPurple.withOpacity(0.10)
                      : _tbTeal.withOpacity(0.10),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: requeued
                      ? const Color(0xFF8B5CF6).withOpacity(0.3)
                      : isReferral
                          ? _tbPurple.withOpacity(0.3)
                          : _tbTeal.withOpacity(0.3)),
            ),
            child: Column(children: [
              Text('Token',
                  style: TextStyle(
                      fontSize: 10,
                      color: tokenNumber == 0
                          ? const Color(0xFFF59E0B)
                          : requeued
                              ? const Color(0xFF8B5CF6)
                              : isReferral
                                  ? _tbPurple
                                  : _tbTeal)),
              tokenNumber == 0
                  ? const Icon(Icons.hourglass_top_rounded,
                      size: 28,
                      color: Color(0xFFF59E0B))
                  : Text('#$tokenNumber',
                      style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: requeued
                              ? const Color(0xFF8B5CF6)
                              : isReferral
                                  ? _tbPurple
                                  : _tbTeal)),
              Text(
                tokenNumber == 0
                    ? 'Pending'
                    : requeued
                        ? 're-queued'
                        : '',
                style: TextStyle(
                    fontSize: 9,
                    color: tokenNumber == 0
                        ? const Color(0xFFF59E0B)
                        : const Color(0xFF8B5CF6)),
              ),
            ]),
          ),
          const SizedBox(width: 16),
          Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            Row(children: [
              Icon(Icons.calendar_today_rounded,
                  size: 14,
                  color: isReferral ? _tbPurple : _tbTeal),
              const SizedBox(width: 5),
              Text(dateLabel,
                  style: const TextStyle(
                      fontSize: 13, color: _tbTextPrimary)),
            ]),
            const SizedBox(height: 6),
            Row(children: [
              const Icon(Icons.local_hospital_rounded,
                  size: 14, color: _tbTextSec),
              const SizedBox(width: 5),
              Text(liveBooking['hospitalName'],
                  style: const TextStyle(
                      fontSize: 12, color: _tbTextSec)),
            ]),
          ]),
        ]),
      ]),
    );
  }

  Widget _breakScheduleCard(
      {required String breakFrom, required String breakTo}) {
    final range = _formatBreakRange(breakFrom, breakTo);
    const color = Color(0xFFF59E0B);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: color.withOpacity(0.14),
            borderRadius: BorderRadius.circular(9),
          ),
          child: const Icon(Icons.free_breakfast_rounded,
              size: 20, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
            child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Doctor Break Schedule',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: color)),
            const SizedBox(height: 3),
            Text(
              'Scheduled break: $range '
              'The nurse will announce when the doctor is on break.',
              style: const TextStyle(
                  fontSize: 11, color: color, height: 1.4),
            ),
          ],
        )),
      ]),
    );
  }

  Widget _trackingTimeline(String status, String refundStatus) {
    final steps = _getTimelineSteps(status, refundStatus);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _tbCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _tbBorder),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
        const Text('Booking Progress',
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: _tbTextPrimary)),
        const SizedBox(height: 20),
        ...List.generate(steps.length, (i) {
          final step   = steps[i];
          final isLast = i == steps.length - 1;
          return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            Column(children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: step['done'] == true
                      ? step['color'] as Color
                      : _tbBorder,
                  shape: BoxShape.circle,
                  boxShadow: step['done'] == true
                      ? [
                          BoxShadow(
                              color:
                                  (step['color'] as Color)
                                      .withOpacity(0.3),
                              blurRadius: 6,
                              offset: const Offset(0, 2))
                        ]
                      : [],
                ),
                child: Icon(step['icon'] as IconData,
                    size: 14,
                    color: step['done'] == true
                        ? Colors.white
                        : _tbTextSec),
              ),
              if (!isLast)
                Container(
                    width: 2,
                    height: 36,
                    color: step['done'] == true
                        ? (step['color'] as Color)
                            .withOpacity(0.3)
                        : _tbBorder),
            ]),
            const SizedBox(width: 14),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(step['title'] as String,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: step['done'] == true
                              ? _tbTextPrimary
                              : _tbTextSec)),
                  const SizedBox(height: 2),
                  Text(step['sub'] as String,
                      style: const TextStyle(
                          fontSize: 11,
                          color: _tbTextSec)),
                  if (!isLast) const SizedBox(height: 16),
                ],
              ),
            ),
          ]);
        }),
      ]),
    );
  }

  List<Map<String, dynamic>> _getTimelineSteps(
      String status, String refundStatus) {
    final s           = status.toLowerCase();
    final isCancelled = s == 'cancelled';
    final isConfirmed = s == 'confirmed' || s == 'approved';
    final isCompleted = s == 'completed';
    return [
      {
        'title': 'Token Issued',
        'sub':   'Your token was successfully assigned',
        'icon':  Icons.confirmation_number_rounded,
        'color': const Color(0xFF22C55E),
        'done':  true
      },
      {
        'title': 'Payment Done',
        'sub':   'Advance payment confirmed',
        'icon':  Icons.payment_rounded,
        'color': const Color(0xFF22C55E),
        'done':  true
      },
      if (!isCancelled) ...[
        {
          'title': 'Doctor Called Your Token',
          'sub':   'Your turn arrived',
          'icon':  Icons.campaign_rounded,
          'color': const Color(0xFF3B82F6),
          'done':  isConfirmed || isCompleted
        },
        {
          'title': 'Consultation Done',
          'sub':   'Appointment completed',
          'icon':  Icons.medical_services_rounded,
          'color': const Color(0xFF22C55E),
          'done':  isCompleted
        },
      ] else ...[
        {
          'title': 'Appointment Cancelled',
          'sub':   'Cancelled by patient',
          'icon':  Icons.cancel_rounded,
          'color': const Color(0xFFEF4444),
          'done':  true
        },
        {
          'title': 'Refund Requested',
          'sub':   'Refund initiated',
          'icon':  Icons.currency_rupee_rounded,
          'color': const Color(0xFFF59E0B),
          'done':  refundStatus == 'requested' ||
              refundStatus == 'completed'
        },
        {
          'title': 'Refund Credited',
          'sub':   'Amount credited to account',
          'icon':  Icons.account_balance_wallet_rounded,
          'color': const Color(0xFF22C55E),
          'done':  refundStatus == 'completed'
        },
      ],
    ];
  }

  Widget _sectionCard(String title, List<Widget> rows) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _tbCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _tbBorder),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
        Text(title,
            style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: _tbTextPrimary)),
        const SizedBox(height: 14),
        Divider(height: 1, color: _tbBorder),
        const SizedBox(height: 14),
        ...rows,
      ]),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
        Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: _tbTeal.withOpacity(0.10),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                  color: _tbTeal.withOpacity(0.2)),
            ),
            child: Icon(icon, size: 15, color: _tbTeal)),
        const SizedBox(width: 12),
        Expanded(
            child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 11, color: _tbTextSec)),
            const SizedBox(height: 2),
            Text(value.isEmpty ? '—' : value,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: _tbTextPrimary)),
          ],
        )),
      ]),
    );
  }

  Widget _paymentCard({
    required TrackBookingController controller,
    required double consultationFee,
    required double amountPaid,
    required double remaining,
    required String paymentStatus,
    required String paymentId,
    required String paidAt,
    required String refundStatus,
    required double refundAmount,
    required String bookingId,
    required bool   isCancelled,
    required String tokenStatus,
    required String appointmentStatus,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _tbCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _tbBorder),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
        const Text('Payment Breakdown',
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: _tbTextPrimary)),
        const SizedBox(height: 14),
        Divider(height: 1, color: _tbBorder),
        const SizedBox(height: 14),
        _payRow('Consultation Fee',
            '₹${consultationFee.toStringAsFixed(0)}',
            bold: true),
        const SizedBox(height: 10),
        _payRow('Amount Paid',
            '₹${amountPaid.toStringAsFixed(0)}',
            valueColor: const Color(0xFF22C55E)),
        if (remaining > 0) ...[
          const SizedBox(height: 10),
          _payRow('Balance Remaining',
              '₹${remaining.toStringAsFixed(0)}',
              valueColor: const Color(0xFFEF4444)),
        ],
        const SizedBox(height: 14),
        Divider(height: 1, color: _tbBorder),
        const SizedBox(height: 14),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
          const Text('Payment Status',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: _tbTextSec)),
          _paymentBadge(paymentStatus),
        ]),
        if (paymentId.isNotEmpty) ...[
          const SizedBox(height: 10),
          _payRow('Payment ID', paymentId,
              valueStyle: const TextStyle(
                  fontSize: 11,
                  color: _tbTextSec,
                  fontFamily: 'monospace')),
        ],
        if (paidAt.isNotEmpty) ...[
          const SizedBox(height: 10),
          _payRow('Paid At', paidAt),
        ],
        if (paymentStatus == 'half_paid' &&
            amountPaid > 0 &&
            !isCancelled &&
            tokenStatus != 'done' &&
            appointmentStatus.toLowerCase() != 'completed') ...[
          const SizedBox(height: 14),
          Divider(height: 1, color: _tbBorder),
          const SizedBox(height: 14),
          if (refundStatus == 'none')
            _cancelBlock(bookingId, amountPaid, controller)
          else if (refundStatus == 'requested')
            _refundBox(
              icon:     Icons.hourglass_top_rounded,
              color:    const Color(0xFFF59E0B),
              title:    'Refund In Progress',
              subtitle: 'Admin will notify you once your refund of '
                        '₹${amountPaid.toStringAsFixed(0)} is completed.',
            )
          else if (refundStatus == 'completed')
            _refundBox(
              icon:     Icons.check_circle_rounded,
              color:    const Color(0xFF22C55E),
              title:    'Refund Completed',
              subtitle:
                  '₹${amountPaid.toStringAsFixed(0)} credited to your account',
            ),
        ],
        if (isCancelled && refundStatus == 'requested') ...[
          const SizedBox(height: 14),
          Divider(height: 1, color: _tbBorder),
          const SizedBox(height: 14),
          _refundBox(
            icon:     Icons.hourglass_top_rounded,
            color:    const Color(0xFFF59E0B),
            title:    'Refund In Progress',
            subtitle: 'Admin will notify you once your refund of '
                      '₹${amountPaid.toStringAsFixed(0)} is completed.',
          ),
        ],
        if (isCancelled && refundStatus == 'completed') ...[
          const SizedBox(height: 14),
          Divider(height: 1, color: _tbBorder),
          const SizedBox(height: 14),
          _refundBox(
            icon:     Icons.check_circle_rounded,
            color:    const Color(0xFF22C55E),
            title:    'Refund Completed',
            subtitle:
                '₹${amountPaid.toStringAsFixed(0)} credited to your account',
          ),
        ],
      ]),
    );
  }

  Widget _cancelBlock(String bookingId, double amountPaid,
      TrackBookingController controller) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEF4444).withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: const Color(0xFFEF4444).withOpacity(0.20)),
      ),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
        Row(children: [
          const Icon(Icons.info_outline_rounded,
              size: 16, color: Color(0xFFEF4444)),
          const SizedBox(width: 8),
          Expanded(
              child: Text(
            'You paid ₹${amountPaid.toStringAsFixed(0)} as advance. '
            'Cancelling will trigger a refund.',
            style: const TextStyle(
                fontSize: 12, color: Color(0xFFEF4444)),
          )),
        ]),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => _showCancelDialog(
                bookingId, amountPaid, controller),
            icon: const Icon(Icons.cancel_outlined, size: 16),
            label: const Text('Cancel Appointment',
                style: TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 13)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              padding:
                  const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
          ),
        ),
      ]),
    );
  }

  void _showCancelDialog(String bookingId, double amountPaid,
      TrackBookingController controller) {
    Get.dialog(Dialog(
      backgroundColor: _tbCard,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color:
                  const Color(0xFFEF4444).withOpacity(0.10),
              shape: BoxShape.circle,
              border: Border.all(
                  color: const Color(0xFFEF4444)
                      .withOpacity(0.25)),
            ),
            child: const Icon(Icons.cancel_outlined,
                color: Color(0xFFEF4444), size: 32),
          ),
          const SizedBox(height: 16),
          const Text('Cancel Appointment?',
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: _tbTextPrimary)),
          const SizedBox(height: 10),
          Text(
            'Your token will be voided and a refund of '
            '₹${amountPaid.toStringAsFixed(0)} will be processed.',
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 13,
                color: _tbTextSec,
                height: 1.5),
          ),
          const SizedBox(height: 24),
          Row(children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Get.back(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _tbTextSec,
                  side: const BorderSide(color: _tbBorder),
                  padding:
                      const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Keep It',
                    style: TextStyle(
                        fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () async {
                  Get.back();
                  await controller.cancelAppointmentWithRefund(
                    bookingId:  bookingId,
                    amountPaid: amountPaid,
                  );
                },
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
                    style: TextStyle(
                        fontWeight: FontWeight.w700)),
              ),
            ),
          ]),
        ]),
      ),
    ));
  }

  Widget _refundBox({
    required IconData icon,
    required Color    color,
    required String   title,
    required String   subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 10),
        Expanded(
            child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: color)),
            const SizedBox(height: 2),
            Text(subtitle,
                style:
                    TextStyle(fontSize: 11, color: color)),
          ],
        )),
      ]),
    );
  }

  Widget _payRow(String label, String value,
      {Color? valueColor,
      TextStyle? valueStyle,
      bool bold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(
                fontSize: 13,
                fontWeight:
                    bold ? FontWeight.w600 : FontWeight.w400,
                color: _tbTextSec)),
        valueStyle != null
            ? Text(value, style: valueStyle)
            : Text(value,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight:
                        bold ? FontWeight.w700 : FontWeight.w500,
                    color: valueColor ?? _tbTextPrimary)),
      ],
    );
  }

  Widget _paymentBadge(String paymentStatus) {
    Color  bg, fg;
    String label;
    switch (paymentStatus.toLowerCase()) {
      case 'paid':
      case 'full_paid':
        bg    = const Color(0xFF22C55E).withOpacity(0.12);
        fg    = const Color(0xFF22C55E);
        label = 'Fully Paid';
        break;
      case 'half_paid':
        bg    = const Color(0xFFF59E0B).withOpacity(0.12);
        fg    = const Color(0xFFF59E0B);
        label = 'Half Paid';
        break;
      default:
        bg    = const Color(0xFFEF4444).withOpacity(0.12);
        fg    = const Color(0xFFEF4444);
        label = 'Unpaid';
    }
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: fg.withOpacity(0.2))),
      child: Text(label,
          style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: fg)),
    );
  }

  String _capitalize(String s) {
    if (s.isEmpty) return 'Pending';
    return s[0].toUpperCase() + s.substring(1);
  }
}