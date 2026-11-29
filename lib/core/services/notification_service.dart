import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../../features/calendar/domain/models/calendar_event_model.dart';

/// Layanan Notifikasi & Alarm Background untuk Pengingat dan Jadwal Kuliah.
/// Bekerja tepat waktu bahkan saat layar HP mati, terkunci, atau dalam mode Doze.
class NotificationService {
  static final NotificationService instance = NotificationService._internal();
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  static const String _channelId = 'alexa_reminders_v2';
  static const String _channelName = 'Pengingat & Alarm Alexastant';
  static const String _channelDesc =
      'Alarm dan pengingat waktu kuliah, tugas, dan agenda';

  /// Inisialisasi plugin notifikasi, channel Android, dan timezone sistem
  Future<void> init() async {
    if (_isInitialized) return;

    try {
      tz.initializeTimeZones();

      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidSettings);

      await _notificationsPlugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (details) {
          debugPrint('Notifikasi diketuk dengan payload: ${details.payload}');
        },
      );

      final androidImplementation = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      if (androidImplementation != null) {
        // 1. Minta izin Notifikasi (Android 13+)
        final notifGranted =
            await androidImplementation.requestNotificationsPermission();
        debugPrint('Izin notifikasi diberikan: $notifGranted');

        // 2. Minta izin Exact Alarm (Android 12-14+)
        final alarmGranted =
            await androidImplementation.requestExactAlarmsPermission();
        debugPrint('Izin exact alarm diberikan: $alarmGranted');

        // 3. Daftarkan Channel Notifikasi dengan Prioritas Tertinggi (Importance MAX)
        const channel = AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDesc,
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          showBadge: true,
          audioAttributesUsage: AudioAttributesUsage.alarm,
        );
        await androidImplementation.createNotificationChannel(channel);
        debugPrint('Channel notifikasi $_channelId berhasil didaftarkan ✓');
      }

      _isInitialized = true;
      debugPrint('NotificationService berhasil diinisialisasi ✓');
    } catch (e) {
      debugPrint('Gagal menginisialisasi NotificationService: $e');
    }
  }

  /// Menjadwalkan alarm notifikasi untuk pengingat kalender
  Future<void> scheduleReminder(CalendarEventItem event) async {
    try {
      if (!_isInitialized) await init();

      if (event.isCompleted) return;

      // Ekstrak jam dan menit dengan regex fleksibel (mendukung "18:45", "18.45", "08:00 - 09:30")
      int hour = 9;
      int minute = 0;
      final timeMatch =
          RegExp(r'(\d{1,2})[:.](\d{2})').firstMatch(event.time);
      if (timeMatch != null) {
        hour = int.tryParse(timeMatch.group(1)!) ?? 9;
        minute = int.tryParse(timeMatch.group(2)!) ?? 0;
      }

      final scheduledDateTime = DateTime(
        event.date.year,
        event.date.month,
        event.date.day,
        hour,
        minute,
      );

      final now = DateTime.now();
      final diff = scheduledDateTime.difference(now);

      // Jika waktu sudah lewat di masa lalu, jangan dijadwalkan
      if (diff.isNegative) {
        debugPrint(
            'Lewati jadwal karena waktu sudah lewat: $scheduledDateTime (sekarang: $now)');
        return;
      }

      // Hitung target TZDateTime menggunakan durasi delta agar 100% akurat tanpa bias timezone
      final targetTz = tz.TZDateTime.now(tz.local).add(diff);
      final notificationId = event.id.hashCode.abs() % 100000;

      final isSilent = event.alertMode == 'Hening';
      final isVibrateOnly = event.alertMode == 'Bergetar';

      final androidDetails = AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDesc,
        importance: isSilent ? Importance.low : Importance.max,
        priority: isSilent ? Priority.low : Priority.max,
        fullScreenIntent: !isSilent, // Tampil di layar kunci saat HP mati/terkunci
        enableVibration: !isSilent,
        playSound: !isSilent && !isVibrateOnly,
        category: AndroidNotificationCategory.alarm,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        visibility: NotificationVisibility.public,
        styleInformation: BigTextStyleInformation(
          '${event.time} • ${event.category}${event.location.isNotEmpty ? " di ${event.location}" : ""}',
          contentTitle: event.title,
        ),
      );

      final details = NotificationDetails(android: androidDetails);

      // Coba jadwalkan dengan mode Exact Alarm (tepat detik)
      try {
        await _notificationsPlugin.zonedSchedule(
          notificationId,
          event.title,
          '${event.time} • ${event.category}',
          targetTz,
          details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          payload: event.id,
        );
        debugPrint(
            'Exact alarm berhasil dijadwalkan untuk: $scheduledDateTime (dalam ${diff.inMinutes} menit) ✓');
      } catch (alarmError) {
        debugPrint('Exact alarm tidak diizinkan vendor, fallback ke inexact: $alarmError');
        // Fallback jika vendor HP membatasi exact alarm
        await _notificationsPlugin.zonedSchedule(
          notificationId,
          event.title,
          '${event.time} • ${event.category}',
          targetTz,
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          payload: event.id,
        );
        debugPrint(
            'Inexact alarm berhasil dijadwalkan untuk: $scheduledDateTime ✓');
      }
    } catch (e) {
      debugPrint('Gagal menjadwalkan notifikasi: $e');
    }
  }

  /// Tampilkan notifikasi langsung untuk menguji apakah sistem notifikasi HP aktif
  Future<void> showImmediateNotification({
    required String title,
    required String body,
  }) async {
    try {
      if (!_isInitialized) await init();

      const androidDetails = AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDesc,
        importance: Importance.max,
        priority: Priority.max,
        fullScreenIntent: true,
        enableVibration: true,
        playSound: true,
        category: AndroidNotificationCategory.alarm,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        visibility: NotificationVisibility.public,
      );

      await _notificationsPlugin.show(
        99999,
        title,
        body,
        const NotificationDetails(android: androidDetails),
      );
      debugPrint('Notifikasi langsung berhasil ditampilkan ✓');
    } catch (e) {
      debugPrint('Gagal menampilkan notifikasi langsung: $e');
    }
  }

  /// Membatalkan notifikasi alarm
  Future<void> cancelReminder(String eventId) async {
    try {
      final notificationId = eventId.hashCode.abs() % 100000;
      await _notificationsPlugin.cancel(notificationId);
      debugPrint('Notifikasi dibatalkan untuk ID: $notificationId ✓');
    } catch (e) {
      debugPrint('Gagal membatalkan notifikasi: $e');
    }
  }
}
