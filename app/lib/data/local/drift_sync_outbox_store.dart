import 'dart:convert';

import 'package:drift/drift.dart';

import '../../features/sync/domain/sync_models.dart';
import '../../features/sync/sync_coordinator.dart';
import '../../features/tracking/domain/tracking_models.dart';
import 'legacy_tracking_import.dart';
import 'sync_state_storage.dart';
import 'tracking_database.dart';

class DriftSyncOutboxStore implements SyncOutboxStore, SyncConflictSource {
  DriftSyncOutboxStore(
    this._db, {
    this.cursorStorage,
    this.scopeKey = 'local',
    DateTime Function()? clock,
    this.onGroupScopeRevoked,
  }) : _clock = clock ?? DateTime.now;

  final TrackingDatabase _db;
  final SyncCursorStorage? cursorStorage;
  final String scopeKey;
  final DateTime Function() _clock;
  final void Function(String groupId)? onGroupScopeRevoked;

  String? _cursor;
  final List<SyncConflictRecord> _conflicts = [];
  final Map<String, SyncEntryMutation> _conflictMutations = {};
  final Set<String> _deletedEntryIds = {};
  final List<Map<String, Object?>> _appliedSnapshotItems = [];

  @override
  List<SyncConflictRecord> get conflicts => List.unmodifiable(_conflicts);
  List<Map<String, Object?>> get appliedSnapshotItems =>
      List.unmodifiable(_appliedSnapshotItems);

  @override
  Future<List<SyncEntryMutation>> readPendingBatch({int limit = 50}) =>
      readPendingByEntityType('entry', limit: limit);

  Future<List<SyncEntryMutation>> readPendingByEntityType(
    String entityType, {
    int limit = 50,
  }) async {
    final rows =
        await (_db.select(_db.pendingTrackingChanges)
              ..where((row) => row.entityType.equals(entityType))
              ..orderBy([(row) => OrderingTerm.asc(row.sequence)])
              ..limit(limit))
            .get();

    return [for (final row in rows) _decodeRow(row)];
  }

  Future<int> readPendingCount() async {
    final rows = await _db.select(_db.pendingTrackingChanges).get();
    return rows.length;
  }

  SyncEntryMutation _decodeRow(PendingTrackingChangeRow row) {
    final decoded = _decodeJsonMap(row.payload);
    final op = row.operation == 'delete'
        ? SyncOperation.delete
        : SyncOperation.upsert;
    final rawBaseRev = decoded['base_revision'];
    final baseRevision = switch (rawBaseRev) {
      int value => value,
      num value => value.toInt(),
      String value => int.tryParse(value) ?? 0,
      _ => 0,
    };
    final rawDeps = decoded['depends_on'];
    final dependsOn = rawDeps is List
        ? [for (final item in rawDeps) item.toString()]
        : const <String>[];
    final record = decoded['record'] is Map
        ? _castMap(decoded['record'] as Map)
        : decoded;
    return SyncEntryMutation(
      mutationId: row.mutationId,
      entryId: row.entityId,
      operation: op,
      baseRevision: baseRevision,
      dependsOn: dependsOn,
      record: record,
    );
  }

  Map<String, Object?> _decodeJsonMap(String raw) {
    if (raw.trim().isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return _castMap(decoded);
    } catch (_) {}
    return const {};
  }

  Map<String, Object?> _castMap(Map<dynamic, dynamic> raw) => {
    for (final entry in raw.entries) entry.key.toString(): entry.value,
  };

  @override
  Future<void> markApplied(String mutationId, {int? serverRevision}) async {
    await (_db.delete(
      _db.pendingTrackingChanges,
    )..where((row) => row.mutationId.equals(mutationId))).go();
  }

  @override
  Future<void> markConflict(
    SyncEntryMutation mutation, {
    String? reason,
  }) async {
    _conflictMutations[mutation.mutationId] = mutation;
    if (!_conflicts.any((c) => c.mutationId == mutation.mutationId)) {
      _conflicts.add(
        SyncConflictRecord(
          mutationId: mutation.mutationId,
          entryId: mutation.entryId,
          detectedAtUtc: _clock().toUtc(),
          reason: reason,
        ),
      );
    }
    await (_db.delete(
      _db.pendingTrackingChanges,
    )..where((row) => row.mutationId.equals(mutation.mutationId))).go();
  }

  Future<void> resolveConflictKeepLocal(
    String mutationId, {
    required int newBaseRevision,
  }) async {
    final original = _conflictMutations.remove(mutationId);
    _conflicts.removeWhere((c) => c.mutationId == mutationId);
    if (original == null) return;
    await _db
        .into(_db.pendingTrackingChanges)
        .insert(
          PendingTrackingChangesCompanion.insert(
            mutationId: '${original.mutationId}-rebase-$newBaseRevision',
            entityType: 'entry',
            operation: original.operation.name,
            entityId: original.entryId,
            payload: jsonEncode({
              'base_revision': newBaseRevision.toString(),
              'depends_on': original.dependsOn,
              'record': original.record,
            }),
          ),
        );
  }

  void dismissConflict(String mutationId) {
    _conflictMutations.remove(mutationId);
    _conflicts.removeWhere((c) => c.mutationId == mutationId);
  }

  @override
  Future<void> markRejected(String mutationId, {String? reason}) async {
    await (_db.delete(
      _db.pendingTrackingChanges,
    )..where((row) => row.mutationId.equals(mutationId))).go();
  }

  @override
  Future<String?> readCursor() async {
    final storage = cursorStorage;
    if (storage != null) {
      _cursor = await storage.readCursor(scopeKey);
    }
    return _cursor;
  }

  @override
  Future<void> writeCursor(String? cursor) async {
    _cursor = cursor;
    await cursorStorage?.writeCursor(scopeKey, cursor);
  }

  @override
  Future<void> applyRemoteSnapshotItems(
    List<Map<String, Object?>> items,
  ) async {
    _appliedSnapshotItems.addAll(items);
    final trackers = <Map<String, Object?>>[];
    final entries = <Map<String, Object?>>[];
    final goals = <Map<String, Object?>>[];
    for (final item in items) {
      final type = item['entity_type'] as String?;
      if (type == 'tracker') {
        trackers.add(item);
      } else if (type == 'entry') {
        entries.add(item);
      } else if (type == 'goal') {
        goals.add(item);
      }
    }
    await _db.transaction(() async {
      for (final item in trackers) {
        await _upsertRemoteTracker(item);
      }
      for (final item in entries) {
        await _upsertRemoteEntry(item);
      }
      for (final item in goals) {
        await _upsertRemoteGoal(item);
      }
    });
  }

  @override
  Future<Set<String>> applyRemoteChanges(List<SyncChangeItem> changes) async {
    final purgedGroups = <String>{};
    await _db.transaction(() async {
      final pendingDeleteRows = await (_db.select(
        _db.pendingTrackingChanges,
      )..where((row) => row.operation.equals('delete'))).get();
      final pendingDeletedIds = {
        ..._deletedEntryIds,
        for (final r in pendingDeleteRows) r.entityId,
      };

      for (final change in changes) {
        if (change.kind == 'scope_change' &&
            change.revoked == true &&
            change.groupId != null) {
          purgedGroups.add(change.groupId!);
          onGroupScopeRevoked?.call(change.groupId!);
        } else if (change.kind == 'delete' &&
            change.entityType == 'entry' &&
            change.entityId != null) {
          _deletedEntryIds.add(change.entityId!);
          await (_db.delete(
            _db.localEntries,
          )..where((row) => row.id.equals(change.entityId!))).go();
        } else if (change.kind == 'upsert' && change.record != null) {
          if (change.entityType == 'entry' &&
              change.entityId != null &&
              pendingDeletedIds.contains(change.entityId)) {
            continue;
          }
          if (change.entityType == 'tracker') {
            await _upsertRemoteTracker(change.record!);
          } else if (change.entityType == 'entry') {
            await _upsertRemoteEntry(change.record!);
          } else if (change.entityType == 'goal') {
            await _upsertRemoteGoal(change.record!);
          }
        }
      }
    });
    return purgedGroups;
  }

  Future<void> _upsertRemoteTracker(Map<String, Object?> payload) async {
    final record = payload['record'] is Map
        ? _castMap(payload['record'] as Map)
        : payload;
    final syncId = record['id']?.toString();
    final name = record['name']?.toString().trim();
    if (syncId == null || syncId.isEmpty || name == null || name.isEmpty) {
      return;
    }
    final isSensitive =
        record['sensitive'] == true || record['privacy_class'] == 'sensitive';
    final isArchived = record['archived'] == true;
    final existing = await (_db.select(
      _db.localTrackers,
    )..where((row) => row.syncId.equals(syncId))).getSingleOrNull();
    final int trackerRowId;
    if (existing != null) {
      trackerRowId = existing.id;
      await (_db.update(
        _db.localTrackers,
      )..where((row) => row.id.equals(trackerRowId))).write(
        LocalTrackersCompanion(
          name: Value(name),
          privacyClass: Value(isSensitive ? 'sensitive' : 'normal'),
          archivedAtMicros: Value(
            isArchived ? (_clock().toUtc().microsecondsSinceEpoch) : null,
          ),
        ),
      );
    } else {
      trackerRowId = await _db
          .into(_db.localTrackers)
          .insert(
            LocalTrackersCompanion.insert(
              syncId: syncId,
              name: name,
              privacyClass: Value(isSensitive ? 'sensitive' : 'normal'),
            ),
          );
    }

    final metricsRaw = record['metrics'];
    if (metricsRaw is List) {
      for (final mRaw in metricsRaw) {
        if (mRaw is! Map) continue;
        final m = _castMap(mRaw);
        final metricId = m['id']?.toString();
        if (metricId == null || metricId.isEmpty) continue;
        final key = (m['key'] as String?) ?? 'value';
        final kind = (m['type'] ?? m['kind'])?.toString() ?? 'number';
        final unit = (m['unit_display'] ?? m['unit'])?.toString() ?? '';
        final label = (m['label'] as String?) ?? unit;
        final precision = (m['precision'] as num?)?.toInt() ?? 2;
        final existingMetric = await (_db.select(
          _db.localMetrics,
        )..where((row) => row.id.equals(metricId))).getSingleOrNull();
        if (existingMetric == null) {
          await _db
              .into(_db.localMetrics)
              .insert(
                LocalMetricsCompanion.insert(
                  id: metricId,
                  trackerId: trackerRowId,
                  unit: unit,
                  metricKey: Value(key),
                  kind: Value(kind),
                  dimensionKey: Value((m['dimension_key'] as String?) ?? key),
                  revision: Value((m['revision'] as num?)?.toInt() ?? 1),
                  label: Value(label),
                  precision: Value(precision),
                  isRequired: Value(m['required'] as bool? ?? true),
                  sensitive: Value(m['sensitive'] as bool? ?? false),
                  defaultAggregation: Value(
                    (m['aggregation'] as String?) ?? 'sum',
                  ),
                  sortOrder: Value((m['position'] as num?)?.toInt() ?? 0),
                ),
              );
        }
      }
    }
  }

  Future<void> _upsertRemoteEntry(Map<String, Object?> payload) async {
    final record = payload['record'] is Map
        ? _castMap(payload['record'] as Map)
        : payload;
    final entryId = record['id']?.toString();
    final trackerSyncId = record['tracker_id']?.toString();
    if (entryId == null ||
        entryId.isEmpty ||
        trackerSyncId == null ||
        trackerSyncId.isEmpty) {
      return;
    }
    if (_deletedEntryIds.contains(entryId)) return;

    final trackerRow = await (_db.select(
      _db.localTrackers,
    )..where((row) => row.syncId.equals(trackerSyncId))).getSingleOrNull();
    if (trackerRow == null) return;

    final occurredAtRaw = record['occurred_at']?.toString();
    final occurredAt = occurredAtRaw == null
        ? _clock().toUtc()
        : (DateTime.tryParse(occurredAtRaw)?.toUtc() ?? _clock().toUtc());
    final source =
        (payload['source'] ?? record['capture_mode'])?.toString() ?? 'manual';
    final note = record['note']?.toString();

    final existing = await (_db.select(
      _db.localEntries,
    )..where((row) => row.id.equals(entryId))).getSingleOrNull();
    if (existing != null) {
      await (_db.update(
        _db.localEntries,
      )..where((row) => row.id.equals(entryId))).write(
        LocalEntriesCompanion(
          recordedAtMicros: Value(occurredAt.microsecondsSinceEpoch),
          source: Value(source),
          note: Value(note),
          editedAtMicros: Value(
            payload['edited'] == true
                ? _clock().toUtc().microsecondsSinceEpoch
                : null,
          ),
        ),
      );
    } else {
      await _db
          .into(_db.localEntries)
          .insert(
            LocalEntriesCompanion.insert(
              id: entryId,
              trackerId: trackerRow.id,
              recordedAtMicros: occurredAt.microsecondsSinceEpoch,
              source: Value(source),
              note: Value(note),
            ),
          );
    }

    final valuesRaw = record['values'];
    if (valuesRaw is List) {
      await (_db.delete(
        _db.localEntryValues,
      )..where((row) => row.entryId.equals(entryId))).go();
      for (final vRaw in valuesRaw) {
        if (vRaw is! Map) continue;
        final v = _castMap(vRaw);
        final metricId = v['metric_id']?.toString();
        if (metricId == null || metricId.isEmpty) continue;
        final metricExists = await (_db.select(
          _db.localMetrics,
        )..where((row) => row.id.equals(metricId))).getSingleOrNull();
        if (metricExists == null) continue;
        final kind = v['type']?.toString() ?? metricExists.kind;
        final rawVal = v['value'];
        await _db
            .into(_db.localEntryValues)
            .insert(
              LocalEntryValuesCompanion.insert(
                entryId: entryId,
                metricId: metricId,
                trackerId: trackerRow.id,
                kind: Value(kind),
                amount: Value(
                  (kind == 'boolean' ||
                          kind == 'text' ||
                          kind == 'category' ||
                          kind == 'datetime')
                      ? null
                      : rawVal?.toString(),
                ),
                boolValue: Value(
                  kind == 'boolean' && rawVal is bool ? rawVal : null,
                ),
                textValue: Value(
                  (kind == 'text' || kind == 'category')
                      ? rawVal?.toString()
                      : null,
                ),
                dateTimeMicros: Value(
                  kind == 'datetime' && rawVal is String
                      ? DateTime.tryParse(rawVal)
                            ?.toUtc()
                            .microsecondsSinceEpoch
                      : null,
                ),
              ),
            );
      }
    }
  }

  Future<void> _upsertRemoteGoal(Map<String, Object?> payload) async {
    final record = payload['record'] is Map
        ? _castMap(payload['record'] as Map)
        : payload;
    final goalId = record['id']?.toString();
    final trackerSyncId = record['tracker_id']?.toString();
    final rawTarget = record['target']?.toString();
    if (goalId == null || trackerSyncId == null || rawTarget == null) {
      return;
    }
    final trackerRow = await (_db.select(
      _db.localTrackers,
    )..where((row) => row.syncId.equals(trackerSyncId))).getSingleOrNull();
    if (trackerRow == null) return;
    final hundredths = parseHundredths(rawTarget);
    if (hundredths == null) return;
    await _db
        .into(_db.localGoals)
        .insertOnConflictUpdate(
          LocalGoalsCompanion.insert(
            trackerId: Value(trackerRow.id),
            id: goalId,
            target: localAmount(hundredths),
          ),
        );
  }
}
