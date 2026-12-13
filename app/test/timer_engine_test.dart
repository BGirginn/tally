import 'package:flutter_test/flutter_test.dart';
import 'package:tally/features/tracking/domain/timer_engine.dart';

void main() {
  test(
    'splits Istanbul midnight crossing with exact largest-remainder tie',
    () {
      final segment = TimerSegment(
        ordinal: 0,
        startedAtUtc: DateTime.utc(2026, 12, 9, 20, 59, 59),
        endedAtUtc: DateTime.utc(2026, 12, 9, 21, 0, 1),
        elapsedMs: 2001,
      );
      final slices = splitTimerSegmentByDay(
        segment,
        offsetAtUtc: (_) => const Duration(hours: 3),
      );
      expect(slices, [
        (day: DateTime.utc(2026, 12, 9), elapsedMs: 1001),
        (day: DateTime.utc(2026, 12, 10), elapsedMs: 1000),
      ]);
    },
  );

  test(
    'preserves full duration across New York DST fall-back repeated hour',
    () {
      // 2026-11-01 06:00Z is the EDT (-4h) -> EST (-5h) transition.
      final transitionUtc = DateTime.utc(2026, 11, 1, 6, 0, 0);
      final segment = TimerSegment(
        ordinal: 0,
        startedAtUtc: DateTime.utc(2026, 11, 1, 5, 30, 0),
        endedAtUtc: DateTime.utc(2026, 11, 1, 6, 30, 0),
        elapsedMs: 3600000,
      );
      final slices = splitTimerSegmentByDay(
        segment,
        offsetAtUtc: (utc) => utc.isBefore(transitionUtc)
            ? const Duration(hours: -4)
            : const Duration(hours: -5),
      );
      expect(slices, [(day: DateTime.utc(2026, 11, 1), elapsedMs: 3600000)]);
    },
  );

  test('handles Goose Bay midnight rollback and Apia calendar skip', () {
    // America/Goose_Bay 1987-10-25 00:01 ADT (-3h) -> 23:01 AST (-4h) at 03:01Z.
    final gooseTransition = DateTime.utc(1987, 10, 25, 3, 1);
    final gooseSegment = TimerSegment(
      ordinal: 0,
      startedAtUtc: DateTime.utc(1987, 10, 25, 2, 59),
      endedAtUtc: DateTime.utc(1987, 10, 25, 4, 1),
      elapsedMs: 3720000,
    );
    final gooseSlices = splitTimerSegmentByDay(
      gooseSegment,
      offsetAtUtc: (utc) => utc.isBefore(gooseTransition)
          ? const Duration(hours: -3)
          : const Duration(hours: -4),
    );
    expect(gooseSlices, [
      (day: DateTime.utc(1987, 10, 24), elapsedMs: 3600000),
      (day: DateTime.utc(1987, 10, 25), elapsedMs: 120000),
    ]);

    // Pacific/Apia skipped 2011-12-30 at 2011-12-30 10:00Z (-10h -> +14h).
    final apiaTransition = DateTime.utc(2011, 12, 30, 10, 0);
    final apiaSegment = TimerSegment(
      ordinal: 0,
      startedAtUtc: DateTime.utc(2011, 12, 30, 9, 50),
      endedAtUtc: DateTime.utc(2011, 12, 30, 10, 10),
      elapsedMs: 1200000,
    );
    final apiaSlices = splitTimerSegmentByDay(
      apiaSegment,
      offsetAtUtc: (utc) => utc.isBefore(apiaTransition)
          ? const Duration(hours: -10)
          : const Duration(hours: 14),
    );
    expect(apiaSlices, [
      (day: DateTime.utc(2011, 12, 29), elapsedMs: 600000),
      (day: DateTime.utc(2011, 12, 31), elapsedMs: 600000),
    ]);
  });

  test('rejects clock drift beyond tolerance and validates segment rules', () {
    final drifted = TimerSegment(
      ordinal: 0,
      startedAtUtc: DateTime.utc(2026, 12, 9, 20, 59, 59),
      endedAtUtc: DateTime.utc(2026, 12, 9, 21, 0, 1),
      elapsedMs: 4001,
    );
    expect(drifted.isConsistent, isFalse);
    expect(
      () => splitTimerSegmentByDay(
        drifted,
        offsetAtUtc: (_) => const Duration(hours: 3),
      ),
      throwsA(isA<TimerClockDriftFailure>()),
    );

    final overlapping = [
      TimerSegment(
        ordinal: 0,
        startedAtUtc: DateTime.utc(2026, 12, 10, 10, 0),
        endedAtUtc: DateTime.utc(2026, 12, 10, 10, 10),
        elapsedMs: 600000,
      ),
      TimerSegment(
        ordinal: 1,
        startedAtUtc: DateTime.utc(2026, 12, 10, 10, 9),
        endedAtUtc: DateTime.utc(2026, 12, 10, 10, 15),
        elapsedMs: 360000,
      ),
    ];
    expect(
      validateTimerSegments(overlapping),
      isA<TimerSegmentValidationFailure>(),
    );
  });

  test('TimerDraft supports monotonic drift detection and kill/restart UTC fallback', () {
    final started = DateTime.utc(2026, 12, 12, 9, 0, 0);
    final runningWithMono = TimerDraft(
      id: 'd-1',
      trackerId: 1,
      metricKey: 'duration',
      activeStartedAtUtc: started,
      activeMonotonicStartMs: 10000,
      updatedAtUtc: started,
    );
    expect(
      runningWithMono.totalElapsedMs(
        nowUtc: started.add(const Duration(seconds: 5)),
        currentMonotonicMs: 15000,
      ),
      5000,
    );
    expect(
      runningWithMono.hasClockDrift(
        nowUtc: started.add(const Duration(seconds: 5)),
        currentMonotonicMs: 15000,
      ),
      isFalse,
    );
    // Wall clock jumped 10s ahead relative to monotonic 5s -> drift detected.
    expect(
      runningWithMono.hasClockDrift(
        nowUtc: started.add(const Duration(seconds: 15)),
        currentMonotonicMs: 15000,
      ),
      isTrue,
    );

    // After app kill/restart, monotonic anchor is null; UTC wall clock resumes.
    final restarted = TimerDraft(
      id: 'd-1',
      trackerId: 1,
      metricKey: 'duration',
      activeStartedAtUtc: started,
      updatedAtUtc: started,
    );
    expect(
      restarted.totalElapsedMs(
        nowUtc: started.add(const Duration(seconds: 30)),
      ),
      30000,
    );
    expect(
      timerSecondsDecimal(1500, precision: 3).toCanonicalString(),
      '1.500',
    );
    expect(timerSecondsDecimal(5000, precision: 0).toCanonicalString(), '5');
  });
}
