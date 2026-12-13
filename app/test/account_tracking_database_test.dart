import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tally/features/tracking/tracking_extras_controller.dart';
import 'package:tally/features/tracking/domain/recurring_and_reminders.dart';
import 'package:tally/features/tracking/domain/goal_engine.dart';
import 'package:tally/features/tracking/domain/metric_catalog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tally/data/local/account_tracking_database.dart';
import 'package:tally/data/local/drift_tracking_repository.dart';

const _first = '00000000-0000-4000-8000-000000000001';
const _second = '00000000-0000-4000-8000-000000000002';

void main() {
  late Directory directory;
  late _MemoryAccountKeys keys;
  late AccountTrackingDatabases store;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('tally-account-test');
    keys = _MemoryAccountKeys();
    store = AccountTrackingDatabases(directory, keys);
  });
  tearDown(() => directory.delete(recursive: true));

  test('encrypts on disk and reopens only the selected account', () async {
    final first = await DriftTrackingRepository.open(await store.open(_first));
    await first.addTracker('private-cipher-fixture-name', 'pages');
    const extras =
        '{"goals":{},"checklists":{"1":["secret-label"]},"trackerOrder":[1],"reminders":{},"restDays":{},"schedules":{}}';
    await first.saveExtras(extras);
    await first.close();

    final other = await DriftTrackingRepository.open(await store.open(_second));
    expect(other.trackers, isEmpty);
    expect(other.extrasJson, isNull);
    await other.close();
    expect(keys.values.values.toSet(), hasLength(2));

    final databaseFile = directory.listSync().whereType<File>().firstWhere(
      (file) => file.path.endsWith('$_first.sqlite'),
    );
    final data = await databaseFile.readAsBytes();
    expect(latin1.decode(data), isNot(contains('private-cipher-fixture-name')));
    expect(
      latin1.decode(data.take(16).toList()),
      isNot(startsWith('SQLite format 3')),
    );

    final reopened = await DriftTrackingRepository.open(
      await store.open(_first.toUpperCase()),
    );
    expect(reopened.trackers.single.name, 'private-cipher-fixture-name');
    expect(jsonDecode(reopened.extrasJson!), jsonDecode(extras));
    expect(latin1.decode(data), isNot(contains('secret-label')));
    await reopened.close();
  });

  test(
    'controller isolates all six extras sections across account switches',
    () async {
      ProviderContainer scope(DriftTrackingRepository repo) =>
          ProviderContainer(
            overrides: [extrasStorageProvider.overrideWithValue(repo)],
          );
      final first = await DriftTrackingRepository.open(
        await store.open(_first),
      );
      await first.addTracker('First', 'pg');
      await first.addTracker('Second', 'pg');
      final container = scope(first);
      final commands = container.read(trackingExtrasProvider.notifier);
      final date = DateTime(2026, 12, 12);
      commands.setAdvancedGoal(
        1,
        TrackerGoal(
          id: 'goal',
          trackerId: 1,
          metricKey: 'value',
          comparator: GoalComparator.gte,
          period: GoalPeriod.day,
          target: ExactDecimal.tryParse('12.5')!,
        ),
      );
      commands.toggleRestDay(1, date);
      commands.setSchedule(
        1,
        RecurringSchedule(
          trackerId: 1,
          frequency: RecurrenceFrequency.daily,
          startDateLocal: date,
        ),
      );
      commands.setReminder(
        1,
        LocalReminderRule(id: 'reminder', trackerId: 1, hour: 12, minute: 30),
      );
      commands.addChecklistItem(1, 'Read');
      commands.moveTracker(first.trackers, 1, 1);
      container.dispose();
      await first.close();
      final other = await DriftTrackingRepository.open(
        await store.open(_second),
      );
      final second = scope(other);
      expect(second.read(trackingExtrasProvider).checklists, isEmpty);
      expect(other.extrasJson, isNull);
      second.dispose();
      await other.close();
      final reopened = await DriftTrackingRepository.open(
        await store.open(_first),
      );
      addTearDown(reopened.close);
      final restored = scope(reopened);
      addTearDown(restored.dispose);
      final state = restored.read(trackingExtrasProvider);
      expect(state.advancedGoals[1]!.target.toCanonicalString(), '12.5');
      expect(state.restDaysByTracker[1], {date});
      expect(state.schedules[1]!.startDateLocal, date);
      expect(state.reminders[1]!.minute, 30);
      expect(state.checklists[1]!.single.label, 'Read');
      expect(state.trackerOrder, [2, 1]);
    },
  );

  test('missing or wrong key preserves the existing encrypted file', () async {
    final repo = await DriftTrackingRepository.open(await store.open(_first));
    await repo.addTracker('Keep the file', 'pages');
    await repo.close();
    final file = directory.listSync().whereType<File>().firstWhere(
      (file) => file.path.endsWith('$_first.sqlite'),
    );
    final bytes = await file.readAsBytes();
    final original = keys.values.remove(_first)!;

    await expectLater(
      store.open(_first),
      throwsA(
        isA<AccountStorageException>().having(
          (error) => error.kind,
          'kind',
          AccountStorageFailure.missingKey,
        ),
      ),
    );
    expect(keys.values, isEmpty);
    keys.values[_first] = 'aa' * 32;
    await expectLater(
      store.open(_first),
      throwsA(
        isA<AccountStorageException>().having(
          (error) => error.kind,
          'kind',
          AccountStorageFailure.databaseUnavailable,
        ),
      ),
    );
    expect(await file.readAsBytes(), bytes);

    keys.values[_first] = original;
    final reopened = await DriftTrackingRepository.open(
      await store.open(_first),
    );
    expect(reopened.trackers.single.name, 'Keep the file');
    await reopened.close();
  });

  test('concurrent provision uses one persistent key', () async {
    final handles = await Future.wait([store.open(_first), store.open(_first)]);
    for (final handle in handles) {
      await handle.close();
    }
    expect(keys.writes, 1);
    expect(keys.values[_first], matches(RegExp(r'^[a-f0-9]{64}$')));
  });

  test('rejects an invalid account before touching keys or files', () async {
    await expectLater(store.open('../guest'), throwsArgumentError);
    expect(directory.listSync(), isEmpty);
    expect(keys.values, isEmpty);
  });
}

final class _MemoryAccountKeys implements AccountDatabaseKeys {
  final values = <String, String>{};
  var writes = 0;

  @override
  Future<String?> read(String accountId) async => values[accountId];

  @override
  Future<void> write(String accountId, String key) async {
    writes++;
    values[accountId] = key;
  }
}
