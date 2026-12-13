import '../../data/remote/sync_gateway.dart';
import 'domain/sync_models.dart';

abstract interface class SyncConflictSource {
  List<SyncConflictRecord> get conflicts;
}

abstract interface class SyncOutboxStore {
  Future<List<SyncEntryMutation>> readPendingBatch({int limit = 50});

  Future<void> markApplied(String mutationId, {int? serverRevision});

  Future<void> markConflict(SyncEntryMutation mutation, {String? reason});

  Future<void> markRejected(String mutationId, {String? reason});

  Future<String?> readCursor();

  Future<void> writeCursor(String? cursor);

  Future<void> applyRemoteSnapshotItems(List<Map<String, Object?>> items);

  /// Applies remote deltas and returns any revoked group IDs to purge locally.
  Future<Set<String>> applyRemoteChanges(List<SyncChangeItem> changes);
}

class TrackingSyncCoordinator {
  TrackingSyncCoordinator({
    required this.gateway,
    required this.outbox,
    required this.deviceId,
    this.retryPolicy = const SyncRetryPolicy(),
    this.maxBatchSize = 50,
    this.pageSize = 100,
    Future<void> Function(Duration)? sleep,
    double Function()? jitterSource,
  }) : _sleep = sleep ?? Future<void>.delayed,
       _jitterSource = jitterSource ?? _zeroJitter;

  final SyncGateway gateway;
  final SyncOutboxStore outbox;
  final String deviceId;
  final SyncRetryPolicy retryPolicy;
  final int maxBatchSize;
  final int pageSize;
  final Future<void> Function(Duration) _sleep;
  final double Function() _jitterSource;

  bool _deviceRegistered = false;

  static double _zeroJitter() => 0.0;

  Future<SyncCycleSummary> runSyncCycle() async {
    if (!_deviceRegistered) {
      await _withRetry(() => gateway.registerDevice(deviceId));
      _deviceRegistered = true;
    }

    var pushedApplied = 0;
    var pushedConflicts = 0;
    var pushedRejected = 0;
    var pushedDeferred = 0;

    while (true) {
      final batch = await outbox.readPendingBatch(limit: maxBatchSize);
      if (batch.isEmpty) break;
      final byId = {for (final m in batch) m.mutationId: m};
      final response = await _withRetry(
        () => gateway.pushEntryMutations(deviceId: deviceId, mutations: batch),
      );
      var progress = false;
      var deferredInBatch = 0;
      for (final receipt in response.results) {
        final mutation = byId[receipt.mutationId];
        switch (receipt.status) {
          case SyncReceiptStatus.applied:
            await outbox.markApplied(
              receipt.mutationId,
              serverRevision: receipt.revision,
            );
            pushedApplied += 1;
            progress = true;
          case SyncReceiptStatus.conflict:
            if (mutation != null) {
              await outbox.markConflict(mutation, reason: receipt.errorCode);
            }
            pushedConflicts += 1;
            progress = true;
          case SyncReceiptStatus.rejected:
            await outbox.markRejected(
              receipt.mutationId,
              reason: receipt.errorCode,
            );
            pushedRejected += 1;
            progress = true;
          case SyncReceiptStatus.deferred:
            deferredInBatch += 1;
            pushedDeferred += 1;
        }
      }
      if (!progress || deferredInBatch == batch.length) break;
    }

    var pulledChanges = 0;
    var snapshotItemsApplied = 0;
    var snapshotResetTriggered = false;
    final purgedGroupIds = <String>{};

    final cursor = await outbox.readCursor();
    if (cursor == null || cursor.isEmpty) {
      snapshotItemsApplied += await _runSnapshotSync();
    } else {
      try {
        var currentCursor = cursor;
        while (true) {
          final page = await _withRetry(
            () => gateway.pullChanges(
              deviceId: deviceId,
              cursor: currentCursor,
              pageSize: pageSize,
            ),
          );
          if (page.changes.isNotEmpty) {
            final revoked = await outbox.applyRemoteChanges(page.changes);
            purgedGroupIds.addAll(revoked);
            pulledChanges += page.changes.length;
          }
          if (page.nextCursor.isNotEmpty) {
            currentCursor = page.nextCursor;
            await outbox.writeCursor(currentCursor);
          }
          if (!page.hasMore) break;
        }
      } on SyncCursorExpiredFailure {
        await outbox.writeCursor(null);
        snapshotResetTriggered = true;
        snapshotItemsApplied += await _runSnapshotSync();
      }
    }

    return SyncCycleSummary(
      pushedApplied: pushedApplied,
      pushedConflicts: pushedConflicts,
      pushedRejected: pushedRejected,
      pushedDeferred: pushedDeferred,
      pulledChanges: pulledChanges,
      snapshotItemsApplied: snapshotItemsApplied,
      snapshotResetTriggered: snapshotResetTriggered,
      purgedGroupIds: purgedGroupIds,
    );
  }

  Future<int> _runSnapshotSync() async {
    final handle = await _withRetry(() => gateway.beginSnapshot(deviceId));
    String? pageToken;
    var appliedCount = 0;
    while (true) {
      final page = await _withRetry(
        () => gateway.readSnapshotPage(
          deviceId: deviceId,
          snapshotId: handle.snapshotId,
          pageToken: pageToken,
          pageSize: pageSize,
        ),
      );
      if (page.items.isNotEmpty) {
        await outbox.applyRemoteSnapshotItems(page.items);
        appliedCount += page.items.length;
      }
      if (!page.hasMore) {
        if (page.tailCursor != null && page.tailCursor!.isNotEmpty) {
          await outbox.writeCursor(page.tailCursor);
        }
        break;
      }
      pageToken = page.nextPageToken;
      if (pageToken == null || pageToken.isEmpty) break;
    }
    return appliedCount;
  }

  Future<T> _withRetry<T>(Future<T> Function() action) async {
    var attempt = 0;
    while (true) {
      attempt += 1;
      try {
        return await action();
      } on SyncTransientFailure catch (failure) {
        if (attempt >= retryPolicy.maxAttempts) rethrow;
        final delay =
            failure.retryAfter ??
            retryPolicy.delayForAttempt(
              attempt,
              jitterFraction: _jitterSource(),
            );
        if (delay > Duration.zero) {
          await _sleep(delay);
        }
      }
    }
  }
}
