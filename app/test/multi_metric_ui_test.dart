import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tally/features/tracking/domain/metric_catalog.dart';
import 'package:tally/features/tracking/domain/timer_engine.dart';
import 'package:tally/features/tracking/domain/tracking_models.dart';
import 'package:tally/features/tracking/tracking_repository.dart';
import 'package:tally/goal.dart';
import 'package:tally/main.dart';

void main() {
  testWidgets(
    'creates a template tracker, records quick counter & multi-metric entries, and archives',
    (tester) async {
      final platform = tester.binding.platformDispatcher;
      platform.localesTestValue = const [Locale('tr')];
      addTearDown(platform.clearLocalesTestValue);

      final repo = _InMemoryRichTrackingRepository();
      addTearDown(repo.dispose);
      final now = DateTime(2026, 12, 12, 14, 0);

      await tester.pumpWidget(TallyApp(store: repo, clock: () => now));
      await tester.pumpAndSettle();

      // Empty state offers quick-start 2x2 template tiles inside the card.
      expect(find.text('İlk sayacını başlat'), findsOneWidget);
      await tester.tap(find.text('Ders'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oluştur'));
      await tester.pumpAndSettle();

      expect(repo.trackers.single.name, 'Ders');
      expect(repo.trackers.single.metrics, hasLength(2));

      // Add multi-metric entry (Süre + Soru).
      await tester.tap(find.byTooltip('Ders için kayıt ekle'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), '1800');
      await tester.enterText(find.byType(TextFormField).at(1), '40');
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(find.textContaining('1800 s'), findsWidgets);

      // Create Water (counter) template and tap quick +1 inside its detail view.
      await tester.ensureVisible(find.byTooltip('Takip ekle'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Takip ekle'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Su'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oluştur'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.textContaining('Su').first);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Su').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('+1 ekle'));
      await tester.pumpAndSettle();
      expect(find.text('1 count'), findsWidgets);
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();

      // Open Ders detail and archive it.
      await tester.ensureVisible(find.textContaining('Ders').first);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Ders').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Takibi arşivle'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Arşivden çıkar'), findsOneWidget);

      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();
      expect(find.text('Arşivlenenler (1)'), findsOneWidget);

      // Expand archived list and unarchive Ders.
      await tester.ensureVisible(find.text('Arşivlenenler (1)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Arşivlenenler (1)'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.textContaining('Ders').last);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Ders').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Arşivden çıkar'));
      await tester.pumpAndSettle();
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();
      expect(find.text('Arşivlenenler (1)'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'supports 200% text scale and accessibility guidelines on template & counter cards',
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

      final repo = _InMemoryRichTrackingRepository();
      addTearDown(repo.dispose);
      await repo.addRichTracker(
        const TrackerDraft(
          name: 'Water',
          metrics: [
            MetricDraft(
              key: 'glasses',
              kind: MetricKind.counter,
              label: 'Glasses',
              unit: 'count',
              isRequired: true,
            ),
          ],
        ),
      );

      await tester.pumpWidget(
        TallyApp(store: repo, clock: () => DateTime(2026, 12, 12, 10)),
      );
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}

class _InMemoryRichTrackingRepository extends ChangeNotifier
    implements TrackingRepository {
  final _trackers = <Tracker>[];
  final _entries = <TrackingEntry>[];
  final _goals = <int, DailyGoal>{};
  var _nextEntryId = 1;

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
  TimerDraft? timerDraftFor(Tracker tracker) => null;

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
      for (final (index, metric) in draft.metrics.indexed)
        metric.toDefinition(id: '$id-${metric.key}', sortOrder: index),
    ];
    _trackers.add(
      Tracker(
        id: id,
        name: draft.name.trim(),
        unit: metrics.isEmpty ? '' : metrics.first.unit,
        metrics: List.unmodifiable(metrics),
        privacyClass: draft.privacyClass,
        templateId: draft.templateId,
        templateRevision: draft.templateRevision,
      ),
    );
    notifyListeners();
  }

  @override
  Future<void> setTrackerArchived(Tracker tracker, bool archived) async {
    final index = _trackers.indexWhere((t) => t.id == tracker.id);
    if (index == -1) return;
    final current = _trackers[index];
    _trackers[index] = Tracker(
      id: current.id,
      name: current.name,
      unit: current.unit,
      metrics: current.metrics,
      privacyClass: current.privacyClass,
      archivedAt: archived ? DateTime.now().toUtc() : null,
      templateId: current.templateId,
      templateRevision: current.templateRevision,
    );
    notifyListeners();
  }

  @override
  Future<void> addEntry(Tracker tracker, int hundredths, DateTime now) =>
      addTypedEntry(tracker, {
        tracker.primaryMetric.key: NumericMetricValue(
          ExactDecimal.fromScaled(BigInt.from(hundredths), scale: 2),
        ),
      }, now);

  @override
  Future<void> addTypedEntry(
    Tracker tracker,
    Map<String, TypedMetricValue> values,
    DateTime occurredAt, {
    String? note,
    EntrySource source = EntrySource.manual,
  }) async {
    final current = _trackers.firstWhere((t) => t.id == tracker.id);
    final error = validateEntryValues(current.metrics, values);
    if (error != null) throw error;
    final primaryValue = values[current.primaryMetric.key];
    final hundredths = primaryValue is NumericMetricValue
        ? (primaryValue.value.toHundredthsOrNull() ?? 0)
        : 0;
    _entries.add(
      TrackingEntry(
        current.id,
        hundredths,
        occurredAt.toUtc(),
        id: 'e-${_nextEntryId++}',
        values: Map.unmodifiable(values),
        source: source,
        note: note,
      ),
    );
    notifyListeners();
  }

  @override
  Future<void> updateEntry(TrackingEntry original, int hundredths) {
    final tracker = _trackers.firstWhere((t) => t.id == original.trackerId);
    return updateTypedEntry(original, {
      tracker.primaryMetric.key: NumericMetricValue(
        ExactDecimal.fromScaled(BigInt.from(hundredths), scale: 2),
      ),
    });
  }

  @override
  Future<void> updateTypedEntry(
    TrackingEntry original,
    Map<String, TypedMetricValue> values, {
    DateTime? occurredAt,
    String? note,
  }) async {
    final index = _entries.indexWhere((e) => e.id == original.id);
    if (index == -1) throw EntryNotFound();
    final tracker = _trackers.firstWhere((t) => t.id == original.trackerId);
    final error = validateEntryValues(tracker.metrics, values);
    if (error != null) throw error;
    final current = _entries[index];
    final primaryValue = values[tracker.primaryMetric.key];
    final hundredths = primaryValue is NumericMetricValue
        ? (primaryValue.value.toHundredthsOrNull() ?? 0)
        : 0;
    _entries[index] = TrackingEntry(
      current.trackerId,
      hundredths,
      (occurredAt ?? current.recordedAt).toUtc(),
      id: current.id,
      values: Map.unmodifiable(values),
      source: current.source,
      note: note ?? current.note,
      editedAt: DateTime.now().toUtc(),
    );
    notifyListeners();
  }

  @override
  Future<void> deleteEntry(TrackingEntry original) async {
    final before = _entries.length;
    _entries.removeWhere((e) => e.id == original.id);
    if (_entries.length == before) throw EntryNotFound();
    notifyListeners();
  }

  @override
  Future<void> setDailyGoal(Tracker tracker, int? targetHundredths) async {
    if (targetHundredths == null) {
      _goals.remove(tracker.id);
    } else {
      _goals[tracker.id] = DailyGoal(targetHundredths);
    }
    notifyListeners();
  }

  @override
  Future<void> startTimer(
    Tracker tracker,
    String metricKey,
    DateTime nowUtc, {
    int? monotonicMs,
  }) => Future.error(UnimplementedError());

  @override
  Future<void> pauseTimer(
    Tracker tracker,
    DateTime nowUtc, {
    int? monotonicMs,
  }) => Future.error(UnimplementedError());

  @override
  Future<void> resumeTimer(
    Tracker tracker,
    DateTime nowUtc, {
    int? monotonicMs,
  }) => Future.error(UnimplementedError());

  @override
  Future<void> discardTimer(Tracker tracker) =>
      Future.error(UnimplementedError());

  @override
  Future<void> completeTimer(
    Tracker tracker,
    DateTime nowUtc, {
    int? monotonicMs,
    ExactDecimal? manualOverrideSeconds,
    Map<String, TypedMetricValue> extraValues = const {},
    String? note,
  }) => Future.error(UnimplementedError());
}
