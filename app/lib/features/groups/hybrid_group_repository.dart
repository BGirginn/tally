import 'dart:convert';
import 'dart:math';

import 'domain/group_serialization.dart';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../data/remote/supabase_group_gateway.dart';
import '../tracking/domain/metric_catalog.dart';
import 'domain/group_models.dart';
import 'group_cache_guard.dart';
import 'group_repository.dart';

enum GroupRemoteActionType {
  createGroup,
  leaveGroup,
  sendNudge,
  toggleReaction,
  sendQuickCheer,
  createChallenge,
  toggleJoinChallenge,
  setMemberBlocked,
  submitReport,
  updateMemberRole,
  transferOwnership,
  createEvent,
  toggleEventRsvp,
  cancelEvent,
}

class PendingGroupRemoteAction {
  PendingGroupRemoteAction({
    required this.id,
    required this.type,
    required Map<String, Object?> payload,
    required this.createdAtUtc,
  }) : payload = Map<String, Object?>.unmodifiable(payload);

  final String id;
  final GroupRemoteActionType type;
  final Map<String, Object?> payload;
  final DateTime createdAtUtc;
}

/// Dual-mode group repository: updates local optimistic state immediately,
/// calls Supabase GroupGateway when available, and queues offline fallbacks.
final class HybridGroupRepository extends ChangeNotifier
    implements GroupRepository, RemoteInvites {
  HybridGroupRepository({
    required this.local,
    this.gateway,
    this.loadProfile,
    this.saveSnapshot,
    String? snapshot,
    this.sessionActive,
    this.ownsLocal = true,
    DateTime Function()? clock,
    GroupProjectionCacheGuard? cacheGuard,
  }) : _clock = clock ?? DateTime.now,
       projectionCacheGuard = cacheGuard ?? GroupProjectionCacheGuard() {
    if (snapshot != null) {
      final data = jsonDecode(snapshot) as Map<String, dynamic>;
      local.profileName = data['profile'] as String?;
      local.loadFromJson(data['groups'] as String);
      for (final item in data['pending'] as List) {
        _pendingRemoteActions.add(
          PendingGroupRemoteAction(
            id: item['id'] as String,
            type: GroupRemoteActionType.values.byName(item['type'] as String),
            payload: Map<String, Object?>.from(item['payload'] as Map),
            createdAtUtc: DateTime.parse(item['created'] as String),
          ),
        );
      }
    }
    local.addListener(_forwardLocalChange);
    ready = refresh();
  }

  final Future<String> Function()? loadProfile;
  final bool Function()? sessionActive;
  late final Future<void> ready;
  bool _disposed = false;
  bool get _active => !_disposed && (sessionActive?.call() ?? true);
  Future<void>? _refresh;
  Future<void> refresh() =>
      _refresh ??= _hydrate().whenComplete(() => _refresh = null);

  Future<void> _hydrate() async {
    final remote = gateway;
    if (remote == null || loadProfile == null || !_active) return;
    try {
      final name = await loadProfile!();
      if (!_active) return;
      if (local.profileName != name) {
        local.profileName = name;
        local.loadFromJson(encodeGroupsState(local.groups));
      }
      await flushPendingRemoteActions();
      if (!_active || _pendingRemoteActions.isNotEmpty) return;
      final previous = local.groups;
      final rows = await remote.listGroups();
      final result = <Group>[];
      for (final row in rows) {
        final id = row['id'] as String;
        if (!_active) return;
        final events = await remote.fetchGroupFeed(id);
        final scores = <ScoreProjection>[];
        for (final tracker in row['trackers'] as List? ?? const []) {
          if (!_active) return;
          final ranks = await remote.fetchLeaderboard(
            groupId: id,
            trackerId: tracker['id'] as String,
          );
          for (final rank in ranks) {
            scores.add((
              tracker: tracker['name'] as String,
              rank: rank['rank'] as int,
              name: rank['display_name'] as String,
              total: rank['total'] as String,
            ));
          }
        }
        result.add(
          Group(
            id: id,
            name: row['name'] as String,
            inviteCode: '',
            remoteMemberCount: row['member_count'] as int?,
            remoteTrackerNames: [
              for (final tracker in row['trackers'] as List? ?? const [])
                tracker['name'] as String,
            ],
            members: [
              GroupMember(
                id: local.userId,
                displayName: name,
                isCurrentUser: true,
                role: GroupRole.values.byName(row['role'] as String),
                leaderboardOptIn: row['leaderboard_opt_out'] != true,
              ),
            ],
            scores: List.unmodifiable(scores),
            feed: [
              for (final event in events)
                if (event['group_id'] == id)
                  (
                    actor: event['actor_name'] as String,
                    type: event['event_type'] as String,
                    timestamp: DateTime.parse(event['created_at'] as String),
                  ),
            ],
          ),
        );
      }
      if (!_active || !listEquals(previous, local.groups)) return;
      for (final group in result) {
        if (!projectionCacheGuard.isRevoked(group.id)) {
          projectionCacheGuard.markVerified(group.id, _clock());
        }
      }
      local.replaceGroups([
        for (final group in result)
          if (!projectionCacheGuard.isRevoked(group.id)) group,
        for (final group in previous)
          if (group.inviteCode.isNotEmpty &&
              !result.any((g) => g.id == group.id))
            group,
      ]);
      _lastRemoteError = null;
    } catch (_) {
      if (_active) {
        _lastRemoteError = 'group_refresh_failed';
        notifyListeners();
      }
    }
  }

  final LocalGroupRepository local;
  final GroupGateway? gateway;
  final bool ownsLocal;
  final DateTime Function() _clock;
  final GroupProjectionCacheGuard projectionCacheGuard;

  final List<PendingGroupRemoteAction> _pendingRemoteActions = [];
  int _remoteSyncSuccessCount = 0;
  String? _lastRemoteError;

  List<PendingGroupRemoteAction> get pendingRemoteActions =>
      List.unmodifiable(_pendingRemoteActions);
  int get remoteSyncSuccessCount => _remoteSyncSuccessCount;
  String? get lastRemoteError => _lastRemoteError;

  final Future<void> Function(String)? saveSnapshot;
  Future<void> _writes = Future.value();
  Future<void> persist() {
    final save = saveSnapshot;
    if (save == null) return Future.value();
    final snapshot = jsonEncode({
      'profile': local.profileName,
      'groups': encodeGroupsState(local.groups),
      'pending': [
        for (final item in _pendingRemoteActions)
          {
            'id': item.id,
            'type': item.type.name,
            'created': item.createdAtUtc.toIso8601String(),
            'payload': {
              ...item.payload,
              if (_serverIds.containsKey(item.payload['group_id']))
                'group_id': _serverIds[item.payload['group_id']],
            },
          },
      ],
    });
    final write = _writes.then((_) => save(snapshot));
    _writes = write.catchError((Object error) {
      _lastRemoteError = 'group_storage_failed';
    });
    return write;
  }

  Future<void> get writesDone => _writes;

  void _forwardLocalChange() {
    persist();
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    local.removeListener(_forwardLocalChange);
    if (ownsLocal) {
      local.dispose();
    }
    super.dispose();
  }

  @override
  List<Group> get groups => [
    for (final group in local.groups)
      if (!projectionCacheGuard.isRevoked(group.id) &&
          (group.inviteCode.isNotEmpty ||
              projectionCacheGuard.isProjectionFresh(group.id, _clock())))
        group,
  ];

  @override
  void purgeGroup(String groupId) => local.purgeGroup(groupId);

  /// Immediately hides and purges a locally cached group on sync scope revocation.
  void handleGroupScopeRevoked(String groupId) {
    projectionCacheGuard.revokeImmediately(groupId);
    local.purgeGroup(groupId);
    notifyListeners();
  }

  @override
  Future<Group> createGroup({
    required String name,
    String description = '',
    String? currentUserName,
  }) async {
    final created = await local.createGroup(
      name: name,
      description: description,
      currentUserName: currentUserName,
    );
    await _dispatchRemote(GroupRemoteActionType.createGroup, {
      'name': name.trim(),
      'local_id': created.id,
    });
    return local.groups
            .where((g) => g.id == _serverIds[created.id])
            .firstOrNull ??
        created;
  }

  @override
  Future<Group> createGroupFromTemplate(
    GroupTemplate template,
    String localeCode, {
    String? currentUserName,
  }) => local.createGroupFromTemplate(
    template,
    localeCode,
    currentUserName: currentUserName,
  );

  @override
  Future<Group> seedSampleHobbyGroup(String localeCode) =>
      local.seedSampleHobbyGroup(localeCode);

  @override
  Future<Uri?> createInviteLink(String groupId) async {
    final remote = gateway;
    bool authorized() =>
        _active &&
        groups.any(
          (g) =>
              g.id == groupId && g.inviteCode.isEmpty && g.currentUserCanManage,
        );
    if (remote == null || !authorized()) return null;
    final random = Random.secure();
    final token = base64Url.encode(
      List.generate(24, (_) => random.nextInt(256)),
    );
    try {
      await remote.createInvite(groupId: groupId, rawToken: token);
      if (!authorized()) return null;
      return Uri(scheme: 'tally', host: 'invite', path: '/$token');
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Group?> previewInviteCode(String rawInput) async {
    final token = inviteToken(rawInput);
    if (token == null || !_active) return null;
    final cached = await local.previewInviteCode(token);
    final remote = gateway;
    if (cached != null || remote == null || !_active) return cached;
    try {
      final row = await remote.previewInvite(token);
      if (!_active) return null;
      return Group(
        id: row['group_id'] as String,
        name: row['name'] as String,
        inviteCode: '',
        remoteMemberCount: row['active_member_count'] as int,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Group?> joinByInviteCode(
    String code, {
    String? currentUserName,
  }) async {
    final token = inviteToken(code);
    if (token == null || !_active) return null;
    final cached = await local.joinByInviteCode(
      token,
      currentUserName: currentUserName,
    );
    final remote = gateway;
    if (cached != null || remote == null || !_active) return cached;
    try {
      final id = await remote.joinByInviteToken(token);
      if (!_active) return null;
      await _refresh;
      if (!_active) return null;
      await refresh();
      if (!_active) return null;
      return groups.where((g) => g.id == id).firstOrNull;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> addGroupTracker(
    String groupId, {
    required String name,
    required MetricKind metricKind,
    required String unit,
    int precision = 0,
    bool competitionEnabled = false,
    ExactDecimal? pooledGoalTarget,
  }) => local.addGroupTracker(
    groupId,
    name: name,
    metricKind: metricKind,
    unit: unit,
    precision: precision,
    competitionEnabled: competitionEnabled,
    pooledGoalTarget: pooledGoalTarget,
  );

  @override
  Future<void> toggleJoinGroupTracker(String groupId, String groupTrackerId) =>
      local.toggleJoinGroupTracker(groupId, groupTrackerId);

  @override
  Future<void> shareContribution({
    required String groupId,
    required String groupTrackerId,
    required String entryId,
    required ExactDecimal amount,
    required DateTime occurredAtUtc,
    EntrySource source = EntrySource.manual,
    bool edited = false,
  }) => local.shareContribution(
    groupId: groupId,
    groupTrackerId: groupTrackerId,
    entryId: entryId,
    amount: amount,
    occurredAtUtc: occurredAtUtc,
    source: source,
    edited: edited,
  );

  @override
  Future<void> revokeContribution(String groupId, String contributionId) =>
      local.revokeContribution(groupId, contributionId);

  @override
  Future<void> toggleCompetition(String groupId, String groupTrackerId) =>
      local.toggleCompetition(groupId, groupTrackerId);

  @override
  Future<void> toggleShowMemberBreakdown(
    String groupId,
    String groupTrackerId,
  ) => local.toggleShowMemberBreakdown(groupId, groupTrackerId);

  @override
  Future<void> toggleReaction(
    String groupId,
    String contributionId,
    String emoji,
  ) async {
    await local.toggleReaction(groupId, contributionId, emoji);
    if (!allowedGroupReactions.contains(emoji)) return;
    await _dispatchRemote(GroupRemoteActionType.toggleReaction, {
      'event_id': contributionId,
      'emoji': emoji,
    });
  }

  @override
  Future<bool> sendGentleNudge(
    String groupId,
    String targetMemberId,
    DateTime nowUtc,
  ) async {
    final sent = await local.sendGentleNudge(groupId, targetMemberId, nowUtc);
    if (sent) {
      await _dispatchRemote(GroupRemoteActionType.sendNudge, {
        'group_id': groupId,
        'target_user_id': targetMemberId,
      });
    }
    return sent;
  }

  @override
  Future<void> toggleNudgeOptOut(String groupId) =>
      local.toggleNudgeOptOut(groupId);

  @override
  Future<void> toggleLeaderboardOptIn(String groupId) =>
      local.toggleLeaderboardOptIn(groupId);

  @override
  Future<void> createChallenge(
    String groupId, {
    required String groupTrackerId,
    required String title,
    required ExactDecimal targetTotal,
    required DateTime startsAtUtc,
    required DateTime endsAtUtc,
    bool timerOnly = false,
    bool showRanking = false,
  }) async {
    await local.createChallenge(
      groupId,
      groupTrackerId: groupTrackerId,
      title: title,
      targetTotal: targetTotal,
      startsAtUtc: startsAtUtc,
      endsAtUtc: endsAtUtc,
      timerOnly: timerOnly,
      showRanking: showRanking,
    );
    await _dispatchRemote(GroupRemoteActionType.createChallenge, {
      'group_id': groupId,
      'tracker_id': groupTrackerId,
      'title': title.trim(),
      'target_total': num.parse(targetTotal.toCanonicalString()),
      'starts_at_utc': startsAtUtc.toUtc().toIso8601String(),
      'ends_at_utc': endsAtUtc.toUtc().toIso8601String(),
      'timer_only': timerOnly,
      'show_ranking': showRanking,
    });
  }

  @override
  Future<void> toggleJoinChallenge(String groupId, String challengeId) async {
    await local.toggleJoinChallenge(groupId, challengeId);
    await _dispatchRemote(GroupRemoteActionType.toggleJoinChallenge, {
      'challenge_id': challengeId,
    });
  }

  @override
  Future<void> sendQuickCheer(
    String groupId,
    String contributionId,
    GroupQuickCheer cheer,
    DateTime nowUtc,
  ) async {
    await local.sendQuickCheer(groupId, contributionId, cheer, nowUtc);
    await _dispatchRemote(GroupRemoteActionType.sendQuickCheer, {
      'event_id': contributionId,
      'cheer': cheer.name,
    });
  }

  @override
  Future<void> toggleBlockMember(String groupId, String memberId) async {
    await local.toggleBlockMember(groupId, memberId);
    final blocked =
        local.groups
            .where((g) => g.id == groupId)
            .firstOrNull
            ?.blockedMemberIds
            .contains(memberId) ??
        false;
    await _dispatchRemote(GroupRemoteActionType.setMemberBlocked, {
      'peer_id': memberId,
      'blocked': blocked,
    });
  }

  @override
  Future<void> submitReport(
    String groupId, {
    required String targetMemberId,
    String? contributionId,
    required GroupReportReason reason,
    required DateTime nowUtc,
  }) async {
    await local.submitReport(
      groupId,
      targetMemberId: targetMemberId,
      contributionId: contributionId,
      reason: reason,
      nowUtc: nowUtc,
    );
    await _dispatchRemote(GroupRemoteActionType.submitReport, {
      'target_type': 'user',
      'target_id': targetMemberId,
      'reason': reason.name,
      'operation_id': const Uuid().v4(),
    });
  }

  @override
  Future<void> updateMemberRole(
    String groupId,
    String targetMemberId,
    GroupRole newRole,
  ) async {
    await local.updateMemberRole(groupId, targetMemberId, newRole);
    await _dispatchRemote(GroupRemoteActionType.updateMemberRole, {
      'group_id': groupId,
      'target_user_id': targetMemberId,
      'new_role': newRole.name,
    });
  }

  @override
  Future<void> transferOwnership(
    String groupId,
    String recipientMemberId,
  ) async {
    await local.transferOwnership(groupId, recipientMemberId);
    await _dispatchRemote(GroupRemoteActionType.transferOwnership, {
      'group_id': groupId,
      'recipient_user_id': recipientMemberId,
    });
  }

  @override
  Future<void> leaveGroup(
    String groupId, {
    bool keepContributions = false,
  }) async {
    await local.leaveGroup(groupId, keepContributions: keepContributions);
    await _dispatchRemote(GroupRemoteActionType.leaveGroup, {
      'group_id': groupId,
    });
  }

  @override
  Future<void> createEvent(
    String groupId, {
    required String title,
    String description = '',
    required DateTime startsAtUtc,
    required DateTime endsAtUtc,
  }) async {
    await local.createEvent(
      groupId,
      title: title,
      description: description,
      startsAtUtc: startsAtUtc,
      endsAtUtc: endsAtUtc,
    );
    await _dispatchRemote(GroupRemoteActionType.createEvent, {
      'group_id': groupId,
      'title': title.trim(),
      'description': description.trim(),
      'starts_at_utc': startsAtUtc.toUtc().toIso8601String(),
      'ends_at_utc': endsAtUtc.toUtc().toIso8601String(),
    });
  }

  @override
  Future<void> toggleEventRsvp(String groupId, String eventId) async {
    await local.toggleEventRsvp(groupId, eventId);
    final meId = local.groups
        .where((g) => g.id == groupId)
        .firstOrNull
        ?.currentUser
        ?.id;
    final attending =
        local.groups
            .where((g) => g.id == groupId)
            .firstOrNull
            ?.events
            .where((e) => e.id == eventId)
            .firstOrNull
            ?.rsvpMemberIds
            .contains(meId) ??
        false;
    await _dispatchRemote(GroupRemoteActionType.toggleEventRsvp, {
      'event_id': eventId,
      'attending': attending,
    });
  }

  @override
  Future<void> cancelEvent(String groupId, String eventId) async {
    await local.cancelEvent(groupId, eventId);
    await _dispatchRemote(GroupRemoteActionType.cancelEvent, {
      'event_id': eventId,
    });
  }

  Future<void> _dispatchRemote(
    GroupRemoteActionType type,
    Map<String, Object?> payload,
  ) async {
    final remote = gateway;
    if (remote == null || !_active) return;
    final wasEmpty = _pendingRemoteActions.isEmpty;
    _pendingRemoteActions.add(
      PendingGroupRemoteAction(
        id: const Uuid().v4(),
        type: type,
        payload: payload,
        createdAtUtc: _clock().toUtc(),
      ),
    );
    await persist();
    if (wasEmpty) await flushPendingRemoteActions();
    if (_active) notifyListeners();
  }

  Future<int>? _flushing;
  Future<int> flushPendingRemoteActions() =>
      _flushing ??= _flush().whenComplete(() => _flushing = null);
  Future<int> _flush() async {
    final remote = gateway;
    if (remote == null || _pendingRemoteActions.isEmpty) return 0;

    var flushed = 0;
    while (_active && _pendingRemoteActions.isNotEmpty) {
      final action = _pendingRemoteActions.first;
      try {
        await _executeRemote(remote, action.type, action.payload);
        if (!_active) return flushed;
        _pendingRemoteActions.removeAt(0);
        await persist();
        flushed += 1;
        _remoteSyncSuccessCount += 1;
        _lastRemoteError = null;
      } catch (error) {
        _lastRemoteError = 'group_sync_failed';
        break;
      }
    }
    if (_active) notifyListeners();
    return flushed;
  }

  final _serverIds = <String, String>{};
  Future<void> _executeRemote(
    GroupGateway remote,
    GroupRemoteActionType type,
    Map<String, Object?> payload,
  ) async {
    final serverId = _serverIds[payload['group_id']];
    if (serverId != null) payload = {...payload, 'group_id': serverId};
    switch (type) {
      case GroupRemoteActionType.createGroup:
        final name = payload['name']! as String;
        final saved = remote is GroupCreationGateway
            ? await (remote as GroupCreationGateway).createOnce(
                payload['local_id'] as String,
                name,
              )
            : await remote.createGroup(name: name);
        if (_active && loadProfile != null && saved['id'] is String) {
          final id = payload['local_id'] as String;
          final server = saved['id'] as String;
          _serverIds[id] = server;
          projectionCacheGuard.markVerified(server, _clock());
          local.replaceGroups([
            for (final group in local.groups)
              group.id == id
                  ? group.copyWith(groupId: server, inviteCode: '')
                  : group,
          ]);
        }
      case GroupRemoteActionType.leaveGroup:
        await remote.leaveGroup(payload['group_id']! as String);
      case GroupRemoteActionType.sendNudge:
        await remote.sendNudge(
          groupId: payload['group_id']! as String,
          targetUserId: payload['target_user_id']! as String,
        );
      case GroupRemoteActionType.toggleReaction:
        await remote.toggleReaction(
          eventId: payload['event_id']! as String,
          emoji: payload['emoji']! as String,
        );
      case GroupRemoteActionType.sendQuickCheer:
        await remote.sendQuickCheer(
          eventId: payload['event_id']! as String,
          cheer: GroupQuickCheer.values.byName(payload['cheer']! as String),
        );
      case GroupRemoteActionType.createChallenge:
        await remote.createChallenge(
          groupId: payload['group_id']! as String,
          trackerId: payload['tracker_id']! as String,
          title: payload['title']! as String,
          targetTotal: payload['target_total']! as num,
          startsAtUtc: DateTime.parse(payload['starts_at_utc']! as String),
          endsAtUtc: DateTime.parse(payload['ends_at_utc']! as String),
          timerOnly: payload['timer_only']! as bool,
          showRanking: payload['show_ranking']! as bool,
        );
      case GroupRemoteActionType.toggleJoinChallenge:
        await remote.toggleChallengeJoin(payload['challenge_id']! as String);
      case GroupRemoteActionType.setMemberBlocked:
        await remote.setMemberBlocked(
          peerId: payload['peer_id']! as String,
          blocked: payload['blocked']! as bool,
        );
      case GroupRemoteActionType.submitReport:
        await remote.submitReport(
          targetType: payload['target_type']! as String,
          targetId: payload['target_id']! as String,
          reason: GroupReportReason.values.byName(payload['reason']! as String),
          operationId: payload['operation_id']! as String,
        );
      case GroupRemoteActionType.updateMemberRole:
        await remote.updateMemberRole(
          groupId: payload['group_id']! as String,
          targetUserId: payload['target_user_id']! as String,
          newRole: GroupRole.values.byName(payload['new_role']! as String),
        );
      case GroupRemoteActionType.transferOwnership:
        await remote.transferOwnership(
          groupId: payload['group_id']! as String,
          recipientUserId: payload['recipient_user_id']! as String,
        );
      case GroupRemoteActionType.createEvent:
        await remote.createEvent(
          groupId: payload['group_id']! as String,
          title: payload['title']! as String,
          description: payload['description']! as String,
          startsAtUtc: DateTime.parse(payload['starts_at_utc']! as String),
          endsAtUtc: DateTime.parse(payload['ends_at_utc']! as String),
        );
      case GroupRemoteActionType.toggleEventRsvp:
        await remote.setEventRsvp(
          eventId: payload['event_id']! as String,
          attending: payload['attending']! as bool,
        );
      case GroupRemoteActionType.cancelEvent:
        await remote.cancelEvent(payload['event_id']! as String);
    }
  }
}
