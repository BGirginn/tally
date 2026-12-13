import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tally/goal.dart';
import 'package:tally/tracking.dart';

void main() {
  final today = DateTime(2026, 12, 9, 18);
  const key = 'tally_tracking_v1';
  const oldData = {
    'trackers': [
      {'id': 1, 'name': 'Çözülen soru', 'unit': 'adet'},
    ],
    'entries': [
      {'trackerId': 1, 'hundredths': 400, 'recordedAt': '2026-12-08T23:59:59'},
      {'trackerId': 1, 'hundredths': 800, 'recordedAt': '2026-12-09T00:00:00'},
    ],
  };

  test(
    'loads legacy data, derives progress, and keeps entries after removal',
    () async {
      SharedPreferences.setMockInitialValues({key: jsonEncode(oldData)});
      final preferences = await SharedPreferences.getInstance();
      final store = TrackingStore(preferences);
      final tracker = store.trackers.single;
      expect(tracker.name, 'Çözülen soru');
      expect(tracker.unit, 'adet');
      expect(store.dailyGoalFor(tracker), isNull);
      expect(store.dailyTotalFor(tracker, today), BigInt.from(800));

      await store.setDailyGoal(tracker, 2000);
      await store.addEntry(tracker, 1200, today);
      final reopened = TrackingStore(preferences);
      final goal = reopened.dailyGoalFor(tracker)!;
      expect(goal.targetHundredths, 2000);
      expect(goal.isReached(reopened.dailyTotalFor(tracker, today)), isTrue);
      final tomorrow = DateTime(2026, 12, 10);
      expect(reopened.dailyTotalFor(tracker, tomorrow), BigInt.from(0));
      expect(
        goal.isReached(reopened.dailyTotalFor(tracker, tomorrow)),
        isFalse,
      );

      await reopened.setDailyGoal(tracker, 2500);
      expect(
        TrackingStore(preferences).dailyGoalFor(tracker)?.targetHundredths,
        2500,
      );
      await reopened.setDailyGoal(tracker, null);
      final withoutGoal = TrackingStore(preferences);
      expect(withoutGoal.dailyGoalFor(tracker), isNull);
      expect(withoutGoal.newestEntries.map((entry) => entry.hundredths), [
        1200,
        800,
        400,
      ]);
    },
  );

  test(
    'serializes overlapping writes against the latest saved snapshot',
    () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final store = TrackingStore(preferences);
      await Future.wait([
        store.addTracker('Soru', 'adet'),
        store.addTracker('Kitap', 'sayfa'),
      ]);
      final first = store.trackers.first;
      final second = store.trackers.last;
      await Future.wait([
        store.addEntry(first, 800, today),
        store.setDailyGoal(first, 2000),
        store.addEntry(first, 1200, today),
        store.addEntry(second, 500, today),
      ]);
      final reopened = TrackingStore(preferences);
      expect(reopened.trackers.map((tracker) => tracker.id), [1, 2]);
      expect(reopened.dailyTotalFor(first, today), BigInt.from(2000));
      expect(reopened.dailyTotalFor(second, today), BigInt.from(500));
      expect(reopened.dailyGoalFor(first), isA<DailyGoal>());
      expect(reopened.dailyGoalFor(second), isNull);
    },
  );

  test(
    'does not overwrite a newer snapshot when another store saves',
    () async {
      SharedPreferences.setMockInitialValues({key: jsonEncode(oldData)});
      final preferences = await SharedPreferences.getInstance();
      final first = TrackingStore(preferences);
      final second = TrackingStore(preferences);
      final tracker = first.trackers.single;
      await Future.wait([
        first.addEntry(tracker, 1200, today),
        second.setDailyGoal(tracker, 2000),
      ]);
      await preferences.reload();
      final reopened = TrackingStore(preferences);
      expect(reopened.dailyTotalFor(tracker, today), BigInt.from(2000));
      expect(reopened.dailyGoalFor(tracker)?.targetHundredths, 2000);
    },
  );

  test(
    'edits and deletes an individual legacy record without changing its date',
    () async {
      SharedPreferences.setMockInitialValues({key: jsonEncode(oldData)});
      final preferences = await SharedPreferences.getInstance();
      final first = TrackingStore(preferences);
      final second = TrackingStore(preferences);
      final tracker = first.trackers.single;
      final original = first.newestEntries.first;

      await Future.wait([
        first.updateEntry(original, 1400),
        second.addEntry(tracker, 600, today),
      ]);
      final edited = second.newestEntries.lastWhere(
        (entry) => entry.trackerId == tracker.id && entry.hundredths == 1400,
      );
      expect(edited.id, original.id);
      expect(edited.recordedAt, original.recordedAt);
      expect(second.dailyTotalFor(tracker, today), BigInt.from(2000));

      await second.deleteEntry(edited);
      await preferences.reload();
      final reopened = TrackingStore(preferences);
      expect(reopened.dailyTotalFor(tracker, today), BigInt.from(600));
      expect(reopened.newestEntries.map((entry) => entry.hundredths), [
        600,
        400,
      ]);
      await expectLater(first.updateEntry(original, 200), throwsStateError);
      expect(first.newestEntries.map((entry) => entry.hundredths), [600, 400]);
    },
  );

  test('parses positive amounts with up to two decimal places', () {
    expect(parseHundredths('1,5'), 150);
    expect(parseHundredths(' 1.5 '), 150);
    expect(parseHundredths('0,01'), 1);
    for (final input in [
      '',
      '0.00',
      '-1',
      '1,234',
      '1e2',
      '1.',
      '999999999999999999999',
    ]) {
      expect(parseHundredths(input), isNull, reason: input);
    }
  });
  test('keeps exact totals when individual amounts exceed the integer range in aggregate', () async {
    const amount = 9007199254740991;
    SharedPreferences.setMockInitialValues({
      key: jsonEncode({
        'trackers': oldData['trackers'],
        'entries': List.filled(1025, TrackingEntry(1, amount, today)),
      }),
    });
    final store = TrackingStore(await SharedPreferences.getInstance());
    final total = store.dailyTotalFor(store.trackers.single, today);
    expect(total.toString(), '9232379236109515775');
    expect(
      store.trackers.single.formatTotal(total),
      '92323792361095157,75 adet',
    );
  });
}
