import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tally/features/tracking/domain/metric_catalog.dart';
import 'package:tally/features/tracking/domain/timer_engine.dart';
import 'package:tally/features/tracking/domain/tracker_templates.dart';
import 'package:tally/features/tracking/domain/tracking_models.dart';
import 'package:tally/features/tracking/tracking_repository.dart';
import 'package:tally/goal.dart';
import 'package:tally/main.dart';

void main() {
  testWidgets(
    'starts, pauses, resumes, and finishes a timer entry on a study tracker',
    (tester) async {
      final platform = tester.binding.platformDispatcher;
      platform.localesTestValue = const [Locale('tr')];
      addTearDown(platform.clearLocalesTestValue);

      var now = DateTime.utc(2026, 12, 12, 10, 0, 0);
      final repo = _InMemoryTimerRepository();
      addTearDown(repo.dispose);
      await repo.addRichTracker(
        instantiateTemplate(templateByKey('study')!, localeCode: 'tr'),
      );

      await tester.pumpWidget(
        TallyApp(store: repo, clock: () => now.toLocal()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.textContaining('Ders').first);
      await tester.pumpAndSettle();
      expect(find.text('Kronometre'), findsOneWidget);
      expect(find.text('00:00:00'), findsOneWidget);

      await tester.tap(find.text('Başlat'));
      await tester.pump();
      expect(find.text('Çalışıyor'), findsOneWidget);

      now = now.add(const Duration(seconds: 5));
      await tester.pump(const Duration(seconds: 5));
      expect(find.text('00:00:05'), findsOneWidget);

      await tester.tap(find.text('Duraklat'));
      await tester.pumpAndSettle();
      expect(find.text('Duraklatıldı'), findsOneWidget);

      await tester.tap(find.text('Devam et'));
      await tester.pump();
      now = now.add(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('00:00:08'), findsOneWidget);

      await tester.tap(find.text('Kaydı bitir'));
      await tester.pumpAndSettle();

      expect(repo.newestEntries, hasLength(1));
      final saved = repo.newestEntries.single;
      expect(saved.source, EntrySource.timer);
      expect(saved.timerSegments, hasLength(2));
      expect(find.textContaining('8 s'), findsWidgets);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'prompts for duration review when clock drift occurs and checks accessibility',
    (tester) async {
      final platform = tester.binding.platformDispatcher;
      platform.localesTestValue = const [Locale('en')];
      platform.textScaleFactorTestValue = 2;
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 640);
      addTearDown(platform.clearLocalesTestValue);
      addTearDown(platform.clearTextScaleFactorTestValue);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final semantics = tester.ensureSemantics();

      var now = DateTime.utc(2026, 12, 12, 10, 0, 0);
      final repo = _InMemoryTimerRepository();
      addTearDown(repo.dispose);
      await repo.addRichTracker(
        instantiateTemplate(templateByKey('study')!, localeCode: 'en'),
      );
      final study = repo.trackers.single;
      // Inject a paused draft containing an inconsistent segment (clock drift).
      repo.seedDraft(
        TimerDraft(
          id: 'draft-drift',
          trackerId: study.id,
          metricKey: 'duration',
          completedSegments: [
            TimerSegment(
              ordinal: 0,
              startedAtUtc: now,
              endedAtUtc: now.add(const Duration(seconds: 2)),
              elapsedMs: 10000,
            ),
          ],
          updatedAtUtc: now,
        ),
      );

      await tester.pumpWidget(
        TallyApp(store: repo, clock: () => now.toLocal()),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.textContaining('Study').first);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Study').first);
      await tester.pumpAndSettle();

      expect(
        find.text('Clock change detected. Confirm or adjust the duration.'),
        findsOneWidget,
      );
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();

      await tester.ensureVisible(find.text('Finish'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Finish'));
      await tester.pumpAndSettle();
      expect(find.text('Adjust timer duration'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), '12');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(repo.newestEntries.single.source, EntrySource.manual);
      expect(repo.newestEntries.single.timerSegments, isEmpty);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}

class _InMemoryTimerRepository extends ChangeNotifier
    implements TrackingRepository {
  final _trackers = <Tracker>[];
  final _entries = <TrackingEntry>[];
  final _goals = <int, DailyGoal>{};
  final _drafts = <int, TimerDraft>{};
  var _nextEntryId = 1;

  void seedDraft(TimerDraft draft) {
    _drafts[draft.trackerId] = draft;
    notifyListeners();
  }

  @override
  List<Tracker> get trackers => List.unmodifiable(_trackers);

  @override
  Iterable<TrackingEntry> get newestEntries =>
      List.unmodifiable(_entries.reversed);

  @override
  DailyGoal? dailyGoalFor(Tracker tracker) => _goals[tracker.id];

  @override
  BigInt dailyTotalFor(Tracker tracker, DateTime now) =>
      dailyTotalForEntries(_entries, tracker.id, now);

  @override
  TimerDraft? timerDraftFor(Tracker tracker) => _drafts[tracker.id];

  @override
  Future<void> addTracker(String name, String unit) => addRichTracker(
    TrackerDraft(
      name: name,
      metrics: [
        MetricDraft(
          key: 'value',
          kind: MetricKind.number,
          dimensionKey: 'value',
          label: unit,
          unit: unit,
          precision: 2,
          minValue: ExactDecimal.tryParse('0.01', maxScale: 2),
          isRequired: true,
        ),
      ],
    ),
  );

  @override
  Future<void> addRichTracker(TrackerDraft draft) async {
    final id = _trackers.length + 1;
    final metrics = [
      for (final (index, m) in draft.metrics.indexed)
        m.toDefinition(id: '$id-${m.key}', sortOrder: index),
    ];
    _trackers.add(
      Tracker(
        id: id,
        name: draft.name,
        unit: metrics.first.unit,
        metrics: List.unmodifiable(metrics),
        privacyClass: draft.privacyClass,
      ),
    );
    notifyListeners();
  }

  @override
  Future<void> setTrackerArchived(Tracker tracker, bool archived) async {}

  @override
  Future<void> addEntry(Tracker tracker, int hundredths, DateTime now) async {}

  @override
  Future<void> addTypedEntry(
    Tracker tracker,
    Map<String, TypedMetricValue> values,
    DateTime occurredAt, {
    String? note,
    EntrySource source = EntrySource.manual,
  }) async {}

  @override
  Future<void> updateEntry(TrackingEntry original, int hundredths) async {}

  @override
  Future<void> updateTypedEntry(
    TrackingEntry original,
    Map<String, TypedMetricValue> values, {
    DateTime? occurredAt,
    String? note,
  }) async {}

  @override
  Future<void> deleteEntry(TrackingEntry original) async {}

  @override
  Future<void> setDailyGoal(Tracker tracker, int? targetHundredths) async {}

  @override
  Future<void> startTimer(
    Tracker tracker,
    String metricKey,
    DateTime nowUtc, {
    int? monotonicMs,
  }) async {
    _drafts[tracker.id] = TimerDraft(
      id: 'draft-${tracker.id}',
      trackerId: tracker.id,
      metricKey: metricKey,
      activeStartedAtUtc: nowUtc,
      activeMonotonicStartMs: monotonicMs,
      updatedAtUtc: nowUtc,
    );
    notifyListeners();
  }

  @override
  Future<void> pauseTimer(
    Tracker tracker,
    DateTime nowUtc, {
    int? monotonicMs,
  }) async {
    final draft = _drafts[tracker.id]!;
    final started = draft.activeStartedAtUtc!;
    final elapsedMs = nowUtc.difference(started).inMilliseconds;
    _drafts[tracker.id] = TimerDraft(
      id: draft.id,
      trackerId: draft.trackerId,
      metricKey: draft.metricKey,
      completedSegments: [
        ...draft.completedSegments,
        TimerSegment(
          ordinal: draft.completedSegments.length,
          startedAtUtc: started,
          endedAtUtc: nowUtc,
          elapsedMs: elapsedMs < 1 ? 1 : elapsedMs,
        ),
      ],
      updatedAtUtc: nowUtc,
    );
    notifyListeners();
  }

  @override
  Future<void> resumeTimer(
    Tracker tracker,
    DateTime nowUtc, {
    int? monotonicMs,
  }) async {
    final draft = _drafts[tracker.id]!;
    _drafts[tracker.id] = TimerDraft(
      id: draft.id,
      trackerId: draft.trackerId,
      metricKey: draft.metricKey,
      activeStartedAtUtc: nowUtc,
      activeMonotonicStartMs: monotonicMs,
      completedSegments: draft.completedSegments,
      updatedAtUtc: nowUtc,
    );
    notifyListeners();
  }

  @override
  Future<void> discardTimer(Tracker tracker) async {
    _drafts.remove(tracker.id);
    notifyListeners();
  }

  @override
  Future<void> completeTimer(
    Tracker tracker,
    DateTime nowUtc, {
    int? monotonicMs,
    ExactDecimal? manualOverrideSeconds,
    Map<String, TypedMetricValue> extraValues = const {},
    String? note,
  }) async {
    final draft = _drafts.remove(tracker.id)!;
    final segments = [...draft.completedSegments];
    if (draft.activeStartedAtUtc != null) {
      final elapsedMs = nowUtc
          .difference(draft.activeStartedAtUtc!)
          .inMilliseconds;
      segments.add(
        TimerSegment(
          ordinal: segments.length,
          startedAtUtc: draft.activeStartedAtUtc!,
          endedAtUtc: nowUtc,
          elapsedMs: elapsedMs < 1 ? 1 : elapsedMs,
        ),
      );
    }
    final metric = tracker.metrics.firstWhere((m) => m.key == draft.metricKey);
    final isManual = manualOverrideSeconds != null;
    final totalMs = segments.fold<int>(0, (s, seg) => s + seg.elapsedMs);
    final durationValue =
        manualOverrideSeconds ??
        timerSecondsDecimal(totalMs, precision: metric.precision);
    _entries.add(
      TrackingEntry(
        tracker.id,
        durationValue.toHundredthsOrNull() ?? 0,
        segments.first.startedAtUtc,
        id: 'e-${_nextEntryId++}',
        values: {...extraValues, metric.key: NumericMetricValue(durationValue)},
        source: isManual ? EntrySource.manual : EntrySource.timer,
        note: note,
        timerSegments: isManual ? const [] : segments,
      ),
    );
    notifyListeners();
  }
}
