import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tally/data/remote/supabase_group_gateway.dart';
import 'package:tally/features/groups/group_repository.dart';
import 'package:tally/features/groups/hybrid_group_repository.dart';
import 'package:tally/main.dart';
import 'package:tally/tracking.dart';

class Gateway extends Fake implements GroupGateway {
  bool offline = false;
  String? joined;
  String role = 'member';
  String? issued;
  @override
  Future<String> createInvite({
    required String groupId,
    required String rawToken,
    int maxUses = 10,
    int ttlHours = 72,
  }) async {
    issued = rawToken;
    return 'invite-id';
  }

  @override
  Future<Map<String, Object?>> previewInvite(String rawToken) async => {
    'group_id': 'g',
    'name': 'Run',
    'active_member_count': 3,
  };
  @override
  Future<String> joinByInviteToken(String rawToken) async {
    joined = rawToken;
    return 'g';
  }

  @override
  Future<List<Map<String, Object?>>> listGroups() async => [
    {
      'id': 'g',
      'name': 'Run',
      'role': role,
      'trackers': [
        {'id': 't', 'name': 'Distance'},
      ],
    },
  ];
  @override
  Future<List<Map<String, Object?>>> fetchGroupFeed(
    String groupId, {
    int limit = 50,
  }) async => [
    {
      'group_id': groupId,
      'actor_name': 'Ece',
      'created_at': '2026-01-01T00:00:00Z',
      'event_type': 'entry_shared',
    },
  ];
  @override
  Future<List<Map<String, Object?>>> fetchLeaderboard({
    required String groupId,
    required String trackerId,
    DateTime? since,
    DateTime? until,
  }) async => [
    {'display_name': 'Ece', 'rank': 1, 'total': '20'},
  ];
  @override
  Future<Map<String, Object?>> createGroup({
    required String name,
    String tz = 'Europe/Istanbul',
    int weekStart = 1,
  }) async {
    if (offline) throw StateError('offline');
    return {'id': 'server'};
  }
}

void main() {
  late Gateway gateway;
  late HybridGroupRepository repo;
  setUp(() async {
    gateway = Gateway();
    repo = HybridGroupRepository(
      local: LocalGroupRepository(userId: 'uid'),
      gateway: gateway,
      loadProfile: () async => 'Ada',
    );
    await repo.ready;
  });
  tearDown(() => repo.dispose());
  test(
    'only remote managers can create a link and the token round trips',
    () async {
      expect(await repo.createInviteLink('g'), isNull);
      expect(gateway.issued, isNull);
      gateway.role = 'admin';
      await repo.refresh();
      final link = await repo.createInviteLink('g');
      expect(link!.scheme, 'tally');
      expect(link.pathSegments.single, hasLength(32));
      await repo.joinByInviteCode(link.toString());
      expect(gateway.joined, gateway.issued);
      repo.handleGroupScopeRevoked('g');
      expect(await repo.createInviteLink('g'), isNull);
    },
  );
  test(
    'deep link preserves token case and requires explicit redemption',
    () async {
      const uri = 'https://tallyapp.dev/invite/Ab_cd123';
      expect(
        await repo.previewInviteCode('https://other.invalid/invite/Ab_cd123'),
        isNull,
      );
      expect((await repo.previewInviteCode(uri))!.remoteMemberCount, 3);
      expect(gateway.joined, isNull);
      expect((await repo.joinByInviteCode(uri))!.id, 'g');
      expect(gateway.joined, 'Ab_cd123');
    },
  );
  test('session projections and queued create', () async {
    final group = repo.groups.single;
    expect(group.currentUser!.id, 'uid');
    expect(group.currentUser!.displayName, 'Ada');
    expect(group.feed.single.actor, 'Ece');
    expect(group.scores.single.total, '20');
    gateway.offline = true;
    await repo.createGroup(name: 'Offline');
    expect(repo.pendingRemoteActions, hasLength(1));
    gateway.offline = false;
    await Future.wait([
      repo.flushPendingRemoteActions(),
      repo.flushPendingRemoteActions(),
    ]);
    expect(repo.groups.last.id, 'server');
    expect(repo.remoteSyncSuccessCount, 1);
  });
  test('encrypted snapshot restores pending create with stable id', () async {
    String? snapshot;
    gateway.offline = true;
    final first = HybridGroupRepository(
      local: LocalGroupRepository(userId: 'uid'),
      gateway: gateway,
      saveSnapshot: (value) async {
        snapshot = value;
      },
    );
    await first.createGroup(name: 'Pending');
    final id = first.pendingRemoteActions.single.id;
    first.dispose();
    final reopened = HybridGroupRepository(
      local: LocalGroupRepository(userId: 'uid'),
      gateway: gateway,
      snapshot: snapshot,
    );
    addTearDown(reopened.dispose);
    expect(reopened.groups.single.currentUser!.id, 'uid');
    expect(reopened.pendingRemoteActions.single.id, id);
    gateway.offline = false;
    expect(await reopened.flushPendingRemoteActions(), 1);
  });
  testWidgets('startup group appears in groups screen', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      TallyApp(
        store: TrackingStore(await SharedPreferences.getInstance()),
        groupStore: repo,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Groups'));
    await tester.pumpAndSettle();
    expect(find.text('Run'), findsOneWidget);
  });
}
