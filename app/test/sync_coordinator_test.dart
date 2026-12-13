import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tally/data/local/drift_sync_outbox_store.dart';
import 'package:tally/data/local/tracking_database.dart';
import 'package:tally/data/remote/supabase_sync_gateway.dart';
import 'package:tally/data/remote/sync_gateway.dart';
import 'package:tally/features/sync/domain/sync_models.dart';
import 'package:tally/features/sync/sync_coordinator.dart';

class _MemoryOutboxStore implements SyncOutboxStore {
  _MemoryOutboxStore({
    List<SyncEntryMutation> initialPending = const [],
    String? initialCursor,
  }) : _pending = List.of(initialPending),
       _cursor = initialCursor;

  final List<SyncEntryMutation> _pending;
  final List<SyncConflictRecord> conflicts = [];
  final List<String> rejectedIds = [];
  final List<Map<String, Object?>> snapshotItems = [];
  final Set<String> deletedEntryIds = {};
  final Set<String> revokedGroupIds = {};
  String? _cursor;

  @override
  Future<List<SyncEntryMutation>> readPendingBatch({int limit = 50}) async =>
      _pending.take(limit).toList(growable: false);

  @override
  Future<void> markApplied(String mutationId, {int? serverRevision}) async {
    _pending.removeWhere((m) => m.mutationId == mutationId);
  }

  @override
  Future<void> markConflict(
    SyncEntryMutation mutation, {
    String? reason,
  }) async {
    conflicts.add(
      SyncConflictRecord(
        mutationId: mutation.mutationId,
        entryId: mutation.entryId,
        detectedAtUtc: DateTime.utc(2026, 12, 12, 12),
        reason: reason,
      ),
    );
    _pending.removeWhere((m) => m.mutationId == mutation.mutationId);
  }

  @override
  Future<void> markRejected(String mutationId, {String? reason}) async {
    rejectedIds.add(mutationId);
    _pending.removeWhere((m) => m.mutationId == mutationId);
  }

  @override
  Future<String?> readCursor() async => _cursor;

  @override
  Future<void> writeCursor(String? cursor) async => _cursor = cursor;

  @override
  Future<void> applyRemoteSnapshotItems(
    List<Map<String, Object?>> items,
  ) async => snapshotItems.addAll(items);

  @override
  Future<Set<String>> applyRemoteChanges(List<SyncChangeItem> changes) async {
    final purged = <String>{};
    for (final change in changes) {
      if (change.kind == 'scope_change' &&
          change.revoked == true &&
          change.groupId != null) {
        purged.add(change.groupId!);
        revokedGroupIds.add(change.groupId!);
      } else if (change.kind == 'delete' &&
          change.entityType == 'entry' &&
          change.entityId != null) {
        deletedEntryIds.add(change.entityId!);
      }
    }
    return purged;
  }
}

class _FakeSyncGateway implements SyncGateway {
  final List<String> appliedIds = [];
  final Set<String> conflictMutationIds = {};
  int pushCallCount = 0;
  bool failSecondPushOnce = false;
  bool expireNextPull = false;
  List<SyncChangeItem> pullItems = const [];
  String nextPullCursor = 'cur-2';
  List<List<Map<String, Object?>>> snapshotPages = const [];
  String tailCursor = 'tail-cur-1';

  @override
  Future<void> registerDevice(String deviceId) async {}

  @override
  Future<void> revokeDevice(String deviceId) async {}

  @override
  Future<SyncPushResponse> pushEntryMutations({
    required String deviceId,
    required List<SyncEntryMutation> mutations,
  }) async {
    pushCallCount += 1;
    if (failSecondPushOnce && pushCallCount == 2) {
      failSecondPushOnce = false;
      throw const SyncTransientFailure('Serialization retry (40001)');
    }
    final results = <SyncMutationReceipt>[];
    for (final m in mutations) {
      if (conflictMutationIds.contains(m.mutationId)) {
        results.add(
          SyncMutationReceipt(
            mutationId: m.mutationId,
            status: SyncReceiptStatus.conflict,
            errorCode: '409_stale_revision',
          ),
        );
      } else {
        if (!appliedIds.contains(m.mutationId)) {
          appliedIds.add(m.mutationId);
        }
        results.add(
          SyncMutationReceipt(
            mutationId: m.mutationId,
            status: SyncReceiptStatus.applied,
            revision: m.baseRevision + 1,
          ),
        );
      }
    }
    return SyncPushResponse(
      results: results,
      serverTimeUtc: DateTime.utc(2026, 12, 12, 12),
    );
  }

  @override
  Future<SyncSnapshotHandle> beginSnapshot(String deviceId) async =>
      const SyncSnapshotHandle(snapshotId: 'snap-1');

  @override
  Future<SyncSnapshotPage> readSnapshotPage({
    required String deviceId,
    required String snapshotId,
    String? pageToken,
    int pageSize = 100,
  }) async {
    if (snapshotPages.isEmpty) {
      return SyncSnapshotPage(
        items: const [],
        hasMore: false,
        tailCursor: tailCursor,
      );
    }
    final index = pageToken == null ? 0 : int.parse(pageToken);
    final isLast = index >= snapshotPages.length - 1;
    return SyncSnapshotPage(
      items: snapshotPages[index],
      hasMore: !isLast,
      nextPageToken: isLast ? null : '${index + 1}',
      tailCursor: isLast ? tailCursor : null,
    );
  }

  @override
  Future<SyncPullPage> pullChanges({
    required String deviceId,
    required String cursor,
    int pageSize = 100,
  }) async {
    if (expireNextPull) {
      expireNextPull = false;
      throw const SyncCursorExpiredFailure('Cursor expired before retention');
    }
    return SyncPullPage(
      changes: pullItems,
      hasMore: false,
      nextCursor: nextPullCursor,
    );
  }
}

void main() {
  test('encodes entry mutations to exact PostgreSQL RPC envelope', () {
    final upsert = SyncEntryMutation(
      mutationId: 'm-1',
      entryId: 'e-1',
      operation: SyncOperation.upsert,
      baseRevision: 3,
      dependsOn: const ['m-0'],
      record: const {'tracker_id': 't-1', 'note': 'Morning'},
    ).toRpcJson();
    expect(upsert['base_revision'], '3');
    expect(upsert['entity_type'], 'entry');
    expect(upsert['operation'], 'upsert');
    expect((upsert['record'] as Map)['id'], 'e-1');
    expect((upsert['record'] as Map)['tracker_id'], 't-1');

    final delete = SyncEntryMutation(
      mutationId: 'm-2',
      entryId: 'e-2',
      operation: SyncOperation.delete,
      baseRevision: 4,
      record: const {'tracker_id': 'ignored-on-delete'},
    ).toRpcJson();
    expect(delete['operation'], 'delete');
    expect(delete['base_revision'], '4');
    expect(delete['record'], {'id': 'e-2'});

    // Maps Supabase PostgrestException codes deterministically.
    expect(
      SupabaseSyncGateway.mapPostgrestException(
        const PostgrestException(message: 'cursor expired', code: '22023'),
      ),
      isA<SyncCursorExpiredFailure>(),
    );
    expect(
      SupabaseSyncGateway.mapPostgrestException(
        const PostgrestException(
          message: 'Serialization failure',
          code: '40001',
        ),
      ),
      isA<SyncTransientFailure>(),
    );
    expect(
      SupabaseSyncGateway.mapPostgrestException(
        const PostgrestException(message: 'Forbidden', code: '42501'),
      ),
      isA<SyncAuthFailure>(),
    );
  });

  test('pushes 100 offline mutations across transient retry with 0 loss and 0 duplicates', () async {
    final mutations = [
      for (var i = 0; i < 100; i++)
        SyncEntryMutation(
          mutationId: 'mut-$i',
          entryId: 'entry-$i',
          operation: SyncOperation.upsert,
          baseRevision: 0,
          record: {'amount': i + 1},
        ),
    ];
    final outbox = _MemoryOutboxStore(
      initialPending: mutations,
      initialCursor: 'cur-1',
    );
    final gateway = _FakeSyncGateway()..failSecondPushOnce = true;
    final delays = <Duration>[];

    final coordinator = TrackingSyncCoordinator(
      gateway: gateway,
      outbox: outbox,
      deviceId: 'dev-1',
      maxBatchSize: 25,
      sleep: (d) async => delays.add(d),
      jitterSource: () => 0.5,
    );

    final summary = await coordinator.runSyncCycle();
    expect(summary.pushedApplied, 100);
    expect(summary.pushedConflicts, 0);
    expect(delays, hasLength(1));
    expect(await outbox.readPendingBatch(), isEmpty);
    expect(gateway.appliedIds, hasLength(100));
    expect(gateway.appliedIds.toSet(), hasLength(100));
  });

  test('records 409 conflict without infinite retry and recovers expired cursor via snapshot', () async {
    final stale = SyncEntryMutation(
      mutationId: 'mut-stale',
      entryId: 'entry-stale',
      operation: SyncOperation.upsert,
      baseRevision: 1,
    );
    final outbox = _MemoryOutboxStore(
      initialPending: [stale],
      initialCursor: 'expired-cursor',
    );
    final gateway = _FakeSyncGateway()
      ..conflictMutationIds.add('mut-stale')
      ..expireNextPull = true
      ..snapshotPages = const [
        [
          {'id': 'e-snap-1'},
          {'id': 'e-snap-2'},
        ],
        [
          {'id': 'e-snap-3'},
        ],
      ]
      ..tailCursor = 'fresh-tail-cursor';

    final coordinator = TrackingSyncCoordinator(
      gateway: gateway,
      outbox: outbox,
      deviceId: 'dev-1',
      sleep: (_) async {},
    );

    final summary = await coordinator.runSyncCycle();
    expect(summary.pushedConflicts, 1);
    expect(outbox.conflicts.single.entryId, 'entry-stale');
    expect(await outbox.readPendingBatch(), isEmpty);
    expect(summary.snapshotResetTriggered, isTrue);
    expect(summary.snapshotItemsApplied, 3);
    expect(await outbox.readCursor(), 'fresh-tail-cursor');
  });

  test(
    'collects revoked group IDs and forwards remove-wins tombstones',
    () async {
      final outbox = _MemoryOutboxStore(initialCursor: 'cur-1');
      final gateway = _FakeSyncGateway()
        ..pullItems = const [
          SyncChangeItem(
            seq: 10,
            kind: 'scope_change',
            groupId: 'grp-revoked-1',
            epoch: 4,
            revoked: true,
          ),
          SyncChangeItem(
            seq: 11,
            kind: 'delete',
            entityType: 'entry',
            entityId: 'entry-deleted-99',
            revision: 2,
          ),
        ];

      final coordinator = TrackingSyncCoordinator(
        gateway: gateway,
        outbox: outbox,
        deviceId: 'dev-1',
        sleep: (_) async {},
      );

      final summary = await coordinator.runSyncCycle();
      expect(summary.pulledChanges, 2);
      expect(summary.purgedGroupIds, {'grp-revoked-1'});
      expect(outbox.revokedGroupIds, {'grp-revoked-1'});
      expect(outbox.deletedEntryIds, {'entry-deleted-99'});
    },
  );

  test('DriftSyncOutboxStore drains PendingTrackingChanges and removes deleted LocalEntries', () async {
    final db = TrackingDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final trackerId = await db
        .into(db.localTrackers)
        .insert(
          LocalTrackersCompanion.insert(syncId: 'sync-t-1', name: 'Pages'),
        );
    await db
        .into(db.localEntries)
        .insert(
          LocalEntriesCompanion.insert(
            id: 'entry-local-1',
            trackerId: trackerId,
            recordedAtMicros: 1700000000000000,
          ),
        );
    await db
        .into(db.pendingTrackingChanges)
        .insert(
          PendingTrackingChangesCompanion.insert(
            mutationId: 'mut-drift-1',
            entityType: 'entry',
            operation: 'upsert',
            entityId: 'entry-local-1',
            payload: jsonEncode({
              'base_revision': 0,
              'record': {'tracker_id': 't-1'},
            }),
          ),
        );

    final purgedGroups = <String>[];
    final outbox = DriftSyncOutboxStore(
      db,
      onGroupScopeRevoked: purgedGroups.add,
    );
    await outbox.writeCursor('cur-drift-1');

    final gateway = _FakeSyncGateway()
      ..pullItems = const [
        SyncChangeItem(
          seq: 1,
          kind: 'delete',
          entityType: 'entry',
          entityId: 'entry-local-1',
          revision: 2,
        ),
        SyncChangeItem(
          seq: 2,
          kind: 'scope_change',
          groupId: 'grp-drift-1',
          epoch: 2,
          revoked: true,
        ),
      ];

    final coordinator = TrackingSyncCoordinator(
      gateway: gateway,
      outbox: outbox,
      deviceId: 'dev-drift-1',
      sleep: (_) async {},
    );

    final summary = await coordinator.runSyncCycle();
    expect(summary.pushedApplied, 1);
    expect(summary.purgedGroupIds, {'grp-drift-1'});
    expect(purgedGroups, ['grp-drift-1']);
    expect(await outbox.readPendingBatch(), isEmpty);
    expect(await db.select(db.localEntries).get(), isEmpty);
  });
}
