import 'package:flutter_test/flutter_test.dart';
import 'package:tally/features/tracking/domain/goal_engine.dart';
import 'package:tally/features/tracking/domain/insights_engine.dart';
import 'package:tally/features/tracking/domain/metric_catalog.dart';
import 'package:tally/features/tracking/domain/tracking_models.dart';

void main() {
  test('evaluates >=, <=, between, =, frequency and noData vs zero', () {
    final tracker = Tracker(
      id: 1,
      name: 'Coffee',
      unit: 'cups',
      metrics: [
        MetricDefinition(
          id: 'm1',
          key: 'cups',
          kind: MetricKind.number,
          dimensionKey: 'cups',
          label: 'Cups',
          unit: 'cups',
          precision: 0,
        ),
      ],
    );
    final now = DateTime(2026, 12, 12, 14);
    final lteGoal = TrackerGoal(
      id: 'g-lte',
      trackerId: 1,
      metricKey: 'cups',
      comparator: GoalComparator.lte,
      period: GoalPeriod.day,
      target: ExactDecimal.tryParse('2')!,
    );

    // Empty data is noData, never auto-completed for lte.
    final emptyEval = evaluateTrackerGoal(lteGoal, const [], tracker, now);
    expect(emptyEval.hasData, isFalse);
    expect(emptyEval.status, GoalStatus.noData);

    // Explicit 0 entry marks hasData=true and lte stays inProgress.
    final zeroEntries = [
      TrackingEntry(
        1,
        0,
        now,
        id: 'e0',
        values: {'cups': NumericMetricValue(ExactDecimal.zero)},
      ),
    ];
    final zeroEval = evaluateTrackerGoal(lteGoal, zeroEntries, tracker, now);
    expect(zeroEval.hasData, isTrue);
    expect(zeroEval.status, GoalStatus.inProgress);

    // Exceeding lte fails.
    final overEntries = [
      TrackingEntry(
        1,
        300,
        now,
        id: 'e1',
        values: {'cups': NumericMetricValue(ExactDecimal.tryParse('3')!)},
      ),
    ];
    expect(
      evaluateTrackerGoal(lteGoal, overEntries, tracker, now).status,
      GoalStatus.failed,
    );

    // Between & eq & weekly frequency.
    final betweenGoal = TrackerGoal(
      id: 'g-bet',
      trackerId: 1,
      metricKey: 'cups',
      comparator: GoalComparator.between,
      period: GoalPeriod.day,
      target: ExactDecimal.tryParse('1')!,
      upperTarget: ExactDecimal.tryParse('3')!,
    );
    expect(
      evaluateTrackerGoal(betweenGoal, overEntries, tracker, now).status,
      GoalStatus.inProgress,
    );

    final eqGoal = TrackerGoal(
      id: 'g-eq',
      trackerId: 1,
      metricKey: 'cups',
      comparator: GoalComparator.eq,
      period: GoalPeriod.day,
      target: ExactDecimal.tryParse('3')!,
    );
    expect(
      evaluateTrackerGoal(eqGoal, overEntries, tracker, now).status,
      GoalStatus.completed,
    );

    final freqGoal = TrackerGoal(
      id: 'g-freq',
      trackerId: 1,
      metricKey: 'cups',
      comparator: GoalComparator.gte,
      period: GoalPeriod.week,
      target: ExactDecimal.zero,
      frequencyDaysPerWeek: 2,
    );
    final weekEntries = [
      TrackingEntry(1, 100, DateTime(2026, 12, 7, 10), id: 'w1'),
      TrackingEntry(1, 100, DateTime(2026, 12, 7, 15), id: 'w2'),
      TrackingEntry(1, 100, DateTime(2026, 12, 9, 10), id: 'w3'),
    ];
    final freqEval = evaluateTrackerGoal(freqGoal, weekEntries, tracker, now);
    expect(freqEval.activeDays, 2);
    expect(freqEval.status, GoalStatus.completed);
  });

  test('computes streaks, personal record, weekday insight and 28-day heatmap', () {
    final tracker = Tracker(id: 1, name: 'Pages', unit: 'sayfa');
    final now = DateTime(2026, 12, 12, 12); // Saturday
    final entries = [
      // Tuesday Dec 8: 2 entries totaling 30
      TrackingEntry(1, 1000, DateTime(2026, 12, 8, 9), id: 'e1'),
      TrackingEntry(1, 2000, DateTime(2026, 12, 8, 18), id: 'e2'),
      // Wednesday Dec 9: 10
      TrackingEntry(1, 1000, DateTime(2026, 12, 9, 12), id: 'e3'),
      // Friday Dec 11 (yesterday): 15
      TrackingEntry(1, 1500, DateTime(2026, 12, 11, 12), id: 'e4'),
    ];

    final insights = computeTrackerInsights(tracker, entries, now);
    // Today (Dec 12) has no entry yet, yesterday (Dec 11) keeps streak 1 alive.
    expect(insights.currentStreakDays, 1);
    expect(insights.longestStreakDays, 2);
    expect(insights.personalRecord?.format(decimalSeparator: '.'), '30');
    expect(insights.mostProductiveWeekday, DateTime.tuesday);
    expect(insights.last28Days, hasLength(28));
    // Dec 10 (no entry) must remain null (not 0).
    expect(insights.last28Days[25].total, isNull);
    expect(insights.last28Days[26].total?.format(decimalSeparator: '.'), '15');

    // Sensitive tracker suppresses record & weekday comparison.
    final sensitive = Tracker(
      id: 2,
      name: 'Weight',
      unit: 'g',
      privacyClass: TrackerPrivacyClass.sensitive,
    );
    final sensitiveInsights = computeTrackerInsights(sensitive, [
      TrackingEntry(2, 7000, DateTime(2026, 12, 8, 9), id: 's1'),
      TrackingEntry(2, 7000, DateTime(2026, 12, 9, 9), id: 's2'),
      TrackingEntry(2, 7000, DateTime(2026, 12, 10, 9), id: 's3'),
    ], now);
    expect(sensitiveInsights.personalRecord, isNull);
    expect(sensitiveInsights.mostProductiveWeekday, isNull);
  });

  test('awards milestone badges and preserves them when streak resets', () {
    final tracker = Tracker(id: 3, name: 'Study', unit: 'dk');
    final start = DateTime(2026, 12, 1, 10);
    final entries = [
      for (var d = 0; d < 7; d++)
        TrackingEntry(3, 3000, start.add(Duration(days: d)), id: 'b-$d'),
    ];

    final activeInsights = computeTrackerInsights(
      tracker,
      entries,
      DateTime(2026, 12, 7, 12),
    );
    expect(activeInsights.currentStreakDays, 7);
    expect(activeInsights.longestStreakDays, 7);
    expect(activeInsights.badges, [MilestoneBadge.streak7]);

    // 3 days later with no new entries: current streak breaks, badge remains.
    final brokenInsights = computeTrackerInsights(
      tracker,
      entries,
      DateTime(2026, 12, 10, 12),
    );
    expect(brokenInsights.currentStreakDays, 0);
    expect(brokenInsights.longestStreakDays, 7);
    expect(brokenInsights.badges, [MilestoneBadge.streak7]);
  });
}
