import 'metric_catalog.dart';
import 'tracking_models.dart';

typedef HeatmapDay = ({DateTime day, ExactDecimal? total});

enum MilestoneBadge {
  streak7(7),
  streak30(30),
  streak100(100),
  streak365(365);

  const MilestoneBadge(this.requiredDays);
  final int requiredDays;
}

class TrackerInsights {
  const TrackerInsights({
    required this.currentStreakDays,
    required this.longestStreakDays,
    required this.personalRecord,
    required this.mostProductiveWeekday,
    required this.mostProductiveDayAvg,
    required this.last28Days,
    this.badges = const [],
  });

  final int currentStreakDays;
  final int longestStreakDays;
  final ExactDecimal? personalRecord;
  final int? mostProductiveWeekday;
  final ExactDecimal? mostProductiveDayAvg;
  final List<HeatmapDay> last28Days;
  final List<MilestoneBadge> badges;
}

TrackerInsights computeTrackerInsights(
  Tracker tracker,
  Iterable<TrackingEntry> entries,
  DateTime now, {
  Set<DateTime> restDays = const {},
}) {
  final primary = tracker.primaryMetric;
  final localNow = now.toLocal();
  final today = DateTime.utc(localNow.year, localNow.month, localNow.day);

  final dailyTotals = <DateTime, ExactDecimal>{};
  final activeDays = <DateTime>{};
  var entryCount = 0;

  for (final entry in entries) {
    if (entry.trackerId != tracker.id) continue;
    entryCount += 1;
    final local = entry.recordedAt.toLocal();
    final day = DateTime.utc(local.year, local.month, local.day);
    final typed = entry.values[primary.key];

    if (typed is NumericMetricValue) {
      dailyTotals.update(
        day,
        (prev) => prev + typed.value,
        ifAbsent: () => typed.value,
      );
      if (primary.kind == MetricKind.counter ||
          primary.kind == MetricKind.duration) {
        if (typed.value.compareTo(ExactDecimal.zero) > 0) {
          activeDays.add(day);
        }
      } else {
        activeDays.add(day);
      }
    } else if (typed is BooleanMetricValue) {
      final delta = typed.value
          ? ExactDecimal.fromBigInt(BigInt.one)
          : ExactDecimal.zero;
      dailyTotals.update(day, (prev) => prev + delta, ifAbsent: () => delta);
      if (typed.value) activeDays.add(day);
    } else if (typed != null) {
      dailyTotals.putIfAbsent(day, () => ExactDecimal.fromBigInt(BigInt.one));
      activeDays.add(day);
    } else if (entry.hundredths > 0) {
      final val = ExactDecimal.fromScaled(
        BigInt.from(entry.hundredths),
        scale: 2,
      );
      dailyTotals.update(day, (prev) => prev + val, ifAbsent: () => val);
      activeDays.add(day);
    }
  }

  // Personal record across observed days (not computed on sensitive trackers).
  ExactDecimal? personalRecord;
  if (!tracker.isSensitive &&
      primary.kind.isNumeric &&
      dailyTotals.isNotEmpty) {
    for (final total in dailyTotals.values) {
      if (personalRecord == null || total.compareTo(personalRecord) > 0) {
        personalRecord = total;
      }
    }
  }

  // Streaks: cap rest days at max 2 per calendar month; rest days bridge without inflating counts.
  final cappedRestDays = _capMonthlyRestDays(restDays);
  final timeline = <DateTime>{...activeDays, ...cappedRestDays}.toList()
    ..sort();
  var longest = 0;
  var run = 0;
  DateTime? prevDay;
  for (final day in timeline) {
    final isConsecutive =
        prevDay != null &&
        day == DateTime.utc(prevDay.year, prevDay.month, prevDay.day + 1);
    if (isConsecutive) {
      if (activeDays.contains(day)) run += 1;
    } else {
      run = activeDays.contains(day) ? 1 : 0;
    }
    if (run > longest) longest = run;
    prevDay = day;
  }

  var current = 0;
  final yesterday = DateTime.utc(today.year, today.month, today.day - 1);
  DateTime? cursor;
  if (activeDays.contains(today) || cappedRestDays.contains(today)) {
    cursor = today;
  } else if (activeDays.contains(yesterday) ||
      cappedRestDays.contains(yesterday)) {
    cursor = yesterday;
  }
  while (cursor != null &&
      (activeDays.contains(cursor) || cappedRestDays.contains(cursor))) {
    if (activeDays.contains(cursor)) current += 1;
    cursor = DateTime.utc(cursor.year, cursor.month, cursor.day - 1);
  }

  // Productive weekday summary only when >= 3 entries and sum-eligible non-sensitive numeric.
  int? productiveWeekday;
  ExactDecimal? productiveAvg;
  if (!tracker.isSensitive &&
      entryCount >= 3 &&
      primary.kind.isNumeric &&
      primary.defaultAggregation == MetricAggregation.sum &&
      dailyTotals.isNotEmpty) {
    final weekdaySums = <int, List<ExactDecimal>>{};
    for (final item in dailyTotals.entries) {
      weekdaySums.putIfAbsent(item.key.weekday, () => []).add(item.value);
    }
    double bestAvgDouble = -1;
    for (final weekday in weekdaySums.keys.toList()..sort()) {
      final list = weekdaySums[weekday]!;
      var sum = ExactDecimal.zero;
      for (final val in list) {
        sum = sum + val;
      }
      final avgDouble =
          (sum.scaled.toDouble() / _pow10Double(sum.scale)) / list.length;
      if (avgDouble > bestAvgDouble) {
        bestAvgDouble = avgDouble;
        productiveWeekday = weekday;
        final scaledAvg = (avgDouble * 10).round();
        productiveAvg = ExactDecimal.fromScaled(
          BigInt.from(scaledAvg),
          scale: 1,
        );
      }
    }
  }

  final last28Days = <HeatmapDay>[
    for (var offset = 27; offset >= 0; offset--)
      () {
        final day = DateTime.utc(today.year, today.month, today.day - offset);
        return (day: day, total: dailyTotals[day]);
      }(),
  ];

  final badges = [
    for (final badge in MilestoneBadge.values)
      if (longest >= badge.requiredDays) badge,
  ];

  return TrackerInsights(
    currentStreakDays: current,
    longestStreakDays: longest,
    personalRecord: personalRecord,
    mostProductiveWeekday: productiveWeekday,
    mostProductiveDayAvg: productiveAvg,
    last28Days: List.unmodifiable(last28Days),
    badges: List.unmodifiable(badges),
  );
}

double _pow10Double(int scale) {
  var result = 1.0;
  for (var i = 0; i < scale; i++) {
    result *= 10.0;
  }
  return result;
}

Set<DateTime> _capMonthlyRestDays(Set<DateTime> raw) {
  if (raw.isEmpty) return const {};
  final sorted = [for (final d in raw) DateTime.utc(d.year, d.month, d.day)]
    ..sort();
  final counts = <(int, int), int>{};
  final kept = <DateTime>{};
  for (final day in sorted) {
    final key = (day.year, day.month);
    final used = counts[key] ?? 0;
    if (used < 2) {
      counts[key] = used + 1;
      kept.add(day);
    }
  }
  return kept;
}

class PaceProjection {
  const PaceProjection({
    required this.projectedTotal,
    required this.targetTotal,
    required this.projectedPercent,
    required this.elapsedDays,
    required this.totalDays,
  });

  final ExactDecimal projectedTotal;
  final ExactDecimal targetTotal;
  final int projectedPercent;
  final int elapsedDays;
  final int totalDays;
}

/// Computes linear end-of-month pace projection when >= 3 active days exist this month.
PaceProjection? computeMonthlyPaceProjection(
  Tracker tracker,
  Iterable<TrackingEntry> entries,
  ExactDecimal monthlyTarget,
  DateTime now,
) {
  final primary = tracker.primaryMetric;
  if (tracker.isSensitive ||
      monthlyTarget.isZero ||
      monthlyTarget.isNegative ||
      !primary.kind.isNumeric) {
    return null;
  }

  final localNow = now.toLocal();
  final monthStart = DateTime(localNow.year, localNow.month, 1);
  final nextMonthStart = DateTime(localNow.year, localNow.month + 1, 1);
  final totalDays = DateTime(localNow.year, localNow.month + 1, 0).day;
  final elapsedDays = localNow.day.clamp(1, totalDays);

  var monthTotal = ExactDecimal.zero;
  final activeMonthDays = <DateTime>{};

  for (final entry in entries) {
    if (entry.trackerId != tracker.id) continue;
    final local = entry.recordedAt.toLocal();
    final day = DateTime(local.year, local.month, local.day);
    if (day.isBefore(monthStart) || !day.isBefore(nextMonthStart)) continue;

    final typed = entry.values[primary.key];
    if (typed is NumericMetricValue) {
      monthTotal = monthTotal + typed.value;
      activeMonthDays.add(day);
    } else if (typed is BooleanMetricValue) {
      if (typed.value) {
        monthTotal = monthTotal + ExactDecimal.fromBigInt(BigInt.one);
        activeMonthDays.add(day);
      }
    } else if (entry.hundredths > 0) {
      monthTotal =
          monthTotal +
          ExactDecimal.fromScaled(BigInt.from(entry.hundredths), scale: 2);
      activeMonthDays.add(day);
    }
  }

  if (activeMonthDays.length < 3) return null;

  final totalDouble =
      monthTotal.scaled.toDouble() / _pow10Double(monthTotal.scale);
  final projectedDouble = (totalDouble / elapsedDays) * totalDays;
  final targetDouble =
      monthlyTarget.scaled.toDouble() / _pow10Double(monthlyTarget.scale);
  final percent = ((projectedDouble / targetDouble) * 100).round();

  return PaceProjection(
    projectedTotal: ExactDecimal.fromScaled(
      BigInt.from((projectedDouble * 10).round()),
      scale: 1,
    ),
    targetTotal: monthlyTarget,
    projectedPercent: percent,
    elapsedDays: elapsedDays,
    totalDays: totalDays,
  );
}
