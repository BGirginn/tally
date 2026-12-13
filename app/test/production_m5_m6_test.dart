import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tally/core/failures.dart';
import 'package:tally/features/account/domain/data_export.dart';
import 'package:tally/features/account/domain/legacy_claim.dart';
import 'package:tally/features/groups/domain/group_models.dart';
import 'package:tally/features/groups/group_repository.dart';
import 'package:tally/features/notifications/domain/notification_models.dart';
import 'package:tally/features/tracking/domain/checklist_and_derived.dart';
import 'package:tally/features/tracking/domain/metric_catalog.dart';
import 'package:tally/features/tracking/domain/recurring_and_reminders.dart';
import 'package:tally/main.dart';
import 'package:tally/tracking.dart';

void main() {
  test('PR-005 architecture: feature domain files contain zero Flutter/IO/DI imports', () {
    final featuresDir = Directory('lib/features').existsSync()
        ? Directory('lib/features')
        : Directory('app/lib/features');
    expect(featuresDir.existsSync(), isTrue);

    final forbidden = [
      "package:flutter/",
      "package:material_ui/",
      "package:flutter_riverpod/",
      "package:drift/",
      "package:supabase_flutter/",
      "dart:io",
    ];
    final domainFiles = featuresDir
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.contains('/domain/') && f.path.endsWith('.dart'))
        .toList();
    expect(domainFiles, isNotEmpty);

    for (final file in domainFiles) {
      final text = file.readAsStringSync();
      for (final pattern in forbidden) {
        expect(
          text.contains(pattern),
          isFalse,
          reason: '${file.path} must remain pure Dart (found $pattern)',
        );
      }
    }
  });

  test('PR-041 contract: OpenAPI specification is valid JSON with paths and schemas', () {
    final candidate = File('../project-production/implementation/openapi.json');
    final specFile = candidate.existsSync()
        ? candidate
        : File('project-production/implementation/openapi.json');
    expect(specFile.existsSync(), isTrue);

    final decoded =
        jsonDecode(specFile.readAsStringSync()) as Map<String, dynamic>;
    expect(decoded['openapi'], isA<String>());
    expect((decoded['paths'] as Map).isNotEmpty, isTrue);
    expect(
      ((decoded['components'] as Map)['schemas'] as Map).isNotEmpty,
      isTrue,
    );
  });

  test('M5 domain: legacy claim, recurring/reminders, checklist & derived metric rules', () {
    // 1. Legacy claim never auto-shares.
    final summary = buildLegacyClaimSummary(
      [
        Tracker(id: 1, name: 'Pages', unit: 'sayfa'),
        Tracker(
          id: 2,
          name: 'Weight',
          unit: 'g',
          privacyClass: TrackerPrivacyClass.sensitive,
        ),
      ],
      [TrackingEntry(1, 2000, DateTime(2026, 12, 12, 10), id: 'e1')],
    );
    expect(summary.trackerCount, 2);
    expect(summary.sensitiveTrackerCount, 1);
    expect(summary.autoShareCount, 0);

    // 2. Recurring schedule & local reminder trigger across calendar boundary.
    final schedule = RecurringSchedule(
      trackerId: 1,
      frequency: RecurrenceFrequency.weekdays,
      startDateLocal: DateTime(2026, 12, 11),
    );
    expect(
      isRecurringDueOnDay(schedule, DateTime(2026, 12, 11)),
      isTrue,
    ); // Fri
    expect(
      isRecurringDueOnDay(schedule, DateTime(2026, 12, 12)),
      isFalse,
    ); // Sat
    expect(nextRecurringDates(schedule, DateTime(2026, 12, 12), count: 2), [
      DateTime(2026, 12, 14),
      DateTime(2026, 12, 15),
    ]);

    final reminder = LocalReminderRule(
      id: 'rem-1',
      trackerId: 1,
      hour: 20,
      minute: 30,
      weekdays: const {DateTime.sunday},
    );
    expect(
      nextLocalReminderTrigger(reminder, DateTime(2026, 12, 12, 18, 0)),
      DateTime(2026, 12, 13, 20, 30),
    );

    // 3. Checklist & finite derived metrics (PR-033).
    final progress = evaluateChecklist([
      const ChecklistItem(id: '1', label: 'A', completed: true),
      const ChecklistItem(id: '2', label: 'B', completed: false),
    ]);
    expect(progress.completedCount, 1);
    expect(progress.ratio, 0.5);

    final runDist = MetricDefinition(
      id: 'm1',
      key: 'run_m',
      kind: MetricKind.distance,
      dimensionKey: 'distance',
      label: 'Run',
      unit: 'm',
    );
    final walkDist = MetricDefinition(
      id: 'm2',
      key: 'walk_m',
      kind: MetricKind.distance,
      dimensionKey: 'distance',
      label: 'Walk',
      unit: 'm',
    );
    final weightMass = MetricDefinition(
      id: 'm3',
      key: 'body_g',
      kind: MetricKind.mass,
      dimensionKey: 'mass',
      label: 'Weight',
      unit: 'g',
      sensitive: true,
    );
    final sumResult = evaluateDerivedMetric(
      spec: const DerivedMetricSpec(
        key: 'total_distance',
        label: 'Total',
        op: DerivedFormulaOp.sumOf,
        inputKeys: ['run_m', 'walk_m'],
        unit: 'm',
      ),
      metrics: [runDist, walkDist],
      values: {
        'run_m': NumericMetricValue(ExactDecimal.fromBigInt(BigInt.from(3000))),
        'walk_m': NumericMetricValue(
          ExactDecimal.fromBigInt(BigInt.from(1500)),
        ),
      },
    );
    expect(sumResult.value.format(decimalSeparator: '.'), '4500');
    expect(sumResult.isSensitive, isFalse);

    // Rejects recursive cycle and cross-dimension sum, propagates sensitivity on ratio.
    expect(
      () => evaluateDerivedMetric(
        spec: const DerivedMetricSpec(
          key: 'run_m',
          label: 'Cycle',
          op: DerivedFormulaOp.sumOf,
          inputKeys: ['run_m'],
        ),
        metrics: [runDist],
        values: {
          'run_m': NumericMetricValue(ExactDecimal.fromBigInt(BigInt.from(1))),
        },
      ),
      throwsA(isA<ValidationFailure>()),
    );
    expect(
      () => evaluateDerivedMetric(
        spec: const DerivedMetricSpec(
          key: 'bad',
          label: 'Bad',
          op: DerivedFormulaOp.sumOf,
          inputKeys: ['run_m', 'body_g'],
        ),
        metrics: [runDist, weightMass],
        values: {
          'run_m': NumericMetricValue(ExactDecimal.fromBigInt(BigInt.from(1))),
          'body_g': NumericMetricValue(ExactDecimal.fromBigInt(BigInt.from(1))),
        },
      ),
      throwsA(isA<ValidationFailure>()),
    );
    final sensitiveRatio = evaluateDerivedMetric(
      spec: const DerivedMetricSpec(
        key: 'ratio',
        label: 'Ratio',
        op: DerivedFormulaOp.ratioOf,
        inputKeys: ['run_m', 'body_g'],
      ),
      metrics: [runDist, weightMass],
      values: {
        'run_m': NumericMetricValue(ExactDecimal.fromBigInt(BigInt.from(100))),
        'body_g': NumericMetricValue(ExactDecimal.fromBigInt(BigInt.from(50))),
      },
    );
    expect(sensitiveRatio.isSensitive, isTrue);
  });

  test('M5/M6 domain: invite deep links, semantic mapping, ownership transfer & push safety', () async {
    expect(parseInviteDeepLink('hobby1'), 'HOBBY1');
    expect(parseInviteDeepLink('tally://invite/hobby1?utm=x'), 'HOBBY1');
    expect(parseInviteDeepLink('https://tally.app/invite/abc_12'), 'ABC_12');
    expect(parseInviteDeepLink('javascript:alert(1)'), isNull);

    final sportDur = MetricDefinition(
      id: 'd1',
      key: 'duration',
      kind: MetricKind.duration,
      dimensionKey: 'sport_duration',
      label: 'Workout',
      unit: 's',
    );
    final studyDurGroup = const GroupTracker(
      id: 'gt-study',
      groupId: 'g-1',
      name: 'Study Focus',
      metricKey: 'duration',
      metricKind: MetricKind.duration,
      dimensionKey: 'study_duration',
      unit: 's',
    );
    final sportDurGroup = const GroupTracker(
      id: 'gt-sport',
      groupId: 'g-1',
      name: 'Workout Time',
      metricKey: 'duration',
      metricKind: MetricKind.duration,
      dimensionKey: 'sport_duration',
      unit: 's',
    );
    expect(
      canMapMetricsForGroupSharing(
        personalMetric: sportDur,
        personalTrackerSensitive: false,
        groupTracker: studyDurGroup,
      ),
      isFalse,
    );
    expect(
      canMapMetricsForGroupSharing(
        personalMetric: sportDur,
        personalTrackerSensitive: false,
        groupTracker: sportDurGroup,
      ),
      isTrue,
    );

    // Ownership transfer unlocks leaving group & account deletion guard.
    final repo = LocalGroupRepository();
    addTearDown(repo.dispose);
    final sample = await repo.seedSampleHobbyGroup('tr');
    expect(await repo.previewInviteCode('tally://invite/hobby1'), isNotNull);
    expect(canDeleteAccountSafely(repo.groups), isFalse);

    await repo.updateMemberRole(sample.id, 'member-kaan', GroupRole.admin);
    expect(
      repo.groups.single.members.firstWhere((m) => m.id == 'member-kaan').role,
      GroupRole.admin,
    );
    await repo.transferOwnership(sample.id, 'member-ayse');
    expect(canDeleteAccountSafely(repo.groups), isTrue);
    await repo.leaveGroup(sample.id);
    expect(repo.groups, isEmpty);

    // Push quiet hours & PII-safe payload rules.
    const prefs = NotificationPreferences(quietStartHour: 22, quietEndHour: 8);
    expect(prefs.isQuietAt(DateTime(2026, 12, 12, 23)), isTrue);
    expect(prefs.isQuietAt(DateTime(2026, 12, 12, 7)), isTrue);
    expect(prefs.isQuietAt(DateTime(2026, 12, 12, 14)), isFalse);
    expect(
      isSafePushPayload({'type': 'weekly_digest', 'group_id': 'g1'}),
      isTrue,
    );
    expect(isSafePushPayload({'type': 'nudge', 'amount': 50}), isFalse);
    expect(isSafePushPayload({'type': 'nudge', 'email': 'a@b.c'}), isFalse);
  });

  testWidgets(
    'transfers ownership in Members UI and toggles notification prefs in Data & Settings',
    (tester) async {
      final platform = tester.binding.platformDispatcher;
      platform.localesTestValue = const [Locale('tr')];
      addTearDown(platform.clearLocalesTestValue);

      SharedPreferences.setMockInitialValues({});
      final store = TrackingStore(await SharedPreferences.getInstance());
      final groupStore = LocalGroupRepository();
      addTearDown(groupStore.dispose);
      await groupStore.seedSampleHobbyGroup('tr');

      await tester.pumpWidget(
        TallyApp(
          store: store,
          groupStore: groupStore,
          clock: () => DateTime(2026, 12, 12, 12),
        ),
      );
      await tester.pumpAndSettle();

      // Transfer ownership on Members tab.
      await tester.tap(find.byTooltip('Gruplar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Koşu & Kitap Kulübü'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Üyeler'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Üye işlemleri').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sahipliği devret'));
      await tester.pumpAndSettle();
      expect(
        find.text('Grup sahipliği Ayşe üyesine devredildi.'),
        findsOneWidget,
      );

      // Navigate back and toggle notification preference on Profile & Settings.
      Navigator.of(tester.element(find.text('Koşu & Kitap Kulübü'))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Profil'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -550));
      await tester.pumpAndSettle();
      expect(find.text('Bildirim Tercihleri'), findsOneWidget);
      await tester.tap(find.text('Haftalık grup özeti'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
