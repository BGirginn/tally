enum SyncOperation { upsert, delete }

enum SyncReceiptStatus { applied, conflict, rejected, deferred }

int? _parseInt(Object? raw) {
  if (raw == null) return null;
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  if (raw is String) return int.tryParse(raw);
  return null;
}

Map<String, Object?> _asJsonMap(Object? raw) {
  if (raw is Map<String, Object?>) {
    return Map<String, Object?>.unmodifiable(raw);
  }
  if (raw is Map) {
    return Map<String, Object?>.unmodifiable({
      for (final entry in raw.entries) entry.key.toString(): entry.value,
    });
  }
  return const {};
}

class SyncEntryMutation {
  SyncEntryMutation({
    required this.mutationId,
    required this.entryId,
    required this.operation,
    this.baseRevision = 0,
    List<String> dependsOn = const [],
    Map<String, Object?> record = const {},
  }) : dependsOn = List<String>.unmodifiable(dependsOn),
       record = Map<String, Object?>.unmodifiable(record);

  final String mutationId;
  final String entryId;
  final SyncOperation operation;
  final int baseRevision;
  final List<String> dependsOn;
  final Map<String, Object?> record;

  /// Encodes the mutation to match PostgreSQL `app_private.parse_sync_entry_intent`.
  Map<String, Object?> toRpcJson() => {
    'mutation_id': mutationId,
    'entity_type': 'entry',
    'operation': operation.name,
    'base_revision': baseRevision.toString(),
    'depends_on': dependsOn,
    'record': operation == SyncOperation.delete
        ? <String, Object?>{'id': entryId}
        : <String, Object?>{...record, 'id': entryId},
  };
}

class SyncMutationReceipt {
  const SyncMutationReceipt({
    required this.mutationId,
    required this.status,
    this.revision,
    this.errorCode,
  });

  factory SyncMutationReceipt.fromJson(Map<String, Object?> json) {
    final statusName = (json['status'] as String?) ?? 'rejected';
    final status = SyncReceiptStatus.values.firstWhere(
      (s) => s.name == statusName,
      orElse: () => SyncReceiptStatus.rejected,
    );
    return SyncMutationReceipt(
      mutationId: (json['mutation_id'] as String?) ?? '',
      status: status,
      revision: _parseInt(json['revision']),
      errorCode: (json['error_code'] ?? json['reason']) as String?,
    );
  }

  final String mutationId;
  final SyncReceiptStatus status;
  final int? revision;
  final String? errorCode;
}

class SyncPushResponse {
  SyncPushResponse({
    required List<SyncMutationReceipt> results,
    this.serverTimeUtc,
  }) : results = List<SyncMutationReceipt>.unmodifiable(results);

  factory SyncPushResponse.fromJson(Map<String, Object?> json) {
    final rawResults = json['results'] as List<dynamic>? ?? const [];
    final rawTime = json['server_time'] as String?;
    return SyncPushResponse(
      results: [
        for (final item in rawResults)
          SyncMutationReceipt.fromJson(_asJsonMap(item)),
      ],
      serverTimeUtc: rawTime == null
          ? null
          : DateTime.tryParse(rawTime)?.toUtc(),
    );
  }

  final List<SyncMutationReceipt> results;
  final DateTime? serverTimeUtc;
}

class SyncSnapshotHandle {
  const SyncSnapshotHandle({required this.snapshotId, this.expiresAtUtc});

  factory SyncSnapshotHandle.fromJson(Map<String, Object?> json) {
    final rawExpiry = json['expires_at'] as String?;
    return SyncSnapshotHandle(
      snapshotId: (json['snapshot_id'] as String?) ?? '',
      expiresAtUtc: rawExpiry == null
          ? null
          : DateTime.tryParse(rawExpiry)?.toUtc(),
    );
  }

  final String snapshotId;
  final DateTime? expiresAtUtc;
}

class SyncSnapshotPage {
  SyncSnapshotPage({
    required List<Map<String, Object?>> items,
    required this.hasMore,
    this.nextPageToken,
    this.tailCursor,
  }) : items = List<Map<String, Object?>>.unmodifiable(items);

  factory SyncSnapshotPage.fromJson(Map<String, Object?> json) {
    final rawItems = json['items'] as List<dynamic>? ?? const [];
    return SyncSnapshotPage(
      items: [for (final item in rawItems) _asJsonMap(item)],
      hasMore: json['has_more'] as bool? ?? false,
      nextPageToken: json['next_page_token'] as String?,
      tailCursor: json['tail_cursor'] as String?,
    );
  }

  final List<Map<String, Object?>> items;
  final bool hasMore;
  final String? nextPageToken;
  final String? tailCursor;
}

class SyncChangeItem {
  const SyncChangeItem({
    required this.seq,
    required this.kind,
    this.entityType,
    this.entityId,
    this.revision,
    this.groupId,
    this.epoch,
    this.revoked,
    this.record,
  });

  factory SyncChangeItem.fromJson(Map<String, Object?> json) {
    final rawRecord = json['record'];
    return SyncChangeItem(
      seq: _parseInt(json['seq']) ?? 0,
      kind: (json['kind'] as String?) ?? '',
      entityType: json['entity_type'] as String?,
      entityId: json['entity_id'] as String?,
      revision: _parseInt(json['revision']),
      groupId: json['group_id'] as String?,
      epoch: _parseInt(json['epoch']),
      revoked: json['revoked'] as bool?,
      record: rawRecord == null ? null : _asJsonMap(rawRecord),
    );
  }

  final int seq;
  final String kind;
  final String? entityType;
  final String? entityId;
  final int? revision;
  final String? groupId;
  final int? epoch;
  final bool? revoked;
  final Map<String, Object?>? record;
}

class SyncPullPage {
  SyncPullPage({
    required List<SyncChangeItem> changes,
    required this.hasMore,
    required this.nextCursor,
  }) : changes = List<SyncChangeItem>.unmodifiable(changes);

  factory SyncPullPage.fromJson(Map<String, Object?> json) {
    final rawChanges = json['changes'] as List<dynamic>? ?? const [];
    return SyncPullPage(
      changes: [
        for (final item in rawChanges)
          SyncChangeItem.fromJson(_asJsonMap(item)),
      ],
      hasMore: json['has_more'] as bool? ?? false,
      nextCursor: (json['next_cursor'] as String?) ?? '',
    );
  }

  final List<SyncChangeItem> changes;
  final bool hasMore;
  final String nextCursor;
}

sealed class SyncFailure implements Exception {
  const SyncFailure(this.message);
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

final class SyncTransientFailure extends SyncFailure {
  const SyncTransientFailure(super.message, {this.retryAfter});
  final Duration? retryAfter;
}

final class SyncCursorExpiredFailure extends SyncFailure {
  const SyncCursorExpiredFailure(super.message);
}

final class SyncAuthFailure extends SyncFailure {
  const SyncAuthFailure(super.message);
}

final class SyncPayloadFailure extends SyncFailure {
  const SyncPayloadFailure(super.message);
}

class SyncRetryPolicy {
  const SyncRetryPolicy({
    this.maxAttempts = 5,
    this.baseDelay = const Duration(milliseconds: 500),
    this.maxDelay = const Duration(seconds: 30),
  });

  final int maxAttempts;
  final Duration baseDelay;
  final Duration maxDelay;

  Duration delayForAttempt(int attempt, {double jitterFraction = 0.0}) {
    final exp = (attempt < 1 ? 0 : attempt - 1).clamp(0, 20);
    final rawMs = baseDelay.inMilliseconds * (1 << exp);
    final cappedMs = rawMs > maxDelay.inMilliseconds
        ? maxDelay.inMilliseconds
        : rawMs;
    final jitter = jitterFraction.clamp(0.0, 1.0);
    final withJitter = (cappedMs + (cappedMs * 0.25 * jitter)).round();
    final bounded = withJitter > maxDelay.inMilliseconds
        ? maxDelay.inMilliseconds
        : withJitter;
    return Duration(milliseconds: bounded);
  }
}

class SyncConflictRecord {
  const SyncConflictRecord({
    required this.mutationId,
    required this.entryId,
    required this.detectedAtUtc,
    this.reason,
  });

  final String mutationId;
  final String entryId;
  final DateTime detectedAtUtc;
  final String? reason;
}

class SyncCycleSummary {
  SyncCycleSummary({
    required this.pushedApplied,
    required this.pushedConflicts,
    required this.pushedRejected,
    required this.pushedDeferred,
    required this.pulledChanges,
    required this.snapshotItemsApplied,
    required this.snapshotResetTriggered,
    Set<String> purgedGroupIds = const {},
  }) : purgedGroupIds = Set<String>.unmodifiable(purgedGroupIds);

  final int pushedApplied;
  final int pushedConflicts;
  final int pushedRejected;
  final int pushedDeferred;
  final int pulledChanges;
  final int snapshotItemsApplied;
  final bool snapshotResetTriggered;
  final Set<String> purgedGroupIds;
}
