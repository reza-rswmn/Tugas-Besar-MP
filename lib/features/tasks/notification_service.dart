
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'reminder_service.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance =
      NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  // Inisialisasi notifikasi dan zona waktu.
  Future<void> initialize({
    String timeZoneName = 'Asia/Jakarta',
  }) async {
    if (_initialized) return;

    tz_data.initializeTimeZones();

    tz.setLocalLocation(
      tz.getLocation(timeZoneName),
    );

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(settings);

    _initialized = true;
  }

  Future<void> _ensureInitialized() async {
    if (!_initialized) {
      await initialize();
    }
  }

  // Meminta izin notifikasi Android.
  Future<bool> requestPermission() async {
    await _ensureInitialized();

    final android = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    final granted =
        await android?.requestNotificationsPermission();

    return granted ?? true;
  }

  // Konfigurasi tampilan notifikasi.
  NotificationDetails _notificationDetails() {
    const androidDetails = AndroidNotificationDetails(
      'tuntasin_reminders',
      'Pengingat Tugas',
      channelDescription:
          'Notifikasi pengingat dan deadline tugas mahasiswa.',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      category: AndroidNotificationCategory.reminder,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    return const NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );
  }

  // Menampilkan notifikasi langsung.
  Future<void> showReminder(ReminderPlan plan) async {
    await _ensureInitialized();

    await _plugin.show(
      _notificationId(plan.id),
      plan.title,
      plan.message,
      _notificationDetails(),
      payload: plan.taskId,
    );
  }

  // Menjadwalkan notifikasi berdasarkan waktu.
  Future<void> scheduleReminder(ReminderPlan plan) async {
    await _ensureInitialized();

    if (!plan.scheduledAt.isAfter(DateTime.now())) {
      return;
    }

    final scheduledDate = tz.TZDateTime.from(
      plan.scheduledAt,
      tz.local,
    );

    await _plugin.zonedSchedule(
      _notificationId(plan.id),
      plan.title,
      plan.message,
      scheduledDate,
      _notificationDetails(),
      androidScheduleMode:
          AndroidScheduleMode.inexactAllowWhileIdle,
      payload: plan.taskId,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  // Menjadwalkan seluruh reminder.
  Future<void> schedulePlans(
    List<ReminderPlan> plans,
  ) async {
    await _ensureInitialized();

    for (final plan in plans) {
      await scheduleReminder(plan);
    }
  }

  // Membatalkan satu reminder.
  Future<void> cancelReminder(String reminderId) async {
    await _ensureInitialized();

    await _plugin.cancel(
      _notificationId(reminderId),
    );
  }

  // Membatalkan seluruh reminder milik satu tugas.
  Future<void> cancelTaskReminders(String taskId) async {
    await _ensureInitialized();

    const types = [
      'custom',
      'deadline',
      'overdue',
    ];

    for (final type in types) {
      await _plugin.cancel(
        _notificationId('${taskId}_$type'),
      );
    }
  }

  // Membatalkan seluruh notifikasi aplikasi.
  Future<void> cancelAllNotifications() async {
    await _ensureInitialized();

    await _plugin.cancelAll();
  }

  // Mengambil daftar notifikasi yang masih terjadwal.
  Future<List<PendingNotificationRequest>>
      getPendingNotifications() async {
    await _ensureInitialized();

    return _plugin.pendingNotificationRequests();
  }

  // Menghasilkan ID integer yang konsisten dari String.
  int _notificationId(String value) {
    var hash = 0;

    for (final unit in value.codeUnits) {
      hash = (hash * 31 + unit) & 0x7FFFFFFF;
    }

    return hash;
  }
}
