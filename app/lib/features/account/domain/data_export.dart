import 'dart:convert';

import '../../groups/domain/group_models.dart';
import '../../tracking/domain/metric_catalog.dart';
import '../../tracking/domain/tracking_models.dart';

/// Exports only the current user's own trackers, entries, and group membership summaries.
String exportTrackingDataToJson({
  required List<Tracker> trackers,
  required Map<int, List<TrackingEntry>> entriesByTracker,
  required List<Group> groups,
  required DateTime exportedAtUtc,
}) {
  final payload = {
    'exported_at_utc': exportedAtUtc.toUtc().toIso8601String(),
    'trackers': [
      for (final tracker in trackers)
        {
          'id': tracker.id,
          'name': tracker.name,
          'privacy_class': tracker.privacyClass.name,
          'archived': tracker.isArchived,
          'metrics': [
            for (final metric in tracker.metrics)
              {
                'id': metric.id,
                'key': metric.key,
                'kind': metric.kind.name,
                'unit': metric.unit,
                'precision': metric.precision,
              },
          ],
          'entries': [
            for (final entry
                in (entriesByTracker[tracker.id] ?? const <TrackingEntry>[]))
              {
                'id': entry.id,
                'recorded_at_utc': entry.recordedAt.toUtc().toIso8601String(),
                'source': entry.source.dbName,
                if (entry.note != null && entry.note!.isNotEmpty)
                  'note': entry.note,
                'values': {
                  for (final m in tracker.metrics)
                    if (entry.values[m.key] != null)
                      m.key: _typedJsonValue(entry.values[m.key]!),
                },
              },
          ],
        },
    ],
    // Group export intentionally excludes raw data from other members.
    'group_memberships': [
      for (final group in groups)
        if (group.currentUser != null)
          {
            'group_id': group.id,
            'group_name': group.name,
            'role': group.currentUser!.role.name,
          },
    ],
  };
  return const JsonEncoder.withIndent('  ').convert(payload);
}

String _typedJsonValue(TypedMetricValue value) => switch (value) {
  NumericMetricValue(:final value) => value.toCanonicalString(),
  BooleanMetricValue(:final value) => value ? 'true' : 'false',
  TextMetricValue(:final value) => value,
  CategoryMetricValue(:final optionKey) => optionKey,
  DateTimeMetricValue(:final utcValue) => utcValue.toUtc().toIso8601String(),
};

String exportTrackingDataToCsv({
  required List<Tracker> trackers,
  required Map<int, List<TrackingEntry>> entriesByTracker,
}) {
  final buffer = StringBuffer()
    ..writeln(
      'tracker_id,tracker_name,privacy_class,entry_id,recorded_at_utc,source,metric_key,value,unit,note',
    );
  for (final tracker in trackers) {
    final metricUnits = {for (final m in tracker.metrics) m.key: m.unit};
    final entries = entriesByTracker[tracker.id] ?? const <TrackingEntry>[];
    for (final entry in entries) {
      final recordedAt = entry.recordedAt.toUtc().toIso8601String();
      final note = entry.note ?? '';
      if (entry.values.isEmpty) {
        final fallback = ExactDecimal.fromScaled(
          BigInt.from(entry.hundredths),
          scale: 2,
        ).toCanonicalString();
        _writeCsvRow(buffer, [
          '${tracker.id}',
          tracker.name,
          tracker.privacyClass.name,
          entry.id ?? '',
          recordedAt,
          entry.source.name,
          tracker.primaryMetric.key,
          fallback,
          tracker.primaryMetric.unit,
          note,
        ]);
        continue;
      }
      for (final item in entry.values.entries) {
        _writeCsvRow(buffer, [
          '${tracker.id}',
          tracker.name,
          tracker.privacyClass.name,
          entry.id ?? '',
          recordedAt,
          entry.source.name,
          item.key,
          _typedJsonValue(item.value),
          metricUnits[item.key] ?? '',
          note,
        ]);
      }
    }
  }
  return buffer.toString();
}

void _writeCsvRow(StringBuffer buffer, List<String> fields) {
  buffer.writeln(fields.map(_escapeCsvField).join(','));
}

String _escapeCsvField(String field) {
  final needsQuotes =
      field.contains(',') ||
      field.contains('"') ||
      field.contains('\n') ||
      field.contains('\r');
  if (!needsQuotes) return field;
  return '"${field.replaceAll('"', '""')}"';
}

/// Returns false if the current user is the sole owner of any multi-member group.
bool canDeleteAccountSafely(List<Group> groups) {
  for (final group in groups) {
    final me = group.currentUser;
    if (me?.role == GroupRole.owner && group.members.length > 1) {
      return false;
    }
  }
  return true;
}
