import 'dart:async';
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tally/data/local/drift_sync_outbox_store.dart';
import 'package:tally/data/local/sync_state_storage.dart';
import 'package:tally/data/local/tracking_database.dart';
import 'package:tally/data/remote/supabase_group_gateway.dart';
import 'package:tally/data/remote/sync_gateway.dart';
import 'package:tally/features/account/account_auth.dart';
import 'package:tally/features/account/account_runtime.dart';
import 'package:tally/features/account/tracking_session_scope.dart';
import 'package:tally/features/groups/domain/group_models.dart';
import 'package:tally/features/groups/group_repository.dart';
import 'package:tally/features/groups/hybrid_group_repository.dart';
import 'package:tally/features/sync/domain/sync_models.dart';
import 'package:tally/features/sync/sync_coordinator.dart';
import 'package:tally/features/tracking/domain/metric_catalog.dart';
import 'package:tally/main.dart';
import 'package:tally/tracking.dart';

final class _M2Auth implements AccountAuth {
  _M2Auth({String? initialAccountId}) : _accountId = initialAccountId;

  final events = StreamController<String?>.broadcast(sync: true);
  String? _accountId;

  @override
  String? get accountId => _accountId;

  @override
  Stream<String?> get accountChanges => events.stream;

  @override
  Future<void> sendEmailCode(String email) async {}

  @override
  Future<void> verifyEmailCode(String email, String code) async {}

  @override
  Future<void> openProvider(AccountProvider provider) async {}

  @override
  Future<void> signOut() async {
    _accountId = null;
    events.add(null);
  }
}

final class _M2SyncGateway implements SyncGateway {
  final Set<String> conflictIds = {'mut-conflict'};
  String? lastRegisteredDeviceId;

  @override
  Future<void> registerDevice(String deviceId) async {
    lastRegisteredDeviceId = deviceId;
  }

  @override
  Future<void> revokeDevice(String deviceId) async {}

  @override
  Future<SyncPushResponse> pushEntryMutations({
    required String deviceId,
    required List<SyncEntryMutation> mutations,
  }) async => SyncPushResponse(
    results: [
      for (final m in mutations)
        conflictIds.contains(m.mutationId)
            ? SyncMutationReceipt(
                mutationId: m.mutationId,
                status: SyncReceiptStatus.conflict,
                errorCode: '409_stale_revision',
              )
            : SyncMutationReceipt(
                mutationId: m.mutationId,
                status: SyncReceiptStatus.applied,
                revision: m.baseRevision + 1,
              ),
    ],
  );

  @override
  Future<SyncSnapshotHandle> beginSnapshot(String deviceId) async =>
      const SyncSnapshotHandle(snapshotId: 'snap-m2');

  @override
  Future<SyncSnapshotPage> readSnapshotPage({
    required String deviceId,
    required String snapshotId,
    String? pageToken,
    int pageSize = 100,
  }) async => SyncSnapshotPage(
    items: const [],
    hasMore: false,
    tailCursor: 'tail-m2-1',
  );

  @override
  Future<SyncPullPage> pullChanges({
    required String deviceId,
    required String cursor,
    int pageSize = 100,
  }) async =>
      SyncPullPage(changes: const [], hasMore: false, nextCursor: 'next-m2');
}

final class _FakeGroupGateway implements GroupGateway {
  bool shouldFail = false;
  final List<String> calls = [];

  void _check() {
    if (shouldFail) throw StateError('offline');
  }

  @override
  Future<bool> toggleReaction({
    required String eventId,
    required String emoji,
  }) async {
    _check();
    calls.add('reaction:$eventId:$emoji');
    return true;
  }

  @override
  Future<Map<String, Object?>> createGroup({
    required String name,
    String tz = 'Europe/Istanbul',
    int weekStart = 1,
  }) async {
    _check();
    calls.add('createGroup:$name');
    return {'id': 'grp-remote-1', 'name': name};
  }

  @override
  Future<String> createInvite({
    required String groupId,
    required String rawToken,
    int maxUses = 10,
    int ttlHours = 72,
  }) async {
    _check();
    calls.add('createInvite:$groupId');
    return 'inv-remote-1';
  }

  @override
  Future<Map<String, Object?>> previewInvite(String rawToken) async {
    _check();
    calls.add('previewInvite');
    return {'group_id': 'grp-remote-1', 'name': 'Preview'};
  }

  @override
  Future<String> joinByInviteToken(String rawToken) async {
    _check();
    calls.add('joinByToken');
    return 'grp-remote-1';
  }

  @override
  Future<void> leaveGroup(String groupId) async {
    _check();
    calls.add('leaveGroup:$groupId');
  }

  @override
  Future<List<Map<String, Object?>>> listGroups() async {
    _check();
    calls.add('listGroups');
    return const [];
  }

  @override
  Future<List<Map<String, Object?>>> fetchGroupFeed(
    String groupId, {
    int limit = 50,
  }) async {
    _check();
    calls.add('feed:$groupId');
    return const [];
  }

  @override
  Future<List<Map<String, Object?>>> fetchLeaderboard({
    required String groupId,
    required String trackerId,
    DateTime? since,
    DateTime? until,
  }) async {
    _check();
    calls.add('leaderboard:$groupId:$trackerId');
    return const [];
  }

  @override
  Future<void> sendNudge({
    required String groupId,
    required String targetUserId,
  }) async {
    _check();
    calls.add('nudge:$groupId:$targetUserId');
  }

  @override
  Future<String> sendQuickCheer({
    required String eventId,
    required GroupQuickCheer cheer,
  }) async {
    _check();
    calls.add('cheer:$eventId:${cheer.name}');
    return 'cheer-id';
  }

  @override
  Future<String> createChallenge({
    required String groupId,
    required String trackerId,
    required String title,
    required num targetTotal,
    required DateTime startsAtUtc,
    required DateTime endsAtUtc,
    bool timerOnly = false,
    bool showRanking = false,
  }) async {
    _check();
    calls.add('createChallenge:$groupId:$title:$targetTotal');
    return 'ch-remote-1';
  }

  @override
  Future<bool> toggleChallengeJoin(String challengeId) async {
    _check();
    calls.add('joinChallenge:$challengeId');
    return false;
  }

  @override
  Future<void> setMemberBlocked({
    required String peerId,
    required bool blocked,
  }) async {
    _check();
    calls.add('block:$peerId:$blocked');
  }

  @override
  Future<String> submitReport({
    required String targetType,
    required String targetId,
    required GroupReportReason reason,
    required String operationId,
  }) async {
    _check();
    calls.add('report:$targetType:$targetId:${reason.name}');
    return operationId;
  }

  @override
  Future<void> transferOwnership({
    required String groupId,
    required String recipientUserId,
  }) async {
    _check();
    calls.add('transferOwnership:$groupId:$recipientUserId');
  }

  @override
  Future<void> updateMemberRole({
    required String groupId,
    required String targetUserId,
    required GroupRole newRole,
  }) async {
    _check();
    calls.add('role:$groupId:$targetUserId:${newRole.name}');
  }

  @override
  Future<String> createEvent({
    required String groupId,
    required String title,
    String description = '',
    required DateTime startsAtUtc,
    required DateTime endsAtUtc,
  }) async {
    _check();
    calls.add('createEvent:$groupId:$title');
    return 'ev-remote-1';
  }

  @override
  Future<bool> setEventRsvp({
    required String eventId,
    required bool attending,
  }) async {
    _check();
    calls.add('rsvp:$eventId:$attending');
    return attending;
  }

  @override
  Future<void> cancelEvent(String eventId) async {
    _check();
    calls.add('cancelEvent:$eventId');
  }
}

void main() {
  test('persists sync cursor and stable device ID across DriftSyncOutboxStore instances', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final cursorStorage = PreferencesSyncCursorStorage(prefs);
    const scopeKey = 'env_sha.user_1';

    final dev1 = await cursorStorage.getOrCreateDeviceId(scopeKey);
    final dev2 = await cursorStorage.getOrCreateDeviceId(scopeKey);
    expect(dev1, isNotEmpty);
    expect(dev2, dev1);

    final db = TrackingDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final store1 = DriftSyncOutboxStore(
      db,
      cursorStorage: cursorStorage,
      scopeKey: scopeKey,
    );
    expect(await store1.readCursor(), isNull);
    await store1.writeCursor('cursor-persisted-42');

    // Second instance after simulated restart restores the persisted cursor.
    final store2 = DriftSyncOutboxStore(
      db,
      cursorStorage: cursorStorage,
      scopeKey: scopeKey,
    );
    expect(await store2.readCursor(), 'cursor-persisted-42');
  });

  testWidgets(
    'TallySessionApp wires TrackingSyncCoordinator and surfaces 409 conflicts in Data & Settings',
    (tester) async {
      final platform = tester.binding.platformDispatcher;
      platform.localesTestValue = const [Locale('tr')];
      addTearDown(platform.clearLocalesTestValue);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = TrackingDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      await db
          .into(db.pendingTrackingChanges)
          .insert(
            PendingTrackingChangesCompanion.insert(
              mutationId: 'mut-ok',
              entityType: 'entry',
              operation: 'upsert',
              entityId: 'entry-ok',
              payload: jsonEncode({'base_revision': 0}),
            ),
          );
      await db
          .into(db.pendingTrackingChanges)
          .insert(
            PendingTrackingChangesCompanion.insert(
              mutationId: 'mut-conflict',
              entityType: 'entry',
              operation: 'upsert',
              entityId: 'entry-conflict-m2',
              payload: jsonEncode({'base_revision': 1}),
            ),
          );

      final outbox = DriftSyncOutboxStore(
        db,
        cursorStorage: PreferencesSyncCursorStorage(prefs),
        scopeKey: 'dev.acct-1',
      );
      final gateway = _M2SyncGateway();
      final coordinator = TrackingSyncCoordinator(
        gateway: gateway,
        outbox: outbox,
        deviceId: 'dev-m2-session',
        sleep: (_) async {},
      );
      final groupRepo = HybridGroupRepository(local: LocalGroupRepository());
      final auth = _M2Auth(initialAccountId: 'acct-1');
      addTearDown(auth.events.close);

      final runtime = AccountRuntime(auth, (accountId) async {
        final store = TrackingStore(prefs);
        return TrackingLease(
          store,
          () async {
            store.dispose();
            groupRepo.dispose();
          },
          syncCoordinator: coordinator,
          groupRepository: groupRepo,
        );
      });

      await tester.pumpWidget(TallySessionApp(runtime: runtime));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Profil'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Şimdi eşitle'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Şimdi eşitle'));
      await tester.pumpAndSettle();

      expect(gateway.lastRegisteredDeviceId, 'dev-m2-session');
      expect(await outbox.readCursor(), anyOf('tail-m2-1', 'next-m2'));
      expect(find.text('1 çakışma bekliyor'), findsOneWidget);

      await tester.ensureVisible(find.text('1 çakışma bekliyor'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('1 çakışma bekliyor'));
      await tester.pumpAndSettle();
      expect(find.text('entry-conflict-m2'), findsOneWidget);
      await tester.tap(find.text('Yereli koru'));
      await tester.pumpAndSettle();
      expect(find.text('1 çakışma bekliyor'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  test('HybridGroupRepository executes online RPCs and queues offline fallbacks until flushed', () async {
    final gateway = _FakeGroupGateway();
    final repo = HybridGroupRepository(
      local: LocalGroupRepository(),
      gateway: gateway,
    );
    addTearDown(repo.dispose);

    final sample = await repo.seedSampleHobbyGroup('tr');
    final now = DateTime.utc(2026, 12, 12, 12);

    // 1. Online mode: all 6 social/challenge/moderation actions sync remotely.
    await repo.toggleReaction(sample.id, sample.contributions.first.id, '👏');
    await repo.sendQuickCheer(
      sample.id,
      sample.contributions.first.id,
      GroupQuickCheer.greatGoing,
      now,
    );
    await repo.createChallenge(
      sample.id,
      groupTrackerId: sample.trackers.first.id,
      title: 'Online Challenge',
      targetTotal: ExactDecimal.fromBigInt(BigInt.from(10000)),
      startsAtUtc: now.subtract(const Duration(days: 1)),
      endsAtUtc: now.add(const Duration(days: 6)),
    );
    await repo.toggleJoinChallenge(sample.id, 'ch-reading-100');
    await repo.toggleBlockMember(sample.id, 'member-kaan');
    await repo.submitReport(
      sample.id,
      targetMemberId: 'member-kaan',
      reason: GroupReportReason.spam,
      nowUtc: now,
    );

    expect(repo.remoteSyncSuccessCount, 6);
    expect(repo.pendingRemoteActions, isEmpty);
    expect(repo.lastRemoteError, isNull);
    expect(gateway.calls, hasLength(6));

    // 2. Offline fallback: local optimistic changes succeed and actions queue cleanly.
    gateway.calls.clear();
    gateway.shouldFail = true;
    await repo.toggleReaction(sample.id, sample.contributions.first.id, '🔥');
    await repo.toggleBlockMember(sample.id, 'member-kaan');

    expect(repo.pendingRemoteActions, hasLength(2));
    expect(repo.lastRemoteError, isNotNull);
    // Blocked member was unblocked optimistically in local store despite offline error.
    expect(
      repo.groups.single.blockedMemberIds.contains('member-kaan'),
      isFalse,
    );

    // 3. Reconnect & flush FIFO queue.
    gateway.shouldFail = false;
    final flushed = await repo.flushPendingRemoteActions();
    expect(flushed, 2);
    expect(repo.pendingRemoteActions, isEmpty);
    expect(repo.lastRemoteError, isNull);
    expect(gateway.calls, [
      'reaction:${sample.contributions.first.id}:🔥',
      'block:member-kaan:false',
    ]);
  });
}
