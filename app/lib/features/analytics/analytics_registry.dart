import 'package:flutter_riverpod/flutter_riverpod.dart';

enum TallyAnalyticsEvent {
  trackerCreated,
  entryLogged,
  timerCompleted,
  groupCreated,
  groupJoined,
  challengeCreated,
  shareCardPreviewed,
  exportTriggered,
  syncCompleted,
  supportSubmitted,
}

const _blockedPiiKeys = <String>{
  'email',
  'name',
  'display_name',
  'note',
  'notes',
  'token',
  'secret',
  'password',
  'amount',
  'value',
  'phone',
  'address',
  'user_id',
};

/// Drops blocked PII keys, emails, and oversize/non-primitive properties.
Map<String, Object> sanitizeAnalyticsProperties(Map<String, Object?> raw) {
  final clean = <String, Object>{};
  for (final entry in raw.entries) {
    final key = entry.key.trim();
    if (key.isEmpty || _blockedPiiKeys.contains(key.toLowerCase())) continue;
    final val = entry.value;
    if (val == null) continue;
    if (val is int || val is bool) {
      clean[key] = val;
    } else if (val is String) {
      final trimmed = val.trim();
      if (trimmed.isEmpty || trimmed.contains('@') || trimmed.length > 48) {
        continue;
      }
      clean[key] = trimmed;
    }
  }
  return Map<String, Object>.unmodifiable(clean);
}

class SanitizedAnalyticsEvent {
  const SanitizedAnalyticsEvent({
    required this.event,
    required this.occurredAtUtc,
    required this.properties,
  });

  final TallyAnalyticsEvent event;
  final DateTime occurredAtUtc;
  final Map<String, Object> properties;
}

/// Local ring-buffer recorder that strips PII and suppresses sensitive contexts.
class AnalyticsRecorder {
  AnalyticsRecorder({DateTime Function()? clock, this.maxBufferedEvents = 200})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final int maxBufferedEvents;
  final List<SanitizedAnalyticsEvent> _events = [];

  List<SanitizedAnalyticsEvent> get events => List.unmodifiable(_events);

  void record(
    TallyAnalyticsEvent event, {
    Map<String, Object?> properties = const {},
    bool isSensitiveContext = false,
  }) {
    if (isSensitiveContext) return;
    if (_events.length >= maxBufferedEvents) {
      _events.removeAt(0);
    }
    _events.add(
      SanitizedAnalyticsEvent(
        event: event,
        occurredAtUtc: _clock().toUtc(),
        properties: sanitizeAnalyticsProperties(properties),
      ),
    );
  }
}

final analyticsRecorderProvider = Provider<AnalyticsRecorder>(
  (_) => AnalyticsRecorder(),
);
