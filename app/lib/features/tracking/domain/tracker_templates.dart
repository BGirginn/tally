import 'metric_catalog.dart';

class TemplateMetricSpec {
  const TemplateMetricSpec({
    required this.key,
    required this.kind,
    this.dimensionKey,
    required this.labelTr,
    required this.labelEn,
    this.unitTr,
    this.unitEn,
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
  final String labelTr;
  final String labelEn;
  final String? unitTr;
  final String? unitEn;
  final int precision;
  final ExactDecimal? minValue;
  final ExactDecimal? maxValue;
  final bool isRequired;
  final bool sensitive;
  final List<String>? categoryOptions;
  final MetricAggregation? defaultAggregation;

  String labelForLocale(String localeCode) =>
      localeCode == 'en' ? labelEn : labelTr;

  String? unitForLocale(String localeCode) =>
      localeCode == 'en' ? (unitEn ?? unitTr) : (unitTr ?? unitEn);
}

class TrackerTemplate {
  const TrackerTemplate({
    required this.id,
    required this.revision,
    required this.key,
    required this.titleTr,
    required this.titleEn,
    required this.descriptionTr,
    required this.descriptionEn,
    required this.privacyClass,
    required this.metrics,
  });

  final String id;
  final int revision;
  final String key;
  final String titleTr;
  final String titleEn;
  final String descriptionTr;
  final String descriptionEn;
  final TrackerPrivacyClass privacyClass;
  final List<TemplateMetricSpec> metrics;

  String titleForLocale(String localeCode) =>
      localeCode == 'en' ? titleEn : titleTr;

  String descriptionForLocale(String localeCode) =>
      localeCode == 'en' ? descriptionEn : descriptionTr;

  bool get isSensitive => privacyClass == TrackerPrivacyClass.sensitive;
}

final List<TrackerTemplate> mvpTrackerTemplates = List.unmodifiable([
  TrackerTemplate(
    id: '10000000-0000-4000-8000-000000000001',
    revision: 1,
    key: 'study',
    titleTr: 'Ders',
    titleEn: 'Study',
    descriptionTr: 'Çalışma süresi ve çözülen soru sayısı.',
    descriptionEn: 'Study duration and questions solved.',
    privacyClass: TrackerPrivacyClass.normal,
    metrics: const [
      TemplateMetricSpec(
        key: 'duration',
        kind: MetricKind.duration,
        labelTr: 'Süre',
        labelEn: 'Duration',
        unitTr: 's',
        unitEn: 's',
        precision: 0,
        isRequired: true,
      ),
      TemplateMetricSpec(
        key: 'questions',
        kind: MetricKind.number,
        dimensionKey: 'questions',
        labelTr: 'Soru',
        labelEn: 'Questions',
        unitTr: 'soru',
        unitEn: 'questions',
        precision: 0,
      ),
    ],
  ),
  TrackerTemplate(
    id: '10000000-0000-4000-8000-000000000002',
    revision: 1,
    key: 'running',
    titleTr: 'Koşu',
    titleEn: 'Running',
    descriptionTr: 'Mesafe ve koşu süresi takibi.',
    descriptionEn: 'Track running distance and duration.',
    privacyClass: TrackerPrivacyClass.normal,
    metrics: const [
      TemplateMetricSpec(
        key: 'distance',
        kind: MetricKind.distance,
        labelTr: 'Mesafe',
        labelEn: 'Distance',
        unitTr: 'm',
        unitEn: 'm',
        precision: 2,
        isRequired: true,
      ),
      TemplateMetricSpec(
        key: 'duration',
        kind: MetricKind.duration,
        labelTr: 'Süre',
        labelEn: 'Duration',
        unitTr: 's',
        unitEn: 's',
        precision: 0,
      ),
    ],
  ),
  TrackerTemplate(
    id: '10000000-0000-4000-8000-000000000003',
    revision: 1,
    key: 'workout',
    titleTr: 'Spor',
    titleEn: 'Workout',
    descriptionTr: 'Antrenman süresi ve aktivite türü.',
    descriptionEn: 'Workout duration and activity type.',
    privacyClass: TrackerPrivacyClass.normal,
    metrics: const [
      TemplateMetricSpec(
        key: 'duration',
        kind: MetricKind.duration,
        labelTr: 'Süre',
        labelEn: 'Duration',
        unitTr: 's',
        unitEn: 's',
        precision: 0,
        isRequired: true,
      ),
      TemplateMetricSpec(
        key: 'workout_type',
        kind: MetricKind.category,
        labelTr: 'Tür',
        labelEn: 'Type',
        categoryOptions: ['cardio', 'strength', 'mobility', 'other'],
      ),
    ],
  ),
  TrackerTemplate(
    id: '10000000-0000-4000-8000-000000000004',
    revision: 1,
    key: 'reading',
    titleTr: 'Okuma',
    titleEn: 'Reading',
    descriptionTr: 'Okunan sayfa sayısı ve okuma süresi.',
    descriptionEn: 'Pages read and reading duration.',
    privacyClass: TrackerPrivacyClass.normal,
    metrics: const [
      TemplateMetricSpec(
        key: 'pages',
        kind: MetricKind.number,
        dimensionKey: 'pages',
        labelTr: 'Sayfa',
        labelEn: 'Pages',
        unitTr: 'sayfa',
        unitEn: 'pages',
        precision: 0,
        isRequired: true,
      ),
      TemplateMetricSpec(
        key: 'duration',
        kind: MetricKind.duration,
        labelTr: 'Süre',
        labelEn: 'Duration',
        unitTr: 's',
        unitEn: 's',
        precision: 0,
      ),
    ],
  ),
  TrackerTemplate(
    id: '10000000-0000-4000-8000-000000000005',
    revision: 1,
    key: 'language',
    titleTr: 'Dil',
    titleEn: 'Language',
    descriptionTr: 'Dil çalışma süresi ve yeni kelime sayacı.',
    descriptionEn: 'Language study duration and new words counter.',
    privacyClass: TrackerPrivacyClass.normal,
    metrics: const [
      TemplateMetricSpec(
        key: 'duration',
        kind: MetricKind.duration,
        labelTr: 'Süre',
        labelEn: 'Duration',
        unitTr: 's',
        unitEn: 's',
        precision: 0,
        isRequired: true,
      ),
      TemplateMetricSpec(
        key: 'words',
        kind: MetricKind.counter,
        labelTr: 'Kelime',
        labelEn: 'Words',
        unitTr: 'count',
        unitEn: 'count',
        precision: 0,
      ),
    ],
  ),
  TrackerTemplate(
    id: '10000000-0000-4000-8000-000000000006',
    revision: 1,
    key: 'water',
    titleTr: 'Su',
    titleEn: 'Water',
    descriptionTr: 'Tek dokunuşla günlük su bardak sayacı.',
    descriptionEn: 'One-tap daily water glass counter.',
    privacyClass: TrackerPrivacyClass.normal,
    metrics: const [
      TemplateMetricSpec(
        key: 'glasses',
        kind: MetricKind.counter,
        labelTr: 'Bardak',
        labelEn: 'Glasses',
        unitTr: 'count',
        unitEn: 'count',
        precision: 0,
        isRequired: true,
      ),
    ],
  ),
  TrackerTemplate(
    id: '10000000-0000-4000-8000-000000000007',
    revision: 1,
    key: 'nutrition',
    titleTr: 'Beslenme',
    titleEn: 'Nutrition',
    descriptionTr: 'Kişisel kalori ve öğün notu (varsayılan özel).',
    descriptionEn: 'Personal calories and meal note (private by default).',
    privacyClass: TrackerPrivacyClass.sensitive,
    metrics: const [
      TemplateMetricSpec(
        key: 'calories',
        kind: MetricKind.energy,
        labelTr: 'Kalori',
        labelEn: 'Calories',
        unitTr: 'kcal',
        unitEn: 'kcal',
        precision: 0,
        isRequired: true,
        sensitive: true,
      ),
      TemplateMetricSpec(
        key: 'meal_note',
        kind: MetricKind.text,
        labelTr: 'Öğün notu',
        labelEn: 'Meal note',
        sensitive: true,
      ),
    ],
  ),
  TrackerTemplate(
    id: '10000000-0000-4000-8000-000000000008',
    revision: 1,
    key: 'body_weight',
    titleTr: 'Vücut Ağırlığı',
    titleEn: 'Body Weight',
    descriptionTr: 'Kişisel ağırlık takibi (varsayılan özel, son değer).',
    descriptionEn: 'Personal weight tracking (private by default, latest).',
    privacyClass: TrackerPrivacyClass.sensitive,
    metrics: const [
      TemplateMetricSpec(
        key: 'weight',
        kind: MetricKind.mass,
        labelTr: 'Ağırlık',
        labelEn: 'Weight',
        unitTr: 'g',
        unitEn: 'g',
        precision: 1,
        isRequired: true,
        sensitive: true,
        defaultAggregation: MetricAggregation.last,
      ),
    ],
  ),
]);

TrackerTemplate? templateByKey(String key) {
  for (final template in mvpTrackerTemplates) {
    if (template.key == key) return template;
  }
  return null;
}

/// Instantiates a fresh, independent copy-on-create [TrackerDraft].
TrackerDraft instantiateTemplate(
  TrackerTemplate template, {
  required String localeCode,
}) => TrackerDraft(
  name: template.titleForLocale(localeCode),
  privacyClass: template.privacyClass,
  templateId: template.id,
  templateRevision: template.revision,
  metrics: [
    for (final spec in template.metrics)
      MetricDraft(
        key: spec.key,
        kind: spec.kind,
        dimensionKey: spec.dimensionKey,
        label: spec.labelForLocale(localeCode),
        unit: spec.unitForLocale(localeCode),
        precision: spec.precision,
        minValue: spec.minValue,
        maxValue: spec.maxValue,
        isRequired: spec.isRequired,
        sensitive: spec.sensitive,
        categoryOptions: spec.categoryOptions == null
            ? null
            : List<String>.from(spec.categoryOptions!),
        defaultAggregation: spec.defaultAggregation,
      ),
  ],
);
