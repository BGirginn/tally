import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tally/features/groups/group_repository.dart';
import 'package:tally/main.dart';
import 'package:tally/tracking.dart';

void main() {
  testWidgets(
    'loads sample hobby group, logs pooled contribution, checks feed unshare & leaderboard',
    (tester) async {
      final platform = tester.binding.platformDispatcher;
      platform.localesTestValue = const [Locale('tr')];
      addTearDown(platform.clearLocalesTestValue);

      SharedPreferences.setMockInitialValues({});
      final store = TrackingStore(await SharedPreferences.getInstance());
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

      // Open Groups from the home empty-state card or AppBar icon.
      await tester.tap(find.byTooltip('Gruplar'));
      await tester.pumpAndSettle();
      expect(find.text('Henüz bir grubun yok.'), findsOneWidget);

      await tester.tap(find.text('Örnek hobi grubu dene'));
      await tester.pumpAndSettle();
      expect(find.text('Koşu & Kitap Kulübü'), findsOneWidget);

      await tester.tap(find.text('Koşu & Kitap Kulübü'));
      await tester.pumpAndSettle();
      expect(find.text('Kulüp Koşusu'), findsOneWidget);
      expect(find.text('Ortak toplam: 9200 m'), findsOneWidget);

      // Add a contribution to Kulüp Koşusu and verify pooled total increases.
      await tester.tap(find.text('Katkı ekle').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), '800');
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(find.text('Ortak toplam: 10000 m'), findsOneWidget);

      // Check Feed tab and test reactions + source badge + revoke share.
      await tester.tap(find.text('Akış'));
      await tester.pumpAndSettle();
      expect(find.text('🔥'), findsWidgets);
      await tester.tap(find.text('🔥').first);
      await tester.pumpAndSettle();
      expect(find.text('🔥 1'), findsOneWidget);
      expect(find.text('Kronometre'), findsOneWidget);
      expect(find.text('Paylaşımı geri çek'), findsOneWidget);
      await tester.tap(find.text('Paylaşımı geri çek'));
      await tester.pumpAndSettle();
      expect(find.text('Paylaşımı geri çek'), findsNothing);

      // Check Members tab and gentle nudge.
      await tester.tap(find.text('Üyeler'));
      await tester.pumpAndSettle();
      expect(find.text('Dürtmeleri kapat'), findsOneWidget);
      await tester.tap(find.text('Nazikçe dürt').first);
      await tester.pumpAndSettle();
      expect(find.text('Bugün dürtüldü'), findsOneWidget);

      // Check Leaderboard tab: disabled on first tracker, enabled on Okunan Sayfa.
      await tester.tap(find.text('Sıralama'));
      await tester.pumpAndSettle();
      expect(find.textContaining('sıralama kapalı'), findsOneWidget);
      await tester.tap(find.text('Okunan Sayfa'));
      await tester.pumpAndSettle();
      expect(find.text('42 sayfa'), findsOneWidget);
      expect(find.text('35 sayfa'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'shares a personal entry explicitly to a joined compatible group tracker',
    (tester) async {
      final platform = tester.binding.platformDispatcher;
      platform.localesTestValue = const [Locale('en')];
      addTearDown(platform.clearLocalesTestValue);

      SharedPreferences.setMockInitialValues({});
      final store = TrackingStore(await SharedPreferences.getInstance());
      await store.addTracker('Book', 'pages');
      final groupStore = LocalGroupRepository();
      addTearDown(groupStore.dispose);
      await groupStore.seedSampleHobbyGroup('en');

      await tester.pumpWidget(
        TallyApp(
          store: store,
          groupStore: groupStore,
          clock: () => DateTime(2026, 12, 12, 12),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Add entry for Book'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), '15');
      expect(find.text('Share to groups'), findsOneWidget);
      await tester.tap(find.text('Running & Reading Club · Pages Read'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log'));
      await tester.pumpAndSettle();

      final readingTracker = groupStore.groups.single.trackers[1];
      expect(
        groupStore.groups.single.contributions
            .where((c) => c.groupTrackerId == readingTracker.id)
            .length,
        3,
      );

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'supports quick cheers, finishers challenge tab and member blocking',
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

      await tester.tap(find.byTooltip('Gruplar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Koşu & Kitap Kulübü'));
      await tester.pumpAndSettle();

      // 1. Predefined quick cheer on Feed tab.
      await tester.tap(find.text('Akış'));
      await tester.pumpAndSettle();
      expect(find.text('Kaan · 35 sayfa'), findsOneWidget);
      await tester.tap(find.text('Teşvik gönder').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Harika gidiyorsun!'));
      await tester.pumpAndSettle();
      expect(find.text('Sen: Harika gidiyorsun!'), findsOneWidget);

      // 2. Challenge tab shows seeded Weekly 100 Pages card in Finishers mode.
      await tester.tap(find.text('Challenge'));
      await tester.pumpAndSettle();
      expect(find.text('Haftalık 100 Sayfa'), findsOneWidget);
      expect(find.text('Tamamlayanlar listesi'), findsOneWidget);

      // 3. Block Kaan from Members tab and confirm his feed entries are hidden.
      await tester.tap(find.text('Üyeler'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Üye işlemleri').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Engelle'));
      await tester.pumpAndSettle();
      expect(find.text('Engellendi'), findsOneWidget);

      await tester.tap(find.text('Akış'));
      await tester.pumpAndSettle();
      expect(find.text('Kaan · 35 sayfa'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
