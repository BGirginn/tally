import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tally/features/groups/domain/group_models.dart';
import 'package:tally/features/groups/group_repository.dart';
import 'package:tally/main.dart';
import 'package:tally/tracking.dart';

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
    required this.name,
    required this.size,
    required this.platform,
    required this.padding,
    required this.locale,
    this.textScale = 1.0,
  });

  final String name;
  final Size size;
  final TargetPlatform platform;
  final FakeViewPadding padding;
  final Locale locale;
  final double textScale;
}

Future<void> _loadMatrixFonts() async {
  final fonts = Directory(
    "${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts",
  );
  for (final (family, files) in [
    ('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf']),
    ('MaterialIcons', ['MaterialIcons-Regular.otf']),
  ]) {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(
        File('${fonts.path}/$file')
            .readAsBytes()
            .then((bytes) => ByteData.sublistView(bytes)),
      );
    }
    await loader.load();
  }
  final interFile = File('assets/fonts/Inter-Variable.ttf').existsSync()
      ? File('assets/fonts/Inter-Variable.ttf')
      : File('app/assets/fonts/Inter-Variable.ttf');
  final interLoader = FontLoader('Inter')
    ..addFont(
      interFile.readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
    );
  await interLoader.load();
  final lucideLoader = FontLoader('packages/lucide_icons_flutter/Lucide')
    ..addFont(
      rootBundle.load('packages/lucide_icons_flutter/assets/lucide.ttf'),
    );
  await lucideLoader.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadMatrixFonts);

  const devices = <_DeviceSpec>[
    _DeviceSpec(
      name: 'device_iphone_se',
      size: Size(375, 667),
      platform: TargetPlatform.iOS,
      padding: FakeViewPadding.zero,
      locale: Locale('tr'),
    ),
    _DeviceSpec(
      name: 'device_iphone_17_pro_max',
      size: Size(440, 956),
      platform: TargetPlatform.iOS,
      padding: FakeViewPadding(top: 59, bottom: 34),
      locale: Locale('en'),
    ),
    _DeviceSpec(
      name: 'device_android_360x640',
      size: Size(360, 640),
      platform: TargetPlatform.android,
      padding: FakeViewPadding(top: 24, bottom: 0),
      locale: Locale('tr'),
    ),
    _DeviceSpec(
      name: 'device_android_412x915_gesture',
      size: Size(412, 915),
      platform: TargetPlatform.android,
      padding: FakeViewPadding(top: 32, bottom: 24),
      locale: Locale('en'),
    ),
    _DeviceSpec(
      name: 'device_android_3button_130',
      size: Size(360, 640),
      platform: TargetPlatform.android,
      padding: FakeViewPadding(top: 24, bottom: 48),
      locale: Locale('tr'),
      textScale: 1.3,
    ),
  ];

  for (final device in devices) {
    testWidgets('golden device matrix: ${device.name}', (tester) async {
      final platform = tester.binding.platformDispatcher;
      platform.localesTestValue = [device.locale];
      platform.textScaleFactorTestValue = device.textScale;

      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = device.size;
      tester.view.padding = device.padding;
      tester.view.viewPadding = device.padding;
      debugDefaultTargetPlatformOverride = device.platform;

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
        await store.addTracker('Ayşe Nur Karadeniz bugün koştu', 'km');
        await store.addEntry(store.trackers.first, 520, now);
        await store.addTracker(
          device.locale.languageCode == 'tr' ? 'Kitap okuma' : 'Reading',
          device.locale.languageCode == 'tr' ? 'sayfa' : 'pages',
        );
        await store.addEntry(store.trackers.last, 3200, now);

        await groups.createGroup(
          name: 'Koşu & Kitap Kulübü',
          currentUserName: 'Ayşe Nur Karadeniz',
        );
        await groups.seedSampleHobbyGroup(device.locale.languageCode);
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

        expect(tester.takeException(), isNull);
        await expectLater(
          find.byType(TallyApp),
          matchesGoldenFile('goldens/${device.name}.png'),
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
