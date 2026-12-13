import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../tracking/domain/metric_catalog.dart';
import 'domain/group_models.dart';
import 'group_repository.dart';

final groupRepositoryProvider = Provider<GroupRepository>(
  (_) => throw StateError('A group repository must be provided.'),
);

final groupsProvider = NotifierProvider<GroupController, List<Group>>(
  GroupController.new,
  dependencies: [groupRepositoryProvider],
);

class GroupController extends Notifier<List<Group>> {
  @override
  List<Group> build() {
    final repository = ref.watch(groupRepositoryProvider);
    void refresh() => state = List.unmodifiable(repository.groups);
    repository.addListener(refresh);
    ref.onDispose(() => repository.removeListener(refresh));
    return List.unmodifiable(repository.groups);
  }

  GroupRepository get _repository => ref.read(groupRepositoryProvider);

  Future<Group> createGroup({
    required String name,
    String description = '',
    String? currentUserName,
  }) => _repository.createGroup(
    name: name,
    description: description,
    currentUserName: currentUserName,
  );

  Future<Group> createGroupFromTemplate(
    GroupTemplate template,
    String localeCode, {
    String? currentUserName,
  }) => _repository.createGroupFromTemplate(
    template,
    localeCode,
    currentUserName: currentUserName,
  );

  Future<Group> seedSampleHobbyGroup(String localeCode) =>
      _repository.seedSampleHobbyGroup(localeCode);

  Future<Uri?> createInviteLink(String groupId) async {
    final repo = _repository;
    if (repo is RemoteInvites) {
      return (repo as RemoteInvites).createInviteLink(groupId);
    }
    return null;
  }

  Future<Group?> previewInviteCode(String rawInput) =>
      _repository.previewInviteCode(rawInput);

  Future<Group?> joinByInviteCode(String code, {String? currentUserName}) =>
      _repository.joinByInviteCode(code, currentUserName: currentUserName);

  Future<void> updateMemberRole(
    String groupId,
    String targetMemberId,
    GroupRole newRole,
  ) => _repository.updateMemberRole(groupId, targetMemberId, newRole);

  Future<void> transferOwnership(String groupId, String recipientMemberId) =>
      _repository.transferOwnership(groupId, recipientMemberId);

  Future<void> addGroupTracker(
    String groupId, {
    required String name,
    required MetricKind metricKind,
    required String unit,
    int precision = 0,
    bool competitionEnabled = false,
    ExactDecimal? pooledGoalTarget,
  }) => _repository.addGroupTracker(
    groupId,
    name: name,
    metricKind: metricKind,
    unit: unit,
    precision: precision,
    competitionEnabled: competitionEnabled,
    pooledGoalTarget: pooledGoalTarget,
  );

  Future<void> toggleJoinGroupTracker(String groupId, String groupTrackerId) =>
      _repository.toggleJoinGroupTracker(groupId, groupTrackerId);

  Future<void> shareContribution({
    required String groupId,
    required String groupTrackerId,
    required String entryId,
    required ExactDecimal amount,
    required DateTime occurredAtUtc,
    EntrySource source = EntrySource.manual,
    bool edited = false,
  }) => _repository.shareContribution(
    groupId: groupId,
    groupTrackerId: groupTrackerId,
    entryId: entryId,
    amount: amount,
    occurredAtUtc: occurredAtUtc,
    source: source,
    edited: edited,
  );

  Future<void> revokeContribution(String groupId, String contributionId) =>
      _repository.revokeContribution(groupId, contributionId);

  Future<void> toggleCompetition(String groupId, String groupTrackerId) =>
      _repository.toggleCompetition(groupId, groupTrackerId);

  Future<void> toggleShowMemberBreakdown(
    String groupId,
    String groupTrackerId,
  ) => _repository.toggleShowMemberBreakdown(groupId, groupTrackerId);

  Future<void> toggleReaction(
    String groupId,
    String contributionId,
    String emoji,
  ) => _repository.toggleReaction(groupId, contributionId, emoji);

  Future<bool> sendGentleNudge(
    String groupId,
    String targetMemberId,
    DateTime nowUtc,
  ) => _repository.sendGentleNudge(groupId, targetMemberId, nowUtc);

  Future<void> toggleNudgeOptOut(String groupId) =>
      _repository.toggleNudgeOptOut(groupId);

  Future<void> toggleLeaderboardOptIn(String groupId) =>
      _repository.toggleLeaderboardOptIn(groupId);

  Future<void> createChallenge(
    String groupId, {
    required String groupTrackerId,
    required String title,
    required ExactDecimal targetTotal,
    required DateTime startsAtUtc,
    required DateTime endsAtUtc,
    bool timerOnly = false,
    bool showRanking = false,
  }) => _repository.createChallenge(
    groupId,
    groupTrackerId: groupTrackerId,
    title: title,
    targetTotal: targetTotal,
    startsAtUtc: startsAtUtc,
    endsAtUtc: endsAtUtc,
    timerOnly: timerOnly,
    showRanking: showRanking,
  );

  Future<void> toggleJoinChallenge(String groupId, String challengeId) =>
      _repository.toggleJoinChallenge(groupId, challengeId);

  Future<void> sendQuickCheer(
    String groupId,
    String contributionId,
    GroupQuickCheer cheer,
    DateTime nowUtc,
  ) => _repository.sendQuickCheer(groupId, contributionId, cheer, nowUtc);

  Future<void> toggleBlockMember(String groupId, String memberId) =>
      _repository.toggleBlockMember(groupId, memberId);

  Future<void> submitReport(
    String groupId, {
    required String targetMemberId,
    String? contributionId,
    required GroupReportReason reason,
    required DateTime nowUtc,
  }) => _repository.submitReport(
    groupId,
    targetMemberId: targetMemberId,
    contributionId: contributionId,
    reason: reason,
    nowUtc: nowUtc,
  );

  Future<void> leaveGroup(String groupId, {bool keepContributions = false}) =>
      _repository.leaveGroup(groupId, keepContributions: keepContributions);

  Future<void> createEvent(
    String groupId, {
    required String title,
    String description = '',
    required DateTime startsAtUtc,
    required DateTime endsAtUtc,
  }) => _repository.createEvent(
    groupId,
    title: title,
    description: description,
    startsAtUtc: startsAtUtc,
    endsAtUtc: endsAtUtc,
  );

  Future<void> toggleEventRsvp(String groupId, String eventId) =>
      _repository.toggleEventRsvp(groupId, eventId);

  Future<void> cancelEvent(String groupId, String eventId) =>
      _repository.cancelEvent(groupId, eventId);
}
