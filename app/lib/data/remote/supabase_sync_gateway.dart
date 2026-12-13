import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/sync/domain/sync_models.dart';
import 'sync_gateway.dart';

final class SupabaseSyncGateway implements SyncGateway {
  SupabaseSyncGateway(this._client);

  final SupabaseClient _client;

  @override
  Future<void> registerDevice(String deviceId) => _callRpc<void>(
    'sync_register_device_v1',
    {'device_id': deviceId},
    (_) {},
  );

  @override
  Future<void> revokeDevice(String deviceId) =>
      _callRpc<void>('sync_revoke_device_v1', {'device_id': deviceId}, (_) {});

  @override
  Future<SyncPushResponse> pushEntryMutations({
    required String deviceId,
    required List<SyncEntryMutation> mutations,
  }) => _callRpc('sync_push_entries_v1', {
    'device_id': deviceId,
    'mutations': [for (final m in mutations) m.toRpcJson()],
  }, (raw) => SyncPushResponse.fromJson(_toJsonMap(raw)));

  @override
  Future<SyncSnapshotHandle> beginSnapshot(String deviceId) => _callRpc(
    'sync_begin_snapshot_v1',
    {'device_id': deviceId},
    (raw) => SyncSnapshotHandle.fromJson(_toJsonMap(raw)),
  );

  @override
  Future<SyncSnapshotPage> readSnapshotPage({
    required String deviceId,
    required String snapshotId,
    String? pageToken,
    int pageSize = 100,
  }) => _callRpc('sync_snapshot_page_v1', {
    'device_id': deviceId,
    'snapshot_id': snapshotId,
    'page_token': ?pageToken,
    'page_size': pageSize,
  }, (raw) => SyncSnapshotPage.fromJson(_toJsonMap(raw)));

  @override
  Future<SyncPullPage> pullChanges({
    required String deviceId,
    required String cursor,
    int pageSize = 100,
  }) => _callRpc('sync_pull_v1', {
    'device_id': deviceId,
    'cursor_value': cursor,
    'page_size': pageSize,
  }, (raw) => SyncPullPage.fromJson(_toJsonMap(raw)));

  Future<T> _callRpc<T>(
    String fnName,
    Map<String, Object?> params,
    T Function(dynamic raw) decode,
  ) async {
    try {
      final raw = await _client.schema('tally_api').rpc(fnName, params: params);
      return decode(raw);
    } on PostgrestException catch (error) {
      throw mapPostgrestException(error);
    } catch (error) {
      throw SyncTransientFailure('Sync RPC "$fnName" failed: $error');
    }
  }

  static SyncFailure mapPostgrestException(PostgrestException error) {
    final code = error.code ?? '';
    final message = error.message;
    final lower = message.toLowerCase();

    if (code == 'PT410' ||
        (code == '22023' &&
            (lower.contains('cursor') ||
                lower.contains('expired') ||
                lower.contains('retention')))) {
      return SyncCursorExpiredFailure(message);
    }
    if (code == '42501') {
      return SyncAuthFailure(message);
    }
    if (code == 'PT422' || code == 'PT413') {
      return SyncPayloadFailure(message);
    }
    if (code == '40001' || code == 'PT503') {
      return SyncTransientFailure(message);
    }
    return SyncTransientFailure(message);
  }

  static Map<String, Object?> _toJsonMap(dynamic raw) {
    if (raw is Map<String, Object?>) return raw;
    if (raw is Map) {
      return {
        for (final entry in raw.entries) entry.key.toString(): entry.value,
      };
    }
    throw SyncPayloadFailure(
      'Expected JSON object response from sync RPC, got ${raw.runtimeType}.',
    );
  }
}
