import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tally/features/tracking/domain/metric_catalog.dart';
import 'package:tally/features/tracking/domain/timer_engine.dart';
import 'package:tally/features/tracking/tracking_repository.dart';
import 'package:tally/goal.dart';
import 'package:tally/main.dart';
import 'package:tally/tracking.dart';

void main() {
  testWidgets('retries a failed startup and renders the existing trackers', (
    tester,
  ) async {
    final platform = tester.binding.platformDispatcher;
    platform.localesTestValue = const [Locale('en')];
    addTearDown(platform.clearLocalesTestValue);
    final repository = _InMemoryTrackingRepository();
    addTearDown(repository.changes.dispose);
    await repository.addTracker('Reading', 'pages');
    var attempts = 0;

    await tester.pumpWidget(
      TallyBootstrap(
        openRepository: () async {
          if (++attempts == 1) throw const FormatException();
          return repository;
        },
      ),
    );
    await tester.pump();
    expect(find.text('Could not open local data.'), findsOneWidget);
    expect(attempts, 1);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Reading'), findsWidgets);
    expect(attempts, 2);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('creates a tracker through the injected repository', (
    tester,
  ) async {
    final platform = tester.binding.platformDispatcher;
    platform.localesTestValue = const [Locale('en')];
    addTearDown(platform.clearLocalesTestValue);
    final repository = _InMemoryTrackingRepository();
    addTearDown(repository.changes.dispose);
    await tester.pumpWidget(TallyApp(store: repository));

    await tester.tap(find.text('See all'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Reading');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    expect(repository.trackers.single.name, 'Reading');
    expect(find.textContaining('Reading'), findsWidgets);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('uses the system locale, dark tokens and exact English values', (
    tester,
  ) async {
    final platform = tester.binding.platformDispatcher;
    platform.localesTestValue = const [Locale('en', 'US')];
    platform.platformBrightnessTestValue = Brightness.dark;
    addTearDown(platform.clearLocalesTestValue);
    addTearDown(platform.clearPlatformBrightnessTestValue);

    SharedPreferences.setMockInitialValues({});
    final store = TrackingStore(await SharedPreferences.getInstance());
    final now = DateTime(2026, 12, 10, 12);
    await store.addTracker('Reading', 'pages');
    await store.addEntry(store.trackers.single, 125, now);

    await tester.pumpWidget(TallyApp(store: store, clock: () => now));
    await tester.pumpAndSettle();
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Trackers'), findsNothing);
    expect(find.text('1.25 pages'), findsWidgets);
    final context = tester.element(find.text('Today'));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(Theme.of(context).scaffoldBackgroundColor, const Color(0xFF0B0C10));

    await tester.ensureVisible(find.byTooltip('Add tracker'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add tracker'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    expect(find.text('Tracker name'), findsOneWidget);
    await tester.tap(find.text('Customize metrics'));
    await tester.pumpAndSettle();
    expect(find.text('count'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'supports 200% text and labeled tap targets in ${brightness.name}',
      (tester) async {
        final platform = tester.binding.platformDispatcher;
        platform.localesTestValue = const [Locale('tr')];
        platform.platformBrightnessTestValue = brightness;
        platform.textScaleFactorTestValue = 2;
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(360, 640);
        addTearDown(platform.clearLocalesTestValue);
        addTearDown(platform.clearPlatformBrightnessTestValue);
        addTearDown(platform.clearTextScaleFactorTestValue);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final semantics = tester.ensureSemantics();

        SharedPreferences.setMockInitialValues({});
        final store = TrackingStore(await SharedPreferences.getInstance());
        final now = DateTime(2026, 12, 10, 12);
        await store.addTracker('Okunan sayfa', 'sayfa');
        await store.addEntry(store.trackers.single, 125, now);

        await tester.pumpWidget(TallyApp(store: store, clock: () => now));
        await tester.pumpAndSettle();
        expect(find.text('1,25 sayfa'), findsWidgets);
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();

        await tester.ensureVisible(find.byTooltip('Takip ekle'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Takip ekle'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Özel'));
        await tester.pumpAndSettle();
        expect(find.text('Takip adı'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byTooltip('Vazgeç'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}

class _InMemoryTrackingRepository extends Fake implements TrackingRepository {
  final changes = ChangeNotifier();
  final _trackers = <Tracker>[];

  @override
  List<Tracker> get trackers => List.unmodifiable(_trackers);

  @override
  Iterable<TrackingEntry> get newestEntries => [];

  @override
  BigInt dailyTotalFor(Tracker tracker, DateTime now) => BigInt.zero;

  @override
  DailyGoal? dailyGoalFor(Tracker tracker) => null;

  @override
  TimerDraft? timerDraftFor(Tracker tracker) => null;

  @override
  Future<void> addTracker(String name, String unit) async {
    _trackers.add(Tracker(id: _trackers.length + 1, name: name, unit: unit));
    changes.notifyListeners();
  }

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
        unit: metrics.isEmpty ? '' : metrics.first.unit,
        metrics: metrics,
        privacyClass: draft.privacyClass,
        templateId: draft.templateId,
        templateRevision: draft.templateRevision,
      ),
    );
    changes.notifyListeners();
  }

  @override
  void addListener(VoidCallback listener) => changes.addListener(listener);

  @override
  void removeListener(VoidCallback listener) =>
      changes.removeListener(listener);
}
