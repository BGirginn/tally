import 'dart:io';

import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tally/features/groups/domain/group_models.dart';
import 'package:tally/features/groups/group_repository.dart';
import 'package:tally/features/tracking/add_tracker_sheet.dart';
import 'package:tally/main.dart';
import 'package:tally/tracking.dart';

Future<void> _loadSheetFonts() async {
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
  setUpAll(_loadSheetFonts);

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
    testWidgets(
      'golden sheets: AddTrackerSheet Step 1 & Step 2 (${device.suffix})',
      (tester) async {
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

          await tester.tap(find.byTooltip('New log'));
          await tester.pumpAndSettle();

          expect(find.text('What do you want to count?'), findsOneWidget);
          expect(
            find.descendant(
              of: find.byType(AddTrackerSheet),
              matching: find.text('Private'),
            ),
            findsNWidgets(2),
          );
          expect(tester.takeException(), isNull);
          await expectLater(
            find.byType(TallyApp),
            matchesGoldenFile(
              'goldens/sheet_add_tracker_step1_${device.suffix}.png',
            ),
          );

          await tester.tap(find.text('Running').last);
          await tester.pumpAndSettle();

          expect(find.text('Change'), findsOneWidget);
          expect(find.text('Only visible to me'), findsOneWidget);
          expect(find.text('Customize metrics'), findsOneWidget);
          expect(find.text('Create'), findsOneWidget);
          expect(tester.takeException(), isNull);
          await expectLater(
            find.byType(TallyApp),
            matchesGoldenFile(
              'goldens/sheet_add_tracker_step2_${device.suffix}.png',
            ),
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
      },
    );

    testWidgets('golden sheets: LogSheet (${device.suffix})', (tester) async {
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

        await tester.tap(find.byTooltip('New log'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('+5'));
        await tester.pumpAndSettle();

        expect(find.text('Log'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await expectLater(
          find.byType(TallyApp),
          matchesGoldenFile('goldens/sheet_log_${device.suffix}.png'),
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
}
