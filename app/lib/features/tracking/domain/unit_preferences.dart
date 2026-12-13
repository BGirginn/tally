import 'metric_catalog.dart';

enum UnitSystem { metric, imperial }

/// Formats a canonical value for display without mutating stored canonical units.
String formatDisplayMeasurement({
  required ExactDecimal canonicalValue,
  required MetricKind kind,
  required String canonicalUnit,
  required UnitSystem system,
  String decimalSeparator = ',',
}) {
  final numValue =
      canonicalValue.scaled.toDouble() / _pow10(canonicalValue.scale);

  if (kind == MetricKind.distance && canonicalUnit == 'm') {
    if (system == UnitSystem.metric) {
      if (numValue >= 1000) {
        return '${_formatFixed(numValue / 1000, 2, decimalSeparator)} km';
      }
      return '${canonicalValue.format(decimalSeparator: decimalSeparator)} m';
    }
    if (numValue >= 1609.344) {
      return '${_formatFixed(numValue / 1609.344, 2, decimalSeparator)} mi';
    }
    return '${(numValue / 0.3048).round()} ft';
  }

  if (kind == MetricKind.mass && canonicalUnit == 'g') {
    if (system == UnitSystem.metric) {
      if (numValue >= 1000) {
        return '${_formatFixed(numValue / 1000, 2, decimalSeparator)} kg';
      }
      return '${canonicalValue.format(decimalSeparator: decimalSeparator)} g';
    }
    return '${_formatFixed(numValue / 453.59237, 1, decimalSeparator)} lb';
  }

  final formatted = canonicalValue.format(decimalSeparator: decimalSeparator);
  return canonicalUnit.isEmpty ? formatted : '$formatted $canonicalUnit';
}

String _formatFixed(double value, int decimals, String sep) {
  final fixed = value.toStringAsFixed(decimals);
  var trimmed = fixed;
  if (trimmed.contains('.')) {
    trimmed = trimmed
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\.$'), '');
  }
  return sep == '.' ? trimmed : trimmed.replaceAll('.', sep);
}

double _pow10(int scale) {
  var result = 1.0;
  for (var i = 0; i < scale; i++) {
    result *= 10.0;
  }
  return result;
}
