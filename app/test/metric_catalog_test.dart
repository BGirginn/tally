import 'package:flutter_test/flutter_test.dart';
import 'package:tally/features/tracking/domain/metric_catalog.dart';
import 'package:tally/features/tracking/domain/tracker_templates.dart';

void main() {
  test('exposes the 10 MVP metric kinds and canonical units', () {
    expect(MetricKind.values.map((kind) => kind.name).toList(), [
      'number',
      'counter',
      'duration',
      'distance',
      'mass',
      'energy',
      'boolean',
      'category',
      'text',
      'datetime',
    ]);
    expect(canonicalUnitForKind(MetricKind.counter), 'count');
    expect(canonicalUnitForKind(MetricKind.duration), 's');
    expect(canonicalUnitForKind(MetricKind.distance), 'm');
    expect(canonicalUnitForKind(MetricKind.mass), 'g');
    expect(canonicalUnitForKind(MetricKind.energy), 'kcal');
    expect(canonicalUnitForKind(MetricKind.number), isNull);
    expect(maxPrecisionForKind(MetricKind.duration), 3);
    expect(maxPrecisionForKind(MetricKind.counter), 0);
    expect(
      allowedAggregationsForKind(MetricKind.mass),
      isNot(contains(MetricAggregation.sum)),
    );
  });

  test('ExactDecimal rejects overflow and silent rounding', () {
    expect(
      ExactDecimal.tryParse('12,5', maxScale: 2)?.toCanonicalString(),
      '12.5',
    );
    expect(
      ExactDecimal.tryParse('-3.25', maxScale: 2)?.toCanonicalString(),
      '-3.25',
    );
    expect(
      ExactDecimal.tryParse('-3.25', maxScale: 2, allowNegative: false),
      isNull,
    );
    expect(ExactDecimal.tryParse('1.234', maxScale: 2), isNull);
    expect(ExactDecimal.tryParse('1000000000000000000', maxScale: 0), isNull);
    expect(
      ExactDecimal.tryParse(
        '90071992547409.91',
        maxScale: 2,
      )?.toHundredthsOrNull(),
      9007199254740991,
    );
    final sum =
        ExactDecimal.tryParse('1.5', maxScale: 3)! +
        ExactDecimal.tryParse('0.005', maxScale: 3)!;
    expect(sum.toCanonicalString(), '1.505');
    expect(sum.format(decimalSeparator: ','), '1,505');
  });

  test('MetricDefinition and TypedMetricValue enforce SQL invariants', () {
    final invalidKey = MetricDefinition(
      id: 'm1',
      key: '1Bad',
      kind: MetricKind.number,
      label: 'Bad',
    );
    expect(invalidKey.validateDefinition(), isA<InvalidMetricKeyFailure>());

    final badDimension = MetricDefinition(
      id: 'm2',
      key: 'dist',
      kind: MetricKind.distance,
      dimensionKey: 'custom',
      label: 'Distance',
    );
    expect(
      badDimension.validateDefinition(),
      isA<InvalidMetricDimensionFailure>(),
    );

    final badMassAgg = MetricDefinition(
      id: 'm3',
      key: 'weight',
      kind: MetricKind.mass,
      label: 'Weight',
      precision: 1,
      defaultAggregation: MetricAggregation.sum,
    );
    expect(
      badMassAgg.validateDefinition(),
      isA<InvalidMetricAggregationFailure>(),
    );

    final durationDef = MetricDefinition(
      id: 'm4',
      key: 'duration',
      kind: MetricKind.duration,
      label: 'Duration',
      precision: 2,
      minValue: ExactDecimal.tryParse('1', maxScale: 2),
      maxValue: ExactDecimal.tryParse('3600', maxScale: 2),
      isRequired: true,
    );
    expect(durationDef.validateDefinition(), isNull);
    expect(
      validateMetricValue(
        durationDef,
        NumericMetricValue(ExactDecimal.tryParse('12.345', maxScale: 3)!),
      ),
      isA<MetricPrecisionExceededFailure>(),
    );
    expect(
      validateMetricValue(
        durationDef,
        NumericMetricValue(ExactDecimal.tryParse('-5', maxScale: 2)!),
      ),
      isA<MetricNegativeNotAllowedFailure>(),
    );
    expect(
      validateMetricValue(
        durationDef,
        NumericMetricValue(ExactDecimal.tryParse('0.5', maxScale: 2)!),
      ),
      isA<MetricOutOfBoundsFailure>(),
    );

    final categoryDef = MetricDefinition(
      id: 'm5',
      key: 'type',
      kind: MetricKind.category,
      label: 'Type',
      categoryOptions: const ['cardio', 'strength'],
      isRequired: true,
    );
    expect(categoryDef.validateDefinition(), isNull);
    expect(
      validateMetricValue(categoryDef, const CategoryMetricValue('unknown')),
      isA<UnknownCategoryOptionFailure>(),
    );
    expect(
      validateMetricValue(categoryDef, const CategoryMetricValue('cardio')),
      isNull,
    );

    final textDef = MetricDefinition(
      id: 'm6',
      key: 'note',
      kind: MetricKind.text,
      label: 'Note',
    );
    expect(
      validateMetricValue(textDef, TextMetricValue('a' * 1001)),
      isA<MetricTextTooLongFailure>(),
    );
  });

  test('provides 8 valid TR/EN templates with copy-on-create isolation', () {
    expect(mvpTrackerTemplates, hasLength(8));
    expect(mvpTrackerTemplates.map((t) => t.key).toSet(), {
      'study',
      'running',
      'workout',
      'reading',
      'language',
      'water',
      'nutrition',
      'body_weight',
    });

    for (final template in mvpTrackerTemplates) {
      for (final locale in ['tr', 'en']) {
        final draft = instantiateTemplate(template, localeCode: locale);
        expect(draft.name, isNotEmpty);
        expect(draft.metrics, isNotEmpty);
        for (final (index, metric) in draft.metrics.indexed) {
          final def = metric.toDefinition(id: 'm-$index', sortOrder: index);
          expect(
            def.validateDefinition(),
            isNull,
            reason: '${template.key}.$locale',
          );
        }
      }
    }

    expect(templateByKey('nutrition')?.isSensitive, isTrue);
    expect(templateByKey('body_weight')?.isSensitive, isTrue);
    expect(templateByKey('study')?.isSensitive, isFalse);

    final firstCopy = instantiateTemplate(
      templateByKey('workout')!,
      localeCode: 'en',
    );
    final secondCopy = instantiateTemplate(
      templateByKey('workout')!,
      localeCode: 'en',
    );
    firstCopy.metrics[1].categoryOptions!.add('swimming');
    expect(secondCopy.metrics[1].categoryOptions, isNot(contains('swimming')));
  });
}
