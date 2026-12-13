import 'metric_catalog.dart';

const maxTimerSegments = 100;
const maxTimerSegmentElapsedMs = 86400000;
const timerClockDriftToleranceMs = 2000;

sealed class TimerValidationFailure implements Exception {
  const TimerValidationFailure(this.message);

  final String message;

  @override
  String toString() => 'TimerValidationFailure: $message';
}

final class TimerSegmentValidationFailure extends TimerValidationFailure {
  const TimerSegmentValidationFailure(super.message);
}

final class TimerClockDriftFailure extends TimerValidationFailure {
  const TimerClockDriftFailure(super.message);
}

class TimerSegment {
  TimerSegment({
    required this.ordinal,
    required DateTime startedAtUtc,
    required DateTime endedAtUtc,
    required this.elapsedMs,
  }) : startedAtUtc = startedAtUtc.toUtc(),
       endedAtUtc = endedAtUtc.toUtc();

  factory TimerSegment.fromJson(Map<String, dynamic> json) => TimerSegment(
    ordinal: json['ordinal'] as int,
    startedAtUtc: DateTime.parse(json['startedAtUtc'] as String),
    endedAtUtc: DateTime.parse(json['endedAtUtc'] as String),
    elapsedMs: json['elapsedMs'] as int,
  );

  final int ordinal;
  final DateTime startedAtUtc;
  final DateTime endedAtUtc;
  final int elapsedMs;

  int get wallMs => endedAtUtc.difference(startedAtUtc).inMilliseconds;

  bool get isConsistent {
    if (!endedAtUtc.isAfter(startedAtUtc)) return false;
    if (elapsedMs < 1 || elapsedMs > maxTimerSegmentElapsedMs) return false;
    final wallExactMs =
        endedAtUtc.difference(startedAtUtc).inMicroseconds / 1000;
    return (wallExactMs - elapsedMs).abs() <= timerClockDriftToleranceMs;
  }

  Map<String, Object> toJson() => {
    'ordinal': ordinal,
    'startedAtUtc': startedAtUtc.toUtc().toIso8601String(),
    'endedAtUtc': endedAtUtc.toUtc().toIso8601String(),
    'elapsedMs': elapsedMs,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TimerSegment &&
          ordinal == other.ordinal &&
          startedAtUtc == other.startedAtUtc &&
          endedAtUtc == other.endedAtUtc &&
          elapsedMs == other.elapsedMs;

  @override
  int get hashCode => Object.hash(ordinal, startedAtUtc, endedAtUtc, elapsedMs);
}

class TimerDraft {
  TimerDraft({
    required this.id,
    required this.trackerId,
    required this.metricKey,
    DateTime? activeStartedAtUtc,
    this.activeMonotonicStartMs,
    List<TimerSegment> completedSegments = const [],
    required DateTime updatedAtUtc,
  }) : activeStartedAtUtc = activeStartedAtUtc?.toUtc(),
       completedSegments = List.unmodifiable(completedSegments),
       updatedAtUtc = updatedAtUtc.toUtc();

  final String id;
  final int trackerId;
  final String metricKey;
  final DateTime? activeStartedAtUtc;
  final int? activeMonotonicStartMs;
  final List<TimerSegment> completedSegments;
  final DateTime updatedAtUtc;

  bool get isRunning => activeStartedAtUtc != null;

  int get completedElapsedMs {
    var total = 0;
    for (final segment in completedSegments) {
      total += segment.elapsedMs;
    }
    return total;
  }

  int activeElapsedMs({required DateTime nowUtc, int? currentMonotonicMs}) {
    final started = activeStartedAtUtc;
    if (started == null) return 0;
    if (activeMonotonicStartMs != null && currentMonotonicMs != null) {
      final monoDelta = currentMonotonicMs - activeMonotonicStartMs!;
      if (monoDelta > 0) return monoDelta;
    }
    final wallDelta = nowUtc.toUtc().difference(started).inMilliseconds;
    return wallDelta < 0 ? 0 : wallDelta;
  }

  int totalElapsedMs({required DateTime nowUtc, int? currentMonotonicMs}) =>
      completedElapsedMs +
      activeElapsedMs(nowUtc: nowUtc, currentMonotonicMs: currentMonotonicMs);

  bool hasClockDrift({required DateTime nowUtc, int? currentMonotonicMs}) {
    for (final segment in completedSegments) {
      if (!segment.isConsistent) return true;
    }
    final started = activeStartedAtUtc;
    if (started == null) return false;
    final utcNow = nowUtc.toUtc();
    if (utcNow.isBefore(started)) return true;
    final wallMs = utcNow.difference(started).inMilliseconds;
    if (wallMs > maxTimerSegmentElapsedMs) return true;
    if (activeMonotonicStartMs != null && currentMonotonicMs != null) {
      final monoMs = currentMonotonicMs - activeMonotonicStartMs!;
      if (monoMs < 0) return true;
      if ((wallMs - monoMs).abs() > timerClockDriftToleranceMs) return true;
    }
    return false;
  }
}

TimerValidationFailure? validateTimerSegments(List<TimerSegment> segments) {
  if (segments.isEmpty || segments.length > maxTimerSegments) {
    return const TimerSegmentValidationFailure(
      'Timer entry must contain between 1 and 100 segments.',
    );
  }
  DateTime? previousEnd;
  for (var index = 0; index < segments.length; index++) {
    final segment = segments[index];
    if (segment.ordinal != index) {
      return const TimerSegmentValidationFailure(
        'Timer segments must be contiguous starting at ordinal 0.',
      );
    }
    if (!segment.endedAtUtc.isAfter(segment.startedAtUtc)) {
      return const TimerSegmentValidationFailure(
        'Timer segment end must be after start.',
      );
    }
    if (segment.elapsedMs < 1 || segment.elapsedMs > maxTimerSegmentElapsedMs) {
      return const TimerSegmentValidationFailure(
        'Timer segment duration must be between 1 ms and 24 hours.',
      );
    }
    if (previousEnd != null && segment.startedAtUtc.isBefore(previousEnd)) {
      return const TimerSegmentValidationFailure(
        'Timer segments cannot overlap.',
      );
    }
    previousEnd = segment.endedAtUtc;
  }
  return null;
}

typedef DayElapsedSlice = ({DateTime day, int elapsedMs});

/// Exact Dart port of `app_private.split_timer_segment`.
List<DayElapsedSlice> splitTimerSegmentByDay(
  TimerSegment segment, {
  required Duration Function(DateTime utcInstant) offsetAtUtc,
}) {
  if (!segment.isConsistent) {
    throw const TimerClockDriftFailure(
      'Timer interval requires correction before splitting.',
    );
  }

  final started = segment.startedAtUtc;
  final ended = segment.endedAtUtc;
  final boundaries = <DateTime>[started];
  var probe = started;
  var oldOffset = offsetAtUtc(started);

  while (probe.isBefore(ended)) {
    final candidate = probe.add(const Duration(hours: 1));
    final nextProbe = candidate.isAfter(ended) ? ended : candidate;
    final nextOffset = offsetAtUtc(nextProbe);
    if (oldOffset != nextOffset) {
      var low = probe;
      var high = nextProbe;
      while (high.difference(low) > const Duration(microseconds: 1)) {
        final halfUs = high.difference(low).inMicroseconds ~/ 2;
        final midpoint = low.add(Duration(microseconds: halfUs));
        if (offsetAtUtc(midpoint) == oldOffset) {
          low = midpoint;
        } else {
          high = midpoint;
        }
      }
      if (high.isBefore(ended)) {
        boundaries.add(high);
      }
    }
    probe = nextProbe;
    oldOffset = nextOffset;
  }
  boundaries.add(ended);

  final bucketOverlapUs = <DateTime, BigInt>{};
  final bucketFirstAt = <DateTime, DateTime>{};

  for (var i = 0; i < boundaries.length - 1; i++) {
    final spanStart = boundaries[i];
    final spanEnd = boundaries[i + 1];
    if (!spanEnd.isAfter(spanStart)) continue;

    final spanOffset = offsetAtUtc(spanStart);
    final localStart = spanStart.add(spanOffset);
    final localEnd = localStart.add(spanEnd.difference(spanStart));

    var midnight = DateTime.utc(
      localStart.year,
      localStart.month,
      localStart.day,
    );
    while (midnight.isBefore(localEnd)) {
      final nextMidnight = DateTime.utc(
        midnight.year,
        midnight.month,
        midnight.day + 1,
      );
      final overlapStart = localStart.isAfter(midnight) ? localStart : midnight;
      final overlapEnd = localEnd.isBefore(nextMidnight)
          ? localEnd
          : nextMidnight;
      final overlapUs = BigInt.from(
        overlapEnd.difference(overlapStart).inMicroseconds,
      );
      if (overlapUs > BigInt.zero) {
        final beganAt = spanStart.add(overlapStart.difference(localStart));
        bucketOverlapUs.update(
          midnight,
          (existing) => existing + overlapUs,
          ifAbsent: () => overlapUs,
        );
        final prevFirst = bucketFirstAt[midnight];
        if (prevFirst == null || beganAt.isBefore(prevFirst)) {
          bucketFirstAt[midnight] = beganAt;
        }
      }
      midnight = nextMidnight;
    }
  }

  final wallUs = BigInt.from(ended.difference(started).inMicroseconds);
  final measuredMs = BigInt.from(segment.elapsedMs);
  final allocations = <_DayAllocation>[];
  var floorSum = 0;

  for (final entry in bucketOverlapUs.entries) {
    final weightedUs = entry.value * measuredMs;
    final floorMs = (weightedUs ~/ wallUs).toInt();
    final remainder = weightedUs % wallUs;
    floorSum += floorMs;
    allocations.add(
      _DayAllocation(
        day: entry.key,
        floorMs: floorMs,
        remainder: remainder,
        firstAt: bucketFirstAt[entry.key]!,
      ),
    );
  }

  final extraMs = segment.elapsedMs - floorSum;
  final byPriority = List<_DayAllocation>.from(allocations)
    ..sort((a, b) {
      final remOrder = b.remainder.compareTo(a.remainder);
      if (remOrder != 0) return remOrder;
      return a.firstAt.compareTo(b.firstAt);
    });
  for (var i = 0; i < extraMs; i++) {
    byPriority[i].floorMs += 1;
  }

  allocations.sort((a, b) => a.day.compareTo(b.day));
  return [
    for (final item in allocations) (day: item.day, elapsedMs: item.floorMs),
  ];
}

Map<DateTime, int> splitTimerSegmentsByDay(
  List<TimerSegment> segments, {
  required Duration Function(DateTime utcInstant) offsetAtUtc,
}) {
  final totals = <DateTime, int>{};
  for (final segment in segments) {
    for (final slice in splitTimerSegmentByDay(
      segment,
      offsetAtUtc: offsetAtUtc,
    )) {
      totals.update(
        slice.day,
        (existing) => existing + slice.elapsedMs,
        ifAbsent: () => slice.elapsedMs,
      );
    }
  }
  return totals;
}

ExactDecimal timerSecondsDecimal(int totalElapsedMs, {required int precision}) {
  RangeError.checkValueInInterval(precision, 0, 3, 'precision');
  if (totalElapsedMs <= 0) return ExactDecimal.zero;
  if (precision == 3) {
    return ExactDecimal.fromScaled(BigInt.from(totalElapsedMs), scale: 3);
  }
  final divisor = switch (precision) {
    0 => 1000,
    1 => 100,
    2 => 10,
    _ => 1,
  };
  var rounded = (totalElapsedMs + divisor ~/ 2) ~/ divisor;
  if (rounded == 0) rounded = 1;
  return ExactDecimal.fromScaled(BigInt.from(rounded), scale: precision);
}

class _DayAllocation {
  _DayAllocation({
    required this.day,
    required this.floorMs,
    required this.remainder,
    required this.firstAt,
  });

  final DateTime day;
  int floorMs;
  final BigInt remainder;
  final DateTime firstAt;
}
