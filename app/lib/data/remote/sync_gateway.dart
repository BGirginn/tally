import '../../features/sync/domain/sync_models.dart';

abstract interface class SyncGateway {
  Future<void> registerDevice(String deviceId);

  Future<void> revokeDevice(String deviceId);

  Future<SyncPushResponse> pushEntryMutations({
    required String deviceId,
    required List<SyncEntryMutation> mutations,
  });

  Future<SyncSnapshotHandle> beginSnapshot(String deviceId);

  Future<SyncSnapshotPage> readSnapshotPage({
    required String deviceId,
    required String snapshotId,
    String? pageToken,
    int pageSize = 100,
  });

  Future<SyncPullPage> pullChanges({
    required String deviceId,
    required String cursor,
    int pageSize = 100,
  });
}
