import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;

// ── In-app notification model (drives bell icon panel) ───────────────────
class AppNotification {
  final String id;
  final String title;
  final String body;
  final DateTime time;
  bool isRead;

  AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.time,
    this.isRead = false,
  });
}

// ─────────────────────────────────────────────────────────────────────────
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialised = false;

  // ── In-memory list shown in the bell-icon panel ───────────────────────
  final List<AppNotification> notifications = [];
  final ValueNotifier<int> unreadCount = ValueNotifier(0);

  static const _channelId   = 'appointment_reminders';
  static const _channelName = 'Appointment Reminders';
  static const _channelDesc = 'Reminds you about upcoming appointments';

  // ── SharedPreferences key — stores the last date we scheduled ─────────
  // Format: 'yyyy-MM-dd'
  // We only reschedule once per calendar day, so opening the app
  // multiple times on the same day does NOT fire duplicate notifications.
  static const _prefKeyLastScheduled = 'ns_last_scheduled_date';

  static const _bookedBaseId  = 8000;
  static const _morningBaseId = 9000;
  static const _eveningBaseId = 9400;

  static const _teal = Color(0xFF0EA5A0);

  // ── store helpers ────────────────────────────────────────────────────
  void _store(String id, String title, String body) {
    notifications.insert(
      0,
      AppNotification(id: id, title: title, body: body, time: DateTime.now()),
    );
    _refreshBadge();
  }

  void markAllRead() {
    for (final n in notifications) n.isRead = true;
    _refreshBadge();
  }

  void markRead(String id) {
    for (final n in notifications) {
      if (n.id == id) n.isRead = true;
    }
    _refreshBadge();
  }

  void _refreshBadge() =>
      unreadCount.value = notifications.where((n) => !n.isRead).length;

  // ══════════════════════════════════════════════════════════════════════
  // INIT
  // ══════════════════════════════════════════════════════════════════════
  Future<void> init() async {
    if (_initialised) return;
    print('🔔 [NotificationService] init() called');

    tz_data.initializeTimeZones();

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: androidSettings,
        iOS:     iosSettings,
      ),
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(const AndroidNotificationChannel(
          _channelId, _channelName,
          description: _channelDesc,
          importance: Importance.high,
        ));

    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestExactAlarmsPermission();

    _initialised = true;
    print('🔔 [NotificationService] init() complete');
  }

  // ══════════════════════════════════════════════════════════════════════
  // NOTIFY BOOKING CONFIRMED
  // ① Instant push — fires right now
  // ② Bell panel store
  // ③ Day-before reminders — ONLY if the appointment is tomorrow or later
  //    and only the FUTURE time slots (morning 11:45 AM, evening 6 PM)
  // ══════════════════════════════════════════════════════════════════════
  Future<void> notifyBookingConfirmed({
    required String appointmentId,
    required String doctorName,
    required String date,       // 'YYYY-MM-DD'
    required String timeSlot,
    required String appointmentType,
  }) async {
    if (!_initialised) await init();

    print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    print('🔔 notifyBookingConfirmed: Dr.$doctorName | $date $timeSlot');

    final ist    = tz.getLocation('Asia/Kolkata');
    final nowIST = tz.TZDateTime.now(ist);

    final confirmTitle = '🎉 Appointment Booked!';
    final confirmBody  = timeSlot.isNotEmpty
        ? '$appointmentType with Dr. $doctorName confirmed for $date at $timeSlot ✅'
        : '$appointmentType with Dr. $doctorName confirmed for $date ✅';

    // ── ① Instant push ─────────────────────────────────────────────────
    try {
      await _plugin.show(
        id:    _bookedBaseId + (appointmentId.hashCode.abs() % 99),
        title: confirmTitle,
        body:  confirmBody,
        notificationDetails: _buildDetails(confirmBody),
      );
      print('   ✅ Instant booking notification sent');
    } catch (e) {
      print('   ❌ Instant notification failed: $e');
    }

    // ── ② Bell panel ────────────────────────────────────────────────────
    _store('booked_$appointmentId', confirmTitle, confirmBody);

    // ── ③ Day-before reminders ─────────────────────────────────────────
    // Only schedule if the appointment date is at least tomorrow
    try {
      final apptDate  = DateTime.parse(date);
      final today     = DateTime(nowIST.year, nowIST.month, nowIST.day);
      final dayBefore = DateTime(
          apptDate.year, apptDate.month, apptDate.day - 1);

      // Don't schedule if appointment is today or in the past
      if (!apptDate.isAfter(today)) {
        print('   ⚠️ Appointment is today or past — skipping day-before reminders');
        print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
        return;
      }

      const reminderTitle = '📅 Appointment Tomorrow';
      final reminderBody  = timeSlot.isNotEmpty
          ? '$appointmentType with Dr. $doctorName at $timeSlot tomorrow.'
          : '$appointmentType with Dr. $doctorName is tomorrow!';

      final int slot = appointmentId.hashCode.abs() % 99;

      // 11:45 AM day before — only if it's in the future
      final morning = tz.TZDateTime(
          ist, dayBefore.year, dayBefore.month, dayBefore.day, 11, 45);
      if (nowIST.isBefore(morning)) {
        await _plugin.zonedSchedule(
          id:    _morningBaseId + slot,
          title: reminderTitle,
          body:  '🌅 Morning reminder: $reminderBody',
          scheduledDate:      morning,
          notificationDetails: _buildDetails(reminderBody),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          matchDateTimeComponents: null,
          payload: 'morning_$appointmentId',
        );
        print('   ✅ Day-before 11:45 AM scheduled at $morning');
      } else {
        print('   ⚠️ Morning reminder already past — skipped (no fallback)');
      }

      // 6:00 PM day before — only if it's in the future
      final evening = tz.TZDateTime(
          ist, dayBefore.year, dayBefore.month, dayBefore.day, 18, 0);
      if (nowIST.isBefore(evening)) {
        await _plugin.zonedSchedule(
          id:    _eveningBaseId + slot,
          title: reminderTitle,
          body:  '🌆 Evening reminder: $reminderBody',
          scheduledDate:      evening,
          notificationDetails: _buildDetails(reminderBody),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          matchDateTimeComponents: null,
          payload: 'evening_$appointmentId',
        );
        print('   ✅ Day-before 6:00 PM scheduled at $evening');
      } else {
        print('   ⚠️ Evening reminder already past — skipped (no fallback)');
      }
    } catch (e) {
      print('   ❌ Day-before scheduling failed: $e');
    }

    print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
  }

  // ══════════════════════════════════════════════════════════════════════
  // SCHEDULE TOMORROW REMINDERS  ← called on dashboard load
  //
  // FIX: Only runs ONCE per calendar day using SharedPreferences.
  //      If we already scheduled today, skip entirely — no fallback
  //      timers that fire on every app open.
  // ══════════════════════════════════════════════════════════════════════
  Future<void> scheduleTomorrowReminders(
      List<Map<String, dynamic>> appointments) async {
    if (!_initialised) await init();

    final ist    = tz.getLocation('Asia/Kolkata');
    final nowIST = tz.TZDateTime.now(ist);

    // ── Gate: only schedule once per day ──────────────────────────────
    final todayStr =
        '${nowIST.year}-${nowIST.month.toString().padLeft(2, '0')}-'
        '${nowIST.day.toString().padLeft(2, '0')}';

    final prefs           = await SharedPreferences.getInstance();
    final lastScheduled   = prefs.getString(_prefKeyLastScheduled) ?? '';

    if (lastScheduled == todayStr) {
      print('🔔 scheduleTomorrowReminders: already ran today ($todayStr) — skip');
      return;
    }

    print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    print('🔔 scheduleTomorrowReminders() — ${appointments.length} appts');
    print('   Current IST: $nowIST  |  today: $todayStr');

    // Figure out tomorrow's date string
    final tomorrow    = DateTime(nowIST.year, nowIST.month, nowIST.day + 1);
    final tomorrowStr =
        '${tomorrow.year}-${tomorrow.month.toString().padLeft(2, '0')}-'
        '${tomorrow.day.toString().padLeft(2, '0')}';
    print('   Looking for appointments on: $tomorrowStr');

    final tomorrowAppts = appointments.where((a) {
      final date   = (a['date']   ?? '').toString();
      final status = (a['status'] ?? '').toString().toLowerCase();
      return date == tomorrowStr && status != 'cancelled';
    }).toList();

    print('   Appointments for tomorrow: ${tomorrowAppts.length}');

    // Cancel any stale reminders from previous scheduling
    await cancelTomorrowReminders();

    if (tomorrowAppts.isEmpty) {
      // Still mark as done for today so we don't check again on every open
      await prefs.setString(_prefKeyLastScheduled, todayStr);
      print('   ⚠️ No tomorrow appointments — done for today');
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      return;
    }

    // ── Two fire times: 11:45 AM and 6:00 PM TODAY ────────────────────
    // These notify the user TODAY that they have an appointment TOMORROW.
    // If both times have already passed (e.g. user opens app at 9 PM),
    // we simply skip — no fallback spam.
    final morningFireTime = tz.TZDateTime(
        ist, nowIST.year, nowIST.month, nowIST.day, 11, 45);
    final eveningFireTime = tz.TZDateTime(
        ist, nowIST.year, nowIST.month, nowIST.day, 18, 0);

    final canFireMorning = nowIST.isBefore(morningFireTime);
    final canFireEvening = nowIST.isBefore(eveningFireTime);

    if (!canFireMorning && !canFireEvening) {
      // Both times have already passed today — mark done, don't spam
      await prefs.setString(_prefKeyLastScheduled, todayStr);
      print('   ⚠️ Both reminder times (11:45 AM & 6 PM) already passed '
            '— no notifications scheduled (no spam)');
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      return;
    }

    int scheduled = 0;

    for (int i = 0; i < tomorrowAppts.length; i++) {
      final appt       = tomorrowAppts[i];
      final doctorName = (appt['doctorName']      ?? 'your doctor').toString();
      final timeSlot   = (appt['timeSlot']        ?? '').toString();
      final type       = (appt['appointmentType'] ?? 'Appointment').toString();
      final apptId     = (appt['appointmentId']   ?? i).toString();

      print('   Scheduling: Dr.$doctorName | $timeSlot | id=$apptId');

      const title = '📅 Appointment Tomorrow';
      final body  = timeSlot.isNotEmpty
          ? '$type with Dr. $doctorName at $timeSlot tomorrow. Don\'t forget!'
          : '$type with Dr. $doctorName is scheduled for tomorrow!';

      final details = _buildDetails(body);

      // 11:45 AM — only if still in the future
      if (canFireMorning) {
        try {
          await _plugin.zonedSchedule(
            id:    _morningBaseId + i,
            title: title,
            body:  '🌅 Morning reminder: $body',
            scheduledDate:      morningFireTime,
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            matchDateTimeComponents: null,
            payload: 'morning_$apptId',
          );
          _store('morning_$apptId', title, '🌅 Morning reminder: $body');
          print('   ✅ Morning (id=${_morningBaseId + i}) at $morningFireTime');
          scheduled++;
        } catch (e) {
          print('   ❌ Morning failed: $e');
        }
      }

      // 6:00 PM — only if still in the future
      if (canFireEvening) {
        try {
          await _plugin.zonedSchedule(
            id:    _eveningBaseId + i,
            title: title,
            body:  '🌆 Evening reminder: $body',
            scheduledDate:      eveningFireTime,
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            matchDateTimeComponents: null,
            payload: 'evening_$apptId',
          );
          _store('evening_$apptId', title, '🌆 Evening reminder: $body');
          print('   ✅ Evening (id=${_eveningBaseId + i}) at $eveningFireTime');
          scheduled++;
        } catch (e) {
          print('   ❌ Evening failed: $e');
        }
      }
    }

    // ── Mark today as done so we don't re-run on next app open ──────────
    await prefs.setString(_prefKeyLastScheduled, todayStr);
    print('🔔 Scheduled $scheduled reminders — marked done for $todayStr');
    print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
  }

  // ══════════════════════════════════════════════════════════════════════
  // CANCEL ALL TOMORROW REMINDERS
  // ══════════════════════════════════════════════════════════════════════
  Future<void> cancelTomorrowReminders() async {
    for (int i = 0; i < 20; i++) {
      await _plugin.cancel(id: _morningBaseId + i);
      await _plugin.cancel(id: _eveningBaseId + i);
    }
  }

  // ── Cancel a specific appointment's reminders ────────────────────────
  Future<void> cancelAppointmentReminders(String appointmentId) async {
    final slot = appointmentId.hashCode.abs() % 99;
    await _plugin.cancel(id: _bookedBaseId + 200 + slot);
    await _plugin.cancel(id: _morningBaseId + slot);
    await _plugin.cancel(id: _eveningBaseId + slot);
    print('🔔 Cancelled reminders for appointment $appointmentId');
  }

  // ── Force reschedule on next open (e.g. after new booking) ──────────
  // Call this after a new appointment is booked so the dashboard
  // re-runs scheduleTomorrowReminders on next load.
  Future<void> resetDailyScheduleFlag() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefKeyLastScheduled);
    print('🔔 Daily schedule flag cleared — will reschedule on next load');
  }

  void addNotification({required String title, required String body}) {
    _store(
      'notif_${DateTime.now().millisecondsSinceEpoch}',
      title,
      body,
    );
  }

  // ── QUICK TEST ─────────────────────────────────────────────────────────
  Future<void> showTestNotification() async {
    if (!_initialised) await init();
    const title = '✅ Test Notification';
    const body  = 'If you see this, notifications are working!';
    await _plugin.show(
      id:    9999,
      title: title,
      body:  body,
      notificationDetails: _buildDetails(body),
    );
    _store('test_${DateTime.now().millisecondsSinceEpoch}', title, body);
    print('🔔 Test notification sent!');
  }

  // ── SHARED DETAILS BUILDER ─────────────────────────────────────────────
  NotificationDetails _buildDetails(String body) => NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId, _channelName,
          channelDescription: _channelDesc,
          importance: Importance.high,
          priority:   Priority.high,
          icon:       '@mipmap/ic_launcher',
          styleInformation: BigTextStyleInformation(body),
          color: _teal,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      );
}