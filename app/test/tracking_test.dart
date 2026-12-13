import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tally/main.dart';
import 'package:tally/tracking.dart';

void main() {
  final platform =
      TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher;
  setUp(() => platform.localesTestValue = const [Locale('tr')]);
  tearDown(platform.clearLocalesTestValue);
  final now = DateTime(2026, 12, 9, 18);

  testWidgets('creates a tracker and keeps an entry on restart', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = TrackingStore(await SharedPreferences.getInstance());
    await tester.pumpWidget(TallyApp(store: store, clock: () => now));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tümünü gör'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Özel'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Çözülen soru');
    await tester.tap(find.text('Oluştur'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Çözülen soru için kayıt ekle'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '1,5');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('1,5 adet'), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    final preferences = await SharedPreferences.getInstance();
    await preferences.reload();
    final reopened = TrackingStore(preferences);
    await tester.pumpWidget(TallyApp(store: reopened, clock: () => now));
    await tester.pumpAndSettle();
    expect(find.textContaining('Çözülen soru'), findsWidgets);
    expect(find.text('1,5 adet'), findsWidgets);
  });

  testWidgets('sets, edits and removes a daily goal in tracker detail', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = TrackingStore(await SharedPreferences.getInstance());
    await store.addTracker('Çözülen soru', 'adet');
    final tracker = store.trackers.single;
    await store.addEntry(tracker, 400, now.subtract(const Duration(days: 1)));
    await store.addEntry(tracker, 800, now);
    await tester.pumpWidget(TallyApp(store: store, clock: () => now));
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('Çözülen soru').first);
    await tester.pumpAndSettle();
    expect(find.text('8 adet'), findsWidgets);
    expect(find.text('4 adet'), findsOneWidget);
    await tester.tap(find.text('Hedef ekle'));
    await tester.pumpAndSettle();
    for (final invalid in ['', '0', '-1', '1,234']) {
      await tester.enterText(find.byType(TextFormField), invalid);
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(store.dailyGoalFor(tracker), isNull);
    }
    await tester.enterText(find.byType(TextFormField), '20');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('8 adet / 20 adet'), findsOneWidget);

    await tester.tap(find.byTooltip('Çözülen soru için kayıt ekle'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '12.00');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('Hedefe ulaşıldı'), findsOneWidget);

    await tester.tap(find.text('Hedefi düzenle'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '25');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('20 adet / 25 adet'), findsOneWidget);
    expect(find.text('Hedefe ulaşıldı'), findsNothing);

    await tester.tap(find.text('Hedefi kaldır'));
    await tester.pumpAndSettle();
    expect(find.text('Hedef ekle'), findsOneWidget);
    expect(find.text('12 adet'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('refreshes daily progress at local midnight with the app open', (
    tester,
  ) async {
    var clock = DateTime(2026, 12, 9, 23, 59, 55);
    SharedPreferences.setMockInitialValues({});
    final store = TrackingStore(await SharedPreferences.getInstance());
    await store.addTracker('Su', 'bardak');
    final tracker = store.trackers.single;
    await store.setDailyGoal(tracker, 100);
    await store.addEntry(tracker, 100, clock);
    await tester.pumpWidget(TallyApp(store: store, clock: () => clock));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Su').first);
    await tester.pumpAndSettle();
    expect(find.text('Hedefe ulaşıldı'), findsOneWidget);

    clock = DateTime(2026, 12, 10);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('0 bardak / 1 bardak'), findsOneWidget);
    expect(find.text('Hedefe ulaşıldı'), findsNothing);
    expect(find.text('1 bardak'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('asks before deleting a record and recalculates the total', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = TrackingStore(await SharedPreferences.getInstance());
    await store.addTracker('Kitap', 'sayfa');
    await store.addEntry(store.trackers.single, 500, now);
    await tester.pumpWidget(TallyApp(store: store, clock: () => now));
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('Kitap').first);
    await tester.pumpAndSettle();

    Future<void> chooseDelete() async {
      await tester.tap(find.byTooltip('Kayıt seçenekleri'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sil'));
      await tester.pumpAndSettle();
    }

    await chooseDelete();
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(store.newestEntries, hasLength(1));

    await chooseDelete();
    await tester.tap(find.text('Kaydı sil'));
    await tester.pumpAndSettle();
    expect(find.text('0 sayfa'), findsOneWidget);
    expect(find.text('Henüz kayıt yok.'), findsOneWidget);
    expect(store.newestEntries, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final action in ['Düzenle', 'Sil']) {
    testWidgets('refreshes the view after a stale $action action', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final first = TrackingStore(preferences);
      await first.addTracker('Kitap', 'sayfa');
      final tracker = first.trackers.single;
      await first.addEntry(tracker, 500, now);
      final removed = first.newestEntries.single;
      final second = TrackingStore(preferences);

      await tester.pumpWidget(TallyApp(store: first, clock: () => now));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Kitap').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Kayıt seçenekleri'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();

      await second.addEntry(tracker, 200, now);
      await second.setDailyGoal(tracker, 1000);
      await second.deleteEntry(removed);

      if (action == 'Düzenle') {
        await tester.enterText(find.byType(TextFormField), '7');
      }
      await tester.tap(find.text(action == 'Düzenle' ? 'Kaydet' : 'Kaydı sil'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Bu kayıt başka bir oturumda silindi.'), findsOneWidget);
      expect(find.text('5 sayfa'), findsNothing);
      expect(find.text('2 sayfa / 10 sayfa'), findsOneWidget);
      expect(TrackingStore(preferences).newestEntries.single.hundredths, 200);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
