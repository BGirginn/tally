import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../tracking/domain/metric_catalog.dart';
import 'domain/group_models.dart';
import 'domain/group_serialization.dart';

abstract interface class RemoteInvites {
  Future<Uri?> createInviteLink(String groupId);
}

abstract interface class GroupRepository implements Listenable {
  List<Group> get groups;

  Future<Group> createGroup({
    required String name,
    String description = '',
    String? currentUserName,
  });

  Future<Group> createGroupFromTemplate(
    GroupTemplate template,
    String localeCode, {
    String? currentUserName,
  });

  Future<Group> seedSampleHobbyGroup(String localeCode);

  Future<Group?> previewInviteCode(String rawInput);

  Future<Group?> joinByInviteCode(String code, {String? currentUserName});

  Future<void> updateMemberRole(
    String groupId,
    String targetMemberId,
    GroupRole newRole,
  );

  Future<void> transferOwnership(String groupId, String recipientMemberId);

  Future<void> addGroupTracker(
    String groupId, {
    required String name,
    required MetricKind metricKind,
    required String unit,
    int precision = 0,
    bool competitionEnabled = false,
    ExactDecimal? pooledGoalTarget,
  });

  Future<void> toggleJoinGroupTracker(String groupId, String groupTrackerId);

  Future<void> shareContribution({
    required String groupId,
    required String groupTrackerId,
    required String entryId,
    required ExactDecimal amount,
    required DateTime occurredAtUtc,
    EntrySource source = EntrySource.manual,
    bool edited = false,
  });

  Future<void> revokeContribution(String groupId, String contributionId);

  Future<void> toggleCompetition(String groupId, String groupTrackerId);

  Future<void> toggleShowMemberBreakdown(String groupId, String groupTrackerId);

  Future<void> toggleReaction(
    String groupId,
    String contributionId,
    String emoji,
  );

  Future<bool> sendGentleNudge(
    String groupId,
    String targetMemberId,
    DateTime nowUtc,
  );

  Future<void> toggleNudgeOptOut(String groupId);

  Future<void> toggleLeaderboardOptIn(String groupId);

  Future<void> createChallenge(
    String groupId, {
    required String groupTrackerId,
    required String title,
    required ExactDecimal targetTotal,
    required DateTime startsAtUtc,
    required DateTime endsAtUtc,
    bool timerOnly = false,
    bool showRanking = false,
  });

  Future<void> toggleJoinChallenge(String groupId, String challengeId);

  Future<void> sendQuickCheer(
    String groupId,
    String contributionId,
    GroupQuickCheer cheer,
    DateTime nowUtc,
  );

  Future<void> toggleBlockMember(String groupId, String memberId);

  Future<void> submitReport(
    String groupId, {
    required String targetMemberId,
    String? contributionId,
    required GroupReportReason reason,
    required DateTime nowUtc,
  });

  Future<void> leaveGroup(String groupId, {bool keepContributions = false});

  Future<void> createEvent(
    String groupId, {
    required String title,
    String description = '',
    required DateTime startsAtUtc,
    required DateTime endsAtUtc,
  });

  Future<void> toggleEventRsvp(String groupId, String eventId);

  Future<void> cancelEvent(String groupId, String eventId);

  void purgeGroup(String groupId);
}

class LocalGroupRepository extends ChangeNotifier implements GroupRepository {
  LocalGroupRepository({this.onPersist, this.userId = 'me'});
  final String userId;
  String? profileName;

  void replaceGroups(List<Group> groups) {
    _groups
      ..clear()
      ..addAll(groups);
    _inviteDirectory
      ..clear()
      ..addEntries(
        groups
            .where((g) => g.inviteCode.isNotEmpty)
            .map((g) => MapEntry(g.inviteCode, g)),
      );
    _notifyAndPersist();
  }

  final void Function(String json)? onPersist;
  final List<Group> _groups = [];
  final Map<String, Group> _inviteDirectory = {};

  void _notifyAndPersist() {
    onPersist?.call(encodeGroupsState(_groups));
    notifyListeners();
  }

  /// Hydrates locally cached group projections from serialized JSON.
  void loadFromJson(String rawJson) {
    final decoded = decodeGroupsState(
      rawJson,
      userId: userId,
      profileName: profileName,
    );
    _groups
      ..clear()
      ..addAll(decoded);
    _inviteDirectory.clear();
    for (final group in _groups) {
      _inviteDirectory[group.inviteCode] = group;
    }
    notifyListeners();
  }

  @override
  void purgeGroup(String groupId) {
    final before = _groups.length;
    _groups.removeWhere((g) => g.id == groupId);
    _inviteDirectory.removeWhere((_, g) => g.id == groupId);
    if (_groups.length != before) {
      _notifyAndPersist();
    }
  }

  @override
  List<Group> get groups => List.unmodifiable(_groups);

  @override
  Future<Group> createGroup({
    required String name,
    String description = '',
    String? currentUserName,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(name, 'name', 'Group name cannot be empty.');
    }
    final id = const Uuid().v4();
    final code = id.substring(0, 6).toUpperCase();
    final group = Group(
      id: id,
      name: trimmed,
      description: description.trim(),
      inviteCode: code,
      members: [
        GroupMember(
          id: userId,
          displayName: profileName ?? currentUserName ?? 'Sen',
          role: GroupRole.owner,
          isCurrentUser: true,
        ),
      ],
    );
    _groups.add(group);
    _inviteDirectory[code] = group;
    _notifyAndPersist();
    return group;
  }

  @override
  Future<Group> createGroupFromTemplate(
    GroupTemplate template,
    String localeCode, {
    String? currentUserName,
  }) async {
    final id = const Uuid().v4();
    final code = id.substring(0, 6).toUpperCase();
    final meName =
        profileName ?? currentUserName ?? (localeCode == 'en' ? 'You' : 'Sen');
    final group = Group(
      id: id,
      name: template.titleForLocale(localeCode),
      description: template.descriptionForLocale(localeCode),
      inviteCode: code,
      members: [
        GroupMember(
          id: userId,
          displayName: meName,
          role: GroupRole.owner,
          isCurrentUser: true,
        ),
      ],
      trackers: [
        for (final spec in template.trackers)
          GroupTracker(
            id: const Uuid().v4(),
            groupId: id,
            name: spec.nameForLocale(localeCode),
            metricKey: spec.metricKey,
            metricKind: spec.metricKind,
            dimensionKey: spec.dimensionKey,
            unit: spec.unitForLocale(localeCode),
            precision: spec.precision,
            competitionEnabled: spec.competitionEnabled,
            pooledGoalTarget: spec.pooledGoalTarget,
          ),
      ],
    );
    _groups.add(group);
    _inviteDirectory[code] = group;
    _notifyAndPersist();
    return group;
  }

  @override
  Future<Group> seedSampleHobbyGroup(String localeCode) async {
    final isEn = localeCode == 'en';
    const sampleId = 'sample-hobby-club';
    final existing = _groups.where((g) => g.id == sampleId).firstOrNull;
    if (existing != null) return existing;

    final now = DateTime.now().toUtc();
    final runningTrackerId = 'gt-running';
    final readingTrackerId = 'gt-reading';
    final group = Group(
      id: sampleId,
      name: isEn ? 'Running & Reading Club' : 'Koşu & Kitap Kulübü',
      description: isEn
          ? 'Shared weekend runs and daily reading pages.'
          : 'Ortak hafta sonu koşuları ve günlük kitap okuma.',
      inviteCode: 'HOBBY1',
      members: [
        GroupMember(
          id: userId,
          displayName: profileName ?? (isEn ? 'You' : 'Sen'),
          role: GroupRole.owner,
          isCurrentUser: true,
        ),
        const GroupMember(
          id: 'member-ayse',
          displayName: 'Ayşe',
          role: GroupRole.admin,
        ),
        const GroupMember(
          id: 'member-kaan',
          displayName: 'Kaan',
          role: GroupRole.member,
        ),
      ],
      trackers: [
        GroupTracker(
          id: runningTrackerId,
          groupId: sampleId,
          name: isEn ? 'Club Run' : 'Kulüp Koşusu',
          metricKey: 'distance',
          metricKind: MetricKind.distance,
          dimensionKey: 'distance',
          unit: 'm',
          precision: 0,
          competitionEnabled: false,
          pooledGoalTarget: ExactDecimal.tryParse('25000', maxScale: 0),
        ),
        GroupTracker(
          id: readingTrackerId,
          groupId: sampleId,
          name: isEn ? 'Pages Read' : 'Okunan Sayfa',
          metricKey: 'pages',
          metricKind: MetricKind.number,
          dimensionKey: 'pages',
          unit: isEn ? 'pages' : 'sayfa',
          precision: 0,
          competitionEnabled: true,
        ),
      ],
      contributions: [
        SharedContribution(
          id: 'c-1',
          groupId: sampleId,
          groupTrackerId: runningTrackerId,
          memberId: 'member-ayse',
          memberName: 'Ayşe',
          entryId: 'ayse-run-1',
          amount: ExactDecimal.tryParse('5000', maxScale: 0)!,
          occurredAtUtc: now.subtract(const Duration(hours: 3)),
        ),
        SharedContribution(
          id: 'c-2',
          groupId: sampleId,
          groupTrackerId: runningTrackerId,
          memberId: 'member-kaan',
          memberName: 'Kaan',
          entryId: 'kaan-run-1',
          amount: ExactDecimal.tryParse('4200', maxScale: 0)!,
          occurredAtUtc: now.subtract(const Duration(hours: 1)),
        ),
        SharedContribution(
          id: 'c-3',
          groupId: sampleId,
          groupTrackerId: readingTrackerId,
          memberId: 'member-ayse',
          memberName: 'Ayşe',
          entryId: 'ayse-read-1',
          amount: ExactDecimal.tryParse('42', maxScale: 0)!,
          occurredAtUtc: now.subtract(const Duration(days: 1)),
        ),
        SharedContribution(
          id: 'c-4',
          groupId: sampleId,
          groupTrackerId: readingTrackerId,
          memberId: 'member-kaan',
          memberName: 'Kaan',
          entryId: 'kaan-read-1',
          amount: ExactDecimal.tryParse('35', maxScale: 0)!,
          occurredAtUtc: now.subtract(const Duration(hours: 4)),
          source: EntrySource.timer,
        ),
      ],
      challenges: [
        GroupChallenge(
          id: 'ch-reading-100',
          groupId: sampleId,
          groupTrackerId: readingTrackerId,
          title: isEn ? 'Weekly 100 Pages' : 'Haftalık 100 Sayfa',
          targetTotal: ExactDecimal.tryParse('100', maxScale: 0)!,
          startsAtUtc: now.subtract(const Duration(days: 3)),
          endsAtUtc: now.add(const Duration(days: 4)),
          timerOnly: false,
          showRanking: false,
          participantIds: {userId, 'member-ayse', 'member-kaan'},
        ),
      ],
    );
    _groups.add(group);
    _inviteDirectory[group.inviteCode] = group;
    _notifyAndPersist();
    return group;
  }

  @override
  Future<Group?> previewInviteCode(String rawInput) async {
    final normalized = parseInviteDeepLink(rawInput);
    if (normalized == null) return null;
    return _inviteDirectory[normalized];
  }

  @override
  Future<Group?> joinByInviteCode(
    String code, {
    String? currentUserName,
  }) async {
    final normalized = parseInviteDeepLink(code) ?? code.trim().toUpperCase();
    final target = _inviteDirectory[normalized];
    if (target == null) return null;
    if (_groups.any((g) => g.id == target.id)) return target;
    final joined = target.copyWith(
      members: [
        ...target.members,
        GroupMember(
          id: userId,
          displayName: profileName ?? currentUserName ?? 'Sen',
          role: GroupRole.member,
          isCurrentUser: true,
        ),
      ],
    );
    _groups.add(joined);
    _notifyAndPersist();
    return joined;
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
  }) async {
    final index = _groups.indexWhere((g) => g.id == groupId);
    if (index == -1) return;
    final group = _groups[index];
    final tracker = GroupTracker(
      id: const Uuid().v4(),
      groupId: groupId,
      name: name.trim(),
      metricKey: metricKind.name,
      metricKind: metricKind,
      dimensionKey: metricKind == MetricKind.number
          ? 'custom'
          : metricKind.name,
      unit: unit.trim(),
      precision: precision.clamp(0, maxPrecisionForKind(metricKind)),
      competitionEnabled: competitionEnabled,
      pooledGoalTarget: pooledGoalTarget,
    );
    if (!tracker.allowsGroupSharing) {
      throw const InvalidMetricDimensionFailure(
        'Selected metric kind is private and cannot be shared with a group.',
      );
    }
    _groups[index] = group.copyWith(trackers: [...group.trackers, tracker]);
    _notifyAndPersist();
  }

  @override
  Future<void> toggleJoinGroupTracker(
    String groupId,
    String groupTrackerId,
  ) async {
    final index = _groups.indexWhere((g) => g.id == groupId);
    if (index == -1) return;
    final group = _groups[index];
    _groups[index] = group.copyWith(
      trackers: [
        for (final t in group.trackers)
          if (t.id == groupTrackerId)
            t.copyWith(joinedByCurrentUser: !t.joinedByCurrentUser)
          else
            t,
      ],
    );
    _notifyAndPersist();
  }

  @override
  Future<void> shareContribution({
    required String groupId,
    required String groupTrackerId,
    required String entryId,
    required ExactDecimal amount,
    required DateTime occurredAtUtc,
    EntrySource source = EntrySource.manual,
    bool edited = false,
  }) async {
    final index = _groups.indexWhere((g) => g.id == groupId);
    if (index == -1) return;
    final group = _groups[index];
    final tracker = group.trackers
        .where((t) => t.id == groupTrackerId)
        .firstOrNull;
    if (tracker == null || !tracker.allowsGroupSharing) return;
    final me = group.currentUser;
    if (me == null) return;

    final updated = [
      for (final item in group.contributions)
        if (!(item.groupTrackerId == groupTrackerId &&
            item.memberId == me.id &&
            item.entryId == entryId))
          item,
      SharedContribution(
        id: const Uuid().v4(),
        groupId: groupId,
        groupTrackerId: groupTrackerId,
        memberId: me.id,
        memberName: me.displayName,
        entryId: entryId,
        amount: amount,
        occurredAtUtc: occurredAtUtc.toUtc(),
        source: source,
        edited: edited,
      ),
    ];
    _groups[index] = group.copyWith(contributions: updated);
    _notifyAndPersist();
  }

  @override
  Future<void> revokeContribution(String groupId, String contributionId) async {
    final index = _groups.indexWhere((g) => g.id == groupId);
    if (index == -1) return;
    final group = _groups[index];
    _groups[index] = group.copyWith(
      contributions: [
        for (final item in group.contributions)
          if (item.id != contributionId) item,
      ],
    );
    _notifyAndPersist();
  }

  @override
  Future<void> toggleCompetition(String groupId, String groupTrackerId) async {
    final index = _groups.indexWhere((g) => g.id == groupId);
    if (index == -1) return;
    final group = _groups[index];
    _groups[index] = group.copyWith(
      trackers: [
        for (final t in group.trackers)
          if (t.id == groupTrackerId)
            t.copyWith(competitionEnabled: !t.competitionEnabled)
          else
            t,
      ],
    );
    _notifyAndPersist();
  }

  @override
  Future<void> toggleShowMemberBreakdown(
    String groupId,
    String groupTrackerId,
  ) async {
    final index = _groups.indexWhere((g) => g.id == groupId);
    if (index == -1) return;
    final group = _groups[index];
    _groups[index] = group.copyWith(
      trackers: [
        for (final t in group.trackers)
          if (t.id == groupTrackerId)
            t.copyWith(showMemberBreakdown: !t.showMemberBreakdown)
          else
            t,
      ],
    );
    _notifyAndPersist();
  }

  @override
  Future<void> toggleReaction(
    String groupId,
    String contributionId,
    String emoji,
  ) async {
    if (!allowedGroupReactions.contains(emoji)) return;
    final index = _groups.indexWhere((g) => g.id == groupId);
    if (index == -1) return;
    final group = _groups[index];
    final me = group.currentUser;
    if (me == null) return;
    _groups[index] = group.copyWith(
      contributions: [
        for (final item in group.contributions)
          if (item.id == contributionId)
            () {
              final next = <String, Set<String>>{
                for (final entry in item.reactions.entries)
                  entry.key: Set<String>.from(entry.value),
              };
              final actors = next.putIfAbsent(emoji, () => <String>{});
              if (!actors.add(me.id)) {
                actors.remove(me.id);
                if (actors.isEmpty) next.remove(emoji);
              }
              return item.copyWith(reactions: next);
            }()
          else
            item,
      ],
    );
    _notifyAndPersist();
  }

  @override
  Future<bool> sendGentleNudge(
    String groupId,
    String targetMemberId,
    DateTime nowUtc,
  ) async {
    final index = _groups.indexWhere((g) => g.id == groupId);
    if (index == -1) return false;
    final group = _groups[index];
    if (!group.currentUserCanManage) return false;
    final target = group.members
        .where((m) => m.id == targetMemberId)
        .firstOrNull;
    if (target == null || !target.canNudgeAt(nowUtc)) return false;

    _groups[index] = group.copyWith(
      members: [
        for (final m in group.members)
          if (m.id == targetMemberId)
            m.copyWith(lastNudgedAtUtc: nowUtc.toUtc())
          else
            m,
      ],
    );
    _notifyAndPersist();
    return true;
  }

  @override
  Future<void> toggleNudgeOptOut(String groupId) async {
    final index = _groups.indexWhere((g) => g.id == groupId);
    if (index == -1) return;
    final group = _groups[index];
    _groups[index] = group.copyWith(
      members: [
        for (final m in group.members)
          if (m.isCurrentUser) m.copyWith(nudgeOptOut: !m.nudgeOptOut) else m,
      ],
    );
    _notifyAndPersist();
  }

  @override
  Future<void> toggleLeaderboardOptIn(String groupId) async {
    final index = _groups.indexWhere((g) => g.id == groupId);
    if (index == -1) return;
    final group = _groups[index];
    _groups[index] = group.copyWith(
      members: [
        for (final m in group.members)
          if (m.isCurrentUser)
            m.copyWith(leaderboardOptIn: !m.leaderboardOptIn)
          else
            m,
      ],
    );
    _notifyAndPersist();
  }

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
    final index = _groups.indexWhere((g) => g.id == groupId);
    if (index == -1) return;
    final group = _groups[index];
    final tracker = group.trackers
        .where((t) => t.id == groupTrackerId)
        .firstOrNull;
    if (tracker == null || !tracker.allowsGroupSharing) return;
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    final me = group.currentUser;
    final challenge = GroupChallenge(
      id: const Uuid().v4(),
      groupId: groupId,
      groupTrackerId: groupTrackerId,
      title: trimmed,
      targetTotal: targetTotal,
      startsAtUtc: startsAtUtc.toUtc(),
      endsAtUtc: endsAtUtc.toUtc(),
      timerOnly: timerOnly,
      showRanking: showRanking,
      participantIds: {if (me != null) me.id},
    );
    _groups[index] = group.copyWith(
      challenges: [...group.challenges, challenge],
    );
    _notifyAndPersist();
  }

  @override
  Future<void> toggleJoinChallenge(String groupId, String challengeId) async {
    final index = _groups.indexWhere((g) => g.id == groupId);
    if (index == -1) return;
    final group = _groups[index];
    final me = group.currentUser;
    if (me == null) return;
    _groups[index] = group.copyWith(
      challenges: [
        for (final c in group.challenges)
          if (c.id == challengeId)
            () {
              final next = Set<String>.from(c.participantIds);
              if (!next.add(me.id)) next.remove(me.id);
              return c.copyWith(participantIds: next);
            }()
          else
            c,
      ],
    );
    _notifyAndPersist();
  }

  @override
  Future<void> sendQuickCheer(
    String groupId,
    String contributionId,
    GroupQuickCheer cheer,
    DateTime nowUtc,
  ) async {
    final index = _groups.indexWhere((g) => g.id == groupId);
    if (index == -1) return;
    final group = _groups[index];
    final me = group.currentUser;
    if (me == null) return;
    _groups[index] = group.copyWith(
      contributions: [
        for (final item in group.contributions)
          if (item.id == contributionId)
            item.copyWith(
              cheers: [
                ...item.cheers,
                GroupCheerItem(
                  id: const Uuid().v4(),
                  senderId: me.id,
                  senderName: me.displayName,
                  cheer: cheer,
                  createdAtUtc: nowUtc.toUtc(),
                ),
              ],
            )
          else
            item,
      ],
    );
    _notifyAndPersist();
  }

  @override
  Future<void> toggleBlockMember(String groupId, String memberId) async {
    final index = _groups.indexWhere((g) => g.id == groupId);
    if (index == -1) return;
    final group = _groups[index];
    final me = group.currentUser;
    if (me != null && me.id == memberId) return;
    final next = Set<String>.from(group.blockedMemberIds);
    if (!next.add(memberId)) {
      next.remove(memberId);
    }
    _groups[index] = group.copyWith(blockedMemberIds: next);
    _notifyAndPersist();
  }

  @override
  Future<void> submitReport(
    String groupId, {
    required String targetMemberId,
    String? contributionId,
    required GroupReportReason reason,
    required DateTime nowUtc,
  }) async {
    final index = _groups.indexWhere((g) => g.id == groupId);
    if (index == -1) return;
    final group = _groups[index];
    final me = group.currentUser;
    if (me != null && me.id == targetMemberId) return;
    final report = GroupModerationReport(
      id: const Uuid().v4(),
      groupId: groupId,
      targetMemberId: targetMemberId,
      contributionId: contributionId,
      reason: reason,
      createdAtUtc: nowUtc.toUtc(),
    );
    _groups[index] = group.copyWith(reports: [...group.reports, report]);
    _notifyAndPersist();
  }

  @override
  Future<void> updateMemberRole(
    String groupId,
    String targetMemberId,
    GroupRole newRole,
  ) async {
    if (newRole == GroupRole.owner) {
      throw ArgumentError('Use transferOwnership to assign owner role.');
    }
    final index = _groups.indexWhere((g) => g.id == groupId);
    if (index == -1) return;
    final group = _groups[index];
    final me = group.currentUser;
    if (me?.role != GroupRole.owner || me!.id == targetMemberId) {
      throw StateError('Only group owner can update another member role.');
    }
    if (!group.members.any((m) => m.id == targetMemberId)) return;

    final updated = group.copyWith(
      members: [
        for (final m in group.members)
          if (m.id == targetMemberId) m.copyWith(role: newRole) else m,
      ],
    );
    _groups[index] = updated;
    _inviteDirectory[updated.inviteCode] = updated;
    _notifyAndPersist();
  }

  @override
  Future<void> transferOwnership(
    String groupId,
    String recipientMemberId,
  ) async {
    final index = _groups.indexWhere((g) => g.id == groupId);
    if (index == -1) return;
    final group = _groups[index];
    final me = group.currentUser;
    if (me?.role != GroupRole.owner || me!.id == recipientMemberId) {
      throw StateError(
        'Only current owner can transfer ownership to another member.',
      );
    }
    if (!group.members.any((m) => m.id == recipientMemberId)) {
      throw StateError('Recipient must be an active member.');
    }

    final updated = group.copyWith(
      members: [
        for (final m in group.members)
          if (m.id == me.id)
            m.copyWith(role: GroupRole.admin)
          else if (m.id == recipientMemberId)
            m.copyWith(role: GroupRole.owner)
          else
            m,
      ],
    );
    _groups[index] = updated;
    _inviteDirectory[updated.inviteCode] = updated;
    _notifyAndPersist();
  }

  @override
  Future<void> leaveGroup(
    String groupId, {
    bool keepContributions = false,
  }) async {
    final index = _groups.indexWhere((g) => g.id == groupId);
    if (index == -1) return;
    final group = _groups[index];
    final me = group.currentUser;
    if (me?.role == GroupRole.owner && group.members.length > 1) {
      throw StateError('Owner must transfer ownership before leaving.');
    }
    _groups.removeAt(index);
    if (!keepContributions && me != null) {
      _inviteDirectory[group.inviteCode] = group.copyWith(
        contributions: [
          for (final item in group.contributions)
            if (item.memberId != me.id) item,
        ],
      );
    }
    _notifyAndPersist();
  }

  @override
  Future<void> createEvent(
    String groupId, {
    required String title,
    String description = '',
    required DateTime startsAtUtc,
    required DateTime endsAtUtc,
  }) async {
    final index = _groups.indexWhere((g) => g.id == groupId);
    if (index == -1) return;
    final group = _groups[index];
    if (!group.currentUserCanManage) return;
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty || !endsAtUtc.isAfter(startsAtUtc)) return;
    final me = group.currentUser;
    final event = GroupEvent(
      id: const Uuid().v4(),
      groupId: groupId,
      title: cleanTitle,
      description: description.trim(),
      startsAtUtc: startsAtUtc,
      endsAtUtc: endsAtUtc,
      rsvpMemberIds: {if (me != null) me.id},
    );
    _groups[index] = group.copyWith(events: [...group.events, event]);
    _notifyAndPersist();
  }

  @override
  Future<void> toggleEventRsvp(String groupId, String eventId) async {
    final index = _groups.indexWhere((g) => g.id == groupId);
    if (index == -1) return;
    final group = _groups[index];
    final me = group.currentUser;
    if (me == null) return;
    _groups[index] = group.copyWith(
      events: [
        for (final ev in group.events)
          if (ev.id == eventId && !ev.cancelled)
            () {
              final next = Set<String>.from(ev.rsvpMemberIds);
              if (!next.add(me.id)) next.remove(me.id);
              return ev.copyWith(rsvpMemberIds: next);
            }()
          else
            ev,
      ],
    );
    _notifyAndPersist();
  }

  @override
  Future<void> cancelEvent(String groupId, String eventId) async {
    final index = _groups.indexWhere((g) => g.id == groupId);
    if (index == -1) return;
    final group = _groups[index];
    if (!group.currentUserCanManage) return;
    _groups[index] = group.copyWith(
      events: [
        for (final ev in group.events)
          if (ev.id == eventId) ev.copyWith(cancelled: true) else ev,
      ],
    );
    _notifyAndPersist();
  }
}
