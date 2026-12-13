import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:tally/features/tracking/domain/timer_engine.dart';
import 'package:tally/features/tracking/domain/goal_engine.dart';
import 'package:tally/features/tracking/domain/recurring_and_reminders.dart';
import 'package:tally/features/notifications/local_reminders.dart';

class Notifications extends Fake implements FlutterLocalNotificationsPlugin {
  @override
  Future<bool?> initialize({
    required InitializationSettings settings,
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
    DidReceiveBackgroundNotificationResponseCallback?
    onDidReceiveBackgroundNotificationResponse,
  }) async => true;
  @override
  Future<void> cancel({required int id, String? tag}) async {}
}

void main() {
  initializeTimeZones();
  for (final (name, month, day, hours) in [
    ('America/New_York', 3, 8, 23),
    ('America/New_York', 11, 1, 25),
    ('Europe/Istanbul', 3, 8, 24),
  ]) {
    test('$name $month/$day local day has $hours hours', () {
      final zone = tz.getLocation(name);
      final start = tz.TZDateTime(zone, 2026, month, day).toUtc();
      final end = tz.TZDateTime(zone, 2026, month, day + 1).toUtc();
      final middle = start.add(const Duration(hours: 12));
      final parts = splitTimerSegmentsByDay(
        [
          for (final (ordinal, a, b) in [(0, start, middle), (1, middle, end)])
            TimerSegment(
              ordinal: ordinal,
              startedAtUtc: a,
              endedAtUtc: b,
              elapsedMs: b.difference(a).inMilliseconds,
            ),
        ],
        offsetAtUtc: (instant) =>
            tz.TZDateTime.from(instant, zone).timeZoneOffset,
      );
      expect(parts, {DateTime.utc(2026, month, day): hours * 3600000});
      expect(
        localGoalWindow(
          GoalPeriod.day,
          end.subtract(const Duration(minutes: 1)),
          zone: zone,
        ).start.day,
        day,
      );
    });
  }
  test('permission declined returns in-app fallback', () async {
    deviceLocation = tz.UTC;
    var requested = false;
    final reminders = LocalReminders(
      Notifications(),
      permission: () async {
        requested = true;
        return false;
      },
    );
    expect(
      await reminders.replace(
        LocalReminderRule(id: '01234567', trackerId: 1, hour: 8, minute: 30),
        'Tally',
      ),
      isFalse,
    );
    expect(requested, isTrue);
  });
}
