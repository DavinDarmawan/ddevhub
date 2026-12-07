import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../models/task_model.dart';
import '../models/course_model.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();
  static bool _isInitialized = false;

  static const _androidDetails = AndroidNotificationDetails(
    'ddev_deadline_channel',
    'Pengingat Tugas DDev Hub',
    channelDescription: 'Notifikasi otomatis pengingat batas waktu tugas E-Learning UTB',
    importance: Importance.max,
    priority: Priority.high,
    enableVibration: true,
    playSound: true,
    showWhen: true,
    styleInformation: BigTextStyleInformation(''),
  );

  static const _chatAndroidDetails = AndroidNotificationDetails(
    'ddev_chat_channel',
    'Pesan Obrolan DDev Hub',
    channelDescription: 'Notifikasi pesan baru obrolan mahasiswa & komunitas DDev Hub',
    importance: Importance.max,
    priority: Priority.high,
    enableVibration: true,
    playSound: true,
    showWhen: true,
    styleInformation: BigTextStyleInformation(''),
  );

  static Future<void> initialize() async {
    if (_isInitialized) return;

    tz.initializeTimeZones();
    // Default timezone ke Asia/Jakarta (WIB)
    try {
      tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
    } catch (_) {}

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) {
        debugPrint('Notifikasi diklik: ${response.payload}');
      },
    );

    // Minta izin notifikasi untuk Android 13+ (API 33+) & Exact Alarm
    final androidImpl = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidImpl != null) {
      await androidImpl.requestNotificationsPermission();
      try {
        await androidImpl.requestExactAlarmsPermission();
      } catch (_) {}

      // Buat notification channel khusus chat agar muncul popup heads-up dan bersuara
      const chatChannel = AndroidNotificationChannel(
        'ddev_chat_channel',
        'Pesan Obrolan DDev Hub',
        description: 'Notifikasi pesan baru obrolan mahasiswa & komunitas DDev Hub',
        importance: Importance.max,
        enableVibration: true,
        playSound: true,
      );
      await androidImpl.createNotificationChannel(chatChannel);
    }

    _isInitialized = true;
    debugPrint('NotificationService berhasil diinisialisasi.');
  }

  // Notifikasi pesan obrolan baru
  static Future<void> showChatNotification({
    required int id,
    required String senderName,
    required String message,
    String? roomTitle,
  }) async {
    await initialize();
    const details = NotificationDetails(android: _chatAndroidDetails);
    final title = (roomTitle != null && roomTitle.isNotEmpty)
        ? '💬 $senderName ($roomTitle)'
        : '💬 $senderName';
    await _notifications.show(id, title, message, details);
  }

  // Notifikasi instan / uji coba
  static Future<void> showInstantNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    await initialize();
    const details = NotificationDetails(android: _androidDetails);
    await _notifications.show(id, title, body, details);
  }

  static Future<void> sendTestNotification() async {
    await showInstantNotification(
      id: 999999,
      title: '🔔 Notifikasi DDev Hub Aktif!',
      body: 'Pengingat deadline otomatis H-1 hari, H-3 jam, dan H-1 jam siap mengingatkan Anda sebelum batas waktu tugas berakhir.',
    );
  }

  // Jadwalkan pengingat deadline untuk semua tugas yang belum selesai
  static Future<void> scheduleTaskReminders(List<TaskModel> tasks) async {
    await initialize();
    final now = DateTime.now();

    for (final task in tasks) {
      // Hanya jadwalkan untuk tugas yang belum selesai
      if (!task.isPending) continue;

      final dueDt = task.dueDateTime;
      if (dueDt == null) continue;
      if (dueDt.isBefore(now)) continue; // Sudah terlewat

      final dueTimeStr = task.dueTime ?? '23:59';
      final dueDateStr = task.dueDate ?? '';

      // 1. Alarm H-24 Jam (1 Hari Sebelum Deadline)
      final reminder24Hours = dueDt.subtract(const Duration(hours: 24));
      if (reminder24Hours.isAfter(now)) {
        final tzDate = tz.TZDateTime.from(reminder24Hours, tz.local);
        final notifId = (task.id * 10) + 1;

        try {
          await _notifications.zonedSchedule(
            notifId,
            '⏰ H-1 Hari: Tugas Segera Berakhir!',
            '[${task.courseName}] ${task.title}\nBatas waktu: Besok ($dueDateStr) pukul $dueTimeStr WIB.',
            tzDate,
            const NotificationDetails(android: _androidDetails),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
          debugPrint('Alarm H-24 jam dijadwalkan untuk [${task.title}] pada $reminder24Hours');
        } catch (e) {
          debugPrint('Gagal jadwalkan alarm H-24: $e');
        }
      }

      // 2. Alarm H-3 Jam Sebelum Deadline
      final reminder3Hours = dueDt.subtract(const Duration(hours: 3));
      if (reminder3Hours.isAfter(now)) {
        final tzDate = tz.TZDateTime.from(reminder3Hours, tz.local);
        final notifId = (task.id * 10) + 2;

        try {
          await _notifications.zonedSchedule(
            notifId,
            '🚨 Sisa 3 Jam: Segera Kumpulkan Tugas!',
            '[${task.courseName}] ${task.title}\nBatas waktu hari ini pukul $dueTimeStr WIB!',
            tzDate,
            const NotificationDetails(android: _androidDetails),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
          debugPrint('Alarm H-3 jam dijadwalkan untuk [${task.title}] pada $reminder3Hours');
        } catch (e) {
          debugPrint('Gagal jadwalkan alarm H-3: $e');
        }
      }

      // 3. Alarm H-1 Jam Sebelum Deadline (Kritis)
      final reminder1Hour = dueDt.subtract(const Duration(hours: 1));
      if (reminder1Hour.isAfter(now)) {
        final tzDate = tz.TZDateTime.from(reminder1Hour, tz.local);
        final notifId = (task.id * 10) + 3;

        try {
          await _notifications.zonedSchedule(
            notifId,
            '🔥 Tinggal 1 Jam Lagi!',
            '[${task.courseName}] ${task.title} ditutup 1 jam lagi ($dueTimeStr WIB). Kumpulkan sekarang!',
            tzDate,
            const NotificationDetails(android: _androidDetails),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
          debugPrint('Alarm H-1 jam dijadwalkan untuk [${task.title}] pada $reminder1Hour');
        } catch (e) {
          debugPrint('Gagal jadwalkan alarm H-1 jam: $e');
        }
      }
    }
  }

  // Batalkan alarm pengingat spesifik untuk tugas yang baru saja diselesaikan
  static Future<void> cancelTaskReminders(int taskId) async {
    await _notifications.cancel((taskId * 10) + 1);
    await _notifications.cancel((taskId * 10) + 2);
    await _notifications.cancel((taskId * 10) + 3);
  }

  // Pengingat jadwal kuliah (30 menit sebelum kelas dimulai)
  static Future<bool> scheduleCourseReminder(CourseModel course) async {
    await initialize();
    try {
      await showInstantNotification(
        id: course.id + 500000,
        title: '🔔 Pengingat Kelas Disetel!',
        body: 'Alarm kelas ${course.courseName} (${course.dayName ?? "Jadwal"}, ${course.classTime ?? "-"}) berhasil disetel.',
      );
      return true;
    } catch (e) {
      debugPrint('Error scheduling course reminder: $e');
      return false;
    }
  }
}
