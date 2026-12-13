class NotificationPreferences {
  const NotificationPreferences({
    this.weeklyDigest = true,
    this.gentleNudges = true,
    this.challengeUpdates = true,
    this.quietStartHour = 22,
    this.quietEndHour = 8,
  });

  final bool weeklyDigest;
  final bool gentleNudges;
  final bool challengeUpdates;
  final int quietStartHour;
  final int quietEndHour;

  /// Evaluates quiet hours, including spans crossing midnight (e.g. 22 -> 08).
  bool isQuietAt(DateTime localTime) {
    final hour = localTime.hour;
    if (quietStartHour == quietEndHour) return false;
    if (quietStartHour < quietEndHour) {
      return hour >= quietStartHour && hour < quietEndHour;
    }
    return hour >= quietStartHour || hour < quietEndHour;
  }

  NotificationPreferences copyWith({
    bool? weeklyDigest,
    bool? gentleNudges,
    bool? challengeUpdates,
    int? quietStartHour,
    int? quietEndHour,
  }) => NotificationPreferences(
    weeklyDigest: weeklyDigest ?? this.weeklyDigest,
    gentleNudges: gentleNudges ?? this.gentleNudges,
    challengeUpdates: challengeUpdates ?? this.challengeUpdates,
    quietStartHour: quietStartHour ?? this.quietStartHour,
    quietEndHour: quietEndHour ?? this.quietEndHour,
  );
}

const _sensitivePushKeys = <String>{
  'amount',
  'value',
  'note',
  'notes',
  'email',
  'weight',
  'sleep',
  'nutrition',
  'body_weight',
};

/// Rejects push notification payloads carrying raw entry values or sensitive keys (PR-025).
bool isSafePushPayload(Map<String, Object?> payload) {
  for (final entry in payload.entries) {
    final key = entry.key.trim().toLowerCase();
    if (_sensitivePushKeys.contains(key)) return false;
    final val = entry.value;
    if (val is String && val.contains('@')) return false;
  }
  return true;
}
