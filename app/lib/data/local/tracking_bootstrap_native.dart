import 'dart:io';

import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/account/account_runtime.dart';
import '../../features/account/tracking_session_scope.dart';
import '../../features/groups/group_repository.dart';
import '../../features/groups/hybrid_group_repository.dart';
import '../../features/sync/sync_coordinator.dart';
import '../../features/tracking/tracking_repository.dart';
import '../remote/account_auth_config.dart';
import '../remote/supabase_account_auth.dart';
import '../remote/supabase_group_gateway.dart';
import '../remote/supabase_sync_gateway.dart';
import 'drift_sync_outbox_store.dart';
import 'drift_tracking_repository.dart';
import 'legacy_tracking_import.dart';
import 'platform_account_storage.dart';
import 'sync_state_storage.dart';
import 'tracking_database.dart';

Future<TrackingRepository> openTrackingRepository() => _openGuestRepository();

Future<AccountRuntime?> openAccountRuntime() async {
  if (!Platform.isIOS && !Platform.isAndroid) return null;
  const url = String.fromEnvironment('TALLY_SUPABASE_URL');
  const key = String.fromEnvironment('TALLY_SUPABASE_PUBLISHABLE_KEY');
  const channel = String.fromEnvironment('TALLY_CHANNEL', defaultValue: 'dev');
  if (url.isEmpty && key.isEmpty) return null;

  final config = AccountAuthConfig.parse(url, key, channel);
  final auth = await SupabaseAccountAuth.initialize(config);
  return AccountRuntime(auth, (accountId) async {
    if (accountId == null) {
      final guest = await _openGuestRepository();
      return TrackingLease(guest, guest.close);
    }

    final store = await openPlatformAccountStorage(
      environment: config.storageScope,
    );
    final preferences = await SharedPreferences.getInstance();
    final cursorStorage = PreferencesSyncCursorStorage(preferences);
    final scopeKey = '${config.storageScope}.$accountId';
    final deviceId = await cursorStorage.getOrCreateDeviceId(scopeKey);
    final database = await store.open(accountId);
    try {
      final repository = await DriftTrackingRepository.open(database);
      final groupsKey = 'tally.groups.v1.$scopeKey';
      final localGroups = LocalGroupRepository(userId: accountId);
      final snapshots = database.localGroupSnapshots;
      final snapshot = await database.select(snapshots).getSingleOrNull();
      final savedGroups = preferences.getString(groupsKey);
      if (snapshot == null && savedGroups != null && savedGroups.isNotEmpty) {
        localGroups.loadFromJson(savedGroups);
      }
      final groupGateway = SupabaseGroupGateway(auth.client);
      final groupRepository = HybridGroupRepository(
        snapshot: snapshot?.snapshot,
        saveSnapshot: (raw) async {
          await database
              .into(snapshots)
              .insertOnConflictUpdate(LocalGroupSnapshot(id: 1, snapshot: raw));
        },
        loadProfile: () => groupGateway.profileName(accountId),
        sessionActive: () => auth.client.auth.currentUser?.id == accountId,
        local: localGroups,
        gateway: groupGateway,
      );
      if (savedGroups != null &&
          snapshot == null &&
          localGroups.groups.isNotEmpty) {
        await groupRepository.persist();
        await preferences.remove(groupsKey);
      }
      final outbox = DriftSyncOutboxStore(
        database,
        cursorStorage: cursorStorage,
        scopeKey: scopeKey,
        onGroupScopeRevoked: groupRepository.handleGroupScopeRevoked,
      );
      final syncCoordinator = TrackingSyncCoordinator(
        gateway: SupabaseSyncGateway(auth.client),
        outbox: outbox,
        deviceId: deviceId,
      );
      return TrackingLease(
        repository,
        () async {
          groupRepository.dispose();
          await groupRepository.writesDone;
          await repository.close();
        },
        syncCoordinator: syncCoordinator,
        groupRepository: groupRepository,
      );
    } catch (_) {
      await database.close();
      rethrow;
    }
  });
}

Future<DriftTrackingRepository> _openGuestRepository() async {
  final directory = await getApplicationSupportDirectory();
  await directory.create(recursive: true);
  final preferences = await SharedPreferences.getInstance();
  await preferences.reload();
  final db = TrackingDatabase(
    NativeDatabase.createInBackground(
      File('${directory.path}/tally-guest.sqlite'),
    ),
  );

  try {
    final repository = await DriftTrackingRepository.open(
      db,
      legacySnapshot: preferences.getString(legacyTrackingSource),
    );
    const key = 'tally.tracking_extras.v1';
    final legacy = preferences.getString(key);
    if (legacy != null && legacy.isNotEmpty && repository.extrasJson == null) {
      try {
        await repository.saveExtras(legacy);
        await preferences.remove(key);
      } on FormatException {
        // Keep the original for recovery.
      }
    }
    return repository;
  } catch (_) {
    await db.close();
    rethrow;
  }
}
