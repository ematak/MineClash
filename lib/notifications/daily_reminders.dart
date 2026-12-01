import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Günlük challenge / giriş hediyesi hatırlatmaları.
class DailyReminders {
  DailyReminders._();

  static final DailyReminders instance = DailyReminders._();

  static const _channelId = 'mineclash_daily';
  static const _morningId = 1101;
  static const _eveningId = 1102;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  var _ready = false;

  Future<void> start() async {
    if (kIsWeb || _ready) return;
    if (!(Platform.isAndroid || Platform.isIOS)) return;
    try {
      tzdata.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosInit = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: androidInit,
          iOS: iosInit,
        ),
      );
      await _requestPermission();
      await scheduleDaily();
      _ready = true;
    } catch (error, stack) {
      debugPrint('DailyReminders start failed: $error\n$stack');
    }
  }

  Future<void> _requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    await ios?.requestPermissions(alert: true, badge: true, sound: true);
  }

  Future<void> scheduleDaily() async {
    await _plugin.cancel(id: _morningId);
    await _plugin.cancel(id: _eveningId);

    const android = AndroidNotificationDetails(
      _channelId,
      'Günlük hatırlatmalar',
      channelDescription: 'Günlük görev ve giriş hediyesi',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );
    const ios = DarwinNotificationDetails();
    const details = NotificationDetails(android: android, iOS: ios);

    await _plugin.zonedSchedule(
      id: _morningId,
      title: 'MineClash',
      body: 'Günlük tahta hazır — kısa bir el atmaya ne dersin?',
      scheduledDate: _nextInstanceOf(10, 0),
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );

    await _plugin.zonedSchedule(
      id: _eveningId,
      title: 'MineClash',
      body: 'Giriş hediyen ve günlük streak seni bekliyor!',
      scheduledDate: _nextInstanceOf(19, 30),
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  tz.TZDateTime _nextInstanceOf(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
