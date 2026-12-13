import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tally/tracking.dart';
import 'package:tally/features/tracking/domain/tracker_templates.dart';
import 'package:tally/features/tracking/native_actions.dart';
import 'package:tally/features/tracking/tracking_controller.dart';
import 'package:tally/l10n/generated/app_localizations.dart';

void main() {
  testWidgets(
    'widget requires selection, records through tracking controller and projects only timer start',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final store = TrackingStore(await SharedPreferences.getInstance());
      for (final key in ['water', 'study']) {
        await store.addRichTracker(
          instantiateTemplate(templateByKey(key)!, localeCode: 'en'),
        );
      }
      addTearDown(store.dispose);
      final links = StreamController<Uri>();
      addTearDown(links.close);
      final times = <Object?>[];
      const channel = MethodChannel('dev.tallyapp.tally/timer');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        times.add(call.arguments);
        return null;
      });
      var now = DateTime.utc(2026, 12, 12, 12);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trackingRepositoryProvider.overrideWithValue(store),
            trackingClockProvider.overrideWithValue(() => now),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: NativeActions(links: links.stream, child: const Scaffold()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> open(String action) async {
        links.add(Uri.parse('tally://widget/$action'));
        await tester.pumpAndSettle();
      }

      await open('increment');
      expect(store.newestEntries, isEmpty);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(store.newestEntries, isEmpty);
      for (final (action, name) in [
        ('increment', 'Water'),
        ('start', 'Study'),
        ('finish', 'Study'),
      ]) {
        await open(action);
        await tester.tap(find.text(name));
        await tester.pumpAndSettle();
        now = now.add(const Duration(minutes: 1));
      }
      expect(store.newestEntries.length, 2);
      expect(times, [
        null,
        {
          'startMs': DateTime.utc(2026, 12, 12, 12, 1).millisecondsSinceEpoch,
          'trackerName': 'Study',
          'accentHex': 'C8F53C',
        },
        null,
      ]);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
