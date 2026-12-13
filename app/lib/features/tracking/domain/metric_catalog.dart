import 'dart:math' as math;

enum MetricKind {
  number,
  counter,
  duration,
  distance,
  mass,
  energy,
  boolean,
  category,
  text,
  datetime;

  bool get isNumeric => switch (this) {
    MetricKind.number ||
    MetricKind.counter ||
    MetricKind.duration ||
    MetricKind.distance ||
    MetricKind.mass ||
    MetricKind.energy => true,
    MetricKind.boolean ||
    MetricKind.category ||
    MetricKind.text ||
    MetricKind.datetime => false,
  };

  static MetricKind? tryParse(String raw) {
    for (final value in MetricKind.values) {
      if (value.name == raw) return value;
    }
    return null;
  }
}

enum TrackerPrivacyClass {
  normal,
  sensitive;

  static TrackerPrivacyClass? tryParse(String raw) {
    for (final value in TrackerPrivacyClass.values) {
      if (value.name == raw) return value;
    }
    return null;
  }
}

enum EntrySource {
  manual('manual'),
  timer('timer'),
  importCsv('import_csv'),
  device('device'),
  external('external');

  const EntrySource(this.dbName);

  final String dbName;

  static EntrySource? tryParse(String raw) {
    for (final value in EntrySource.values) {
      if (value.dbName == raw || value.name == raw) return value;
    }
    return null;
  }
}

enum MetricAggregation {
  sum('sum'),
  avg('avg'),
  min('min'),
  max('max'),
  last('last'),
  countDays('count_days'),
  ratio('ratio'),
  countBy('count_by'),
  mode('mode'),
  none('none');

  const MetricAggregation(this.dbName);

  final String dbName;

  static MetricAggregation? tryParse(String raw) {
    for (final value in MetricAggregation.values) {
      if (value.dbName == raw || value.name == raw) return value;
    }
    return null;
  }
}

String? canonicalUnitForKind(MetricKind kind) => switch (kind) {
  MetricKind.counter => 'count',
  MetricKind.duration => 's',
  MetricKind.distance => 'm',
  MetricKind.mass => 'g',
  MetricKind.energy => 'kcal',
  MetricKind.number ||
  MetricKind.boolean ||
  MetricKind.category ||
  MetricKind.text ||
  MetricKind.datetime => null,
};

int maxPrecisionForKind(MetricKind kind) => switch (kind) {
  MetricKind.number ||
  MetricKind.distance ||
  MetricKind.mass ||
  MetricKind.energy => 9,
  MetricKind.duration => 3,
  MetricKind.counter ||
  MetricKind.boolean ||
  MetricKind.category ||
  MetricKind.text ||
  MetricKind.datetime => 0,
};

Set<MetricAggregation> allowedAggregationsForKind(MetricKind kind) =>
    switch (kind) {
      MetricKind.number => const {
        MetricAggregation.sum,
        MetricAggregation.avg,
        MetricAggregation.min,
        MetricAggregation.max,
        MetricAggregation.last,
        MetricAggregation.countDays,
        MetricAggregation.none,
      },
      MetricKind.counter => const {
        MetricAggregation.sum,
        MetricAggregation.countDays,
        MetricAggregation.none,
      },
      MetricKind.duration => const {
        MetricAggregation.sum,
        MetricAggregation.avg,
        MetricAggregation.min,
        MetricAggregation.max,
        MetricAggregation.countDays,
        MetricAggregation.none,
      },
      MetricKind.distance => const {
        MetricAggregation.sum,
        MetricAggregation.avg,
        MetricAggregation.max,
        MetricAggregation.countDays,
        MetricAggregation.none,
      },
      // Mass disallows sum per FR-T7.
      MetricKind.mass => const {
        MetricAggregation.avg,
        MetricAggregation.min,
        MetricAggregation.max,
        MetricAggregation.last,
        MetricAggregation.countDays,
        MetricAggregation.none,
      },
      MetricKind.energy => const {
        MetricAggregation.sum,
        MetricAggregation.avg,
        MetricAggregation.countDays,
        MetricAggregation.none,
      },
      MetricKind.boolean => const {
        MetricAggregation.countDays,
        MetricAggregation.ratio,
        MetricAggregation.none,
      },
      MetricKind.category => const {
        MetricAggregation.countBy,
        MetricAggregation.mode,
        MetricAggregation.none,
      },
      MetricKind.text => const {MetricAggregation.none},
      MetricKind.datetime => const {
        MetricAggregation.min,
        MetricAggregation.max,
        MetricAggregation.last,
        MetricAggregation.none,
      },
    };

MetricAggregation defaultAggregationForKind(MetricKind kind) => switch (kind) {
  MetricKind.number ||
  MetricKind.counter ||
  MetricKind.duration ||
  MetricKind.distance ||
  MetricKind.energy => MetricAggregation.sum,
  MetricKind.mass || MetricKind.datetime => MetricAggregation.last,
  MetricKind.boolean => MetricAggregation.countDays,
  MetricKind.category => MetricAggregation.countBy,
  MetricKind.text => MetricAggregation.none,
};

final _identifierPattern = RegExp(r'^[a-z][a-z0-9_]{0,63}$');
final _decimalPattern = RegExp(r'^(-)?([0-9]+)(?:[.,]([0-9]+))?$');
final _maxAbsInteger = BigInt.parse('1000000000000000000');

class ExactDecimal implements Comparable<ExactDecimal> {
  ExactDecimal._(this.scaled, this.scale);

  factory ExactDecimal.fromBigInt(BigInt whole, {int scale = 0}) {
    RangeError.checkValueInInterval(scale, 0, 9, 'scale');
    if (whole.abs() >= _maxAbsInteger) {
      throw RangeError('ExactDecimal integer magnitude exceeds 10^18 - 1');
    }
    return ExactDecimal._(whole * _pow10(scale), scale);
  }

  factory ExactDecimal.fromScaled(BigInt scaled, {int scale = 0}) {
    RangeError.checkValueInInterval(scale, 0, 9, 'scale');
    final factor = _pow10(scale);
    if ((scaled.abs() ~/ factor) >= _maxAbsInteger) {
      throw RangeError('ExactDecimal magnitude exceeds 10^18 - 1');
    }
    return ExactDecimal._(scaled, scale);
  }

  static final ExactDecimal zero = ExactDecimal._(BigInt.zero, 0);

  final BigInt scaled;
  final int scale;

  bool get isNegative => scaled.isNegative;
  bool get isZero => scaled == BigInt.zero;

  static ExactDecimal? tryParse(
    String input, {
    int maxScale = 9,
    bool allowNegative = true,
    bool allowZero = true,
  }) {
    if (maxScale < 0 || maxScale > 9) return null;
    final trimmed = input.trim();
    final match = _decimalPattern.firstMatch(trimmed);
    if (match == null) return null;

    final negative = match.group(1) != null;
    if (negative && !allowNegative) return null;

    final wholeDigits = match.group(2)!;
    final fractionDigits = match.group(3) ?? '';
    if (fractionDigits.length > maxScale) return null;

    final wholeMagnitude = BigInt.parse(wholeDigits);
    if (wholeMagnitude >= _maxAbsInteger) return null;

    final scale = fractionDigits.length;
    final rawMagnitude = BigInt.parse('$wholeDigits$fractionDigits');
    final signed = negative && rawMagnitude != BigInt.zero
        ? -rawMagnitude
        : rawMagnitude;
    if (!allowZero && signed == BigInt.zero) return null;
    return ExactDecimal._(signed, scale);
  }

  static ExactDecimal? tryParseForDefinition(
    String input,
    MetricDefinition definition,
  ) => tryParse(
    input,
    maxScale: definition.precision,
    allowNegative: definition.kind == MetricKind.number,
  );

  ExactDecimal operator +(ExactDecimal other) {
    final targetScale = math.max(scale, other.scale);
    final a = _rescale(targetScale);
    final b = other._rescale(targetScale);
    return ExactDecimal._(a + b, targetScale);
  }

  ExactDecimal operator -(ExactDecimal other) {
    final targetScale = math.max(scale, other.scale);
    final a = _rescale(targetScale);
    final b = other._rescale(targetScale);
    return ExactDecimal._(a - b, targetScale);
  }

  BigInt _rescale(int targetScale) {
    if (targetScale == scale) return scaled;
    return scaled * _pow10(targetScale - scale);
  }

  @override
  int compareTo(ExactDecimal other) {
    final targetScale = math.max(scale, other.scale);
    return _rescale(targetScale).compareTo(other._rescale(targetScale));
  }

  String toCanonicalString() {
    if (scale == 0) return scaled.toString();
    final sign = scaled.isNegative ? '-' : '';
    final abs = scaled.abs();
    final factor = _pow10(scale);
    final whole = abs ~/ factor;
    final fraction = (abs % factor).toString().padLeft(scale, '0');
    return '$sign$whole.$fraction';
  }

  String format({String decimalSeparator = ','}) {
    if (scale == 0) return scaled.toString();
    final sign = scaled.isNegative ? '-' : '';
    final abs = scaled.abs();
    final factor = _pow10(scale);
    final whole = abs ~/ factor;
    final rawFraction = (abs % factor).toString().padLeft(scale, '0');
    final trimmed = rawFraction.replaceFirst(RegExp(r'0+$'), '');
    if (trimmed.isEmpty) return '$sign$whole';
    return '$sign$whole$decimalSeparator$trimmed';
  }

  int? toHundredthsOrNull({int maxSafe = 9007199254740991}) {
    if (scale > 2) return null;
    final value = scale == 2 ? scaled : scaled * _pow10(2 - scale);
    if (value <= BigInt.zero || value > BigInt.from(maxSafe)) return null;
    return value.toInt();
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is ExactDecimal && compareTo(other) == 0;

  @override
  int get hashCode {
    final normalized = toCanonicalString().contains('.')
        ? toCanonicalString()
              .replaceFirst(RegExp(r'0+$'), '')
              .replaceFirst(RegExp(r'\.$'), '')
        : toCanonicalString();
    return normalized.hashCode;
  }

  @override
  String toString() => toCanonicalString();

  static BigInt _pow10(int exponent) => BigInt.from(10).pow(exponent);
}

sealed class MetricValidationFailure implements Exception {
  const MetricValidationFailure(this.message, {this.metricKey});

  final String message;
  final String? metricKey;

  @override
  String toString() => metricKey == null
      ? 'MetricValidationFailure: $message'
      : 'MetricValidationFailure($metricKey): $message';
}

final class InvalidMetricKeyFailure extends MetricValidationFailure {
  const InvalidMetricKeyFailure(super.message, {super.metricKey});
}

final class InvalidMetricLabelFailure extends MetricValidationFailure {
  const InvalidMetricLabelFailure(super.message, {super.metricKey});
}

final class InvalidMetricDimensionFailure extends MetricValidationFailure {
  const InvalidMetricDimensionFailure(super.message, {super.metricKey});
}

final class InvalidMetricPrecisionFailure extends MetricValidationFailure {
  const InvalidMetricPrecisionFailure(super.message, {super.metricKey});
}

final class InvalidMetricBoundsFailure extends MetricValidationFailure {
  const InvalidMetricBoundsFailure(super.message, {super.metricKey});
}

final class InvalidCategoryOptionsFailure extends MetricValidationFailure {
  const InvalidCategoryOptionsFailure(super.message, {super.metricKey});
}

final class InvalidMetricAggregationFailure extends MetricValidationFailure {
  const InvalidMetricAggregationFailure(super.message, {super.metricKey});
}

final class MetricTypeMismatchFailure extends MetricValidationFailure {
  const MetricTypeMismatchFailure(super.message, {super.metricKey});
}

final class MetricPrecisionExceededFailure extends MetricValidationFailure {
  const MetricPrecisionExceededFailure(super.message, {super.metricKey});
}

final class MetricOutOfBoundsFailure extends MetricValidationFailure {
  const MetricOutOfBoundsFailure(super.message, {super.metricKey});
}

final class MetricNegativeNotAllowedFailure extends MetricValidationFailure {
  const MetricNegativeNotAllowedFailure(super.message, {super.metricKey});
}

final class UnknownCategoryOptionFailure extends MetricValidationFailure {
  const UnknownCategoryOptionFailure(super.message, {super.metricKey});
}

final class MetricTextTooLongFailure extends MetricValidationFailure {
  const MetricTextTooLongFailure(super.message, {super.metricKey});
}

final class MissingRequiredMetricFailure extends MetricValidationFailure {
  const MissingRequiredMetricFailure(super.message, {super.metricKey});
}

class MetricDefinition {
  MetricDefinition({
    required this.id,
    required this.key,
    required this.kind,
    String? dimensionKey,
    this.revision = 1,
    required this.label,
    String? unit,
    this.precision = 0,
    this.minValue,
    this.maxValue,
    this.isRequired = false,
    this.sensitive = false,
    List<String>? categoryOptions,
    MetricAggregation? defaultAggregation,
    this.sortOrder = 0,
  }) : dimensionKey =
           dimensionKey ?? (kind == MetricKind.number ? key : kind.name),
       unit = unit ?? canonicalUnitForKind(kind) ?? '',
       categoryOptions = categoryOptions == null
           ? null
           : List.unmodifiable(categoryOptions),
       defaultAggregation =
           defaultAggregation ?? defaultAggregationForKind(kind);

  final String id;
  final String key;
  final MetricKind kind;
  final String dimensionKey;
  final int revision;
  final String label;
  final String unit;
  final int precision;
  final ExactDecimal? minValue;
  final ExactDecimal? maxValue;
  final bool isRequired;
  final bool sensitive;
  final List<String>? categoryOptions;
  final MetricAggregation defaultAggregation;
  final int sortOrder;

  MetricValidationFailure? validateDefinition() {
    if (!_identifierPattern.hasMatch(key)) {
      return InvalidMetricKeyFailure(
        'Metric key must match ^[a-z][a-z0-9_]{0,63}\$.',
        metricKey: key,
      );
    }
    final trimmedLabel = label.trim();
    if (trimmedLabel.isEmpty || label.length > 100) {
      return InvalidMetricLabelFailure(
        'Metric label must be 1..100 non-blank characters.',
        metricKey: key,
      );
    }
    if (!_identifierPattern.hasMatch(dimensionKey) ||
        (kind != MetricKind.number && dimensionKey != kind.name)) {
      return InvalidMetricDimensionFailure(
        'Dimension key must match kind invariants.',
        metricKey: key,
      );
    }
    if (revision < 1) {
      return InvalidMetricPrecisionFailure(
        'Metric revision must be positive.',
        metricKey: key,
      );
    }
    final maxPrecision = maxPrecisionForKind(kind);
    if (precision < 0 || precision > maxPrecision) {
      return InvalidMetricPrecisionFailure(
        'Precision $precision out of range 0..$maxPrecision for ${kind.name}.',
        metricKey: key,
      );
    }
    if (!kind.isNumeric && (minValue != null || maxValue != null)) {
      return InvalidMetricBoundsFailure(
        'Non-numeric metrics cannot specify min or max bounds.',
        metricKey: key,
      );
    }
    for (final bound in [minValue, maxValue]) {
      if (bound == null) continue;
      if (bound.scale > precision) {
        return InvalidMetricBoundsFailure(
          'Bound scale ${bound.scale} exceeds precision $precision.',
          metricKey: key,
        );
      }
      if (kind != MetricKind.number && bound.isNegative) {
        return InvalidMetricBoundsFailure(
          'Negative bounds are only allowed for number metrics.',
          metricKey: key,
        );
      }
    }
    if (minValue != null &&
        maxValue != null &&
        minValue!.compareTo(maxValue!) > 0) {
      return InvalidMetricBoundsFailure(
        'minValue cannot exceed maxValue.',
        metricKey: key,
      );
    }
    if (kind == MetricKind.category) {
      final options = categoryOptions;
      if (options == null || options.isEmpty) {
        return InvalidCategoryOptionsFailure(
          'Category metric requires non-empty options.',
          metricKey: key,
        );
      }
      final unique = <String>{};
      for (final option in options) {
        if (option.isEmpty || option.length > 100 || !unique.add(option)) {
          return InvalidCategoryOptionsFailure(
            'Category options must be unique and 1..100 characters.',
            metricKey: key,
          );
        }
      }
    } else if (categoryOptions != null) {
      return InvalidCategoryOptionsFailure(
        'Only category metrics may define categoryOptions.',
        metricKey: key,
      );
    }
    if (!allowedAggregationsForKind(kind).contains(defaultAggregation)) {
      return InvalidMetricAggregationFailure(
        'Aggregation ${defaultAggregation.dbName} is not allowed for ${kind.name}.',
        metricKey: key,
      );
    }
    return null;
  }

  String formatTypedValue(
    TypedMetricValue value, {
    String decimalSeparator = ',',
    String Function(bool)? booleanFormatter,
    String Function(DateTime)? dateTimeFormatter,
  }) => switch (value) {
    NumericMetricValue(:final value) =>
      unit.isEmpty
          ? value.format(decimalSeparator: decimalSeparator)
          : '${value.format(decimalSeparator: decimalSeparator)} $unit',
    BooleanMetricValue(:final value) =>
      booleanFormatter != null ? booleanFormatter(value) : value.toString(),
    CategoryMetricValue(:final optionKey) => optionKey,
    TextMetricValue(:final value) => value,
    DateTimeMetricValue(:final utcValue) =>
      dateTimeFormatter != null
          ? dateTimeFormatter(utcValue)
          : utcValue.toIso8601String(),
  };
}

sealed class TypedMetricValue {
  const TypedMetricValue();
}

final class NumericMetricValue extends TypedMetricValue {
  const NumericMetricValue(this.value);

  final ExactDecimal value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NumericMetricValue && value == other.value;

  @override
  int get hashCode => value.hashCode;
}

final class BooleanMetricValue extends TypedMetricValue {
  const BooleanMetricValue(this.value);

  final bool value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BooleanMetricValue && value == other.value;

  @override
  int get hashCode => value.hashCode;
}

final class CategoryMetricValue extends TypedMetricValue {
  const CategoryMetricValue(this.optionKey);

  final String optionKey;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CategoryMetricValue && optionKey == other.optionKey;

  @override
  int get hashCode => optionKey.hashCode;
}

final class TextMetricValue extends TypedMetricValue {
  const TextMetricValue(this.value);

  final String value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TextMetricValue && value == other.value;

  @override
  int get hashCode => value.hashCode;
}

final class DateTimeMetricValue extends TypedMetricValue {
  DateTimeMetricValue(DateTime value) : utcValue = value.toUtc();

  final DateTime utcValue;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DateTimeMetricValue && utcValue == other.utcValue;

  @override
  int get hashCode => utcValue.hashCode;
}

MetricValidationFailure? validateMetricValue(
  MetricDefinition definition,
  TypedMetricValue value,
) {
  final definitionError = definition.validateDefinition();
  if (definitionError != null) return definitionError;

  final key = definition.key;
  switch (definition.kind) {
    case MetricKind.number:
    case MetricKind.counter:
    case MetricKind.duration:
    case MetricKind.distance:
    case MetricKind.mass:
    case MetricKind.energy:
      if (value is! NumericMetricValue) {
        return MetricTypeMismatchFailure(
          'Expected numeric value for ${definition.kind.name}.',
          metricKey: key,
        );
      }
      final numeric = value.value;
      if (definition.kind != MetricKind.number && numeric.isNegative) {
        return MetricNegativeNotAllowedFailure(
          'Negative values are not allowed for ${definition.kind.name}.',
          metricKey: key,
        );
      }
      if (numeric.scale > definition.precision) {
        return MetricPrecisionExceededFailure(
          'Scale ${numeric.scale} exceeds precision ${definition.precision}.',
          metricKey: key,
        );
      }
      if (definition.minValue != null &&
          numeric.compareTo(definition.minValue!) < 0) {
        return MetricOutOfBoundsFailure(
          'Value ${numeric.toCanonicalString()} is below min ${definition.minValue!.toCanonicalString()}.',
          metricKey: key,
        );
      }
      if (definition.maxValue != null &&
          numeric.compareTo(definition.maxValue!) > 0) {
        return MetricOutOfBoundsFailure(
          'Value ${numeric.toCanonicalString()} exceeds max ${definition.maxValue!.toCanonicalString()}.',
          metricKey: key,
        );
      }
      return null;
    case MetricKind.boolean:
      if (value is! BooleanMetricValue) {
        return MetricTypeMismatchFailure(
          'Expected boolean value.',
          metricKey: key,
        );
      }
      return null;
    case MetricKind.category:
      if (value is! CategoryMetricValue) {
        return MetricTypeMismatchFailure(
          'Expected category value.',
          metricKey: key,
        );
      }
      if (value.optionKey.isEmpty ||
          value.optionKey.length > 100 ||
          !(definition.categoryOptions?.contains(value.optionKey) ?? false)) {
        return UnknownCategoryOptionFailure(
          'Unknown category option "${value.optionKey}".',
          metricKey: key,
        );
      }
      return null;
    case MetricKind.text:
      if (value is! TextMetricValue) {
        return MetricTypeMismatchFailure(
          'Expected text value.',
          metricKey: key,
        );
      }
      if (value.value.length > 1000) {
        return MetricTextTooLongFailure(
          'Text exceeds 1000 characters.',
          metricKey: key,
        );
      }
      return null;
    case MetricKind.datetime:
      if (value is! DateTimeMetricValue) {
        return MetricTypeMismatchFailure(
          'Expected datetime value.',
          metricKey: key,
        );
      }
      return null;
  }
}

MetricValidationFailure? validateEntryValues(
  List<MetricDefinition> metrics,
  Map<String, TypedMetricValue> values,
) {
  final byKey = {for (final metric in metrics) metric.key: metric};
  for (final metric in metrics) {
    final failure = metric.validateDefinition();
    if (failure != null) return failure;
    if (metric.isRequired && !values.containsKey(metric.key)) {
      return MissingRequiredMetricFailure(
        'Required metric "${metric.key}" is missing.',
        metricKey: metric.key,
      );
    }
  }
  for (final entry in values.entries) {
    final metric = byKey[entry.key];
    if (metric == null) {
      return InvalidMetricKeyFailure(
        'Unknown metric key "${entry.key}".',
        metricKey: entry.key,
      );
    }
    final failure = validateMetricValue(metric, entry.value);
    if (failure != null) return failure;
  }
  if (values.isEmpty) {
    return const MissingRequiredMetricFailure(
      'Entry must include at least one metric value.',
    );
  }
  return null;
}

class MetricDraft {
  const MetricDraft({
    required this.key,
    required this.kind,
    this.dimensionKey,
    required this.label,
    this.unit,
    this.precision = 0,
    this.minValue,
    this.maxValue,
    this.isRequired = false,
    this.sensitive = false,
    this.categoryOptions,
    this.defaultAggregation,
  });

  final String key;
  final MetricKind kind;
  final String? dimensionKey;
  final String label;
  final String? unit;
  final int precision;
  final ExactDecimal? minValue;
  final ExactDecimal? maxValue;
  final bool isRequired;
  final bool sensitive;
  final List<String>? categoryOptions;
  final MetricAggregation? defaultAggregation;

  MetricDefinition toDefinition({required String id, required int sortOrder}) =>
      MetricDefinition(
        id: id,
        key: key,
        kind: kind,
        dimensionKey: dimensionKey,
        label: label,
        unit: unit,
        precision: precision,
        minValue: minValue,
        maxValue: maxValue,
        isRequired: isRequired,
        sensitive: sensitive,
        categoryOptions: categoryOptions,
        defaultAggregation: defaultAggregation,
        sortOrder: sortOrder,
      );
}

class TrackerDraft {
  const TrackerDraft({
    required this.name,
    required this.metrics,
    this.privacyClass = TrackerPrivacyClass.normal,
    this.templateId,
    this.templateRevision,
  });

  final String name;
  final List<MetricDraft> metrics;
  final TrackerPrivacyClass privacyClass;
  final String? templateId;
  final int? templateRevision;
}
