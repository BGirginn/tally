enum RecurrenceFrequency { daily, weekdays, weekly }

class RecurringSchedule {
  RecurringSchedule({
    required this.trackerId,
    required this.frequency,
    Set<int> weekdays = const {1, 2, 3, 4, 5, 6, 7},
    required DateTime startDateLocal,
    this.enabled = true,
  }) : weekdays = Set<int>.unmodifiable(weekdays),
       startDateLocal = DateTime(
         startDateLocal.year,
         startDateLocal.month,
         startDateLocal.day,
       );

  final int trackerId;
  final RecurrenceFrequency frequency;
  final Set<int> weekdays;
  final DateTime startDateLocal;
  final bool enabled;
}

/// Evaluates schedule membership using calendar dates so DST transitions never drift.
bool isRecurringDueOnDay(RecurringSchedule schedule, DateTime localDay) {
  if (!schedule.enabled) return false;
  final day = DateTime(localDay.year, localDay.month, localDay.day);
  if (day.isBefore(schedule.startDateLocal)) return false;

  return switch (schedule.frequency) {
    RecurrenceFrequency.daily => true,
    RecurrenceFrequency.weekdays =>
      day.weekday >= DateTime.monday && day.weekday <= DateTime.friday,
    RecurrenceFrequency.weekly => schedule.weekdays.contains(day.weekday),
  };
}

List<DateTime> nextRecurringDates(
  RecurringSchedule schedule,
  DateTime fromLocal, {
  int count = 5,
}) {
  if (!schedule.enabled || count <= 0) return const [];
  final result = <DateTime>[];
  var cursor = DateTime(fromLocal.year, fromLocal.month, fromLocal.day);
  for (var i = 0; i < 366 && result.length < count; i++) {
    final candidate = DateTime(cursor.year, cursor.month, cursor.day + i);
    if (isRecurringDueOnDay(schedule, candidate)) {
      result.add(candidate);
    }
  }
  return List.unmodifiable(result);
}

class LocalReminderRule {
  LocalReminderRule({
    required this.id,
    required this.trackerId,
    required this.hour,
    required this.minute,
    Set<int> weekdays = const {1, 2, 3, 4, 5, 6, 7},
    this.enabled = true,
  }) : weekdays = Set<int>.unmodifiable(weekdays);

  final String id;
  final int trackerId;
  final int hour;
  final int minute;
  final Set<int> weekdays;
  final bool enabled;
}

/// Computes next local notification wall-clock trigger without server polling.
DateTime? nextLocalReminderTrigger(LocalReminderRule rule, DateTime nowLocal) {
  if (!rule.enabled || rule.weekdays.isEmpty) return null;
  if (rule.hour < 0 || rule.hour > 23 || rule.minute < 0 || rule.minute > 59) {
    return null;
  }
  for (var offset = 0; offset <= 7; offset++) {
    final day = DateTime(
      nowLocal.year,
      nowLocal.month,
      nowLocal.day + offset,
      rule.hour,
      rule.minute,
    );
    if (!rule.weekdays.contains(day.weekday)) continue;
    if (!day.isBefore(nowLocal)) return day;
  }
  return null;
}
