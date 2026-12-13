import 'dart:convert';

import '../../tracking/domain/metric_catalog.dart';

enum GroupRole { owner, admin, member }

enum LeaderboardCriterion { total, frequency, consistency }

enum GroupFeedEventType { entryShared, streakMilestone, groupGoalCompleted }

const allowedGroupReactions = ['👏', '🔥', '💪', '🎉'];

enum GroupQuickCheer { greatGoing, studyTogether, keepItUp }

enum GroupReportReason { spam, suspiciousEntry, harassment }

class GroupCheerItem {
  const GroupCheerItem({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.cheer,
    required this.createdAtUtc,
  });

  final String id;
  final String senderId;
  final String senderName;
  final GroupQuickCheer cheer;
  final DateTime createdAtUtc;
}

class GroupEvent {
  GroupEvent({
    required this.id,
    required this.groupId,
    required this.title,
    this.description = '',
    required DateTime startsAtUtc,
    required DateTime endsAtUtc,
    Set<String> rsvpMemberIds = const {},
    this.cancelled = false,
  }) : startsAtUtc = startsAtUtc.toUtc(),
       endsAtUtc = endsAtUtc.toUtc(),
       rsvpMemberIds = Set<String>.unmodifiable(rsvpMemberIds);

  final String id;
  final String groupId;
  final String title;
  final String description;
  final DateTime startsAtUtc;
  final DateTime endsAtUtc;
  final Set<String> rsvpMemberIds;
  final bool cancelled;

  GroupEvent copyWith({Set<String>? rsvpMemberIds, bool? cancelled}) =>
      GroupEvent(
        id: id,
        groupId: groupId,
        title: title,
        description: description,
        startsAtUtc: startsAtUtc,
        endsAtUtc: endsAtUtc,
        rsvpMemberIds: rsvpMemberIds ?? this.rsvpMemberIds,
        cancelled: cancelled ?? this.cancelled,
      );
}

class GroupModerationReport {
  const GroupModerationReport({
    required this.id,
    required this.groupId,
    required this.targetMemberId,
    this.contributionId,
    required this.reason,
    required this.createdAtUtc,
  });

  final String id;
  final String groupId;
  final String targetMemberId;
  final String? contributionId;
  final GroupReportReason reason;
  final DateTime createdAtUtc;
}

class GroupChallenge {
  GroupChallenge({
    required this.id,
    required this.groupId,
    required this.groupTrackerId,
    required this.title,
    required this.targetTotal,
    required DateTime startsAtUtc,
    required DateTime endsAtUtc,
    this.timerOnly = false,
    this.showRanking = false,
    Set<String> participantIds = const {},
  }) : startsAtUtc = startsAtUtc.toUtc(),
       endsAtUtc = endsAtUtc.toUtc(),
       participantIds = Set<String>.unmodifiable(participantIds);

  final String id;
  final String groupId;
  final String groupTrackerId;
  final String title;
  final ExactDecimal targetTotal;
  final DateTime startsAtUtc;
  final DateTime endsAtUtc;
  final bool timerOnly;
  final bool showRanking;
  final Set<String> participantIds;

  GroupChallenge copyWith({
    String? title,
    ExactDecimal? targetTotal,
    DateTime? startsAtUtc,
    DateTime? endsAtUtc,
    bool? timerOnly,
    bool? showRanking,
    Set<String>? participantIds,
  }) => GroupChallenge(
    id: id,
    groupId: groupId,
    groupTrackerId: groupTrackerId,
    title: title ?? this.title,
    targetTotal: targetTotal ?? this.targetTotal,
    startsAtUtc: startsAtUtc ?? this.startsAtUtc,
    endsAtUtc: endsAtUtc ?? this.endsAtUtc,
    timerOnly: timerOnly ?? this.timerOnly,
    showRanking: showRanking ?? this.showRanking,
    participantIds: participantIds ?? this.participantIds,
  );
}

class GroupMember {
  const GroupMember({
    required this.id,
    required this.displayName,
    required this.role,
    this.leaderboardOptIn = true,
    this.isCurrentUser = false,
    this.nudgeOptOut = false,
    this.lastNudgedAtUtc,
  });

  final String id;
  final String displayName;
  final GroupRole role;
  final bool leaderboardOptIn;
  final bool isCurrentUser;
  final bool nudgeOptOut;
  final DateTime? lastNudgedAtUtc;

  bool canNudgeAt(DateTime nowUtc) {
    if (isCurrentUser || nudgeOptOut) return false;
    final last = lastNudgedAtUtc;
    if (last == null) return true;
    return nowUtc.toUtc().difference(last.toUtc()) >= const Duration(hours: 24);
  }

  GroupMember copyWith({
    String? displayName,
    GroupRole? role,
    bool? leaderboardOptIn,
    bool? isCurrentUser,
    bool? nudgeOptOut,
    DateTime? lastNudgedAtUtc,
  }) => GroupMember(
    id: id,
    displayName: displayName ?? this.displayName,
    role: role ?? this.role,
    leaderboardOptIn: leaderboardOptIn ?? this.leaderboardOptIn,
    isCurrentUser: isCurrentUser ?? this.isCurrentUser,
    nudgeOptOut: nudgeOptOut ?? this.nudgeOptOut,
    lastNudgedAtUtc: lastNudgedAtUtc ?? this.lastNudgedAtUtc,
  );
}

class GroupTracker {
  const GroupTracker({
    required this.id,
    required this.groupId,
    required this.name,
    required this.metricKey,
    required this.metricKind,
    required this.dimensionKey,
    required this.unit,
    this.precision = 0,
    this.competitionEnabled = false,
    this.showMemberBreakdown = false,
    this.consistencyTargetDaysPerWeek = 3,
    this.joinedByCurrentUser = true,
    this.pooledGoalTarget,
  });

  final String id;
  final String groupId;
  final String name;
  final String metricKey;
  final MetricKind metricKind;
  final String dimensionKey;
  final String unit;
  final int precision;
  final bool competitionEnabled;
  final bool showMemberBreakdown;
  final int consistencyTargetDaysPerWeek;
  final bool joinedByCurrentUser;
  final ExactDecimal? pooledGoalTarget;

  bool get allowsGroupSharing =>
      metricKind == MetricKind.number ||
      metricKind == MetricKind.counter ||
      metricKind == MetricKind.duration ||
      metricKind == MetricKind.distance;

  GroupTracker copyWith({
    String? name,
    bool? competitionEnabled,
    bool? showMemberBreakdown,
    int? consistencyTargetDaysPerWeek,
    bool? joinedByCurrentUser,
    ExactDecimal? pooledGoalTarget,
  }) => GroupTracker(
    id: id,
    groupId: groupId,
    name: name ?? this.name,
    metricKey: metricKey,
    metricKind: metricKind,
    dimensionKey: dimensionKey,
    unit: unit,
    precision: precision,
    competitionEnabled: competitionEnabled ?? this.competitionEnabled,
    showMemberBreakdown: showMemberBreakdown ?? this.showMemberBreakdown,
    consistencyTargetDaysPerWeek:
        consistencyTargetDaysPerWeek ?? this.consistencyTargetDaysPerWeek,
    joinedByCurrentUser: joinedByCurrentUser ?? this.joinedByCurrentUser,
    pooledGoalTarget: pooledGoalTarget ?? this.pooledGoalTarget,
  );
}

class SharedContribution {
  SharedContribution({
    required this.id,
    required this.groupId,
    required this.groupTrackerId,
    required this.memberId,
    required this.memberName,
    required this.entryId,
    required this.amount,
    required DateTime occurredAtUtc,
    this.source = EntrySource.manual,
    this.edited = false,
    Map<String, Set<String>> reactions = const {},
    List<GroupCheerItem> cheers = const [],
  }) : occurredAtUtc = occurredAtUtc.toUtc(),
       reactions = Map.unmodifiable({
         for (final item in reactions.entries)
           item.key: Set<String>.unmodifiable(item.value),
       }),
       cheers = List.unmodifiable(cheers);

  final String id;
  final String groupId;
  final String groupTrackerId;
  final String memberId;
  final String memberName;
  final String entryId;
  final ExactDecimal amount;
  final DateTime occurredAtUtc;
  final EntrySource source;
  final bool edited;
  final Map<String, Set<String>> reactions;
  final List<GroupCheerItem> cheers;

  SharedContribution copyWith({
    Map<String, Set<String>>? reactions,
    List<GroupCheerItem>? cheers,
  }) => SharedContribution(
    id: id,
    groupId: groupId,
    groupTrackerId: groupTrackerId,
    memberId: memberId,
    memberName: memberName,
    entryId: entryId,
    amount: amount,
    occurredAtUtc: occurredAtUtc,
    source: source,
    edited: edited,
    reactions: reactions ?? this.reactions,
    cheers: cheers ?? this.cheers,
  );
}

class GroupFeedEvent {
  const GroupFeedEvent({
    required this.type,
    required this.groupTrackerId,
    required this.trackerName,
    this.contribution,
  });

  final GroupFeedEventType type;
  final String groupTrackerId;
  final String trackerName;
  final SharedContribution? contribution;
}

class GroupTemplateTrackerSpec {
  const GroupTemplateTrackerSpec({
    required this.nameTr,
    required this.nameEn,
    required this.metricKey,
    required this.metricKind,
    required this.dimensionKey,
    required this.unitTr,
    required this.unitEn,
    this.precision = 0,
    this.competitionEnabled = false,
    this.pooledGoalTarget,
  });

  final String nameTr;
  final String nameEn;
  final String metricKey;
  final MetricKind metricKind;
  final String dimensionKey;
  final String unitTr;
  final String unitEn;
  final int precision;
  final bool competitionEnabled;
  final ExactDecimal? pooledGoalTarget;

  String nameForLocale(String locale) => locale == 'en' ? nameEn : nameTr;
  String unitForLocale(String locale) => locale == 'en' ? unitEn : unitTr;
}

class GroupTemplate {
  const GroupTemplate({
    required this.key,
    required this.titleTr,
    required this.titleEn,
    required this.descriptionTr,
    required this.descriptionEn,
    required this.trackers,
  });

  final String key;
  final String titleTr;
  final String titleEn;
  final String descriptionTr;
  final String descriptionEn;
  final List<GroupTemplateTrackerSpec> trackers;

  String titleForLocale(String locale) => locale == 'en' ? titleEn : titleTr;
  String descriptionForLocale(String locale) =>
      locale == 'en' ? descriptionEn : descriptionTr;
}

final List<GroupTemplate> v1GroupTemplates = List.unmodifiable([
  GroupTemplate(
    key: 'study_group',
    titleTr: 'YKS / Ders Grubu',
    titleEn: 'Study Group',
    descriptionTr: 'Ortak soru hedefi ve odak çalışma süresi.',
    descriptionEn: 'Shared question goal and focus study time.',
    trackers: [
      GroupTemplateTrackerSpec(
        nameTr: 'Çözülen Soru',
        nameEn: 'Questions Solved',
        metricKey: 'questions',
        metricKind: MetricKind.number,
        dimensionKey: 'questions',
        unitTr: 'soru',
        unitEn: 'questions',
        pooledGoalTarget: ExactDecimal.tryParse('500', maxScale: 0),
      ),
      const GroupTemplateTrackerSpec(
        nameTr: 'Odak Süresi',
        nameEn: 'Focus Duration',
        metricKey: 'duration',
        metricKind: MetricKind.duration,
        dimensionKey: 'duration',
        unitTr: 's',
        unitEn: 's',
        competitionEnabled: true,
      ),
    ],
  ),
  GroupTemplate(
    key: 'book_club',
    titleTr: 'Kitap Kulübü',
    titleEn: 'Book Club',
    descriptionTr: 'Aylık ortak sayfa hedefi ve okuma akışı.',
    descriptionEn: 'Monthly pooled page goal and reading feed.',
    trackers: [
      GroupTemplateTrackerSpec(
        nameTr: 'Okunan Sayfa',
        nameEn: 'Pages Read',
        metricKey: 'pages',
        metricKind: MetricKind.number,
        dimensionKey: 'pages',
        unitTr: 'sayfa',
        unitEn: 'pages',
        competitionEnabled: true,
        pooledGoalTarget: ExactDecimal.tryParse('1000', maxScale: 0),
      ),
    ],
  ),
  GroupTemplate(
    key: 'fitness_friends',
    titleTr: 'Spor Arkadaşları',
    titleEn: 'Fitness Friends',
    descriptionTr: 'Ortak koşu mesafesi ve antrenman süresi.',
    descriptionEn: 'Shared running distance and workout time.',
    trackers: [
      GroupTemplateTrackerSpec(
        nameTr: 'Koşu Mesafesi',
        nameEn: 'Running Distance',
        metricKey: 'distance',
        metricKind: MetricKind.distance,
        dimensionKey: 'distance',
        unitTr: 'm',
        unitEn: 'm',
        pooledGoalTarget: ExactDecimal.tryParse('50000', maxScale: 0),
      ),
      const GroupTemplateTrackerSpec(
        nameTr: 'Antrenman Süresi',
        nameEn: 'Workout Time',
        metricKey: 'duration',
        metricKind: MetricKind.duration,
        dimensionKey: 'duration',
        unitTr: 's',
        unitEn: 's',
      ),
    ],
  ),
]);

typedef FeedProjection = ({String actor, String type, DateTime timestamp});
typedef ScoreProjection = ({
  String tracker,
  int rank,
  String name,
  String total,
});

class Group {
  final int? remoteMemberCount;
  final List<String> remoteTrackerNames;
  final List<FeedProjection> feed;
  final List<ScoreProjection> scores;
  Group({
    required this.id,
    required this.name,
    this.description = '',
    required this.inviteCode,
    this.remoteMemberCount,
    this.remoteTrackerNames = const [],
    this.feed = const [],
    this.scores = const [],
    List<GroupMember> members = const [],
    List<GroupTracker> trackers = const [],
    List<SharedContribution> contributions = const [],
    List<GroupChallenge> challenges = const [],
    List<GroupEvent> events = const [],
    Set<String> blockedMemberIds = const {},
    List<GroupModerationReport> reports = const [],
  }) : members = List.unmodifiable(members),
       trackers = List.unmodifiable(trackers),
       contributions = List.unmodifiable(contributions),
       challenges = List.unmodifiable(challenges),
       events = List.unmodifiable(events),
       blockedMemberIds = Set<String>.unmodifiable(blockedMemberIds),
       reports = List.unmodifiable(reports);

  final String id;
  final String name;
  final String description;
  final String inviteCode;
  final List<GroupMember> members;
  final List<GroupTracker> trackers;
  final List<SharedContribution> contributions;
  final List<GroupChallenge> challenges;
  final List<GroupEvent> events;
  final Set<String> blockedMemberIds;
  final List<GroupModerationReport> reports;

  GroupMember? get currentUser {
    for (final member in members) {
      if (member.isCurrentUser) return member;
    }
    return null;
  }

  bool get currentUserCanManage {
    final role = currentUser?.role;
    return role == GroupRole.owner || role == GroupRole.admin;
  }

  Group copyWith({
    String? groupId,
    String? name,
    String? description,
    String? inviteCode,
    List<GroupMember>? members,
    List<GroupTracker>? trackers,
    List<SharedContribution>? contributions,
    List<GroupChallenge>? challenges,
    List<GroupEvent>? events,
    Set<String>? blockedMemberIds,
    List<GroupModerationReport>? reports,
  }) => Group(
    id: groupId ?? id,
    name: name ?? this.name,
    description: description ?? this.description,
    inviteCode: inviteCode ?? this.inviteCode,
    remoteMemberCount: remoteMemberCount,
    remoteTrackerNames: remoteTrackerNames,
    feed: feed,
    scores: scores,
    members: members ?? this.members,
    trackers: trackers ?? this.trackers,
    contributions: contributions ?? this.contributions,
    challenges: challenges ?? this.challenges,
    events: events ?? this.events,
    blockedMemberIds: blockedMemberIds ?? this.blockedMemberIds,
    reports: reports ?? this.reports,
  );
}

class LeaderboardRow {
  const LeaderboardRow({
    required this.rank,
    required this.memberId,
    required this.memberName,
    required this.scoreText,
    required this.activeDays,
    required this.edited,
    required this.isCurrentUser,
  });

  final int rank;
  final String memberId;
  final String memberName;
  final String scoreText;
  final int activeDays;
  final bool edited;
  final bool isCurrentUser;
}

ExactDecimal groupPooledTotal(Group group, GroupTracker tracker) {
  if (!tracker.allowsGroupSharing) return ExactDecimal.zero;
  final seenEntries = <String>{};
  var total = ExactDecimal.zero;
  for (final item in group.contributions) {
    if (item.groupTrackerId != tracker.id) continue;
    if (!seenEntries.add(item.entryId)) continue;
    total = total + item.amount;
  }
  return total;
}

List<({String memberId, String memberName, ExactDecimal total})>
groupMemberBreakdown(Group group, GroupTracker tracker) {
  if (!tracker.showMemberBreakdown || !tracker.allowsGroupSharing) {
    return const [];
  }
  final totals = <String, ExactDecimal>{};
  final names = <String, String>{};
  final seen = <String>{};
  for (final item in group.contributions) {
    if (item.groupTrackerId != tracker.id) continue;
    if (group.blockedMemberIds.contains(item.memberId)) continue;
    if (!seen.add('${item.memberId}:${item.entryId}')) continue;
    names[item.memberId] = item.memberName;
    totals.update(
      item.memberId,
      (prev) => prev + item.amount,
      ifAbsent: () => item.amount,
    );
  }
  final list = [
    for (final entry in totals.entries)
      (memberId: entry.key, memberName: names[entry.key]!, total: entry.value),
  ]..sort((a, b) => b.total.compareTo(a.total));
  return list;
}

bool isAnomalousContribution(GroupTracker tracker, SharedContribution item) =>
    tracker.metricKind == MetricKind.duration &&
    item.amount.compareTo(ExactDecimal.fromBigInt(BigInt.from(86400))) > 0;

class ChallengeProgressRow {
  const ChallengeProgressRow({
    required this.memberId,
    required this.memberName,
    required this.total,
    required this.completed,
    required this.hasUnderReview,
    this.rank,
  });

  final String memberId;
  final String memberName;
  final ExactDecimal total;
  final bool completed;
  final bool hasUnderReview;
  final int? rank;
}

/// Evaluates challenge progress from shared contributions without persisting derived state.
List<ChallengeProgressRow> evaluateGroupChallenge(
  Group group,
  GroupChallenge challenge,
) {
  final tracker = group.trackers
      .where((t) => t.id == challenge.groupTrackerId)
      .firstOrNull;
  if (tracker == null || !tracker.allowsGroupSharing) return const [];

  final participants = {
    for (final member in group.members)
      if (!group.blockedMemberIds.contains(member.id) &&
          challenge.participantIds.contains(member.id))
        member.id: member,
  };
  if (participants.isEmpty) return const [];

  final totals = <String, ExactDecimal>{
    for (final id in participants.keys) id: ExactDecimal.zero,
  };
  final underReview = <String, bool>{
    for (final id in participants.keys) id: false,
  };
  final seen = <String>{};

  for (final item in group.contributions) {
    if (item.groupTrackerId != tracker.id) continue;
    if (!participants.containsKey(item.memberId)) continue;
    if (item.occurredAtUtc.isBefore(challenge.startsAtUtc) ||
        item.occurredAtUtc.isAfter(challenge.endsAtUtc)) {
      continue;
    }
    if (challenge.timerOnly && item.source != EntrySource.timer) continue;
    if (!seen.add('${item.memberId}:${item.entryId}')) continue;
    if (isAnomalousContribution(tracker, item)) {
      underReview[item.memberId] = true;
      continue;
    }
    totals[item.memberId] = totals[item.memberId]! + item.amount;
  }

  final rawRows = [
    for (final member in participants.values)
      ChallengeProgressRow(
        memberId: member.id,
        memberName: member.displayName,
        total: totals[member.id]!,
        completed: totals[member.id]!.compareTo(challenge.targetTotal) >= 0,
        hasUnderReview: underReview[member.id] ?? false,
      ),
  ];

  if (!challenge.showRanking) {
    rawRows.sort((a, b) {
      final doneCmp = (b.completed ? 1 : 0).compareTo(a.completed ? 1 : 0);
      if (doneCmp != 0) return doneCmp;
      final nameCmp = a.memberName.compareTo(b.memberName);
      if (nameCmp != 0) return nameCmp;
      return a.memberId.compareTo(b.memberId);
    });
    return rawRows;
  }

  rawRows.sort((a, b) {
    final totalCmp = b.total.compareTo(a.total);
    if (totalCmp != 0) return totalCmp;
    final nameCmp = a.memberName.compareTo(b.memberName);
    if (nameCmp != 0) return nameCmp;
    return a.memberId.compareTo(b.memberId);
  });

  final ranked = <ChallengeProgressRow>[];
  var currentRank = 0;
  ChallengeProgressRow? prev;
  for (final row in rawRows) {
    if (prev == null || prev.total.compareTo(row.total) != 0) {
      currentRank += 1;
    }
    ranked.add(
      ChallengeProgressRow(
        memberId: row.memberId,
        memberName: row.memberName,
        total: row.total,
        completed: row.completed,
        hasUnderReview: row.hasUnderReview,
        rank: currentRank,
      ),
    );
    prev = row;
  }
  return ranked;
}

List<GroupFeedEvent> buildGroupFeedEvents(Group group) {
  final trackerMap = {for (final t in group.trackers) t.id: t};
  final events = <GroupFeedEvent>[];
  for (final tracker in group.trackers) {
    final target = tracker.pooledGoalTarget;
    if (target != null &&
        tracker.allowsGroupSharing &&
        groupPooledTotal(group, tracker).compareTo(target) >= 0) {
      events.add(
        GroupFeedEvent(
          type: GroupFeedEventType.groupGoalCompleted,
          groupTrackerId: tracker.id,
          trackerName: tracker.name,
        ),
      );
    }
  }
  for (final item in group.contributions.reversed) {
    if (group.blockedMemberIds.contains(item.memberId)) continue;
    final tracker = trackerMap[item.groupTrackerId];
    if (tracker == null || !tracker.allowsGroupSharing) continue;
    final filteredReactions = <String, Set<String>>{};
    for (final entry in item.reactions.entries) {
      final actors = {
        for (final actor in entry.value)
          if (!group.blockedMemberIds.contains(actor)) actor,
      };
      if (actors.isNotEmpty) {
        filteredReactions[entry.key] = actors;
      }
    }
    final filteredCheers = [
      for (final c in item.cheers)
        if (!group.blockedMemberIds.contains(c.senderId)) c,
    ];
    events.add(
      GroupFeedEvent(
        type: GroupFeedEventType.entryShared,
        groupTrackerId: tracker.id,
        trackerName: tracker.name,
        contribution: item.copyWith(
          reactions: filteredReactions,
          cheers: filteredCheers,
        ),
      ),
    );
  }
  return events;
}

List<LeaderboardRow> computeLeaderboard(
  Group group,
  GroupTracker tracker,
  LeaderboardCriterion criterion, {
  String decimalSeparator = ',',
  bool timerOnly = false,
}) {
  if (!tracker.competitionEnabled || !tracker.allowsGroupSharing) {
    return const [];
  }

  final eligibleMembers = {
    for (final member in group.members)
      if (member.leaderboardOptIn &&
          !group.blockedMemberIds.contains(member.id))
        member.id: member,
  };

  final byMember = <String, List<SharedContribution>>{};
  final seenEntryIds = <String>{};
  for (final item in group.contributions) {
    if (item.groupTrackerId != tracker.id) continue;
    if (!eligibleMembers.containsKey(item.memberId)) continue;
    if (timerOnly && (item.source != EntrySource.timer || item.edited)) {
      continue;
    }
    if (!seenEntryIds.add('${item.memberId}:${item.entryId}')) continue;
    byMember.putIfAbsent(item.memberId, () => []).add(item);
  }

  final scored = <_ScoredMember>[];
  for (final entry in byMember.entries) {
    final member = eligibleMembers[entry.key]!;
    final items = entry.value;
    final days = <DateTime>{};
    final weekDays = <DateTime, Set<DateTime>>{};
    var total = ExactDecimal.zero;
    var anyEdited = false;

    for (final item in items) {
      total = total + item.amount;
      if (item.edited) anyEdited = true;
      final local = item.occurredAtUtc.toLocal();
      final day = DateTime.utc(local.year, local.month, local.day);
      days.add(day);
      final monday = day.subtract(Duration(days: day.weekday - 1));
      weekDays.putIfAbsent(monday, () => {}).add(day);
    }

    switch (criterion) {
      case LeaderboardCriterion.total:
        final formatted = total.format(decimalSeparator: decimalSeparator);
        final scoreText = tracker.unit.isEmpty
            ? formatted
            : '$formatted ${tracker.unit}';
        scored.add(
          _ScoredMember(
            member: member,
            decimalScore: total,
            intScore: 0,
            scoreText: scoreText,
            activeDays: days.length,
            edited: anyEdited,
          ),
        );
      case LeaderboardCriterion.frequency:
        scored.add(
          _ScoredMember(
            member: member,
            decimalScore: null,
            intScore: days.length,
            scoreText: '${days.length}',
            activeDays: days.length,
            edited: anyEdited,
          ),
        );
      case LeaderboardCriterion.consistency:
        final target = tracker.consistencyTargetDaysPerWeek.clamp(1, 7);
        final totalWeeks = weekDays.length;
        final metWeeks = weekDays.values
            .where((set) => set.length >= target)
            .length;
        final basisPoints = totalWeeks == 0
            ? 0
            : ((metWeeks * 10000) ~/ totalWeeks);
        final pct = totalWeeks == 0
            ? 0
            : ((metWeeks * 100) / totalWeeks).round();
        scored.add(
          _ScoredMember(
            member: member,
            decimalScore: null,
            intScore: basisPoints,
            scoreText: '$pct% ($metWeeks/$totalWeeks)',
            activeDays: days.length,
            edited: anyEdited,
          ),
        );
    }
  }

  scored.sort((a, b) {
    final scoreCmp = _compareScored(a, b);
    if (scoreCmp != 0) return scoreCmp;
    return a.member.id.compareTo(b.member.id);
  });

  final rows = <LeaderboardRow>[];
  var currentRank = 0;
  _ScoredMember? previous;
  for (final item in scored) {
    if (previous == null || _compareScored(previous, item) != 0) {
      currentRank += 1;
    }
    rows.add(
      LeaderboardRow(
        rank: currentRank,
        memberId: item.member.id,
        memberName: item.member.displayName,
        scoreText: item.scoreText,
        activeDays: item.activeDays,
        edited: item.edited,
        isCurrentUser: item.member.isCurrentUser,
      ),
    );
    previous = item;
  }
  return rows;
}

int _compareScored(_ScoredMember a, _ScoredMember b) {
  if (a.decimalScore != null && b.decimalScore != null) {
    return b.decimalScore!.compareTo(a.decimalScore!);
  }
  return b.intScore.compareTo(a.intScore);
}

class _ScoredMember {
  const _ScoredMember({
    required this.member,
    required this.decimalScore,
    required this.intScore,
    required this.scoreText,
    required this.activeDays,
    required this.edited,
  });

  final GroupMember member;
  final ExactDecimal? decimalScore;
  final int intScore;
  final String scoreText;
  final int activeDays;
  final bool edited;
}

class GroupSeasonSummary {
  const GroupSeasonSummary({
    required this.totalEntries,
    required this.activeMemberCount,
    this.mostConsistentMemberName,
    this.recordDayIso,
    this.recordDayCount = 0,
  });

  final int totalEntries;
  final int activeMemberCount;
  final String? mostConsistentMemberName;
  final String? recordDayIso;
  final int recordDayCount;
}

/// Computes a 28-day season summary from allowed non-blocked contributions.
GroupSeasonSummary computeGroupSeasonSummary(
  Group group,
  DateTime nowUtc, {
  int days = 28,
}) {
  final trackerMap = {for (final t in group.trackers) t.id: t};
  final windowEnd = nowUtc.toUtc();
  final windowStart = windowEnd.subtract(Duration(days: days));

  final seen = <String>{};
  final memberDays = <String, Set<String>>{};
  final memberNames = <String, String>{};
  final dayCounts = <String, int>{};
  var totalEntries = 0;

  for (final item in group.contributions) {
    if (group.blockedMemberIds.contains(item.memberId)) continue;
    final tracker = trackerMap[item.groupTrackerId];
    if (tracker == null || !tracker.allowsGroupSharing) continue;
    if (item.occurredAtUtc.isBefore(windowStart) ||
        item.occurredAtUtc.isAfter(windowEnd)) {
      continue;
    }
    if (!seen.add('${item.memberId}:${item.entryId}')) continue;

    totalEntries += 1;
    final utcDay = item.occurredAtUtc.toUtc();
    final dayIso =
        '${utcDay.year.toString().padLeft(4, '0')}-'
        '${utcDay.month.toString().padLeft(2, '0')}-'
        '${utcDay.day.toString().padLeft(2, '0')}';

    memberNames[item.memberId] = item.memberName;
    memberDays.putIfAbsent(item.memberId, () => <String>{}).add(dayIso);
    dayCounts.update(dayIso, (v) => v + 1, ifAbsent: () => 1);
  }

  if (totalEntries == 0) {
    return const GroupSeasonSummary(totalEntries: 0, activeMemberCount: 0);
  }

  String? topMember;
  var topMemberDays = -1;
  for (final entry in memberDays.entries) {
    final name = memberNames[entry.key]!;
    final count = entry.value.length;
    if (count > topMemberDays ||
        (count == topMemberDays &&
            topMember != null &&
            name.compareTo(topMember) < 0)) {
      topMemberDays = count;
      topMember = name;
    }
  }

  String? recordDay;
  var recordCount = 0;
  for (final entry in dayCounts.entries) {
    if (entry.value > recordCount ||
        (entry.value == recordCount &&
            recordDay != null &&
            entry.key.compareTo(recordDay) > 0)) {
      recordCount = entry.value;
      recordDay = entry.key;
    }
  }

  return GroupSeasonSummary(
    totalEntries: totalEntries,
    activeMemberCount: memberDays.length,
    mostConsistentMemberName: topMember,
    recordDayIso: recordDay,
    recordDayCount: recordCount,
  );
}

const _templatePrefix = 'TALLY-TPL-V1:';

/// Encodes only group/tracker definitions (no members, contributions, notes, or invite codes).
String encodeGroupTemplateShareCode(Group group) {
  final payload = {
    'v': 1,
    'name': group.name,
    'description': group.description,
    'trackers': [
      for (final tracker in group.trackers)
        if (tracker.allowsGroupSharing)
          {
            'name': tracker.name,
            'metric_key': tracker.metricKey,
            'kind': tracker.metricKind.name,
            'dimension_key': tracker.dimensionKey,
            'unit': tracker.unit,
            'precision': tracker.precision,
            'competition': tracker.competitionEnabled,
            if (tracker.pooledGoalTarget != null)
              'pooled_goal': tracker.pooledGoalTarget!.toCanonicalString(),
          },
    ],
  };
  final encoded = base64UrlEncode(utf8.encode(jsonEncode(payload)));
  return '$_templatePrefix$encoded';
}

GroupTemplate? decodeGroupTemplateShareCode(String raw) {
  final trimmed = raw.trim();
  if (!trimmed.startsWith(_templatePrefix)) return null;
  final body = trimmed.substring(_templatePrefix.length);
  if (body.isEmpty) return null;
  try {
    final normalized = base64Url.normalize(body);
    final decoded = jsonDecode(utf8.decode(base64Url.decode(normalized)));
    if (decoded is! Map) return null;
    final name = (decoded['name'] as String?)?.trim() ?? '';
    if (name.isEmpty) return null;
    final description = (decoded['description'] as String?)?.trim() ?? '';
    final rawTrackers = decoded['trackers'] as List<dynamic>? ?? const [];
    final specs = <GroupTemplateTrackerSpec>[];
    for (final item in rawTrackers) {
      if (item is! Map) continue;
      final tName = (item['name'] as String?)?.trim() ?? '';
      final kindName = item['kind'] as String?;
      if (tName.isEmpty || kindName == null) continue;
      final kind = MetricKind.values
          .where((k) => k.name == kindName)
          .firstOrNull;
      if (kind == null) continue;
      final unit = (item['unit'] as String?)?.trim() ?? '';
      final goalRaw = item['pooled_goal'] as String?;
      final goal = goalRaw == null
          ? null
          : ExactDecimal.tryParse(goalRaw, maxScale: 2);
      specs.add(
        GroupTemplateTrackerSpec(
          nameTr: tName,
          nameEn: tName,
          metricKey: (item['metric_key'] as String?) ?? kind.name,
          metricKind: kind,
          dimensionKey: (item['dimension_key'] as String?) ?? kind.name,
          unitTr: unit,
          unitEn: unit,
          precision: (item['precision'] as num?)?.toInt() ?? 0,
          competitionEnabled: item['competition'] as bool? ?? false,
          pooledGoalTarget: goal,
        ),
      );
    }
    return GroupTemplate(
      key: 'shared_${name.toLowerCase()}',
      titleTr: name,
      titleEn: name,
      descriptionTr: description,
      descriptionEn: description,
      trackers: specs,
    );
  } catch (_) {
    return null;
  }
}

final _inviteCodePattern = RegExp(r'^[A-Za-z0-9_-]{4,32}$');

/// Remote invite hashes are case sensitive. Local short codes are uppercase.
String? inviteToken(String raw) {
  final text = raw.trim();
  if (_inviteCodePattern.hasMatch(text)) return text;
  final uri = Uri.tryParse(text);
  if (uri == null || uri.hasPort || uri.userInfo.isNotEmpty) return null;
  final parts = uri.pathSegments;
  final custom =
      uri.scheme == 'tally' && uri.host == 'invite' && parts.length == 1;
  final web =
      uri.scheme == 'https' &&
      const {'tallyapp.dev', 'tally.app'}.contains(uri.host) &&
      parts.length == 2 &&
      parts.first == 'invite';
  if (!(custom || web) || !_inviteCodePattern.hasMatch(parts.last)) return null;
  return parts.last;
}

String? parseInviteDeepLink(String raw) => inviteToken(raw)?.toUpperCase();

/// Semantic check ensuring cross-dimension or sensitive metrics are never mapped (PR-016).
bool canMapMetricsForGroupSharing({
  required MetricDefinition personalMetric,
  required bool personalTrackerSensitive,
  required GroupTracker groupTracker,
}) {
  if (personalTrackerSensitive ||
      personalMetric.sensitive ||
      !groupTracker.allowsGroupSharing) {
    return false;
  }
  return personalMetric.kind == groupTracker.metricKind &&
      personalMetric.dimensionKey == groupTracker.dimensionKey;
}

class GroupHighlightItem {
  GroupHighlightItem({
    required this.trackerId,
    required this.trackerName,
    required List<String> winnerNames,
    required this.bestTotalText,
  }) : winnerNames = List.unmodifiable(winnerNames);

  final String trackerId;
  final String trackerName;
  final List<String> winnerNames;
  final String bestTotalText;

  bool get isTie => winnerNames.length > 1;
}

/// Computes period highlights (Screen #14), celebrating equal ties without hidden ordering.
List<GroupHighlightItem> computeGroupHighlights(
  Group group,
  DateTime nowUtc, {
  int lookbackDays = 7,
  String decimalSeparator = ',',
  bool timerOnly = false,
}) {
  final endUtc = nowUtc.toUtc();
  final startUtc = endUtc.subtract(Duration(days: lookbackDays));
  final eligibleMembers = {
    for (final member in group.members)
      if (member.leaderboardOptIn &&
          !group.blockedMemberIds.contains(member.id))
        member.id: member,
  };
  if (eligibleMembers.isEmpty) return const [];

  final highlights = <GroupHighlightItem>[];
  for (final tracker in group.trackers) {
    if (!tracker.competitionEnabled || !tracker.allowsGroupSharing) continue;

    final totals = <String, ExactDecimal>{};
    final seen = <String>{};
    for (final item in group.contributions) {
      if (item.groupTrackerId != tracker.id) continue;
      if (!eligibleMembers.containsKey(item.memberId)) continue;
      if (timerOnly && (item.source != EntrySource.timer || item.edited)) {
        continue;
      }
      if (item.occurredAtUtc.isBefore(startUtc) ||
          item.occurredAtUtc.isAfter(endUtc)) {
        continue;
      }
      if (!seen.add('${item.memberId}:${item.entryId}')) continue;
      totals.update(
        item.memberId,
        (prev) => prev + item.amount,
        ifAbsent: () => item.amount,
      );
    }
    if (totals.isEmpty) continue;

    ExactDecimal? best;
    for (final val in totals.values) {
      if (best == null || val.compareTo(best) > 0) best = val;
    }
    if (best == null || best.isZero) continue;

    final winners = <String>[
      for (final member in group.members)
        if (totals[member.id]?.compareTo(best) == 0) member.displayName,
    ];
    final formatted = best.format(decimalSeparator: decimalSeparator);
    final totalText = tracker.unit.isEmpty
        ? formatted
        : '$formatted ${tracker.unit}';
    highlights.add(
      GroupHighlightItem(
        trackerId: tracker.id,
        trackerName: tracker.name,
        winnerNames: winners,
        bestTotalText: totalText,
      ),
    );
  }
  return List.unmodifiable(highlights);
}
