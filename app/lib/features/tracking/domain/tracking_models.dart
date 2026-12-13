import 'metric_catalog.dart';
import 'timer_engine.dart';

final _amountPattern = RegExp(r'^([0-9]+)(?:[.,]([0-9]{1,2}))?$');
// Individual values must survive browser JSON round trips exactly.
const maxStoredHundredths = 9007199254740991;
final _maxExactHundredths = BigInt.from(maxStoredHundredths);
final _hundred = BigInt.from(100);

int? parseHundredths(String input) {
  final match = _amountPattern.firstMatch(input.trim());
  if (match == null) return null;

  final fraction = (match.group(2) ?? '').padRight(2, '0');
  final hundredths = BigInt.parse('${match.group(1)}$fraction');
  if (hundredths <= BigInt.zero || hundredths > _maxExactHundredths) {
    return null;
  }
  return hundredths.toInt();
}

class Tracker {
  const Tracker({
    required this.id,
    required this.name,
    required this.unit,
    this.metrics = const [],
    this.privacyClass = TrackerPrivacyClass.normal,
    this.archivedAt,
    this.templateId,
    this.templateRevision,
  });

  factory Tracker.fromJson(Map<String, dynamic> json) {
    final rawMetrics = json['metrics'] as List<dynamic>?;
    final metrics = rawMetrics == null
        ? const <MetricDefinition>[]
        : [
            for (final item in rawMetrics)
              _metricFromJson(item as Map<String, dynamic>),
          ];
    return Tracker(
      id: json['id'] as int,
      name: json['name'] as String,
      unit: json['unit'] as String,
      metrics: List.unmodifiable(metrics),
      privacyClass:
          TrackerPrivacyClass.tryParse(json['privacyClass'] as String? ?? '') ??
          TrackerPrivacyClass.normal,
      archivedAt: json['archivedAt'] == null
          ? null
          : DateTime.parse(json['archivedAt'] as String),
      templateId: json['templateId'] as String?,
      templateRevision: json['templateRevision'] as int?,
    );
  }

  final int id;
  final String name;
  final String unit;
  final List<MetricDefinition> metrics;
  final TrackerPrivacyClass privacyClass;
  final DateTime? archivedAt;
  final String? templateId;
  final int? templateRevision;

  bool get isArchived => archivedAt != null;
  bool get isSensitive => privacyClass == TrackerPrivacyClass.sensitive;
  bool get isMultiMetric => metrics.length > 1;

  MetricDefinition get primaryMetric {
    if (metrics.isNotEmpty) return metrics.first;
    return MetricDefinition(
      id: 'legacy-$id',
      key: 'value',
      kind: MetricKind.number,
      dimensionKey: 'value',
      label: unit,
      unit: unit,
      precision: 2,
      minValue: ExactDecimal.tryParse('0.01', maxScale: 2),
      isRequired: true,
    );
  }

  Map<String, Object> toJson() => {
    'id': id,
    'name': name,
    'unit': unit,
    if (metrics.isNotEmpty)
      'metrics': [for (final metric in metrics) _metricToJson(metric)],
    if (privacyClass != TrackerPrivacyClass.normal)
      'privacyClass': privacyClass.name,
    if (archivedAt != null) 'archivedAt': archivedAt!.toUtc().toIso8601String(),
    'templateId': ?templateId,
    'templateRevision': ?templateRevision,
  };

  String formatValue(int hundredths, {String decimalSeparator = ','}) =>
      formatTotal(BigInt.from(hundredths), decimalSeparator: decimalSeparator);

  String formatTotal(BigInt hundredths, {String decimalSeparator = ','}) =>
      '${formatHundredths(hundredths, decimalSeparator: decimalSeparator)} $unit';

  String formatDecimalTotal(
    ExactDecimal total, {
    String decimalSeparator = ',',
  }) {
    final metric = primaryMetric;
    final formatted = total.format(decimalSeparator: decimalSeparator);
    return metric.unit.isEmpty ? formatted : '$formatted ${metric.unit}';
  }
}

String formatHundredths(BigInt hundredths, {String decimalSeparator = ','}) {
  final whole = hundredths ~/ _hundred;
  final fraction = (hundredths % _hundred).toInt();
  return switch (fraction) {
    0 => '$whole',
    _ when fraction % 10 == 0 => '$whole$decimalSeparator${fraction ~/ 10}',
    _ => '$whole$decimalSeparator${fraction.toString().padLeft(2, '0')}',
  };
}

class TrackingEntry {
  const TrackingEntry(
    this.trackerId,
    this.hundredths,
    this.recordedAt, {
    this.id,
    this.values = const {},
    this.source = EntrySource.manual,
    this.note,
    this.editedAt,
    this.timerSegments = const [],
  });

  factory TrackingEntry.fromJson(
    Map<String, dynamic> json, {
    String? legacyId,
  }) {
    final rawValues = json['values'] as Map<String, dynamic>?;
    final rawSegments = json['timerSegments'] as List<dynamic>?;
    return TrackingEntry(
      json['trackerId'] as int,
      json['hundredths'] as int,
      DateTime.parse(json['recordedAt'] as String),
      id: json['id'] as String? ?? legacyId,
      values: rawValues == null
          ? const {}
          : Map.unmodifiable({
              for (final item in rawValues.entries)
                item.key: _typedValueFromJson(
                  item.value as Map<String, dynamic>,
                ),
            }),
      source:
          EntrySource.tryParse(json['source'] as String? ?? '') ??
          EntrySource.manual,
      note: json['note'] as String?,
      editedAt: json['editedAt'] == null
          ? null
          : DateTime.parse(json['editedAt'] as String),
      timerSegments: rawSegments == null
          ? const []
          : List.unmodifiable([
              for (final item in rawSegments)
                TimerSegment.fromJson(item as Map<String, dynamic>),
            ]),
    );
  }

  final int trackerId;
  final int hundredths;
  final DateTime recordedAt;
  final String? id;
  final Map<String, TypedMetricValue> values;
  final EntrySource source;
  final String? note;
  final DateTime? editedAt;
  final List<TimerSegment> timerSegments;

  TypedMetricValue? valueFor(MetricDefinition metric) => values[metric.key];

  String formatSummary(
    Tracker tracker, {
    String decimalSeparator = ',',
    String Function(bool)? booleanFormatter,
    String Function(DateTime)? dateTimeFormatter,
  }) {
    if (values.isEmpty || tracker.metrics.isEmpty) {
      return tracker.formatValue(
        hundredths,
        decimalSeparator: decimalSeparator,
      );
    }
    if (tracker.metrics.length == 1) {
      final metric = tracker.metrics.first;
      final value = values[metric.key];
      if (value == null) {
        return tracker.formatValue(
          hundredths,
          decimalSeparator: decimalSeparator,
        );
      }
      return metric.formatTypedValue(
        value,
        decimalSeparator: decimalSeparator,
        booleanFormatter: booleanFormatter,
        dateTimeFormatter: dateTimeFormatter,
      );
    }
    final parts = <String>[];
    for (final metric in tracker.metrics) {
      final value = values[metric.key];
      if (value == null) continue;
      final formatted = metric.formatTypedValue(
        value,
        decimalSeparator: decimalSeparator,
        booleanFormatter: booleanFormatter,
        dateTimeFormatter: dateTimeFormatter,
      );
      parts.add('${metric.label}: $formatted');
    }
    return parts.join(' · ');
  }

  Map<String, Object> toJson() => {
    'id': ?id,
    'trackerId': trackerId,
    'hundredths': hundredths,
    'recordedAt': recordedAt.toIso8601String(),
    if (values.isNotEmpty)
      'values': {
        for (final item in values.entries)
          item.key: _typedValueToJson(item.value),
      },
    if (source != EntrySource.manual) 'source': source.dbName,
    'note': ?note,
    if (editedAt != null) 'editedAt': editedAt!.toUtc().toIso8601String(),
    if (timerSegments.isNotEmpty)
      'timerSegments': [for (final s in timerSegments) s.toJson()],
  };
}

class EntryNotFound extends StateError {
  EntryNotFound() : super('Kayıt artık bulunamıyor.');
}

BigInt dailyTotalForEntries(
  Iterable<TrackingEntry> entries,
  int trackerId,
  DateTime now,
) {
  final localNow = now.toLocal();
  var total = BigInt.zero;
  for (final entry in entries) {
    if (entry.trackerId != trackerId) continue;
    final localDate = entry.recordedAt.toLocal();
    if (localDate.year == localNow.year &&
        localDate.month == localNow.month &&
        localDate.day == localNow.day) {
      total += BigInt.from(entry.hundredths);
    }
  }
  return total;
}

ExactDecimal dailyNumericTotalForEntries(
  Iterable<TrackingEntry> entries,
  Tracker tracker,
  DateTime now,
) {
  final primary = tracker.primaryMetric;
  if (!primary.kind.isNumeric) return ExactDecimal.zero;
  final localNow = now.toLocal();
  var total = ExactDecimal.zero;
  for (final entry in entries) {
    if (entry.trackerId != tracker.id) continue;
    final localDate = entry.recordedAt.toLocal();
    if (localDate.year == localNow.year &&
        localDate.month == localNow.month &&
        localDate.day == localNow.day) {
      final value = entry.values[primary.key];
      if (value is NumericMetricValue) {
        total = total + value.value;
      } else if (entry.hundredths > 0) {
        total =
            total +
            ExactDecimal.fromScaled(BigInt.from(entry.hundredths), scale: 2);
      }
    }
  }
  return total;
}

Map<String, Object> _metricToJson(MetricDefinition metric) => {
  'id': metric.id,
  'key': metric.key,
  'kind': metric.kind.name,
  'dimensionKey': metric.dimensionKey,
  'revision': metric.revision,
  'label': metric.label,
  'unit': metric.unit,
  'precision': metric.precision,
  if (metric.minValue != null) 'minValue': metric.minValue!.toCanonicalString(),
  if (metric.maxValue != null) 'maxValue': metric.maxValue!.toCanonicalString(),
  'isRequired': metric.isRequired,
  'sensitive': metric.sensitive,
  if (metric.categoryOptions != null)
    'categoryOptions': metric.categoryOptions!,
  'defaultAggregation': metric.defaultAggregation.dbName,
  'sortOrder': metric.sortOrder,
};

MetricDefinition _metricFromJson(Map<String, dynamic> json) {
  final kind = MetricKind.tryParse(json['kind'] as String) ?? MetricKind.number;
  return MetricDefinition(
    id: json['id'] as String,
    key: json['key'] as String,
    kind: kind,
    dimensionKey: json['dimensionKey'] as String?,
    revision: json['revision'] as int? ?? 1,
    label: json['label'] as String,
    unit: json['unit'] as String?,
    precision: json['precision'] as int? ?? 0,
    minValue: json['minValue'] == null
        ? null
        : ExactDecimal.tryParse(json['minValue'] as String, maxScale: 9),
    maxValue: json['maxValue'] == null
        ? null
        : ExactDecimal.tryParse(json['maxValue'] as String, maxScale: 9),
    isRequired: json['isRequired'] as bool? ?? false,
    sensitive: json['sensitive'] as bool? ?? false,
    categoryOptions: (json['categoryOptions'] as List<dynamic>?)
        ?.cast<String>(),
    defaultAggregation: MetricAggregation.tryParse(
      json['defaultAggregation'] as String? ?? '',
    ),
    sortOrder: json['sortOrder'] as int? ?? 0,
  );
}

Map<String, Object> _typedValueToJson(TypedMetricValue value) =>
    switch (value) {
      NumericMetricValue(:final value) => {
        'type': 'number',
        'value': value.toCanonicalString(),
      },
      BooleanMetricValue(:final value) => {'type': 'boolean', 'value': value},
      CategoryMetricValue(:final optionKey) => {
        'type': 'category',
        'value': optionKey,
      },
      TextMetricValue(:final value) => {'type': 'text', 'value': value},
      DateTimeMetricValue(:final utcValue) => {
        'type': 'datetime',
        'value': utcValue.toUtc().toIso8601String(),
      },
    };

TypedMetricValue _typedValueFromJson(Map<String, dynamic> json) =>
    switch (json['type'] as String) {
      'number' => NumericMetricValue(
        ExactDecimal.tryParse(json['value'] as String, maxScale: 9)!,
      ),
      'boolean' => BooleanMetricValue(json['value'] as bool),
      'category' => CategoryMetricValue(json['value'] as String),
      'text' => TextMetricValue(json['value'] as String),
      'datetime' => DateTimeMetricValue(
        DateTime.parse(json['value'] as String),
      ),
      final other => throw FormatException('Unknown typed value: $other'),
    };
