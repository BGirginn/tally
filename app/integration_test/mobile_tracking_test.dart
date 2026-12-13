import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tally/features/tracking/native_actions.dart';
import 'package:tally/features/tracking/domain/tracker_templates.dart';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tally/data/local/drift_tracking_repository.dart';
import 'package:tally/data/local/tracking_database.dart';
import 'package:tally/main.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('widget actions commit through Drift with outbox', (
    tester,
  ) async {
    final db = TrackingDatabase(NativeDatabase.memory());
    final repo = await DriftTrackingRepository.open(db);
    addTearDown(repo.close);
    for (final key in ['water', 'study']) {
      await repo.addRichTracker(
        instantiateTemplate(templateByKey(key)!, localeCode: 'en'),
      );
    }
    final before = await db.select(db.pendingTrackingChanges).get();
    final links = StreamController<Uri>();
    addTearDown(links.close);
    var now = DateTime.now();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [nativeLinksProvider.overrideWithValue(links.stream)],
        child: TallyApp(store: repo, clock: () => now),
      ),
    );
    await tester.pumpAndSettle();
    for (final (action, title) in [
      ('increment', 'Water'),
      ('start', 'Study'),
      ('finish', 'Study'),
    ]) {
      links.add(Uri.parse('tally://widget/$action'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(SimpleDialogOption),
          matching: find.text(title),
        ),
      );
      await tester.pumpAndSettle();
      final watch = Stopwatch()..start();
      bool complete() => switch (action) {
        'increment' => repo.newestEntries.length == 1,
        'start' => repo.timerDraftFor(repo.trackers.last) != null,
        _ => repo.newestEntries.length == 2,
      };
      while (!complete() && watch.elapsed.inSeconds < 10) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(complete(), isTrue, reason: action);
      now = now.add(const Duration(minutes: 1));
    }
    expect(repo.newestEntries.first.timerSegments.single.elapsedMs, 60000);
    expect(
      await db.select(db.pendingTrackingChanges).get(),
      hasLength(before.length + 2),
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('creates, edits and reloads a local record on a device', (
    tester,
  ) async {
    final platform = tester.binding.platformDispatcher;
    platform.localesTestValue = const [Locale('tr')];
    addTearDown(platform.clearLocalesTestValue);
    final temp = await Directory.systemTemp.createTemp('tally-device-test-');
    addTearDown(() => temp.delete(recursive: true));
    final file = File('${temp.path}/tracking.sqlite');
    final database = TrackingDatabase(NativeDatabase.createInBackground(file));
    final store = await DriftTrackingRepository.open(database);
    addTearDown(store.close);
    final now = DateTime.now();

    Future<void> fill(Finder field, String value) async {
      await tester.enterText(field, value);
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
    }

    Future<void> waitForSavedView(Finder target) async {
      final timer = Stopwatch()..start();
      while (target.evaluate().isEmpty &&
          timer.elapsed < const Duration(seconds: 12)) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(target, findsOneWidget);
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(TallyApp(store: store, clock: () => now));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Takip ekle'));
    await tester.pumpAndSettle();
    await fill(find.byType(TextFormField).first, 'Deneme takibi');
    await tester.tap(find.text('Oluştur'));
    final addEntry = find.byTooltip('Deneme takibi için kayıt ekle');
    await waitForSavedView(addEntry);

    await tester.tap(addEntry);
    await tester.pumpAndSettle();
    await fill(find.byType(TextFormField), '1,25');
    await tester.tap(find.text('Kaydet'));
    await waitForSavedView(find.text('1,25 adet'));
    await tester.tap(find.text('Deneme takibi'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hedef ekle'));
    await tester.pumpAndSettle();
    await fill(find.byType(TextFormField), '2');
    await tester.tap(find.text('Kaydet'));
    await waitForSavedView(find.text('1,25 adet / 2 adet'));

    await tester.tap(find.byTooltip('Kayıt seçenekleri'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Düzenle'));
    await tester.pumpAndSettle();
    await fill(find.byType(TextFormField), '2');
    await tester.tap(find.text('Kaydet'));
    await waitForSavedView(find.text('Hedefe ulaşıldı'));

    await tester.pumpWidget(const SizedBox.shrink());
    await store.close();
    final reopenedDatabase = TrackingDatabase(
      NativeDatabase.createInBackground(file),
    );
    final reopened = await DriftTrackingRepository.open(reopenedDatabase);
    addTearDown(reopened.close);
    final tracker = reopened.trackers.single;
    expect(reopened.dailyTotalFor(tracker, now), BigInt.from(200));
    expect(reopened.dailyGoalFor(tracker)?.targetHundredths, 200);
    expect(reopened.newestEntries, hasLength(1));
    expect(
      await reopenedDatabase
          .select(reopenedDatabase.pendingTrackingChanges)
          .get(),
      hasLength(4),
    );
  });
}
