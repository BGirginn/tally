import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as data;
import 'package:timezone/timezone.dart' as tz;

import '../tracking/domain/recurring_and_reminders.dart';

tz.Location? deviceLocation;
Future<void> loadDeviceLocation() async {
  data.initializeTimeZones();
  try {
    deviceLocation = tz.getLocation(
      (await FlutterTimezone.getLocalTimezone()).identifier,
    );
  } catch (_) {
    deviceLocation = null;
  }
}

class LocalReminders {
  LocalReminders(this.plugin, {this.permission});
  final Future<bool> Function()? permission;
  final FlutterLocalNotificationsPlugin plugin;
  static final instance = LocalReminders(FlutterLocalNotificationsPlugin());
  Future<void> _tail = Future.value();

  Future<bool> replace(LocalReminderRule rule, String label) {
    final operation = _tail.then((_) => _replace(rule, label));
    _tail = operation.then((_) {});
    return operation;
  }

  Future<bool> _replace(LocalReminderRule rule, String label) async {
    try {
      await plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      final base =
          int.parse(
            sha256.convert(utf8.encode(rule.id)).toString().substring(0, 7),
            radix: 16,
          ) *
          8;
      for (var day = 1; day <= 7; day++) {
        await plugin.cancel(id: base + day);
      }
      if (!rule.enabled) return true;
      final zone = deviceLocation;
      if (zone == null) return false;
      final allowed =
          await permission?.call() ??
          await plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.requestNotificationsPermission() ??
          await plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true, sound: true);
      if (allowed != true) return false;
      final now = tz.TZDateTime.now(zone);
      final daily = rule.weekdays.length == 7;
      for (final day in daily ? [now.weekday] : rule.weekdays) {
        final offset = (day - now.weekday) % 7;
        var next = tz.TZDateTime(
          zone,
          now.year,
          now.month,
          now.day + offset,
          rule.hour,
          rule.minute,
        );
        if (!next.isAfter(now)) {
          next = tz.TZDateTime(
            zone,
            now.year,
            now.month,
            now.day + offset + (daily ? 1 : 7),
            rule.hour,
            rule.minute,
          );
        }
        await plugin.zonedSchedule(
          id: base + day,
          scheduledDate: next,
          title: 'Tally',
          body: label,
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails('reminders', 'Tally'),
            iOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: daily
              ? DateTimeComponents.time
              : DateTimeComponents.dayOfWeekAndTime,
        );
      }
      return true;
    } catch (_) {
      return false;
    }
  }
}
