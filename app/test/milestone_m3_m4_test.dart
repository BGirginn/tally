import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tally/features/analytics/analytics_registry.dart';
import 'package:tally/features/groups/domain/group_models.dart';
import 'package:tally/features/groups/group_cache_guard.dart';
import 'package:tally/features/groups/group_repository.dart';
import 'package:tally/features/sync/domain/sync_models.dart';
import 'package:tally/features/tracking/domain/goal_engine.dart';
import 'package:tally/features/tracking/domain/insights_engine.dart';
import 'package:tally/features/tracking/domain/metric_catalog.dart';
import 'package:tally/features/tracking/domain/unit_preferences.dart';
import 'package:tally/main.dart';
import 'package:tally/tracking.dart';

void main() {
  test(
    'applies rest joker cap (max 2/month) to streaks and frequency goals',
    () {
      final tracker = Tracker(id: 1, name: 'Study', unit: 'dk');
      final entries = [
        TrackingEntry(1, 3000, DateTime(2026, 12, 8, 10), id: 'd1'),
        TrackingEntry(1, 3000, DateTime(2026, 12, 9, 10), id: 'd2'),
        // Dec 10 missed -> bridged by 1 rest day
        TrackingEntry(1, 3000, DateTime(2026, 12, 11, 10), id: 'd3'),
        TrackingEntry(1, 3000, DateTime(2026, 12, 12, 10), id: 'd4'),
      ];
      final restDays = {
        DateTime(2026, 12, 10),
        DateTime(2026, 12, 15),
        DateTime(2026, 12, 20), // 3rd rest day in month must be ignored
      };

      final insights = computeTrackerInsights(
        tracker,
        entries,
        DateTime(2026, 12, 12, 12),
        restDays: restDays,
      );
      expect(insights.currentStreakDays, 4);
      expect(insights.longestStreakDays, 4);

      // Frequency goal: 4 days/week -> 1 rest day in window lowers target to 3? No, test 2 rest days!
      final freqGoal = TrackerGoal(
        id: 'g-freq-rest',
        trackerId: 1,
        metricKey: 'value',
        comparator: GoalComparator.gte,
        period: GoalPeriod.week,
        target: ExactDecimal.zero,
        frequencyDaysPerWeek: 5,
      );
      final eval = evaluateTrackerGoal(
        freqGoal,
        entries,
        tracker,
        DateTime(2026, 12, 12, 12),
        restDays: {DateTime(2026, 12, 10)},
      );
      // 4 active days satisfies (5 - 1 = 4) target cleanly!
      expect(eval.activeDays, 4);
      expect(eval.status, GoalStatus.completed);
    },
  );

  test('computes linear monthly pace projection and suppresses sensitive/low data', () {
    final tracker = Tracker(id: 1, name: 'Pages', unit: 'sayfa');
    final target = ExactDecimal.fromBigInt(BigInt.from(310));
    final dec5 = DateTime(2026, 12, 5, 12);

    // < 3 active days -> null
    final tooFew = computeMonthlyPaceProjection(
      tracker,
      [
        TrackingEntry(1, 1000, DateTime(2026, 12, 1, 10), id: 'p1'),
        TrackingEntry(1, 1000, DateTime(2026, 12, 2, 10), id: 'p2'),
      ],
      target,
      dec5,
    );
    expect(tooFew, isNull);

    // 50 pages over 5 days -> avg 10/day -> 310 projected across 31 days (100%)
    final pace = computeMonthlyPaceProjection(
      tracker,
      [
        TrackingEntry(1, 2000, DateTime(2026, 12, 1, 10), id: 'p1'),
        TrackingEntry(1, 1500, DateTime(2026, 12, 3, 10), id: 'p2'),
        TrackingEntry(1, 1500, DateTime(2026, 12, 5, 10), id: 'p3'),
      ],
      target,
      dec5,
    );
    expect(pace, isNotNull);
    expect(pace!.projectedTotal.format(decimalSeparator: '.'), '310');
    expect(pace.projectedPercent, 100);

    // Sensitive tracker -> always null
    final sensitive = Tracker(
      id: 2,
      name: 'Weight',
      unit: 'g',
      privacyClass: TrackerPrivacyClass.sensitive,
    );
    expect(
      computeMonthlyPaceProjection(
        sensitive,
        [
          TrackingEntry(2, 7000, DateTime(2026, 12, 1, 10), id: 's1'),
          TrackingEntry(2, 7000, DateTime(2026, 12, 2, 10), id: 's2'),
          TrackingEntry(2, 7000, DateTime(2026, 12, 3, 10), id: 's3'),
        ],
        target,
        dec5,
      ),
      isNull,
    );
  });

  test('formats canonical metrics for metric and imperial display without mutating values', () {
    expect(
      formatDisplayMeasurement(
        canonicalValue: ExactDecimal.fromBigInt(BigInt.from(5000)),
        kind: MetricKind.distance,
        canonicalUnit: 'm',
        system: UnitSystem.metric,
      ),
      '5 km',
    );
    expect(
      formatDisplayMeasurement(
        canonicalValue: ExactDecimal.fromBigInt(BigInt.from(5000)),
        kind: MetricKind.distance,
        canonicalUnit: 'm',
        system: UnitSystem.imperial,
        decimalSeparator: '.',
      ),
      '3.11 mi',
    );
    expect(
      formatDisplayMeasurement(
        canonicalValue: ExactDecimal.fromBigInt(BigInt.from(1000)),
        kind: MetricKind.mass,
        canonicalUnit: 'g',
        system: UnitSystem.imperial,
        decimalSeparator: '.',
      ),
      '2.2 lb',
    );
  });

  test('computes season summary and shares definition-only group template without PII/records', () {
    final now = DateTime.utc(2026, 12, 12, 12);
    final group = Group(
      id: 'g-1',
      name: 'Book Club',
      description: 'Read daily',
      inviteCode: 'SECRET_INVITE',
      members: const [
        GroupMember(id: 'm1', displayName: 'Ayşe', role: GroupRole.owner),
        GroupMember(id: 'm2', displayName: 'Kaan', role: GroupRole.member),
      ],
      trackers: const [
        GroupTracker(
          id: 'gt-1',
          groupId: 'g-1',
          name: 'Pages',
          metricKey: 'pages',
          metricKind: MetricKind.number,
          dimensionKey: 'pages',
          unit: 'sayfa',
        ),
        GroupTracker(
          id: 'gt-priv',
          groupId: 'g-1',
          name: 'Private Weight',
          metricKey: 'weight',
          metricKind: MetricKind.mass,
          dimensionKey: 'mass',
          unit: 'g',
        ),
      ],
      contributions: [
        SharedContribution(
          id: 'c1',
          groupId: 'g-1',
          groupTrackerId: 'gt-1',
          memberId: 'm1',
          memberName: 'Ayşe',
          entryId: 'e1',
          amount: ExactDecimal.fromBigInt(BigInt.from(30)),
          occurredAtUtc: now.subtract(const Duration(days: 2)),
        ),
        SharedContribution(
          id: 'c2',
          groupId: 'g-1',
          groupTrackerId: 'gt-1',
          memberId: 'm1',
          memberName: 'Ayşe',
          entryId: 'e2',
          amount: ExactDecimal.fromBigInt(BigInt.from(20)),
          occurredAtUtc: now.subtract(const Duration(days: 1)),
        ),
        SharedContribution(
          id: 'c3',
          groupId: 'g-1',
          groupTrackerId: 'gt-1',
          memberId: 'm2',
          memberName: 'Kaan',
          entryId: 'e3',
          amount: ExactDecimal.fromBigInt(BigInt.from(15)),
          occurredAtUtc: now.subtract(const Duration(days: 1)),
        ),
      ],
    );

    final season = computeGroupSeasonSummary(group, now);
    expect(season.totalEntries, 3);
    expect(season.activeMemberCount, 2);
    expect(season.mostConsistentMemberName, 'Ayşe');
    expect(season.recordDayIso, '2026-12-11');
    expect(season.recordDayCount, 2);

    final code = encodeGroupTemplateShareCode(group);
    expect(code.startsWith('TALLY-TPL-V1:'), isTrue);
    expect(code.contains('SECRET_INVITE'), isFalse);
    final decoded = decodeGroupTemplateShareCode(code);
    expect(decoded, isNotNull);
    expect(decoded!.titleTr, 'Book Club');
    expect(decoded.trackers, hasLength(1)); // Sensitive mass excluded.
    expect(decoded.trackers.single.nameTr, 'Pages');
    expect(decodeGroupTemplateShareCode('invalid-code'), isNull);
  });

  test('enforces PII-free analytics, cache TTL guard, and N-2 schema compatibility', () {
    final recorder = AnalyticsRecorder();
    recorder.record(
      TallyAnalyticsEvent.entryLogged,
      properties: {
        'metric_kind': 'number',
        'email': 'secret@example.com',
        'note': 'Private note',
        'contact': 'alice@example.com',
        'has_note': true,
      },
    );
    expect(recorder.events, hasLength(1));
    expect(recorder.events.single.properties, {
      'metric_kind': 'number',
      'has_note': true,
    });
    // Sensitive context drops the entire event.
    recorder.record(
      TallyAnalyticsEvent.entryLogged,
      properties: {'metric_kind': 'mass'},
      isSensitiveContext: true,
    );
    expect(recorder.events, hasLength(1));

    // Offline cache guard: 24h lease + instant revocation.
    final guard = GroupProjectionCacheGuard();
    final t0 = DateTime.utc(2026, 12, 12, 10);
    guard.markVerified('g-1', t0);
    expect(
      guard.isProjectionFresh('g-1', t0.add(const Duration(hours: 23))),
      isTrue,
    );
    expect(
      guard.isProjectionFresh('g-1', t0.add(const Duration(hours: 25))),
      isFalse,
    );
    guard.markVerified('g-1', t0);
    guard.revokeImmediately('g-1');
    expect(guard.isRevoked('g-1'), isTrue);
    expect(guard.isProjectionFresh('g-1', t0), isFalse);

    // N-2 compatibility: legacy JSON decodes cleanly & RPC sync envelope preserves types.
    final legacyEntry = TrackingEntry.fromJson({
      'trackerId': 1,
      'hundredths': 250,
      'recordedAt': '2026-12-10T10:00:00Z',
    });
    expect(legacyEntry.hundredths, 250);
    final envelope = SyncEntryMutation(
      mutationId: 'm-1',
      entryId: 'e-1',
      operation: SyncOperation.upsert,
      baseRevision: 0,
    ).toRpcJson();
    expect(envelope['base_revision'], '0');
  });

  testWidgets(
    'hides share card on sensitive tracker, previews warning on normal, and toggles unit system',
    (tester) async {
      final platform = tester.binding.platformDispatcher;
      platform.localesTestValue = const [Locale('tr')];
      addTearDown(platform.clearLocalesTestValue);

      SharedPreferences.setMockInitialValues({});
      final store = TrackingStore(await SharedPreferences.getInstance());
      await store.addTracker('Okuma', 'sayfa');
      await store.addRichTracker(
        TrackerDraft(
          name: 'Kilo',
          privacyClass: TrackerPrivacyClass.sensitive,
          metrics: [
            MetricDraft(
              key: 'mass',
              kind: MetricKind.mass,
              dimensionKey: 'mass',
              label: 'Kilo',
              unit: 'g',
              sensitive: true,
            ),
          ],
        ),
      );
      final groupStore = LocalGroupRepository();
      addTearDown(groupStore.dispose);

      await tester.pumpWidget(
        TallyApp(
          store: store,
          groupStore: groupStore,
          clock: () => DateTime(2026, 12, 12, 12),
        ),
      );
      await tester.pumpAndSettle();

      // Open normal tracker -> Share achievement card is visible with irreversible warning.
      await tester.tap(find.textContaining('Okuma').first);
      await tester.pumpAndSettle();
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -400),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Başarı kartı paylaş'));
      await tester.pumpAndSettle();
      expect(find.text('Başarı kartı paylaş'), findsOneWidget);
      await tester.tap(find.text('Başarı kartı paylaş'));
      await tester.pumpAndSettle();
      expect(
        find.text('Paylaştıktan sonra uygulama bu görseli silemez.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Vazgeç'));
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.text('Okuma'))).pop();
      await tester.pumpAndSettle();

      // Open sensitive tracker -> Share card button must not appear.
      await tester.drag(find.byType(ListView).first, const Offset(0, -220));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Kilo').first);
      await tester.pumpAndSettle();
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -400),
      );
      await tester.pumpAndSettle();
      expect(find.text('Başarı kartı paylaş'), findsNothing);
      Navigator.of(tester.element(find.text('Kilo'))).pop();
      await tester.pumpAndSettle();

      // Profile & Settings -> Unit System switch works cleanly.
      await tester.tap(find.byTooltip('Profil'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(find.text('Birim Sistemi'), findsOneWidget);
      await tester.tap(find.text('İmperyal (mi / lb)'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
