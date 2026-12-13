import '../../../core/failures.dart';
import 'metric_catalog.dart';

class ChecklistItem {
  const ChecklistItem({
    required this.id,
    required this.label,
    this.completed = false,
  });

  final String id;
  final String label;
  final bool completed;

  ChecklistItem copyWith({bool? completed}) => ChecklistItem(
    id: id,
    label: label,
    completed: completed ?? this.completed,
  );
}

class ChecklistProgress {
  const ChecklistProgress({
    required this.completedCount,
    required this.totalCount,
    required this.ratio,
  });

  final int completedCount;
  final int totalCount;
  final double ratio;
}

ChecklistProgress evaluateChecklist(List<ChecklistItem> items) {
  if (items.isEmpty) {
    return const ChecklistProgress(completedCount: 0, totalCount: 0, ratio: 0);
  }
  final completed = items.where((item) => item.completed).length;
  return ChecklistProgress(
    completedCount: completed,
    totalCount: items.length,
    ratio: (completed / items.length).clamp(0.0, 1.0),
  );
}

enum DerivedFormulaOp { sumOf, differenceOf, ratioOf }

class DerivedMetricSpec {
  const DerivedMetricSpec({
    required this.key,
    required this.label,
    required this.op,
    required this.inputKeys,
    this.unit = '',
  });

  final String key;
  final String label;
  final DerivedFormulaOp op;
  final List<String> inputKeys;
  final String unit;
}

class DerivedMetricResult {
  const DerivedMetricResult({required this.value, required this.isSensitive});

  final ExactDecimal value;
  final bool isSensitive;
}

/// Evaluates finite derived metrics with cycle rejection, same-dimension
/// enforcement for additive/diff ops, and mandatory sensitivity propagation (PR-033).
DerivedMetricResult evaluateDerivedMetric({
  required DerivedMetricSpec spec,
  required List<MetricDefinition> metrics,
  required Map<String, TypedMetricValue> values,
  Set<String> activePath = const {},
}) {
  if (spec.inputKeys.isEmpty) {
    throw const ValidationFailure(
      'Derived metric requires at least one input.',
    );
  }
  if (activePath.contains(spec.key) || spec.inputKeys.contains(spec.key)) {
    throw ValidationFailure(
      'Recursive derived metric reference detected for "${spec.key}".',
    );
  }

  final metricMap = {for (final m in metrics) m.key: m};
  final inputDefs = <MetricDefinition>[];
  final inputNumbers = <double>[];
  var sensitive = false;

  for (final inputKey in spec.inputKeys) {
    final def = metricMap[inputKey];
    if (def == null || !def.kind.isNumeric) {
      throw ValidationFailure('Invalid or non-numeric input "$inputKey".');
    }
    if (def.sensitive) sensitive = true;

    final rawVal = values[inputKey];
    if (rawVal is! NumericMetricValue) {
      throw ValidationFailure('Missing numeric value for "$inputKey".');
    }
    inputDefs.add(def);
    inputNumbers.add(
      rawVal.value.scaled.toDouble() / _pow10(rawVal.value.scale),
    );
  }

  if (spec.op == DerivedFormulaOp.sumOf ||
      spec.op == DerivedFormulaOp.differenceOf) {
    final baseDimension = inputDefs.first.dimensionKey;
    for (final def in inputDefs) {
      if (def.dimensionKey != baseDimension) {
        throw ValidationFailure(
          'Cross-dimension formula rejected: "${def.dimensionKey}" != "$baseDimension".',
        );
      }
    }
  }

  double computed;
  switch (spec.op) {
    case DerivedFormulaOp.sumOf:
      computed = inputNumbers.fold(0.0, (sum, v) => sum + v);
    case DerivedFormulaOp.differenceOf:
      if (inputNumbers.length != 2) {
        throw const ValidationFailure(
          'differenceOf requires exactly 2 inputs.',
        );
      }
      computed = inputNumbers[0] - inputNumbers[1];
    case DerivedFormulaOp.ratioOf:
      if (inputNumbers.length != 2 || inputNumbers[1] == 0.0) {
        throw const ValidationFailure(
          'ratioOf requires 2 inputs with non-zero divisor.',
        );
      }
      computed = inputNumbers[0] / inputNumbers[1];
  }

  final scaled = (computed * 100).round();
  return DerivedMetricResult(
    value: ExactDecimal.fromScaled(BigInt.from(scaled), scale: 2),
    isSensitive: sensitive,
  );
}

double _pow10(int scale) {
  var result = 1.0;
  for (var i = 0; i < scale; i++) {
    result *= 10.0;
  }
  return result;
}
