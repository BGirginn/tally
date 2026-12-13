import 'dart:io';

import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tally/core/components/tally_components.dart';
import 'package:tally/core/theme/tokens.dart';
import 'package:tally/features/groups/domain/group_models.dart';
import 'package:tally/features/groups/group_repository.dart';
import 'package:tally/features/notifications/notification_controller.dart';
import 'package:tally/features/sync/domain/remote_config.dart';
import 'package:tally/features/tracking/add_tracker_sheet.dart';
import 'package:tally/features/tracking/log_sheet.dart';
import 'package:tally/main.dart';
import 'package:tally/tracking.dart';

Future<void> _loadHomeFonts() async {
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot != null) {
    final fonts = Directory('$flutterRoot/bin/cache/artifacts/material_fonts');
    if (fonts.existsSync()) {
      for (final (family, files) in <(String, List<String>)>[
        (
          'Roboto',
          ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf'],
        ),
        ('MaterialIcons', ['MaterialIcons-Regular.otf']),
      ]) {
        final loader = FontLoader(family);
        for (final file in files) {
          final f = File('${fonts.path}/$file');
          if (f.existsSync()) {
            loader.addFont(
              f.readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
            );
          }
        }
        await loader.load();
      }
    }
  }
  final interFile = File('assets/fonts/Inter-Variable.ttf');
  if (interFile.existsSync()) {
    final interLoader = FontLoader('Inter')
      ..addFont(
        interFile.readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
      );
    await interLoader.load();
  }
  final lucideLoader = FontLoader('packages/lucide_icons_flutter/Lucide')
    ..addFont(
      rootBundle.load('packages/lucide_icons_flutter/assets/lucide.ttf'),
    );
  await lucideLoader.load();
}

void _freezeSampleGroupTimestamps(
  LocalGroupRepository groups,
  DateTime anchor,
) {
  groups.replaceGroups([
    for (final group in groups.groups)
      group.copyWith(
        contributions: [
          for (var i = 0; i < group.contributions.length; i++)
            SharedContribution(
              id: group.contributions[i].id,
              groupId: group.contributions[i].groupId,
              groupTrackerId: group.contributions[i].groupTrackerId,
              memberId: group.contributions[i].memberId,
              memberName: group.contributions[i].memberName,
              entryId: group.contributions[i].entryId,
              amount: group.contributions[i].amount,
              occurredAtUtc: anchor.toUtc().subtract(Duration(hours: i + 1)),
              source: group.contributions[i].source,
              edited: group.contributions[i].edited,
              reactions: group.contributions[i].reactions,
              cheers: group.contributions[i].cheers,
            ),
        ],
      ),
  ]);
}

class _DeviceSpec {
  const _DeviceSpec({
    required this.suffix,
    required this.size,
    required this.padding,
  });

  final String suffix;
  final Size size;
  final FakeViewPadding padding;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadHomeFonts);

  group('Home overflow @ 360x640 font scale 1.3', () {
    testWidgets('Durum A (empty) renders cleanly and jumps to Step 2', (
      tester,
    ) async {
      final platform = tester.binding.platformDispatcher;
      platform.localesTestValue = const [Locale('en')];
      platform.textScaleFactorTestValue = 1.3;
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(360, 640);
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

      final groups = LocalGroupRepository();
      try {
        SharedPreferences.setMockInitialValues({
          'tally.onboarding_completed.v1': true,
          'tally.pref.theme_mode': 'dark',
        });
        final prefs = await SharedPreferences.getInstance();
        final store = TrackingStore(prefs);
        final now = DateTime(2026, 12, 12, 12);

        await tester.pumpWidget(
          TallyApp(
            store: store,
            groupStore: groups,
            preferences: prefs,
            clock: () => now,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Tally.', findRichText: true), findsOneWidget);
        expect(find.byIcon(LucideIcons.bell), findsOneWidget);
        expect(find.byKey(const Key('bell_unread_dot')), findsNothing);
        expect(find.text('Trackers'), findsNothing);
        expect(find.text('Add tracker'), findsNothing);

        expect(find.byType(EmptyStateCard), findsOneWidget);
        expect(find.text('Start your first count'), findsOneWidget);
        expect(find.text('Pick a template, log in seconds.'), findsOneWidget);
        expect(find.byType(TemplateTile), findsNWidgets(4));
        expect(find.text('See all'), findsOneWidget);
        expect(find.text('Invite friends'), findsOneWidget);
        expect(find.byType(PrimaryButton), findsNothing);
        expect(find.text('Raw entries stay private'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Tap a 2x2 template tile -> opens AddTrackerSheet directly on Step 2.
        await tester.tap(find.text('Running'));
        await tester.pumpAndSettle();
        expect(find.byType(AddTrackerSheet), findsOneWidget);
        expect(find.text('Change'), findsOneWidget);
        expect(find.text('Create'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
      } finally {
        groups.dispose();
        debugDefaultTargetPlatformOverride = null;
        platform.clearLocalesTestValue();
        platform.clearTextScaleFactorTestValue();
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      }
    });

    testWidgets(
      'Durum B (populated with crew, unread dot & long labels) has zero overflow',
      (tester) async {
        final platform = tester.binding.platformDispatcher;
        platform.localesTestValue = const [Locale('tr')];
        platform.textScaleFactorTestValue = 1.3;
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(360, 640);
        debugDefaultTargetPlatformOverride = TargetPlatform.android;

        final groups = LocalGroupRepository();
        try {
          SharedPreferences.setMockInitialValues({
            'tally.onboarding_completed.v1': true,
            'tally.pref.theme_mode': 'dark',
            'tally.profile.display_name': 'Ayşe Nur Karadeniz',
          });
          final prefs = await SharedPreferences.getInstance();
          final store = TrackingStore(prefs);
          final now = DateTime(2026, 12, 12, 12);
          await store.addTracker('Ayşe Nur Karadeniz Sabah Koşusu', 'km');
          await store.addEntry(store.trackers.first, 520, now);
          await store.addTracker('Kitap Okuma Kulübü Sayfaları', 'sayfa');
          await store.addEntry(store.trackers.last, 3200, now);
          await groups.seedSampleHobbyGroup('tr');

          await tester.pumpWidget(
            TallyApp(
              store: store,
              groupStore: groups,
              preferences: prefs,
              clock: () => now,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byKey(const Key('bell_unread_dot')), findsNothing);
          final container = ProviderScope.containerOf(
            tester.element(find.byTooltip('Bildirim Kutusu')),
          );
          container
              .read(notificationInboxProvider.notifier)
              .addItem(
                AppNotificationItem(
                  id: 'unread-1',
                  category: NotificationCategory.groupActivity,
                  title: 'Yeni etkinlik',
                  body: 'Kaan gruba yeni bir koşu ekledi.',
                  createdAtUtc: now.toUtc(),
                ),
              );
          await tester.pump();

          expect(find.byKey(const Key('bell_unread_dot')), findsOneWidget);
          expect(find.byType(EmptyStateCard), findsNothing);
          expect(find.byType(ListView), findsOneWidget);
          final list = tester.widget<ListView>(find.byType(ListView));
          expect(
            (list.padding as EdgeInsets).bottom,
            TallySpacing.scrollBottomClearance,
          );
          expect(find.text('Sen'), findsOneWidget);
          expect(find.byType(QuickLogBar), findsOneWidget);
          expect(find.text('Bugün'), findsOneWidget);
          expect(find.byType(TodayTrackerTile), findsNWidgets(2));
          expect(find.byType(FeedCard), findsWidgets);
          expect(find.text('Alkışla'), findsWidgets);
          expect(tester.takeException(), isNull);

          // Tapping a Today strip tile opens LogSheet preselected for that tracker.
          await tester.tap(find.byType(TodayTrackerTile).first);
          await tester.pumpAndSettle();
          expect(find.byType(LogSheet), findsOneWidget);
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(const SizedBox.shrink());
        } finally {
          groups.dispose();
          debugDefaultTargetPlatformOverride = null;
          platform.clearLocalesTestValue();
          platform.clearTextScaleFactorTestValue();
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        }
      },
    );
  });

  group('Home goldens (2 states x 2 device sizes)', () {
    const devices = <_DeviceSpec>[
      _DeviceSpec(
        suffix: 'iphone_se',
        size: Size(375, 667),
        padding: FakeViewPadding.zero,
      ),
      _DeviceSpec(
        suffix: 'iphone_17_pro_max',
        size: Size(440, 956),
        padding: FakeViewPadding(top: 59, bottom: 34),
      ),
    ];

    for (final device in devices) {
      testWidgets('golden home empty: ${device.suffix}', (tester) async {
        final platform = tester.binding.platformDispatcher;
        platform.localesTestValue = const [Locale('en')];
        platform.textScaleFactorTestValue = 1.0;

        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = device.size;
        tester.view.padding = device.padding;
        tester.view.viewPadding = device.padding;
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

        final groups = LocalGroupRepository();
        try {
          SharedPreferences.setMockInitialValues({
            'tally.onboarding_completed.v1': true,
            'tally.pref.theme_mode': 'dark',
            'tally.profile.display_name': 'Alex',
          });
          final prefs = await SharedPreferences.getInstance();
          final store = TrackingStore(prefs);
          final now = DateTime(2026, 12, 12, 12);

          await tester.pumpWidget(
            TallyApp(
              store: store,
              groupStore: groups,
              preferences: prefs,
              clock: () => now,
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          await expectLater(
            find.byType(TallyApp),
            matchesGoldenFile('goldens/home_empty_${device.suffix}.png'),
          );
          await tester.pumpWidget(const SizedBox.shrink());
        } finally {
          groups.dispose();
          debugDefaultTargetPlatformOverride = null;
          platform.clearLocalesTestValue();
          platform.clearTextScaleFactorTestValue();
          tester.view.resetViewPadding();
          tester.view.resetPadding();
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        }
      });

      testWidgets('golden home populated: ${device.suffix}', (tester) async {
        final platform = tester.binding.platformDispatcher;
        platform.localesTestValue = const [Locale('en')];
        platform.textScaleFactorTestValue = 1.0;

        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = device.size;
        tester.view.padding = device.padding;
        tester.view.viewPadding = device.padding;
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

        final groups = LocalGroupRepository();
        try {
          SharedPreferences.setMockInitialValues({
            'tally.onboarding_completed.v1': true,
            'tally.pref.theme_mode': 'dark',
            'tally.profile.display_name': 'Alex',
          });
          final prefs = await SharedPreferences.getInstance();
          final store = TrackingStore(prefs);
          final now = DateTime(2026, 12, 12, 12);
          await store.addTracker('Running', 'km');
          await store.addEntry(store.trackers.first, 520, now);
          await store.addTracker('Reading', 'pages');
          await store.addEntry(store.trackers.last, 3200, now);
          await groups.seedSampleHobbyGroup('en');
          _freezeSampleGroupTimestamps(groups, now);

          await tester.pumpWidget(
            TallyApp(
              store: store,
              groupStore: groups,
              preferences: prefs,
              clock: () => now,
            ),
          );
          await tester.pumpAndSettle();

          final container = ProviderScope.containerOf(
            tester.element(find.byIcon(LucideIcons.bell)),
          );
          container
              .read(notificationInboxProvider.notifier)
              .addItem(
                AppNotificationItem(
                  id: 'notif-1',
                  category: NotificationCategory.groupActivity,
                  title: 'Crew update',
                  body: 'Ayşe logged a 5 km run.',
                  createdAtUtc: now.toUtc(),
                ),
              );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          await expectLater(
            find.byType(TallyApp),
            matchesGoldenFile('goldens/home_populated_${device.suffix}.png'),
          );
          await tester.pumpWidget(const SizedBox.shrink());
        } finally {
          groups.dispose();
          debugDefaultTargetPlatformOverride = null;
          platform.clearLocalesTestValue();
          platform.clearTextScaleFactorTestValue();
          tester.view.resetViewPadding();
          tester.view.resetPadding();
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        }
      });
    }
  });
}
