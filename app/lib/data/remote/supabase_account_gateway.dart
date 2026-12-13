import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/failures.dart';
import '../../features/sync/domain/remote_config.dart';

final accountGatewayProvider = Provider<AccountMutationsGateway?>((_) => null);

abstract interface class AccountMutationsGateway {
  Future<String> upsertTracker({
    String? trackerId,
    required String name,
    String privacyClass = 'normal',
    bool archived = false,
    String? templateId,
    int? templateRevision,
  });

  Future<int> upsertGoal({
    String? goalId,
    required String trackerId,
    required String metricId,
    required int metricRevision,
    required String aggregation,
    required String comparator,
    required num target,
    num? targetMax,
    String period = 'day',
    bool repeats = true,
    required DateTime startsOn,
    DateTime? stopsOn,
    String tz = 'UTC',
    int weekStart = 1,
  });

  Future<String> setEntryShare({
    required String entryId,
    required String targetTrackerId,
    required int expectedEpoch,
    required List<String> mappingIds,
  });

  Future<void> revokeEntryShare(String shareId);

  Future<DateTime> requestAccountDeletion({String? reason});

  Future<Map<String, Object?>> upsertProfile({
    required String displayName,
    String tz = 'Europe/Istanbul',
    String unitSystem = 'metric',
    int weekStart = 1,
    String locale = 'tr',
    String? avatarPath,
  });

  Future<void> recordConsent({
    required String consentKey,
    required String policyVersion,
    required bool granted,
  });

  Future<void> upsertNotificationPreferences({
    required bool weeklyDigest,
    required bool gentleNudges,
    required bool challengeUpdates,
    int quietStartHour = 22,
    int quietEndHour = 8,
  });

  Future<AppRemoteConfig> fetchConfig({
    required String platform,
    String channel = 'prod',
  });
}

final class SupabaseAccountGateway implements AccountMutationsGateway {
  SupabaseAccountGateway(this._client);

  final SupabaseClient _client;

  @override
  Future<String> upsertTracker({
    String? trackerId,
    required String name,
    String privacyClass = 'normal',
    bool archived = false,
    String? templateId,
    int? templateRevision,
  }) => _rpc<String>('tracker_upsert_v1', {
    'p_tracker_id': trackerId,
    'p_name': name,
    'p_privacy_class': privacyClass,
    'p_archived': archived,
    'p_template_id': templateId,
    'p_template_revision': templateRevision,
  }, (raw) => raw.toString());

  @override
  Future<int> upsertGoal({
    String? goalId,
    required String trackerId,
    required String metricId,
    required int metricRevision,
    required String aggregation,
    required String comparator,
    required num target,
    num? targetMax,
    String period = 'day',
    bool repeats = true,
    required DateTime startsOn,
    DateTime? stopsOn,
    String tz = 'UTC',
    int weekStart = 1,
  }) => _rpc<int>('goal_upsert_v1', {
    'p_goal_id': goalId,
    'p_tracker_id': trackerId,
    'p_metric_id': metricId,
    'p_metric_revision': metricRevision,
    'p_aggregation': aggregation,
    'p_comparator': comparator,
    'p_target': target,
    'p_target_max': targetMax,
    'p_period': period,
    'p_repeats': repeats,
    'p_starts_on': startsOn.toIso8601String().substring(0, 10),
    'p_stops_on': stopsOn?.toIso8601String().substring(0, 10),
    'p_tz': tz,
    'p_week_start': weekStart,
  }, (raw) => (raw as num).toInt());

  @override
  Future<String> setEntryShare({
    required String entryId,
    required String targetTrackerId,
    required int expectedEpoch,
    required List<String> mappingIds,
  }) => _rpc<String>('entry_share_set_v1', {
    'p_entry_id': entryId,
    'p_target_tracker_id': targetTrackerId,
    'p_expected_epoch': expectedEpoch,
    'p_mapping_ids': mappingIds,
  }, (raw) => raw.toString());

  @override
  Future<void> revokeEntryShare(String shareId) =>
      _rpc<void>('entry_share_revoke_v1', {'p_share_id': shareId}, (_) {});

  @override
  Future<DateTime> requestAccountDeletion({String? reason}) => _rpc<DateTime>(
    'account_request_deletion_v1',
    {'p_reason': reason},
    (raw) {
      final map = raw as Map;
      return DateTime.parse(map['requested_at'] as String);
    },
  );

  @override
  Future<Map<String, Object?>> upsertProfile({
    required String displayName,
    String tz = 'Europe/Istanbul',
    String unitSystem = 'metric',
    int weekStart = 1,
    String locale = 'tr',
    String? avatarPath,
  }) => _rpc<Map<String, Object?>>(
    'profile_upsert_v1',
    {
      'p_display_name': displayName,
      'p_tz': tz,
      'p_unit_system': unitSystem,
      'p_week_start': weekStart,
      'p_locale': locale,
      'p_avatar_path': avatarPath,
    },
    (raw) => {for (final e in (raw as Map).entries) e.key.toString(): e.value},
  );

  @override
  Future<void> recordConsent({
    required String consentKey,
    required String policyVersion,
    required bool granted,
  }) => _rpc<void>('consent_record_v1', {
    'p_consent_key': consentKey,
    'p_policy_version': policyVersion,
    'p_granted': granted,
  }, (_) {});

  @override
  Future<void> upsertNotificationPreferences({
    required bool weeklyDigest,
    required bool gentleNudges,
    required bool challengeUpdates,
    int quietStartHour = 22,
    int quietEndHour = 8,
  }) => _rpc<void>('notification_preferences_upsert_v1', {
    'p_weekly_digest': weeklyDigest,
    'p_gentle_nudges': gentleNudges,
    'p_challenge_updates': challengeUpdates,
    'p_quiet_start': quietStartHour,
    'p_quiet_end': quietEndHour,
  }, (_) {});

  @override
  Future<AppRemoteConfig> fetchConfig({
    required String platform,
    String channel = 'prod',
  }) => _rpc<AppRemoteConfig>(
    'app_config_get_v1',
    {'p_platform': platform, 'p_channel': channel},
    (raw) => AppRemoteConfig.fromJson({
      for (final e in (raw as Map).entries) e.key.toString(): e.value,
    }),
  );

  Future<T> _rpc<T>(
    String fnName,
    Map<String, Object?> params,
    T Function(dynamic raw) decode,
  ) async {
    try {
      final raw = await _client.schema('tally_api').rpc(fnName, params: params);
      return decode(raw);
    } on PostgrestException catch (error) {
      final code = error.code ?? '';
      if (code == '42501') {
        throw AuthorizationFailure(error.message, code: code);
      }
      if (code == '22023' || code == '23514' || code == '23505') {
        throw ValidationFailure(error.message, code: code);
      }
      throw NetworkFailure(error.message, code: code.isEmpty ? null : code);
    } catch (error) {
      throw NetworkFailure('Account RPC "$fnName" failed: $error');
    }
  }
}
