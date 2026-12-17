import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../core/schedule.dart';
import 'kyiv_time.dart';

/// Локальные уведомления: заранее перед отключением и при изменении графика.
/// Запланированные уведомления срабатывают, даже если приложение закрыто.
class Notifier {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'outages',
      'Відключення світла',
      channelDescription: 'Нагадування про планові відключення',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
    windows: WindowsNotificationDetails(),
  );

  Future<void> init() async {
    // В браузере и в Telegram локальных уведомлений нет.
    if (kIsWeb) return;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
          windows: WindowsInitializationSettings(
            appName: 'Light Forever',
            appUserModelId: 'ua.svitlo.dtek_svitlo',
            guid: '6f1c2a8e-3d0b-4f57-9a43-2e8b1c7d5a90',
          ),
        ),
      );
      _ready = true;
    } catch (_) {
      _ready = false; // платформа без поддержки уведомлений
    }
  }

  Future<void> requestPermission() async {
    if (!_ready) return;
    if (Platform.isAndroid) {
      await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
    } else if (Platform.isIOS) {
      await _plugin
          .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, sound: true, badge: false);
    }
  }

  /// Пересоздаёт напоминания на ближайшие 48 часов.
  Future<void> schedule(List<Change> changes, String group, int minutesBefore) async {
    if (!_ready) return;
    await _plugin.cancelAllPendingNotifications();
    if (minutesBefore <= 0) return;
    final now = KyivTime.now();
    var id = 100;
    for (final c in changes.take(40)) {
      final at = c.at.subtract(Duration(minutes: minutesBefore));
      if (!at.isAfter(now)) continue;
      final hm = _hm(c.at);
      final (title, body) = switch (c.to) {
        Slot.off => ('За $minutesBefore хв вимкнуть світло', 'Черга ${Schedule.label(group)}: відключення о $hm'),
        Slot.maybe => ('За $minutesBefore хв можливе відключення', 'Черга ${Schedule.label(group)}: з $hm'),
        Slot.on => ('За $minutesBefore хв має з’явитися світло', 'Черга ${Schedule.label(group)}: увімкнення о $hm'),
        Slot.unknown => ('', ''),
      };
      if (title.isEmpty) continue;
      await _plugin.zonedSchedule(
        id: id++,
        scheduledDate: KyivTime.toTz(at),
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: title,
        body: body,
      );
    }
  }

  Future<void> showNow(String title, String body) async {
    if (!_ready) return;
    await _plugin.show(id: 1, title: title, body: body, notificationDetails: _details);
  }

  static String _hm(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}
