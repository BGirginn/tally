import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tally/data/local/tracking_database.dart';
import 'package:tally/data/local/drift_tracking_repository.dart';
import 'package:tally/features/tracking/domain/metric_catalog.dart';
import 'package:tally/features/tracking/domain/timer_engine.dart';
import 'package:tally/features/tracking/domain/tracker_templates.dart';
import 'package:tally/features/tracking/domain/tracking_models.dart';

const _legacy = '''
{
  "trackers": [{"id": 42, "name": "Pages", "unit": "pg"}],
  "entries": [
    {"trackerId": 42, "hundredths": 9007199254740991, "recordedAt": "2026-10-25T00:30:00.123456Z", "id": "same"},
    {"trackerId": 42, "hundredths": 50, "recordedAt": "2026-10-25T00:30:00.123456Z", "id": "same"},
    {"trackerId": 99, "hundredths": 9, "recordedAt": "2026-10-25T00:31:00Z", "id": "orphan"},
    {"trackerId": 42, "hundredths": 9, "recordedAt": "2026-10-35T00:31:00Z", "id": "bad-date"}
  ],
  "dailyGoals": {"42": 150}
}
''';

void main() {
  for (final version in [2, 3]) {
    test('v$version to v4 retains tracker and pending changes', () async {
      final dir = await Directory.systemTemp.createTemp('upgrade-');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/old.sqlite');
      final schema = jsonDecode(
        await File('drift_schemas/drift_schema_v$version.json').readAsString(),
      ) as Map;
      final upgraded = TrackingDatabase(
        NativeDatabase(
          file,
          setup: (db) {
            for (final entity in schema['fixed_sql'] as List) {
              db.execute(entity['sql'].first['sql'] as String);
            }
            db.execute("""
        INSERT INTO local_trackers(id,sync_id,name) VALUES (1,'t','Pages');
        INSERT INTO local_metrics(id,tracker_id,unit) VALUES ('m',1,'pg');
        INSERT INTO pending_tracking_changes(mutation_id,entity_type,operation,entity_id,payload)
        VALUES ('pending','tracker','create','t','{}');
        """);
            if (version == 3) {
              db.execute(
                "INSERT INTO local_timer_drafts(id,tracker_id,metric_key,updated_at_micros) VALUES ('draft',1,'value',1)",
              );
            }
            db.userVersion = version;
          },
        ),
      );
      final next = await DriftTrackingRepository.open(upgraded);
      addTearDown(next.close);
      expect(next.trackers.single.name, 'Pages');
      if (version == 3) {
        expect(
          (await upgraded.select(upgraded.localTimerDrafts).getSingle()).id,
          'draft',
        );
      }
      expect(
        await upgraded.select(upgraded.pendingTrackingChanges).get(),
        isNotEmpty,
      );
      expect(
        await upgraded.customSelect('PRAGMA foreign_key_check').get(),
        isEmpty,
      );
      await next.saveExtras('{"trackerOrder":[1]}');
    });
  }

  test(
    'imports exact values and keeps distinct rows in a replayed snapshot',
    () async {
      final dir = await Directory.systemTemp.createTemp('tally-drift-test-');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/tracking.sqlite');
      var database = TrackingDatabase(NativeDatabase(file));
      var repo = await DriftTrackingRepository.open(
        database,
        legacySnapshot: _legacy,
      );
      final entries = repo.newestEntries.toList();
      expect(entries.map((entry) => entry.hundredths), [
        50,
        maxStoredHundredths,
      ]);
      expect(entries.map((entry) => entry.id).toSet(), hasLength(2));
      expect(entries.last.recordedAt.microsecond, 456);
      expect(repo.dailyGoalFor(repo.trackers.single)?.targetHundredths, 150);
      expect(
        await database.select(database.pendingTrackingChanges).get(),
        isEmpty,
      );
      expect(
        (await database.select(database.legacyTrackingIssues).get()).map(
          (row) => row.code,
        ),
        ['duplicate_entry_id', 'orphan_entry', 'invalid_entry'],
      );
      await repo.close();

      database = TrackingDatabase(NativeDatabase(file));
      repo = await DriftTrackingRepository.open(
        database,
        legacySnapshot: _legacy,
      );
      addTearDown(repo.close);
      expect(
        repo.newestEntries.map((entry) => entry.id),
        entries.map((entry) => entry.id),
      );
      expect(
        await database.select(database.legacyTrackingImports).get(),
        hasLength(1),
      );
    },
  );

  test('keeps an ordered durable intent for each successful edit', () async {
    final dir = await Directory.systemTemp.createTemp('tally-drift-outbox-');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/tracking.sqlite');
    final database = TrackingDatabase(NativeDatabase(file));
    final repo = await DriftTrackingRepository.open(database);
    addTearDown(repo.close);
    final now = DateTime.utc(2026, 12, 10, 10, 25, 0, 123, 456);

    await repo.addTracker('Water', 'glass');
    final tracker = repo.trackers.single;
    await repo.addEntry(tracker, 125, now);
    final entry = repo.newestEntries.single;
    await repo.updateEntry(entry, 250);
    expect(repo.newestEntries.single.recordedAt, now);
    expect(repo.dailyTotalFor(tracker, now), BigInt.from(250));
    await repo.setDailyGoal(tracker, 300);
    await repo.deleteEntry(entry);
    expect(repo.newestEntries, isEmpty);
    await expectLater(
      repo.updateEntry(entry, 400),
      throwsA(isA<EntryNotFound>()),
    );

    await repo.close();
    final reopenedDb = TrackingDatabase(NativeDatabase(file));
    final reopened = await DriftTrackingRepository.open(reopenedDb);
    addTearDown(reopened.close);
    expect(reopened.newestEntries, isEmpty);
    expect(
      reopened.dailyGoalFor(reopened.trackers.single)?.targetHundredths,
      300,
    );
    final rows = await reopenedDb
        .select(reopenedDb.pendingTrackingChanges)
        .get();
    expect(rows.map((row) => row.sequence), [1, 2, 3, 4, 5]);
    expect(rows.map((row) => row.operation), [
      'upsert',
      'upsert',
      'upsert',
      'upsert',
      'delete',
    ]);
    expect(rows.map((row) => row.mutationId).toSet(), hasLength(5));
    expect(
      rows
          .where((row) => row.entityType == 'entry')
          .map((row) => row.entityId)
          .toSet(),
      {entry.id},
    );
    expect((jsonDecode(rows[2].payload) as Map)['value'], '2.50');
  });

  test('rolls back the entry when the outbox write fails', () async {
    final database = TrackingDatabase(NativeDatabase.memory());
    final repo = await DriftTrackingRepository.open(database);
    addTearDown(repo.close);
    await repo.addTracker('Water', 'glass');
    await database.customStatement("""
      CREATE TRIGGER reject_intent BEFORE INSERT ON pending_tracking_changes
      WHEN NEW.entity_type = 'entry'
      BEGIN SELECT RAISE(ABORT, 'test write failure'); END;
    """);

    await expectLater(
      repo.addEntry(repo.trackers.single, 125, DateTime.now()),
      throwsException,
    );
    expect(repo.newestEntries, isEmpty);
    expect(await database.select(database.localEntries).get(), isEmpty);
    expect(await database.select(database.localEntryValues).get(), isEmpty);
    expect(
      await database.select(database.pendingTrackingChanges).get(),
      hasLength(1),
    );
  });

  test(
    'rolls back failed import before claiming the source as completed',
    () async {
      final database = TrackingDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      await database.customStatement("""
      CREATE TRIGGER fail_legacy_value BEFORE INSERT ON local_entry_values
      BEGIN SELECT RAISE(ABORT, 'test import failure'); END;
    """);

      await expectLater(
        DriftTrackingRepository.open(database, legacySnapshot: _legacy),
        throwsException,
      );
      expect(await database.select(database.localTrackers).get(), isEmpty);
      expect(
        await database.select(database.legacyTrackingImports).get(),
        isEmpty,
      );
      expect(
        await database.select(database.legacyTrackingIssues).get(),
        isEmpty,
      );

      await database.customStatement('DROP TRIGGER fail_legacy_value');
      final repo = await DriftTrackingRepository.open(
        database,
        legacySnapshot: _legacy,
      );
      addTearDown(repo.dispose);
      expect(repo.newestEntries, hasLength(2));
      expect(
        await database.customSelect('PRAGMA foreign_key_check').get(),
        isEmpty,
      );
    },
  );

  test('refuses a corrupt root and can retry after it is repaired', () async {
    final database = TrackingDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await expectLater(
      DriftTrackingRepository.open(database, legacySnapshot: '{'),
      throwsA(isA<FormatException>()),
    );
    expect(await database.select(database.localTrackers).get(), isEmpty);
    final repo = await DriftTrackingRepository.open(
      database,
      legacySnapshot: _legacy,
    );
    expect(repo.trackers.single.name, 'Pages');
  });

  test(
    'migrates a v1 database to v4 preserving data and foreign keys',
    () async {
      final dir = await Directory.systemTemp.createTemp('tally-v1-migration-');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/v1_tracking.sqlite');

      final db = TrackingDatabase(
        NativeDatabase(
          file,
          setup: (rawDb) {
            if (rawDb.userVersion == 0) {
              rawDb.execute('''
              CREATE TABLE local_trackers (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                sync_id TEXT NOT NULL UNIQUE,
                name TEXT NOT NULL
              );
              CREATE TABLE local_metrics (
                id TEXT NOT NULL PRIMARY KEY,
                tracker_id INTEGER NOT NULL UNIQUE REFERENCES local_trackers (id),
                unit TEXT NOT NULL,
                UNIQUE (id, tracker_id)
              );
              CREATE TABLE local_entries (
                sequence INTEGER PRIMARY KEY AUTOINCREMENT,
                id TEXT NOT NULL UNIQUE,
                tracker_id INTEGER NOT NULL REFERENCES local_trackers (id),
                recorded_at_micros INTEGER NOT NULL,
                legacy_recorded_at TEXT,
                legacy_source_id TEXT,
                legacy_occurrence INTEGER,
                UNIQUE (id, tracker_id)
              );
              CREATE TABLE local_entry_values (
                entry_id TEXT NOT NULL PRIMARY KEY,
                metric_id TEXT NOT NULL,
                tracker_id INTEGER NOT NULL,
                amount TEXT NOT NULL,
                FOREIGN KEY (entry_id, tracker_id) REFERENCES local_entries (id, tracker_id) ON DELETE CASCADE,
                FOREIGN KEY (metric_id, tracker_id) REFERENCES local_metrics (id, tracker_id)
              );
              CREATE TABLE local_goals (
                tracker_id INTEGER NOT NULL PRIMARY KEY REFERENCES local_trackers (id),
                id TEXT NOT NULL UNIQUE,
                target TEXT NOT NULL
              );
              CREATE TABLE legacy_tracking_imports (
                source_key TEXT NOT NULL PRIMARY KEY,
                namespace TEXT NOT NULL,
                sha256 TEXT
              );
              CREATE TABLE legacy_tracking_issues (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                section TEXT NOT NULL,
                key TEXT NOT NULL,
                code TEXT NOT NULL
              );
              CREATE TABLE pending_tracking_changes (
                sequence INTEGER PRIMARY KEY AUTOINCREMENT,
                mutation_id TEXT NOT NULL UNIQUE,
                entity_type TEXT NOT NULL,
                operation TEXT NOT NULL,
                entity_id TEXT NOT NULL,
                payload TEXT NOT NULL
              );
              INSERT INTO local_trackers (id, sync_id, name) VALUES (1, 't-1', 'Okuma');
              INSERT INTO local_metrics (id, tracker_id, unit) VALUES ('m-1', 1, 'sayfa');
              INSERT INTO local_entries (sequence, id, tracker_id, recorded_at_micros)
                VALUES (1, 'e-1', 1, 1765353600000000);
              INSERT INTO local_entry_values (entry_id, metric_id, tracker_id, amount)
                VALUES ('e-1', 'm-1', 1, '12.50');
              INSERT INTO local_goals (tracker_id, id, target) VALUES (1, 'g-1', '30.00');
              INSERT INTO legacy_tracking_imports (source_key, namespace, sha256)
                VALUES ('tally_tracking_v1', 'ns-1', NULL);
              INSERT INTO pending_tracking_changes (sequence, mutation_id, entity_type, operation, entity_id, payload)
                VALUES (1, 'mut-1', 'entry', 'upsert', 'e-1', '{}');
              PRAGMA user_version = 1;
            ''');
            }
          },
        ),
      );

      final repo = await DriftTrackingRepository.open(db);
      addTearDown(repo.close);

      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
      expect(repo.trackers, hasLength(1));
      expect(repo.trackers.single.name, 'Okuma');
      expect(repo.trackers.single.primaryMetric.kind, MetricKind.number);
      expect(repo.newestEntries.single.hundredths, 1250);
      expect(repo.dailyGoalFor(repo.trackers.single)?.targetHundredths, 3000);
      expect(await db.select(db.pendingTrackingChanges).get(), hasLength(1));
    },
  );

  test('persists multi-metric trackers, typed entries, backdating, source preservation and archive', () async {
    final db = TrackingDatabase(NativeDatabase.memory());
    final repo = await DriftTrackingRepository.open(db);
    addTearDown(repo.close);

    final studyDraft = instantiateTemplate(
      templateByKey('study')!,
      localeCode: 'tr',
    );
    await repo.addRichTracker(studyDraft);
    final workoutDraft = instantiateTemplate(
      templateByKey('workout')!,
      localeCode: 'en',
    );
    await repo.addRichTracker(workoutDraft);

    final study = repo.trackers.first;
    final workout = repo.trackers.last;
    expect(study.metrics, hasLength(2));
    expect(workout.metrics[1].kind, MetricKind.category);

    final backdated = DateTime.utc(2026, 12, 1, 9, 30);
    await repo.addTypedEntry(
      study,
      {
        'duration': NumericMetricValue(ExactDecimal.tryParse('1800')!),
        'questions': NumericMetricValue(ExactDecimal.tryParse('45')!),
      },
      backdated,
      note: 'Deneme çözümü',
      source: EntrySource.timer,
    );
    await repo.addTypedEntry(workout, {
      'duration': NumericMetricValue(ExactDecimal.tryParse('2400')!),
      'workout_type': const CategoryMetricValue('cardio'),
    }, DateTime.utc(2026, 12, 10, 8));

    final studyEntry = repo.newestEntries
        .where((e) => e.trackerId == study.id)
        .single;
    expect(studyEntry.recordedAt, backdated);
    expect(studyEntry.source, EntrySource.timer);
    expect(studyEntry.note, 'Deneme çözümü');
    expect(
      (studyEntry.values['questions'] as NumericMetricValue).value
          .toCanonicalString(),
      '45',
    );

    await repo.updateTypedEntry(studyEntry, {
      'duration': NumericMetricValue(ExactDecimal.tryParse('2000')!),
      'questions': NumericMetricValue(ExactDecimal.tryParse('50')!),
    });
    final updated = repo.newestEntries
        .where((e) => e.id == studyEntry.id)
        .single;
    // Source must never downgrade to manual on edit.
    expect(updated.source, EntrySource.timer);
    expect(updated.editedAt, isNotNull);
    expect(
      (updated.values['duration'] as NumericMetricValue).value
          .toCanonicalString(),
      '2000',
    );

    await repo.setTrackerArchived(study, true);
    expect(
      repo.trackers.firstWhere((t) => t.id == study.id).isArchived,
      isTrue,
    );
    await repo.setTrackerArchived(study, false);
    expect(
      repo.trackers.firstWhere((t) => t.id == study.id).isArchived,
      isFalse,
    );

    await expectLater(
      repo.addTypedEntry(workout, {
        'duration': NumericMetricValue(ExactDecimal.tryParse('100')!),
        'workout_type': const CategoryMetricValue('invalid_option'),
      }, DateTime.utc(2026, 12, 10, 10)),
      throwsA(isA<UnknownCategoryOptionFailure>()),
    );
  });

  test('persists timer draft across kill/restart and completes with contiguous segments or manual drift override', () async {
    final dir = await Directory.systemTemp.createTemp('tally-timer-repo-');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/timer.sqlite');

    var db = TrackingDatabase(NativeDatabase(file));
    var repo = await DriftTrackingRepository.open(db);
    await repo.addRichTracker(
      instantiateTemplate(templateByKey('study')!, localeCode: 'tr'),
    );
    final study = repo.trackers.single;

    final t0 = DateTime.utc(2026, 12, 12, 10, 0, 0);
    await repo.startTimer(study, 'duration', t0, monotonicMs: 1000);
    await repo.pauseTimer(
      study,
      t0.add(const Duration(seconds: 10)),
      monotonicMs: 11000,
    );
    await repo.resumeTimer(
      study,
      t0.add(const Duration(seconds: 20)),
      monotonicMs: 21000,
    );

    // Simulate app kill while timer is running and reopen database.
    await repo.close();
    db = TrackingDatabase(NativeDatabase(file));
    repo = await DriftTrackingRepository.open(db);
    addTearDown(repo.close);

    final restoredDraft = repo.timerDraftFor(study);
    expect(restoredDraft, isNotNull);
    expect(restoredDraft!.isRunning, isTrue);
    expect(restoredDraft.completedSegments, hasLength(1));

    await repo.completeTimer(study, t0.add(const Duration(seconds: 35)));
    expect(repo.timerDraftFor(study), isNull);

    final entry = repo.newestEntries.single;
    expect(entry.source, EntrySource.timer);
    expect(entry.timerSegments, hasLength(2));
    expect(
      entry.timerSegments.fold<int>(0, (s, seg) => s + seg.elapsedMs),
      25000,
    );
    expect(
      (entry.values['duration'] as NumericMetricValue).value
          .toCanonicalString(),
      '25',
    );

    final outbox = await db.select(db.pendingTrackingChanges).get();
    final entryPayload =
        jsonDecode(outbox.last.payload) as Map<String, dynamic>;
    expect(entryPayload['source'], 'timer');
    expect((entryPayload['timer_segments'] as List), hasLength(2));

    // Clock drift / manual override saves as manual without timer_segments.
    final t1 = DateTime.utc(2026, 12, 12, 12, 0, 0);
    await repo.startTimer(study, 'duration', t1, monotonicMs: 50000);
    await expectLater(
      repo.completeTimer(
        study,
        t1.add(const Duration(seconds: 30)),
        monotonicMs: 55000,
      ),
      throwsA(isA<TimerClockDriftFailure>()),
    );
    await repo.completeTimer(
      study,
      t1.add(const Duration(seconds: 30)),
      monotonicMs: 55000,
      manualOverrideSeconds: ExactDecimal.tryParse('5'),
    );
    final manualEntry = repo.newestEntries.first;
    expect(manualEntry.source, EntrySource.manual);
    expect(manualEntry.timerSegments, isEmpty);
    expect(
      (manualEntry.values['duration'] as NumericMetricValue).value
          .toCanonicalString(),
      '5',
    );
  });
}
