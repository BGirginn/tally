import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../features/tracking/domain/tracking_models.dart';
import 'tracking_database.dart';

const legacyTrackingSource = 'tally_tracking_v1';

String localAmount(int hundredths) {
  RangeError.checkValueInInterval(hundredths, 1, maxStoredHundredths);
  return '${hundredths ~/ 100}.${(hundredths % 100).toString().padLeft(2, '0')}';
}

Future<void> importLegacyTracking(
  TrackingDatabase db,
  String? raw,
) => db.transaction(() async {
  if (await db.select(db.legacyTrackingImports).getSingleOrNull() != null) {
    return;
  }

  final namespace = const Uuid().v4();
  final source = raw == null ? null : jsonDecode(raw);
  if (raw != null && source is! Map<String, dynamic>) {
    throw const FormatException('Invalid legacy tracking snapshot');
  }
  final data = source as Map<String, dynamic>? ?? const {};
  final trackerInput = data['trackers'];
  final entryInput = data['entries'];
  if (raw != null && (trackerInput is! List || entryInput is! List)) {
    throw const FormatException('Invalid legacy tracking lists');
  }

  final trackers = <LocalTrackersCompanion>[];
  final metrics = <LocalMetricsCompanion>[];
  final entries = <LocalEntriesCompanion>[];
  final values = <LocalEntryValuesCompanion>[];
  final goals = <LocalGoalsCompanion>[];
  final goalTrackers = <int>{};
  final issues = <LegacyTrackingIssuesCompanion>[];
  final trackerSyncIds = <int, String>{};
  final metricIds = <int, String>{};
  final seenEntries = <(int, String), int>{};

  void issue(String section, String key, String code) {
    issues.add(
      LegacyTrackingIssuesCompanion.insert(
        section: section,
        key: key,
        code: code,
      ),
    );
  }

  for (final (index, row) in ((trackerInput as List?) ?? const []).indexed) {
    final key = '$index';
    if (row is! Map<String, dynamic> ||
        row['id'] is! int ||
        row['name'] is! String ||
        row['unit'] is! String) {
      issue('trackers', key, 'invalid_tracker');
      continue;
    }

    final tracker = Tracker.fromJson(row);
    if (tracker.id < 1 ||
        tracker.id > maxStoredHundredths ||
        tracker.name.trim().isEmpty ||
        tracker.unit.trim().isEmpty) {
      issue('trackers', key, 'invalid_tracker');
      continue;
    }
    if (trackerSyncIds.containsKey(tracker.id)) {
      issue('trackers', key, 'duplicate_tracker_id');
      continue;
    }
    final syncId = const Uuid().v5(namespace, 'tracker:${tracker.id}');
    final metricId = const Uuid().v5(namespace, 'metric:${tracker.id}');
    trackerSyncIds[tracker.id] = syncId;
    metricIds[tracker.id] = metricId;
    trackers.add(
      LocalTrackersCompanion.insert(
        id: Value(tracker.id),
        syncId: syncId,
        name: tracker.name,
      ),
    );
    metrics.add(
      LocalMetricsCompanion.insert(
        id: metricId,
        trackerId: tracker.id,
        unit: tracker.unit,
        metricKey: const Value('value'),
        kind: const Value('number'),
        dimensionKey: const Value('value'),
        label: Value(tracker.unit),
        precision: const Value(2),
        minValue: const Value('0.01'),
        isRequired: const Value(true),
        sensitive: const Value(false),
        defaultAggregation: const Value('sum'),
        sortOrder: const Value(0),
      ),
    );
  }

  for (final (index, row) in ((entryInput as List?) ?? const []).indexed) {
    final key = '$index';
    if (row is! Map<String, dynamic> ||
        row['trackerId'] is! int ||
        row['recordedAt'] is! String ||
        (row['id'] != null && row['id'] is! String)) {
      issue('entries', key, 'invalid_entry');
      continue;
    }
    final tracker = row['trackerId'] as int;
    final recordedAtText = row['recordedAt'] as String;
    final recordedAt = _parseLegacyTimestamp(recordedAtText);
    final amount = row['hundredths'];
    if (recordedAt == null || !_isValidAmount(amount)) {
      issue('entries', key, 'invalid_entry');
      continue;
    }
    final metric = metricIds[tracker];
    if (metric == null) {
      issue('entries', key, 'orphan_entry');
      continue;
    }

    final legacyId = row['id'] as String?;
    final sourceIdentity = legacyId == null ? 'index:$index' : 'id:$legacyId';
    final occurrence = seenEntries.update(
      (tracker, sourceIdentity),
      (count) => count + 1,
      ifAbsent: () => 0,
    );
    if (occurrence > 0) issue('entries', key, 'duplicate_entry_id');
    final entryId = const Uuid().v5(
      namespace,
      jsonEncode(['entry', tracker, sourceIdentity, occurrence]),
    );
    entries.add(
      LocalEntriesCompanion.insert(
        id: entryId,
        trackerId: tracker,
        recordedAtMicros: recordedAt.microsecondsSinceEpoch,
        legacyRecordedAt: Value(recordedAtText),
        legacySourceId: Value(sourceIdentity),
        legacyOccurrence: Value(occurrence),
      ),
    );
    values.add(
      LocalEntryValuesCompanion.insert(
        entryId: entryId,
        metricId: metric,
        trackerId: tracker,
        metricRevision: const Value(1),
        kind: const Value('number'),
        amount: Value(localAmount(amount as int)),
      ),
    );
  }

  final goalsInput = data['dailyGoals'];
  if (goalsInput is Map<String, dynamic>) {
    for (final item in goalsInput.entries) {
      final tracker = int.tryParse(item.key);
      final trackerId = trackerSyncIds[tracker];
      if (tracker == null || trackerId == null || !_isValidAmount(item.value)) {
        issue('dailyGoals', item.key, 'invalid_goal');
        continue;
      }
      if (!goalTrackers.add(tracker)) {
        issue('dailyGoals', item.key, 'duplicate_goal');
        continue;
      }
      goals.add(
        LocalGoalsCompanion.insert(
          trackerId: Value(tracker),
          id: const Uuid().v5(trackerId, 'daily-goal'),
          target: localAmount(item.value as int),
        ),
      );
    }
  } else if (goalsInput != null) {
    issue('dailyGoals', '', 'invalid_goals');
  }

  await db.batch((batch) {
    batch.insertAll(db.localTrackers, trackers);
    batch.insertAll(db.localMetrics, metrics);
    batch.insertAll(db.localEntries, entries);
    batch.insertAll(db.localEntryValues, values);
    batch.insertAll(db.localGoals, goals);
    batch.insertAll(db.legacyTrackingIssues, issues);
    batch.insert(
      db.legacyTrackingImports,
      LegacyTrackingImportsCompanion.insert(
        sourceKey: legacyTrackingSource,
        namespace: namespace,
        sha256: Value(
          raw == null ? null : sha256.convert(utf8.encode(raw)).toString(),
        ),
      ),
    );
  });
});

bool _isValidAmount(Object? value) =>
    value is int && value >= 1 && value <= maxStoredHundredths;

final _legacyTimestamp = RegExp(
  r'^(\d{4})-(\d{2})-(\d{2})[T ](\d{2}):(\d{2}):(\d{2})(?:[.,]\d{1,6})?(?:[zZ]|[+-](\d{2}):?(\d{2}))?$',
);

DateTime? _parseLegacyTimestamp(String raw) {
  final match = _legacyTimestamp.firstMatch(raw);
  if (match == null) return null;
  final year = int.parse(match[1]!);
  final month = int.parse(match[2]!);
  final day = int.parse(match[3]!);
  final hour = int.parse(match[4]!);
  final minute = int.parse(match[5]!);
  final second = int.parse(match[6]!);
  final offsetHour = int.parse(match[7] ?? '0');
  final offsetMinute = int.parse(match[8] ?? '0');
  if (year < 1 ||
      month < 1 ||
      month > 12 ||
      day < 1 ||
      day > DateTime.utc(year, month + 1, 0).day ||
      hour > 23 ||
      minute > 59 ||
      second > 59 ||
      offsetHour > 23 ||
      offsetMinute > 59) {
    return null;
  }
  return DateTime.tryParse(raw);
}
