import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tally/core/failures.dart';
import 'package:tally/features/tracking/domain/checklist_and_derived.dart';
import 'package:tally/features/tracking/domain/goal_engine.dart';
import 'package:tally/features/tracking/domain/insights_engine.dart';
import 'package:tally/features/tracking/domain/metric_catalog.dart';
import 'package:tally/features/tracking/domain/timer_engine.dart';
import 'package:tally/features/tracking/domain/tracking_models.dart';

Object? _resolveJsonPointer(Map<String, dynamic> root, String pointer) {
  if (!pointer.startsWith('#/')) return null;
  final segments = pointer.substring(2).split('/');
  Object? current = root;
  for (final rawSeg in segments) {
    final seg = rawSeg.replaceAll('~1', '/').replaceAll('~0', '~');
    if (current is Map<String, dynamic> && current.containsKey(seg)) {
      current = current[seg];
    } else if (current is List) {
      final idx = int.tryParse(seg);
      if (idx == null || idx < 0 || idx >= current.length) return null;
      current = current[idx];
    } else {
      return null;
    }
  }
  return current;
}

void _collectRefs(Object? node, List<String> refs) {
  if (node is Map<String, dynamic>) {
    final ref = node[r'$ref'];
    if (ref is String) refs.add(ref);
    for (final v in node.values) {
      _collectRefs(v, refs);
    }
  } else if (node is List) {
    for (final item in node) {
      _collectRefs(item, refs);
    }
  }
}

void main() {
  test('API-01: OpenAPI 3.1 spec resolves all internal refs and unique operationIds', () {
    final candidate = File('../project-production/implementation/openapi.json');
    final specFile = candidate.existsSync()
        ? candidate
        : File('project-production/implementation/openapi.json');
    expect(specFile.existsSync(), isTrue);

    final doc = jsonDecode(specFile.readAsStringSync()) as Map<String, dynamic>;
    expect(doc['openapi'].toString().startsWith('3.1'), isTrue);

    // Every internal $ref resolves to an actual node in components.
    final refs = <String>[];
    _collectRefs(doc, refs);
    expect(refs, isNotEmpty);
    for (final ref in refs) {
      final target = _resolveJsonPointer(doc, ref);
      expect(target, isNotNull, reason: 'Unresolved OpenAPI \$ref: $ref');
    }

    // Every path operation has a unique operationId and non-empty responses.
    final paths = doc['paths'] as Map<String, dynamic>;
    final seenOpIds = <String>{};
    const httpMethods = {'get', 'post', 'put', 'patch', 'delete'};
    for (final pathEntry in paths.entries) {
      final pathObj = pathEntry.value as Map<String, dynamic>;
      for (final methodEntry in pathObj.entries) {
        if (!httpMethods.contains(methodEntry.key)) continue;
        final op = methodEntry.value as Map<String, dynamic>;
        final opId = op['operationId'] as String?;
        expect(
          opId,
          isNotNull,
          reason: 'Missing operationId at ${pathEntry.key}',
        );
        expect(
          seenOpIds.add(opId!),
          isTrue,
          reason: 'Duplicate operationId: $opId',
        );
        final responses = op['responses'] as Map<String, dynamic>?;
        expect(responses, isNotNull);
        expect(responses!.isNotEmpty, isTrue);
      }
    }
    expect(seenOpIds.length, greaterThanOrEqualTo(10));
  });

  test('Shared oracle parity: computable sequences, empty vs 0, DST split, weekStart & derived constraints', () {
    final fixtureFile = File('test/fixtures/oracle_fixtures.json').existsSync()
        ? File('test/fixtures/oracle_fixtures.json')
        : File('app/test/fixtures/oracle_fixtures.json');
    expect(fixtureFile.existsSync(), isTrue);
    final fixture =
        jsonDecode(fixtureFile.readAsStringSync()) as Map<String, dynamic>;

    // 1. Computable sequence [0, 3], empty, [9] -> sum 12, heatmap empty=null, edit 9->6 -> sum 9.
    final comp = fixture['computable_sequence'] as Map<String, dynamic>;
    final tracker = Tracker(
      id: 10,
      name: 'Pages',
      unit: 'sayfa',
      metrics: [
        MetricDefinition(
          id: 'm-pages',
          key: 'pages',
          kind: MetricKind.number,
          dimensionKey: 'pages',
          label: 'Sayfa',
          unit: 'sayfa',
          precision: 2,
          defaultAggregation: MetricAggregation.sum,
        ),
      ],
    );
    final rawDays = comp['day_entries'] as List<dynamic>;
    final entries = [
      for (var i = 0; i < rawDays.length; i++)
        () {
          final row = rawDays[i] as Map<String, dynamic>;
          final dec = ExactDecimal.tryParse(
            row['amount'] as String,
            maxScale: 2,
          )!;
          return TrackingEntry(
            10,
            row['hundredths'] as int,
            DateTime.parse(
              row['recordedAt'] as String? ?? row['day'] as String,
            ),
            id: 'e-$i',
            values: {'pages': NumericMetricValue(dec)},
          );
        }(),
    ];

    final monthGoal = TrackerGoal(
      id: 'g-oracle',
      trackerId: 10,
      metricKey: 'pages',
      comparator: GoalComparator.gte,
      period: GoalPeriod.month,
      target: ExactDecimal.tryParse('20', maxScale: 0)!,
    );
    final dec3Local = DateTime(2026, 12, 3, 18);
    final evalBefore = evaluateTrackerGoal(
      monthGoal,
      entries,
      tracker,
      dec3Local,
    );
    expect(
      evalBefore.observedTotal.format(decimalSeparator: '.'),
      comp['expected_sum_before'],
    );
    expect(evalBefore.activeDays, 2); // Dec 1 and Dec 3

    final insights = computeTrackerInsights(tracker, entries, dec3Local);
    // Heatmap offsets: index 27 is Dec 3, index 26 is Dec 2 (empty -> null!), index 25 is Dec 1 (3)
    expect(insights.last28Days[26].total, isNull);
    expect(insights.last28Days[25].total?.format(decimalSeparator: '.'), '3');
    expect(insights.last28Days[27].total?.format(decimalSeparator: '.'), '9');

    final editedEntries = [
      entries[0],
      entries[1],
      TrackingEntry(
        10,
        600,
        entries[2].recordedAt,
        id: entries[2].id,
        values: {
          'pages': NumericMetricValue(ExactDecimal.tryParse('6', maxScale: 0)!),
        },
      ),
    ];
    final evalAfter = evaluateTrackerGoal(
      monthGoal,
      editedEntries,
      tracker,
      dec3Local,
    );
    expect(
      evalAfter.observedTotal.format(decimalSeparator: '.'),
      comp['expected_sum_after_edit'],
    );

    // 2. Goal empty vs 0 on lte cap, and weekStart boundary switch (Monday vs Sunday).
    final capGoal = TrackerGoal(
      id: 'g-cap',
      trackerId: 10,
      metricKey: 'pages',
      comparator: GoalComparator.lte,
      period: GoalPeriod.week,
      target: ExactDecimal.tryParse('5', maxScale: 0)!,
    );
    expect(
      evaluateTrackerGoal(capGoal, const [], tracker, dec3Local).status,
      GoalStatus.noData,
    );
    expect(
      evaluateTrackerGoal(
        capGoal,
        [entries[0]], // explicit 0 entry on Dec 1
        tracker,
        dec3Local,
      ).status,
      GoalStatus.inProgress,
    );

    // Sunday Dec 6 vs Monday Dec 7: weekStart=Sunday places Dec 6 in the new week, Monday keeps Dec 6 in prior week.
    final sunDec6 = DateTime(2026, 12, 6, 12);
    final wSun = localGoalWindow(
      GoalPeriod.week,
      sunDec6,
      weekStart: DateTime.sunday,
    );
    expect(wSun.start, DateTime(2026, 12, 6));
    final wMon = localGoalWindow(
      GoalPeriod.week,
      sunDec6,
      weekStart: DateTime.monday,
    );
    expect(wMon.start, DateTime(2026, 11, 30));

    // 3. Timer UTC day split exact ms conservation & mass sum rejection.
    final split = splitTimerSegmentByDay(
      TimerSegment(
        ordinal: 0,
        startedAtUtc: DateTime.utc(2026, 12, 10, 23, 50),
        endedAtUtc: DateTime.utc(2026, 12, 11, 0, 10),
        elapsedMs: 1200000,
      ),
      offsetAtUtc: (_) => Duration.zero,
    );
    expect(split.fold<int>(0, (s, p) => s + p.elapsedMs), 1200000);
    expect(split, hasLength(2));
    expect(split[0].elapsedMs, 600000);
    expect(split[1].elapsedMs, 600000);

    expect(
      allowedAggregationsForKind(MetricKind.mass)
          .contains(MetricAggregation.sum),
      isFalse,
    );

    // 4. Derived formula rejects cross-dimension without bypass.
    expect(
      () => evaluateDerivedMetric(
        spec: const DerivedMetricSpec(
          key: 'bad_mix',
          label: 'Bad',
          op: DerivedFormulaOp.differenceOf,
          inputKeys: ['pages', 'kg'],
        ),
        metrics: [
          tracker.primaryMetric,
          MetricDefinition(
            id: 'm-kg',
            key: 'kg',
            kind: MetricKind.mass,
            dimensionKey: 'mass',
            label: 'Kilo',
            unit: 'g',
            sensitive: true,
          ),
        ],
        values: {
          'pages': NumericMetricValue(
            ExactDecimal.tryParse('10', maxScale: 0)!,
          ),
          'kg': NumericMetricValue(
            ExactDecimal.tryParse('70000', maxScale: 0)!,
          ),
        },
      ),
      throwsA(isA<ValidationFailure>()),
    );
  });
}
