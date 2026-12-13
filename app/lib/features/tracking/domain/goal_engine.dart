import 'package:timezone/timezone.dart' as tz;

import 'timer_engine.dart';
import 'metric_catalog.dart';
import 'tracking_models.dart';

enum GoalComparator { gte, lte, between, eq }

enum GoalPeriod { day, week, month }

enum GoalStatus { noData, inProgress, completed, failed }

class TrackerGoal {
  const TrackerGoal({
    required this.id,
    required this.trackerId,
    required this.metricKey,
    required this.comparator,
    required this.period,
    required this.target,
    this.upperTarget,
    this.frequencyDaysPerWeek,
  });

  final String id;
  final int trackerId;
  final String metricKey;
  final GoalComparator comparator;
  final GoalPeriod period;
  final ExactDecimal target;
  final ExactDecimal? upperTarget;
  final int? frequencyDaysPerWeek;
}

class GoalEvaluation {
  const GoalEvaluation({
    required this.observedTotal,
    required this.activeDays,
    required this.hasData,
    required this.progress,
    required this.status,
  });

  final ExactDecimal observedTotal;
  final int activeDays;
  final bool hasData;
  final double progress;
  final GoalStatus status;
}

({DateTime start, DateTime endExclusive}) localGoalWindow(
  GoalPeriod period,
  DateTime now, {
  int weekStart = DateTime.monday,
  tz.Location? zone,
}) {
  final local = zone == null ? now.toLocal() : tz.TZDateTime.from(now, zone);
  final today = DateTime(local.year, local.month, local.day);
  final safeWeekStart = weekStart.clamp(1, 7);
  return switch (period) {
    GoalPeriod.day => (
      start: today,
      endExclusive: DateTime(today.year, today.month, today.day + 1),
    ),
    GoalPeriod.week => () {
      final offset = (today.weekday - safeWeekStart + 7) % 7;
      final weekAnchor = DateTime(today.year, today.month, today.day - offset);
      return (
        start: weekAnchor,
        endExclusive: DateTime(
          weekAnchor.year,
          weekAnchor.month,
          weekAnchor.day + 7,
        ),
      );
    }(),
    GoalPeriod.month => (
      start: DateTime(today.year, today.month, 1),
      endExclusive: DateTime(today.year, today.month + 1, 1),
    ),
  };
}

GoalEvaluation evaluateTrackerGoal(
  TrackerGoal goal,
  Iterable<TrackingEntry> entries,
  Tracker tracker,
  DateTime now, {
  Set<DateTime> restDays = const {},
  int weekStart = DateTime.monday,
  tz.Location? zone,
}) {
  final window = localGoalWindow(
    goal.period,
    now,
    weekStart: weekStart,
    zone: zone,
  );
  final metric =
      tracker.metrics.where((m) => m.key == goal.metricKey).firstOrNull ??
      tracker.primaryMetric;

  var total = ExactDecimal.zero;
  var hasData = false;
  final activeDaySet = <DateTime>{};

  for (final entry in entries) {
    if (entry.trackerId != goal.trackerId) continue;
    if (zone != null &&
        metric.kind == MetricKind.duration &&
        entry.timerSegments.isNotEmpty &&
        entry.source == EntrySource.timer) {
      final buckets = splitTimerSegmentsByDay(
        entry.timerSegments,
        offsetAtUtc: (instant) =>
            tz.TZDateTime.from(instant, zone).timeZoneOffset,
      );
      for (final slice in buckets.entries) {
        final date = slice.key;
        final day = DateTime(date.year, date.month, date.day);
        if (day.isBefore(window.start) || !day.isBefore(window.endExclusive)) {
          continue;
        }
        hasData = true;
        total =
            total + ExactDecimal.fromScaled(BigInt.from(slice.value), scale: 3);
        if (slice.value > 0) activeDaySet.add(day);
      }
      continue;
    }
    final local = zone == null
        ? entry.recordedAt.toLocal()
        : tz.TZDateTime.from(entry.recordedAt, zone);
    final localDay = DateTime(local.year, local.month, local.day);
    if (localDay.isBefore(window.start) ||
        !localDay.isBefore(window.endExclusive)) {
      continue;
    }

    final typed = entry.values[metric.key];
    if (typed is NumericMetricValue) {
      hasData = true;
      total = total + typed.value;
      if (metric.kind == MetricKind.counter ||
          metric.kind == MetricKind.duration) {
        if (typed.value.compareTo(ExactDecimal.zero) > 0) {
          activeDaySet.add(localDay);
        }
      } else {
        activeDaySet.add(localDay);
      }
    } else if (typed is BooleanMetricValue) {
      hasData = true;
      if (typed.value) {
        activeDaySet.add(localDay);
        total = total + ExactDecimal.fromBigInt(BigInt.one);
      }
    } else if (typed != null) {
      hasData = true;
      activeDaySet.add(localDay);
    } else if (entry.hundredths > 0) {
      hasData = true;
      total =
          total +
          ExactDecimal.fromScaled(BigInt.from(entry.hundredths), scale: 2);
      activeDaySet.add(localDay);
    }
  }

  final activeDays = activeDaySet.length;
  final normalizedRestInWindow = <DateTime>{};
  if (restDays.isNotEmpty) {
    final sortedRest = [
      for (final d in restDays) DateTime(d.year, d.month, d.day),
    ]..sort();
    final monthCounts = <(int, int), int>{};
    for (final day in sortedRest) {
      final monthKey = (day.year, day.month);
      final used = monthCounts[monthKey] ?? 0;
      if (used >= 2) continue;
      monthCounts[monthKey] = used + 1;
      if (!day.isBefore(window.start) &&
          day.isBefore(window.endExclusive) &&
          !activeDaySet.contains(day)) {
        normalizedRestInWindow.add(day);
      }
    }
  }

  final freqTarget = goal.frequencyDaysPerWeek;
  if (freqTarget != null && freqTarget > 0) {
    final effectiveTarget = (freqTarget - normalizedRestInWindow.length).clamp(
      1,
      7,
    );
    if (!hasData && normalizedRestInWindow.isEmpty) {
      return GoalEvaluation(
        observedTotal: ExactDecimal.zero,
        activeDays: 0,
        hasData: false,
        progress: 0.0,
        status: GoalStatus.noData,
      );
    }
    final progress = (activeDays / effectiveTarget).clamp(0.0, 1.0);
    return GoalEvaluation(
      observedTotal: total,
      activeDays: activeDays,
      hasData: hasData,
      progress: progress,
      status: activeDays >= effectiveTarget
          ? GoalStatus.completed
          : GoalStatus.inProgress,
    );
  }

  if (!hasData) {
    return GoalEvaluation(
      observedTotal: ExactDecimal.zero,
      activeDays: 0,
      hasData: false,
      progress: 0.0,
      status: GoalStatus.noData,
    );
  }

  double ratioTo(ExactDecimal target) {
    if (target.isZero) return 1.0;
    final current = total.scaled.toDouble() / _pow10Double(total.scale);
    final goalNum = target.scaled.toDouble() / _pow10Double(target.scale);
    if (goalNum <= 0) return 0.0;
    return (current / goalNum).clamp(0.0, 1.0);
  }

  switch (goal.comparator) {
    case GoalComparator.gte:
      return GoalEvaluation(
        observedTotal: total,
        activeDays: activeDays,
        hasData: true,
        progress: ratioTo(goal.target),
        status: total.compareTo(goal.target) >= 0
            ? GoalStatus.completed
            : GoalStatus.inProgress,
      );
    case GoalComparator.lte:
      return GoalEvaluation(
        observedTotal: total,
        activeDays: activeDays,
        hasData: true,
        progress: ratioTo(goal.target),
        status: total.compareTo(goal.target) <= 0
            ? GoalStatus.inProgress
            : GoalStatus.failed,
      );
    case GoalComparator.between:
      final upper = goal.upperTarget ?? goal.target;
      final aboveUpper = total.compareTo(upper) > 0;
      return GoalEvaluation(
        observedTotal: total,
        activeDays: activeDays,
        hasData: true,
        progress: ratioTo(upper),
        status: aboveUpper ? GoalStatus.failed : GoalStatus.inProgress,
      );
    case GoalComparator.eq:
      final cmp = total.compareTo(goal.target);
      return GoalEvaluation(
        observedTotal: total,
        activeDays: activeDays,
        hasData: true,
        progress: ratioTo(goal.target),
        status: cmp == 0
            ? GoalStatus.completed
            : (cmp > 0 ? GoalStatus.failed : GoalStatus.inProgress),
      );
  }
}

double _pow10Double(int scale) {
  var result = 1.0;
  for (var i = 0; i < scale; i++) {
    result *= 10.0;
  }
  return result;
}
