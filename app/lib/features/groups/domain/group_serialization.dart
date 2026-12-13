import 'dart:convert';

import '../../tracking/domain/metric_catalog.dart';
import 'group_models.dart';

/// Encodes all cached groups and social state into versioned JSON for local storage.
String encodeGroupsState(List<Group> groups) => jsonEncode({
  'v': 1,
  'groups': [for (final g in groups) _encodeGroup(g)],
});

/// Restores locally persisted group state safely, returning empty on corrupt input.
List<Group> decodeGroupsState(
  String raw, {
  String? userId,
  String? profileName,
}) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return const [];
  try {
    final decoded = jsonDecode(trimmed);
    if (decoded is! Map<String, dynamic>) return const [];
    final rawGroups = decoded['groups'];
    if (rawGroups is! List) return const [];
    if (userId != null) {
      for (final group in rawGroups) {
        final members = group['members'] as List;
        for (final m in members) {
          if (m['isCurrentUser'] == true) {
            m['id'] = userId;
            if (profileName != null) m['displayName'] = profileName;
          }
        }
        void rebind(Object? item) {
          if (item is Map) {
            for (final key in ['memberId', 'senderId', 'targetMemberId']) {
              if (item[key] == 'me') item[key] = userId;
            }
            if (profileName != null) {
              if (item['memberId'] == userId) item['memberName'] = profileName;
              if (item['senderId'] == userId) item['senderName'] = profileName;
            }
            for (final value in item.values) {
              rebind(value);
            }
          } else if (item is List) {
            for (var i = 0; i < item.length; i++) {
              if (item[i] == 'me') item[i] = userId;
              rebind(item[i]);
            }
          }
        }

        rebind(group);
      }
    }
    return [
      for (final item in rawGroups)
        if (item is Map) _decodeGroup(_stringKeyMap(item)),
    ];
  } catch (_) {
    return const [];
  }
}

Map<String, Object?> _encodeGroup(Group group) => {
  'id': group.id,
  'name': group.name,
  'description': group.description,
  'inviteCode': group.inviteCode,
  'members': [for (final m in group.members) _encodeMember(m)],
  'trackers': [for (final t in group.trackers) _encodeTracker(t)],
  'contributions': [
    for (final c in group.contributions) _encodeContribution(c),
  ],
  'challenges': [for (final ch in group.challenges) _encodeChallenge(ch)],
  'events': [for (final ev in group.events) _encodeEvent(ev)],
  'blockedMemberIds': group.blockedMemberIds.toList(),
  'reports': [for (final r in group.reports) _encodeReport(r)],
};

Group _decodeGroup(Map<String, dynamic> map) => Group(
  id: map['id'] as String,
  name: map['name'] as String,
  description: map['description'] as String? ?? '',
  inviteCode: map['inviteCode'] as String,
  members: [
    for (final item in (map['members'] as List<dynamic>? ?? const []))
      if (item is Map) _decodeMember(_stringKeyMap(item)),
  ],
  trackers: [
    for (final item in (map['trackers'] as List<dynamic>? ?? const []))
      if (item is Map) _decodeTracker(_stringKeyMap(item)),
  ],
  contributions: [
    for (final item in (map['contributions'] as List<dynamic>? ?? const []))
      if (item is Map) _decodeContribution(_stringKeyMap(item)),
  ],
  challenges: [
    for (final item in (map['challenges'] as List<dynamic>? ?? const []))
      if (item is Map) _decodeChallenge(_stringKeyMap(item)),
  ],
  events: [
    for (final item in (map['events'] as List<dynamic>? ?? const []))
      if (item is Map) _decodeEvent(_stringKeyMap(item)),
  ],
  blockedMemberIds: {
    for (final id in (map['blockedMemberIds'] as List<dynamic>? ?? const []))
      id.toString(),
  },
  reports: [
    for (final item in (map['reports'] as List<dynamic>? ?? const []))
      if (item is Map) _decodeReport(_stringKeyMap(item)),
  ],
);

Map<String, Object?> _encodeMember(GroupMember m) => {
  'id': m.id,
  'displayName': m.displayName,
  'role': m.role.name,
  'leaderboardOptIn': m.leaderboardOptIn,
  'isCurrentUser': m.isCurrentUser,
  'nudgeOptOut': m.nudgeOptOut,
  'lastNudgedAtUtc': ?m.lastNudgedAtUtc?.toUtc().toIso8601String(),
};

GroupMember _decodeMember(Map<String, dynamic> map) => GroupMember(
  id: map['id'] as String,
  displayName: map['displayName'] as String,
  role: GroupRole.values.byName(map['role'] as String),
  leaderboardOptIn: map['leaderboardOptIn'] as bool? ?? true,
  isCurrentUser: map['isCurrentUser'] as bool? ?? false,
  nudgeOptOut: map['nudgeOptOut'] as bool? ?? false,
  lastNudgedAtUtc: map['lastNudgedAtUtc'] == null
      ? null
      : DateTime.parse(map['lastNudgedAtUtc'] as String),
);

Map<String, Object?> _encodeTracker(GroupTracker t) => {
  'id': t.id,
  'groupId': t.groupId,
  'name': t.name,
  'metricKey': t.metricKey,
  'metricKind': t.metricKind.name,
  'dimensionKey': t.dimensionKey,
  'unit': t.unit,
  'precision': t.precision,
  'competitionEnabled': t.competitionEnabled,
  'showMemberBreakdown': t.showMemberBreakdown,
  'consistencyTargetDaysPerWeek': t.consistencyTargetDaysPerWeek,
  'joinedByCurrentUser': t.joinedByCurrentUser,
  'pooledGoalTarget': ?t.pooledGoalTarget?.toCanonicalString(),
};

GroupTracker _decodeTracker(Map<String, dynamic> map) => GroupTracker(
  id: map['id'] as String,
  groupId: map['groupId'] as String,
  name: map['name'] as String,
  metricKey: map['metricKey'] as String,
  metricKind:
      MetricKind.tryParse(map['metricKind'] as String? ?? '') ??
      MetricKind.number,
  dimensionKey: map['dimensionKey'] as String? ?? 'custom',
  unit: map['unit'] as String? ?? '',
  precision: (map['precision'] as num?)?.toInt() ?? 0,
  competitionEnabled: map['competitionEnabled'] as bool? ?? false,
  showMemberBreakdown: map['showMemberBreakdown'] as bool? ?? false,
  consistencyTargetDaysPerWeek:
      (map['consistencyTargetDaysPerWeek'] as num?)?.toInt() ?? 3,
  joinedByCurrentUser: map['joinedByCurrentUser'] as bool? ?? true,
  pooledGoalTarget: map['pooledGoalTarget'] == null
      ? null
      : ExactDecimal.tryParse(map['pooledGoalTarget'] as String, maxScale: 9),
);

Map<String, Object?> _encodeContribution(SharedContribution c) => {
  'id': c.id,
  'groupId': c.groupId,
  'groupTrackerId': c.groupTrackerId,
  'memberId': c.memberId,
  'memberName': c.memberName,
  'entryId': c.entryId,
  'amount': c.amount.toCanonicalString(),
  'occurredAtUtc': c.occurredAtUtc.toUtc().toIso8601String(),
  'source': c.source.dbName,
  'edited': c.edited,
  'reactions': {
    for (final entry in c.reactions.entries) entry.key: entry.value.toList(),
  },
  'cheers': [for (final item in c.cheers) _encodeCheer(item)],
};

SharedContribution _decodeContribution(Map<String, dynamic> map) {
  final rawReactions = map['reactions'] as Map<String, dynamic>? ?? const {};
  return SharedContribution(
    id: map['id'] as String,
    groupId: map['groupId'] as String,
    groupTrackerId: map['groupTrackerId'] as String,
    memberId: map['memberId'] as String,
    memberName: map['memberName'] as String,
    entryId: map['entryId'] as String,
    amount: ExactDecimal.tryParse(map['amount'] as String, maxScale: 9)!,
    occurredAtUtc: DateTime.parse(map['occurredAtUtc'] as String),
    source:
        EntrySource.tryParse(map['source'] as String? ?? '') ??
        EntrySource.manual,
    edited: map['edited'] as bool? ?? false,
    reactions: {
      for (final entry in rawReactions.entries)
        entry.key: {
          for (final actor in (entry.value as List<dynamic>? ?? const []))
            actor.toString(),
        },
    },
    cheers: [
      for (final item in (map['cheers'] as List<dynamic>? ?? const []))
        if (item is Map) _decodeCheer(_stringKeyMap(item)),
    ],
  );
}

Map<String, Object?> _encodeCheer(GroupCheerItem item) => {
  'id': item.id,
  'senderId': item.senderId,
  'senderName': item.senderName,
  'cheer': item.cheer.name,
  'createdAtUtc': item.createdAtUtc.toUtc().toIso8601String(),
};

GroupCheerItem _decodeCheer(Map<String, dynamic> map) => GroupCheerItem(
  id: map['id'] as String,
  senderId: map['senderId'] as String,
  senderName: map['senderName'] as String,
  cheer: GroupQuickCheer.values.byName(map['cheer'] as String),
  createdAtUtc: DateTime.parse(map['createdAtUtc'] as String),
);

Map<String, Object?> _encodeChallenge(GroupChallenge ch) => {
  'id': ch.id,
  'groupId': ch.groupId,
  'groupTrackerId': ch.groupTrackerId,
  'title': ch.title,
  'targetTotal': ch.targetTotal.toCanonicalString(),
  'startsAtUtc': ch.startsAtUtc.toUtc().toIso8601String(),
  'endsAtUtc': ch.endsAtUtc.toUtc().toIso8601String(),
  'timerOnly': ch.timerOnly,
  'showRanking': ch.showRanking,
  'participantIds': ch.participantIds.toList(),
};

GroupChallenge _decodeChallenge(Map<String, dynamic> map) => GroupChallenge(
  id: map['id'] as String,
  groupId: map['groupId'] as String,
  groupTrackerId: map['groupTrackerId'] as String,
  title: map['title'] as String,
  targetTotal: ExactDecimal.tryParse(
    map['targetTotal'] as String,
    maxScale: 9,
  )!,
  startsAtUtc: DateTime.parse(map['startsAtUtc'] as String),
  endsAtUtc: DateTime.parse(map['endsAtUtc'] as String),
  timerOnly: map['timerOnly'] as bool? ?? false,
  showRanking: map['showRanking'] as bool? ?? false,
  participantIds: {
    for (final id in (map['participantIds'] as List<dynamic>? ?? const []))
      id.toString(),
  },
);

Map<String, Object?> _encodeEvent(GroupEvent ev) => {
  'id': ev.id,
  'groupId': ev.groupId,
  'title': ev.title,
  'description': ev.description,
  'startsAtUtc': ev.startsAtUtc.toUtc().toIso8601String(),
  'endsAtUtc': ev.endsAtUtc.toUtc().toIso8601String(),
  'rsvpMemberIds': ev.rsvpMemberIds.toList(),
  'cancelled': ev.cancelled,
};

GroupEvent _decodeEvent(Map<String, dynamic> map) => GroupEvent(
  id: map['id'] as String,
  groupId: map['groupId'] as String,
  title: map['title'] as String,
  description: map['description'] as String? ?? '',
  startsAtUtc: DateTime.parse(map['startsAtUtc'] as String),
  endsAtUtc: DateTime.parse(map['endsAtUtc'] as String),
  rsvpMemberIds: {
    for (final id in (map['rsvpMemberIds'] as List<dynamic>? ?? const []))
      id.toString(),
  },
  cancelled: map['cancelled'] as bool? ?? false,
);

Map<String, Object?> _encodeReport(GroupModerationReport r) => {
  'id': r.id,
  'groupId': r.groupId,
  'targetMemberId': r.targetMemberId,
  'contributionId': ?r.contributionId,
  'reason': r.reason.name,
  'createdAtUtc': r.createdAtUtc.toUtc().toIso8601String(),
};

GroupModerationReport _decodeReport(Map<String, dynamic> map) =>
    GroupModerationReport(
      id: map['id'] as String,
      groupId: map['groupId'] as String,
      targetMemberId: map['targetMemberId'] as String,
      contributionId: map['contributionId'] as String?,
      reason: GroupReportReason.values.byName(map['reason'] as String),
      createdAtUtc: DateTime.parse(map['createdAtUtc'] as String),
    );

Map<String, dynamic> _stringKeyMap(Map<dynamic, dynamic> raw) => {
  for (final entry in raw.entries) entry.key.toString(): entry.value,
};
