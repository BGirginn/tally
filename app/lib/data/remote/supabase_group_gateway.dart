import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/groups/domain/group_models.dart';

abstract interface class GroupGateway {
  Future<Map<String, Object?>> createGroup({
    required String name,
    String tz = 'Europe/Istanbul',
    int weekStart = 1,
  });

  Future<String> createInvite({
    required String groupId,
    required String rawToken,
    int maxUses = 10,
    int ttlHours = 72,
  });

  Future<Map<String, Object?>> previewInvite(String rawToken);

  Future<String> joinByInviteToken(String rawToken);

  Future<void> leaveGroup(String groupId);

  Future<List<Map<String, Object?>>> listGroups();

  Future<List<Map<String, Object?>>> fetchGroupFeed(
    String groupId, {
    int limit = 50,
  });

  Future<List<Map<String, Object?>>> fetchLeaderboard({
    required String groupId,
    required String trackerId,
    DateTime? since,
    DateTime? until,
  });

  Future<void> sendNudge({
    required String groupId,
    required String targetUserId,
  });

  Future<bool> toggleReaction({required String eventId, required String emoji});

  Future<String> sendQuickCheer({
    required String eventId,
    required GroupQuickCheer cheer,
  });

  Future<String> createChallenge({
    required String groupId,
    required String trackerId,
    required String title,
    required num targetTotal,
    required DateTime startsAtUtc,
    required DateTime endsAtUtc,
    bool timerOnly = false,
    bool showRanking = false,
  });

  Future<bool> toggleChallengeJoin(String challengeId);

  Future<void> setMemberBlocked({
    required String peerId,
    required bool blocked,
  });

  Future<String> submitReport({
    required String targetType,
    required String targetId,
    required GroupReportReason reason,
    required String operationId,
  });

  Future<void> transferOwnership({
    required String groupId,
    required String recipientUserId,
  });

  Future<void> updateMemberRole({
    required String groupId,
    required String targetUserId,
    required GroupRole newRole,
  });

  Future<String> createEvent({
    required String groupId,
    required String title,
    String description = '',
    required DateTime startsAtUtc,
    required DateTime endsAtUtc,
  });

  Future<bool> setEventRsvp({required String eventId, required bool attending});

  Future<void> cancelEvent(String eventId);
}

abstract interface class GroupCreationGateway {
  Future<Map<String, Object?>> createOnce(String operationId, String name);
}

final class SupabaseGroupGateway implements GroupGateway, GroupCreationGateway {
  @override
  Future<Map<String, Object?>> createOnce(
    String operationId,
    String name,
  ) async {
    final result = await _client
        .schema('tally_api')
        .rpc(
          'group_create_once_v1',
          params: {'p_operation_id': operationId, 'p_name': name},
        );
    return Map<String, Object?>.from(result as Map);
  }

  SupabaseGroupGateway(this._client);

  final SupabaseClient _client;

  static String _sha256ByteaHex(String rawToken) =>
      '\\x${sha256.convert(utf8.encode(rawToken.trim()))}';

  @override
  Future<Map<String, Object?>> createGroup({
    required String name,
    String tz = 'Europe/Istanbul',
    int weekStart = 1,
  }) async {
    final result = await _client
        .schema('tally_api')
        .rpc(
          'group_create_v1',
          params: {'p_name': name, 'p_tz': tz, 'p_week_start': weekStart},
        );
    return {for (final e in (result as Map).entries) e.key.toString(): e.value};
  }

  @override
  Future<String> createInvite({
    required String groupId,
    required String rawToken,
    int maxUses = 10,
    int ttlHours = 72,
  }) async {
    final result = await _client
        .schema('tally_api')
        .rpc(
          'group_invite_create_v1',
          params: {
            'p_group_id': groupId,
            'p_token_hash': _sha256ByteaHex(rawToken),
            'p_max_uses': maxUses,
            'p_ttl_hours': ttlHours,
          },
        );
    return result.toString();
  }

  @override
  Future<Map<String, Object?>> previewInvite(String rawToken) async {
    final result = await _client
        .schema('tally_api')
        .rpc(
          'group_invite_preview_v1',
          params: {'p_token_hash': _sha256ByteaHex(rawToken)},
        );
    return {for (final e in (result as Map).entries) e.key.toString(): e.value};
  }

  @override
  Future<String> joinByInviteToken(String rawToken) async {
    final result = await _client
        .schema('tally_api')
        .rpc(
          'group_join_by_token_hash_v1',
          params: {'p_token_hash': _sha256ByteaHex(rawToken)},
        );
    return result.toString();
  }

  @override
  Future<void> leaveGroup(String groupId) => _client
      .schema('tally_api')
      .rpc('group_leave_v1', params: {'p_group_id': groupId});

  Future<String> profileName(String userId) async {
    final profile = await _client
        .schema('tally_api')
        .rpc('my_group_profile_v1');
    if (profile['id'] != userId) throw StateError('Session changed');
    return profile['display_name'] as String;
  }

  @override
  Future<List<Map<String, Object?>>> listGroups() async {
    final result = await _client.schema('tally_api').rpc('group_list_v1');
    return [
      for (final item in (result as List<dynamic>? ?? const []))
        {for (final e in (item as Map).entries) e.key.toString(): e.value},
    ];
  }

  @override
  Future<List<Map<String, Object?>>> fetchGroupFeed(
    String groupId, {
    int limit = 50,
  }) async {
    final result = await _client
        .schema('tally_api')
        .rpc(
          'group_feed_v1',
          params: {'p_group_id': groupId, 'p_limit': limit},
        );
    return [
      for (final item in (result as List<dynamic>? ?? const []))
        {for (final e in (item as Map).entries) e.key.toString(): e.value},
    ];
  }

  @override
  Future<List<Map<String, Object?>>> fetchLeaderboard({
    required String groupId,
    required String trackerId,
    DateTime? since,
    DateTime? until,
  }) async {
    final result = await _client
        .schema('tally_api')
        .rpc(
          'group_leaderboard_v1',
          params: {
            'p_group_id': groupId,
            'p_tracker_id': trackerId,
            'p_since': since?.toIso8601String().substring(0, 10),
            'p_until': until?.toIso8601String().substring(0, 10),
          },
        );
    return [
      for (final item in (result as List<dynamic>? ?? const []))
        {for (final e in (item as Map).entries) e.key.toString(): e.value},
    ];
  }

  @override
  Future<void> sendNudge({
    required String groupId,
    required String targetUserId,
  }) => _client
      .schema('tally_api')
      .rpc(
        'group_nudge_v1',
        params: {'p_group_id': groupId, 'p_target_user_id': targetUserId},
      );

  @override
  Future<bool> toggleReaction({
    required String eventId,
    required String emoji,
  }) async {
    final result = await _client
        .schema('tally_api')
        .rpc(
          'group_toggle_reaction_v1',
          params: {'target_event_id': eventId, 'selected_emoji': emoji},
        );
    return result as bool;
  }

  @override
  Future<String> sendQuickCheer({
    required String eventId,
    required GroupQuickCheer cheer,
  }) async {
    final cheerKey = switch (cheer) {
      GroupQuickCheer.greatGoing => 'great_going',
      GroupQuickCheer.studyTogether => 'study_together',
      GroupQuickCheer.keepItUp => 'keep_it_up',
    };
    final result = await _client
        .schema('tally_api')
        .rpc(
          'group_send_cheer_v1',
          params: {'target_event_id': eventId, 'selected_cheer': cheerKey},
        );
    return result.toString();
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
    final result = await _client
        .schema('tally_api')
        .rpc(
          'group_create_challenge_v1',
          params: {
            'target_group_id': groupId,
            'target_tracker_id': trackerId,
            'challenge_title': title,
            'target_amount': targetTotal,
            'starts_at': startsAtUtc.toUtc().toIso8601String(),
            'ends_at': endsAtUtc.toUtc().toIso8601String(),
            'only_timer': timerOnly,
            'enable_ranking': showRanking,
          },
        );
    return result.toString();
  }

  @override
  Future<bool> toggleChallengeJoin(String challengeId) async {
    final result = await _client
        .schema('tally_api')
        .rpc(
          'group_toggle_challenge_join_v1',
          params: {'target_challenge_id': challengeId},
        );
    return result as bool;
  }

  @override
  Future<void> setMemberBlocked({
    required String peerId,
    required bool blocked,
  }) => _client
      .schema('tally_api')
      .rpc(
        'group_block_member_v1',
        params: {'peer_id': peerId, 'enabled': blocked},
      );

  @override
  Future<String> submitReport({
    required String targetType,
    required String targetId,
    required GroupReportReason reason,
    required String operationId,
  }) async {
    final reasonKey = switch (reason) {
      GroupReportReason.spam => 'spam',
      GroupReportReason.suspiciousEntry => 'inappropriate',
      GroupReportReason.harassment => 'harassment',
    };
    final result = await _client
        .schema('tally_api')
        .rpc(
          'group_submit_report_v1',
          params: {
            'target_type': targetType,
            'target_id': targetId,
            'reason': reasonKey,
            'operation_id': operationId,
          },
        );
    return result.toString();
  }

  @override
  Future<void> transferOwnership({
    required String groupId,
    required String recipientUserId,
  }) => _client
      .schema('tally_api')
      .rpc(
        'group_transfer_ownership_v1',
        params: {
          'target_group_id': groupId,
          'recipient_user_id': recipientUserId,
        },
      );

  @override
  Future<void> updateMemberRole({
    required String groupId,
    required String targetUserId,
    required GroupRole newRole,
  }) {
    if (newRole == GroupRole.owner) {
      throw ArgumentError('Use transferOwnership to assign owner role.');
    }
    return _client
        .schema('tally_api')
        .rpc(
          'group_update_member_role_v1',
          params: {
            'target_group_id': groupId,
            'target_user_id': targetUserId,
            'new_role': newRole.name,
          },
        );
  }

  @override
  Future<String> createEvent({
    required String groupId,
    required String title,
    String description = '',
    required DateTime startsAtUtc,
    required DateTime endsAtUtc,
  }) async {
    final result = await _client
        .schema('tally_api')
        .rpc(
          'group_create_event_v1',
          params: {
            'p_group_id': groupId,
            'p_title': title,
            'p_description': description,
            'p_starts_at': startsAtUtc.toUtc().toIso8601String(),
            'p_ends_at': endsAtUtc.toUtc().toIso8601String(),
          },
        );
    return result.toString();
  }

  @override
  Future<bool> setEventRsvp({
    required String eventId,
    required bool attending,
  }) async {
    final result = await _client
        .schema('tally_api')
        .rpc(
          'group_set_rsvp_v1',
          params: {'p_event_id': eventId, 'p_attending': attending},
        );
    return result as bool;
  }

  @override
  Future<void> cancelEvent(String eventId) => _client
      .schema('tally_api')
      .rpc('group_cancel_event_v1', params: {'p_event_id': eventId});
}
