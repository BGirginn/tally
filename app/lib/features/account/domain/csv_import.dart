import '../../tracking/domain/metric_catalog.dart';

class CsvImportRow {
  const CsvImportRow({
    required this.trackerName,
    required this.metricKey,
    required this.value,
    required this.unit,
    required this.recordedAtUtc,
    this.note,
  });

  final String trackerName;
  final String metricKey;
  final ExactDecimal value;
  final String unit;
  final DateTime recordedAtUtc;
  final String? note;
}

class CsvImportPreview {
  CsvImportPreview({
    required List<CsvImportRow> validRows,
    required this.skippedRowCount,
    required List<String> warnings,
    required Set<String> trackerNames,
  }) : validRows = List.unmodifiable(validRows),
       warnings = List.unmodifiable(warnings),
       trackerNames = Set.unmodifiable(trackerNames);

  final List<CsvImportRow> validRows;
  final int skippedRowCount;
  final List<String> warnings;
  final Set<String> trackerNames;

  /// CSV imports always stay strictly private and never auto-share to groups.
  int get autoShareCount => 0;
}

/// Parses RFC-4180 CSV into a two-stage import preview without side effects.
CsvImportPreview parseCsvImportPreview(String csvText) {
  final rows = _parseCsvRows(csvText);
  if (rows.isEmpty) {
    return CsvImportPreview(
      validRows: const [],
      skippedRowCount: 0,
      warnings: const ['CSV input is empty.'],
      trackerNames: const {},
    );
  }

  final header = [for (final cell in rows.first) cell.trim().toLowerCase()];
  final trackerIdx = header.indexOf('tracker_name');
  final recordedIdx = header.indexOf('recorded_at_utc');
  final valueIdx = header.indexOf('value');
  final metricIdx = header.indexOf('metric_key');
  final unitIdx = header.indexOf('unit');
  final noteIdx = header.indexOf('note');

  if (trackerIdx < 0 || recordedIdx < 0 || valueIdx < 0) {
    return CsvImportPreview(
      validRows: const [],
      skippedRowCount: rows.length > 1 ? rows.length - 1 : 0,
      warnings: const [
        'Missing required headers: tracker_name, recorded_at_utc, value.',
      ],
      trackerNames: const {},
    );
  }

  final valid = <CsvImportRow>[];
  final warnings = <String>[];
  final trackerNames = <String>{};
  var skipped = 0;

  for (var i = 1; i < rows.length; i++) {
    final fields = rows[i];
    final lineNumber = i + 1;
    final trackerName = _cellAt(fields, trackerIdx).trim();
    final recordedRaw = _cellAt(fields, recordedIdx).trim();
    final valueRaw = _cellAt(fields, valueIdx).trim();

    if (trackerName.isEmpty) {
      skipped += 1;
      warnings.add('Line $lineNumber: empty tracker_name.');
      continue;
    }

    final recordedAt = DateTime.tryParse(recordedRaw)?.toUtc();
    if (recordedAt == null) {
      skipped += 1;
      warnings.add('Line $lineNumber: invalid ISO-8601 timestamp.');
      continue;
    }

    final normalizedNum = valueRaw.replaceAll(',', '.');
    final value = ExactDecimal.tryParse(normalizedNum, maxScale: 2);
    if (value == null || value.isZero || value.isNegative) {
      skipped += 1;
      warnings.add('Line $lineNumber: invalid positive numeric value.');
      continue;
    }

    final metricKey =
        metricIdx >= 0 && _cellAt(fields, metricIdx).trim().isNotEmpty
        ? _cellAt(fields, metricIdx).trim()
        : 'value';
    final unit = unitIdx >= 0 ? _cellAt(fields, unitIdx).trim() : '';
    final rawNote = noteIdx >= 0 ? _cellAt(fields, noteIdx).trim() : '';

    valid.add(
      CsvImportRow(
        trackerName: trackerName,
        metricKey: metricKey,
        value: value,
        unit: unit,
        recordedAtUtc: recordedAt,
        note: rawNote.isEmpty ? null : rawNote,
      ),
    );
    trackerNames.add(trackerName);
  }

  return CsvImportPreview(
    validRows: valid,
    skippedRowCount: skipped,
    warnings: warnings,
    trackerNames: trackerNames,
  );
}

String _cellAt(List<String> row, int index) =>
    index >= 0 && index < row.length ? row[index] : '';

List<List<String>> _parseCsvRows(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return const [];

  final rows = <List<String>>[];
  var currentRow = <String>[];
  final cell = StringBuffer();
  var inQuotes = false;

  for (var i = 0; i < trimmed.length; i++) {
    final ch = trimmed[i];
    if (inQuotes) {
      if (ch == '"') {
        if (i + 1 < trimmed.length && trimmed[i + 1] == '"') {
          cell.write('"');
          i += 1;
        } else {
          inQuotes = false;
        }
      } else {
        cell.write(ch);
      }
      continue;
    }

    if (ch == '"') {
      inQuotes = true;
    } else if (ch == ',') {
      currentRow.add(cell.toString());
      cell.clear();
    } else if (ch == '\r') {
      if (i + 1 < trimmed.length && trimmed[i + 1] == '\n') {
        i += 1;
      }
      currentRow.add(cell.toString());
      cell.clear();
      if (currentRow.any((v) => v.trim().isNotEmpty)) {
        rows.add(currentRow);
      }
      currentRow = <String>[];
    } else if (ch == '\n') {
      currentRow.add(cell.toString());
      cell.clear();
      if (currentRow.any((v) => v.trim().isNotEmpty)) {
        rows.add(currentRow);
      }
      currentRow = <String>[];
    } else {
      cell.write(ch);
    }
  }

  if (cell.isNotEmpty || currentRow.isNotEmpty) {
    currentRow.add(cell.toString());
    if (currentRow.any((v) => v.trim().isNotEmpty)) {
      rows.add(currentRow);
    }
  }
  return rows;
}
