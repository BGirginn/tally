import 'dart:io';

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final fonts = Directory(
      "${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts",
    );
    for (final (family, files) in [
      (
        'Roboto',
        ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf'],
      ),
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
  });
  for (final mode in ['dark']) {
    testWidgets('five primary screens in $mode', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(430, 932);
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({
        'tally.onboarding_completed.v1': true,
        'tally.pref.theme_mode': mode,
      });
      final prefs = await SharedPreferences.getInstance();
      final store = TrackingStore(prefs);
      final now = DateTime(2026, 12, 12, 12);
      await store.addTracker('Reading', 'pages');
      await store.addEntry(store.trackers.first, 1200, now);
      final groups = LocalGroupRepository();
      addTearDown(groups.dispose);
      await groups.seedSampleHobbyGroup('en');
      _freezeSampleGroupTimestamps(groups, now);
      await tester.pumpWidget(
        TallyApp(
          store: store,
          preferences: prefs,
          groupStore: groups,
          clock: () => now,
        ),
      );
      Future<void> capture(String screen) async {
        await tester.pumpAndSettle();
        expect(
          Theme.of(tester.element(find.byType(Scaffold).last)).brightness.name,
          mode,
        );
        await expectLater(
          find.byType(Scaffold).last,
          matchesGoldenFile('goldens/${screen}_$mode.png'),
        );
      }

      Future<void> tapText(String label) async {
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
      }

      Future<void> tapTooltip(String tooltip) async {
        await tester.tap(find.byTooltip(tooltip).last);
        await tester.pumpAndSettle();
      }

      await capture('home');
      await tester.tap(find.text('You logged Reading'));
      await tester.pumpAndSettle();
      await capture('tracker');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tapTooltip('Stats');
      await capture('insights');
      await tapTooltip('Profile');
      await capture('settings');
      await tapTooltip('Groups');
      await tapText('Running & Reading Club');
      await capture('group');
    });
  }
}
