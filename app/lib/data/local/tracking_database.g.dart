// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tracking_database.dart';

// ignore_for_file: type=lint
class $LocalTrackersTable extends LocalTrackers
    with TableInfo<$LocalTrackersTable, LocalTrackerRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalTrackersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _syncIdMeta = const VerificationMeta('syncId');
  @override
  late final GeneratedColumn<String> syncId = GeneratedColumn<String>(
    'sync_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _privacyClassMeta = const VerificationMeta(
    'privacyClass',
  );
  @override
  late final GeneratedColumn<String> privacyClass = GeneratedColumn<String>(
    'privacy_class',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('normal'),
  );
  static const VerificationMeta _templateIdMeta = const VerificationMeta(
    'templateId',
  );
  @override
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
    'template_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _templateRevisionMeta = const VerificationMeta(
    'templateRevision',
  );
  @override
  late final GeneratedColumn<int> templateRevision = GeneratedColumn<int>(
    'template_revision',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _archivedAtMicrosMeta = const VerificationMeta(
    'archivedAtMicros',
  );
  @override
  late final GeneratedColumn<int> archivedAtMicros = GeneratedColumn<int>(
    'archived_at_micros',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    syncId,
    name,
    privacyClass,
    templateId,
    templateRevision,
    archivedAtMicros,
    version,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_trackers';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalTrackerRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('sync_id')) {
      context.handle(
        _syncIdMeta,
        syncId.isAcceptableOrUnknown(data['sync_id']!, _syncIdMeta),
      );
    } else if (isInserting) {
      context.missing(_syncIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('privacy_class')) {
      context.handle(
        _privacyClassMeta,
        privacyClass.isAcceptableOrUnknown(
          data['privacy_class']!,
          _privacyClassMeta,
        ),
      );
    }
    if (data.containsKey('template_id')) {
      context.handle(
        _templateIdMeta,
        templateId.isAcceptableOrUnknown(data['template_id']!, _templateIdMeta),
      );
    }
    if (data.containsKey('template_revision')) {
      context.handle(
        _templateRevisionMeta,
        templateRevision.isAcceptableOrUnknown(
          data['template_revision']!,
          _templateRevisionMeta,
        ),
      );
    }
    if (data.containsKey('archived_at_micros')) {
      context.handle(
        _archivedAtMicrosMeta,
        archivedAtMicros.isAcceptableOrUnknown(
          data['archived_at_micros']!,
          _archivedAtMicrosMeta,
        ),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalTrackerRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalTrackerRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      syncId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      privacyClass: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}privacy_class'],
      )!,
      templateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_id'],
      ),
      templateRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}template_revision'],
      ),
      archivedAtMicros: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}archived_at_micros'],
      ),
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
    );
  }

  @override
  $LocalTrackersTable createAlias(String alias) {
    return $LocalTrackersTable(attachedDatabase, alias);
  }
}

class LocalTrackerRow extends DataClass implements Insertable<LocalTrackerRow> {
  final int id;
  final String syncId;
  final String name;
  final String privacyClass;
  final String? templateId;
  final int? templateRevision;
  final int? archivedAtMicros;
  final int version;
  const LocalTrackerRow({
    required this.id,
    required this.syncId,
    required this.name,
    required this.privacyClass,
    this.templateId,
    this.templateRevision,
    this.archivedAtMicros,
    required this.version,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['sync_id'] = Variable<String>(syncId);
    map['name'] = Variable<String>(name);
    map['privacy_class'] = Variable<String>(privacyClass);
    if (!nullToAbsent || templateId != null) {
      map['template_id'] = Variable<String>(templateId);
    }
    if (!nullToAbsent || templateRevision != null) {
      map['template_revision'] = Variable<int>(templateRevision);
    }
    if (!nullToAbsent || archivedAtMicros != null) {
      map['archived_at_micros'] = Variable<int>(archivedAtMicros);
    }
    map['version'] = Variable<int>(version);
    return map;
  }

  LocalTrackersCompanion toCompanion(bool nullToAbsent) {
    return LocalTrackersCompanion(
      id: Value(id),
      syncId: Value(syncId),
      name: Value(name),
      privacyClass: Value(privacyClass),
      templateId: templateId == null && nullToAbsent
          ? const Value.absent()
          : Value(templateId),
      templateRevision: templateRevision == null && nullToAbsent
          ? const Value.absent()
          : Value(templateRevision),
      archivedAtMicros: archivedAtMicros == null && nullToAbsent
          ? const Value.absent()
          : Value(archivedAtMicros),
      version: Value(version),
    );
  }

  factory LocalTrackerRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalTrackerRow(
      id: serializer.fromJson<int>(json['id']),
      syncId: serializer.fromJson<String>(json['syncId']),
      name: serializer.fromJson<String>(json['name']),
      privacyClass: serializer.fromJson<String>(json['privacyClass']),
      templateId: serializer.fromJson<String?>(json['templateId']),
      templateRevision: serializer.fromJson<int?>(json['templateRevision']),
      archivedAtMicros: serializer.fromJson<int?>(json['archivedAtMicros']),
      version: serializer.fromJson<int>(json['version']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'syncId': serializer.toJson<String>(syncId),
      'name': serializer.toJson<String>(name),
      'privacyClass': serializer.toJson<String>(privacyClass),
      'templateId': serializer.toJson<String?>(templateId),
      'templateRevision': serializer.toJson<int?>(templateRevision),
      'archivedAtMicros': serializer.toJson<int?>(archivedAtMicros),
      'version': serializer.toJson<int>(version),
    };
  }

  LocalTrackerRow copyWith({
    int? id,
    String? syncId,
    String? name,
    String? privacyClass,
    Value<String?> templateId = const Value.absent(),
    Value<int?> templateRevision = const Value.absent(),
    Value<int?> archivedAtMicros = const Value.absent(),
    int? version,
  }) => LocalTrackerRow(
    id: id ?? this.id,
    syncId: syncId ?? this.syncId,
    name: name ?? this.name,
    privacyClass: privacyClass ?? this.privacyClass,
    templateId: templateId.present ? templateId.value : this.templateId,
    templateRevision: templateRevision.present
        ? templateRevision.value
        : this.templateRevision,
    archivedAtMicros: archivedAtMicros.present
        ? archivedAtMicros.value
        : this.archivedAtMicros,
    version: version ?? this.version,
  );
  LocalTrackerRow copyWithCompanion(LocalTrackersCompanion data) {
    return LocalTrackerRow(
      id: data.id.present ? data.id.value : this.id,
      syncId: data.syncId.present ? data.syncId.value : this.syncId,
      name: data.name.present ? data.name.value : this.name,
      privacyClass: data.privacyClass.present
          ? data.privacyClass.value
          : this.privacyClass,
      templateId: data.templateId.present
          ? data.templateId.value
          : this.templateId,
      templateRevision: data.templateRevision.present
          ? data.templateRevision.value
          : this.templateRevision,
      archivedAtMicros: data.archivedAtMicros.present
          ? data.archivedAtMicros.value
          : this.archivedAtMicros,
      version: data.version.present ? data.version.value : this.version,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalTrackerRow(')
          ..write('id: $id, ')
          ..write('syncId: $syncId, ')
          ..write('name: $name, ')
          ..write('privacyClass: $privacyClass, ')
          ..write('templateId: $templateId, ')
          ..write('templateRevision: $templateRevision, ')
          ..write('archivedAtMicros: $archivedAtMicros, ')
          ..write('version: $version')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    syncId,
    name,
    privacyClass,
    templateId,
    templateRevision,
    archivedAtMicros,
    version,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalTrackerRow &&
          other.id == this.id &&
          other.syncId == this.syncId &&
          other.name == this.name &&
          other.privacyClass == this.privacyClass &&
          other.templateId == this.templateId &&
          other.templateRevision == this.templateRevision &&
          other.archivedAtMicros == this.archivedAtMicros &&
          other.version == this.version);
}

class LocalTrackersCompanion extends UpdateCompanion<LocalTrackerRow> {
  final Value<int> id;
  final Value<String> syncId;
  final Value<String> name;
  final Value<String> privacyClass;
  final Value<String?> templateId;
  final Value<int?> templateRevision;
  final Value<int?> archivedAtMicros;
  final Value<int> version;
  const LocalTrackersCompanion({
    this.id = const Value.absent(),
    this.syncId = const Value.absent(),
    this.name = const Value.absent(),
    this.privacyClass = const Value.absent(),
    this.templateId = const Value.absent(),
    this.templateRevision = const Value.absent(),
    this.archivedAtMicros = const Value.absent(),
    this.version = const Value.absent(),
  });
  LocalTrackersCompanion.insert({
    this.id = const Value.absent(),
    required String syncId,
    required String name,
    this.privacyClass = const Value.absent(),
    this.templateId = const Value.absent(),
    this.templateRevision = const Value.absent(),
    this.archivedAtMicros = const Value.absent(),
    this.version = const Value.absent(),
  }) : syncId = Value(syncId),
       name = Value(name);
  static Insertable<LocalTrackerRow> custom({
    Expression<int>? id,
    Expression<String>? syncId,
    Expression<String>? name,
    Expression<String>? privacyClass,
    Expression<String>? templateId,
    Expression<int>? templateRevision,
    Expression<int>? archivedAtMicros,
    Expression<int>? version,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (syncId != null) 'sync_id': syncId,
      if (name != null) 'name': name,
      if (privacyClass != null) 'privacy_class': privacyClass,
      if (templateId != null) 'template_id': templateId,
      if (templateRevision != null) 'template_revision': templateRevision,
      if (archivedAtMicros != null) 'archived_at_micros': archivedAtMicros,
      if (version != null) 'version': version,
    });
  }

  LocalTrackersCompanion copyWith({
    Value<int>? id,
    Value<String>? syncId,
    Value<String>? name,
    Value<String>? privacyClass,
    Value<String?>? templateId,
    Value<int?>? templateRevision,
    Value<int?>? archivedAtMicros,
    Value<int>? version,
  }) {
    return LocalTrackersCompanion(
      id: id ?? this.id,
      syncId: syncId ?? this.syncId,
      name: name ?? this.name,
      privacyClass: privacyClass ?? this.privacyClass,
      templateId: templateId ?? this.templateId,
      templateRevision: templateRevision ?? this.templateRevision,
      archivedAtMicros: archivedAtMicros ?? this.archivedAtMicros,
      version: version ?? this.version,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (syncId.present) {
      map['sync_id'] = Variable<String>(syncId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (privacyClass.present) {
      map['privacy_class'] = Variable<String>(privacyClass.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<String>(templateId.value);
    }
    if (templateRevision.present) {
      map['template_revision'] = Variable<int>(templateRevision.value);
    }
    if (archivedAtMicros.present) {
      map['archived_at_micros'] = Variable<int>(archivedAtMicros.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalTrackersCompanion(')
          ..write('id: $id, ')
          ..write('syncId: $syncId, ')
          ..write('name: $name, ')
          ..write('privacyClass: $privacyClass, ')
          ..write('templateId: $templateId, ')
          ..write('templateRevision: $templateRevision, ')
          ..write('archivedAtMicros: $archivedAtMicros, ')
          ..write('version: $version')
          ..write(')'))
        .toString();
  }
}

class $LocalMetricsTable extends LocalMetrics
    with TableInfo<$LocalMetricsTable, LocalMetricRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalMetricsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _trackerIdMeta = const VerificationMeta(
    'trackerId',
  );
  @override
  late final GeneratedColumn<int> trackerId = GeneratedColumn<int>(
    'tracker_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES local_trackers (id)',
    ),
  );
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  @override
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _metricKeyMeta = const VerificationMeta(
    'metricKey',
  );
  @override
  late final GeneratedColumn<String> metricKey = GeneratedColumn<String>(
    'metric_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('value'),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('number'),
  );
  static const VerificationMeta _dimensionKeyMeta = const VerificationMeta(
    'dimensionKey',
  );
  @override
  late final GeneratedColumn<String> dimensionKey = GeneratedColumn<String>(
    'dimension_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('value'),
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _precisionMeta = const VerificationMeta(
    'precision',
  );
  @override
  late final GeneratedColumn<int> precision = GeneratedColumn<int>(
    'precision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(2),
  );
  static const VerificationMeta _minValueMeta = const VerificationMeta(
    'minValue',
  );
  @override
  late final GeneratedColumn<String> minValue = GeneratedColumn<String>(
    'min_value',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _maxValueMeta = const VerificationMeta(
    'maxValue',
  );
  @override
  late final GeneratedColumn<String> maxValue = GeneratedColumn<String>(
    'max_value',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isRequiredMeta = const VerificationMeta(
    'isRequired',
  );
  @override
  late final GeneratedColumn<bool> isRequired = GeneratedColumn<bool>(
    'is_required',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_required" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _sensitiveMeta = const VerificationMeta(
    'sensitive',
  );
  @override
  late final GeneratedColumn<bool> sensitive = GeneratedColumn<bool>(
    'sensitive',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("sensitive" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _categoryOptionsJsonMeta =
      const VerificationMeta('categoryOptionsJson');
  @override
  late final GeneratedColumn<String> categoryOptionsJson =
      GeneratedColumn<String>(
        'category_options_json',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _defaultAggregationMeta =
      const VerificationMeta('defaultAggregation');
  @override
  late final GeneratedColumn<String> defaultAggregation =
      GeneratedColumn<String>(
        'default_aggregation',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('sum'),
      );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    trackerId,
    unit,
    metricKey,
    kind,
    dimensionKey,
    revision,
    label,
    precision,
    minValue,
    maxValue,
    isRequired,
    sensitive,
    categoryOptionsJson,
    defaultAggregation,
    sortOrder,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_metrics';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalMetricRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('tracker_id')) {
      context.handle(
        _trackerIdMeta,
        trackerId.isAcceptableOrUnknown(data['tracker_id']!, _trackerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_trackerIdMeta);
    }
    if (data.containsKey('unit')) {
      context.handle(
        _unitMeta,
        unit.isAcceptableOrUnknown(data['unit']!, _unitMeta),
      );
    } else if (isInserting) {
      context.missing(_unitMeta);
    }
    if (data.containsKey('metric_key')) {
      context.handle(
        _metricKeyMeta,
        metricKey.isAcceptableOrUnknown(data['metric_key']!, _metricKeyMeta),
      );
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    }
    if (data.containsKey('dimension_key')) {
      context.handle(
        _dimensionKeyMeta,
        dimensionKey.isAcceptableOrUnknown(
          data['dimension_key']!,
          _dimensionKeyMeta,
        ),
      );
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    }
    if (data.containsKey('precision')) {
      context.handle(
        _precisionMeta,
        precision.isAcceptableOrUnknown(data['precision']!, _precisionMeta),
      );
    }
    if (data.containsKey('min_value')) {
      context.handle(
        _minValueMeta,
        minValue.isAcceptableOrUnknown(data['min_value']!, _minValueMeta),
      );
    }
    if (data.containsKey('max_value')) {
      context.handle(
        _maxValueMeta,
        maxValue.isAcceptableOrUnknown(data['max_value']!, _maxValueMeta),
      );
    }
    if (data.containsKey('is_required')) {
      context.handle(
        _isRequiredMeta,
        isRequired.isAcceptableOrUnknown(data['is_required']!, _isRequiredMeta),
      );
    }
    if (data.containsKey('sensitive')) {
      context.handle(
        _sensitiveMeta,
        sensitive.isAcceptableOrUnknown(data['sensitive']!, _sensitiveMeta),
      );
    }
    if (data.containsKey('category_options_json')) {
      context.handle(
        _categoryOptionsJsonMeta,
        categoryOptionsJson.isAcceptableOrUnknown(
          data['category_options_json']!,
          _categoryOptionsJsonMeta,
        ),
      );
    }
    if (data.containsKey('default_aggregation')) {
      context.handle(
        _defaultAggregationMeta,
        defaultAggregation.isAcceptableOrUnknown(
          data['default_aggregation']!,
          _defaultAggregationMeta,
        ),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {id, trackerId},
    {trackerId, metricKey},
  ];
  @override
  LocalMetricRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalMetricRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      trackerId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tracker_id'],
      )!,
      unit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit'],
      )!,
      metricKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}metric_key'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      dimensionKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dimension_key'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      precision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}precision'],
      )!,
      minValue: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}min_value'],
      ),
      maxValue: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}max_value'],
      ),
      isRequired: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_required'],
      )!,
      sensitive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}sensitive'],
      )!,
      categoryOptionsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_options_json'],
      ),
      defaultAggregation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}default_aggregation'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
    );
  }

  @override
  $LocalMetricsTable createAlias(String alias) {
    return $LocalMetricsTable(attachedDatabase, alias);
  }
}

class LocalMetricRow extends DataClass implements Insertable<LocalMetricRow> {
  final String id;
  final int trackerId;
  final String unit;
  final String metricKey;
  final String kind;
  final String dimensionKey;
  final int revision;
  final String label;
  final int precision;
  final String? minValue;
  final String? maxValue;
  final bool isRequired;
  final bool sensitive;
  final String? categoryOptionsJson;
  final String defaultAggregation;
  final int sortOrder;
  const LocalMetricRow({
    required this.id,
    required this.trackerId,
    required this.unit,
    required this.metricKey,
    required this.kind,
    required this.dimensionKey,
    required this.revision,
    required this.label,
    required this.precision,
    this.minValue,
    this.maxValue,
    required this.isRequired,
    required this.sensitive,
    this.categoryOptionsJson,
    required this.defaultAggregation,
    required this.sortOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['tracker_id'] = Variable<int>(trackerId);
    map['unit'] = Variable<String>(unit);
    map['metric_key'] = Variable<String>(metricKey);
    map['kind'] = Variable<String>(kind);
    map['dimension_key'] = Variable<String>(dimensionKey);
    map['revision'] = Variable<int>(revision);
    map['label'] = Variable<String>(label);
    map['precision'] = Variable<int>(precision);
    if (!nullToAbsent || minValue != null) {
      map['min_value'] = Variable<String>(minValue);
    }
    if (!nullToAbsent || maxValue != null) {
      map['max_value'] = Variable<String>(maxValue);
    }
    map['is_required'] = Variable<bool>(isRequired);
    map['sensitive'] = Variable<bool>(sensitive);
    if (!nullToAbsent || categoryOptionsJson != null) {
      map['category_options_json'] = Variable<String>(categoryOptionsJson);
    }
    map['default_aggregation'] = Variable<String>(defaultAggregation);
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  LocalMetricsCompanion toCompanion(bool nullToAbsent) {
    return LocalMetricsCompanion(
      id: Value(id),
      trackerId: Value(trackerId),
      unit: Value(unit),
      metricKey: Value(metricKey),
      kind: Value(kind),
      dimensionKey: Value(dimensionKey),
      revision: Value(revision),
      label: Value(label),
      precision: Value(precision),
      minValue: minValue == null && nullToAbsent
          ? const Value.absent()
          : Value(minValue),
      maxValue: maxValue == null && nullToAbsent
          ? const Value.absent()
          : Value(maxValue),
      isRequired: Value(isRequired),
      sensitive: Value(sensitive),
      categoryOptionsJson: categoryOptionsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryOptionsJson),
      defaultAggregation: Value(defaultAggregation),
      sortOrder: Value(sortOrder),
    );
  }

  factory LocalMetricRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalMetricRow(
      id: serializer.fromJson<String>(json['id']),
      trackerId: serializer.fromJson<int>(json['trackerId']),
      unit: serializer.fromJson<String>(json['unit']),
      metricKey: serializer.fromJson<String>(json['metricKey']),
      kind: serializer.fromJson<String>(json['kind']),
      dimensionKey: serializer.fromJson<String>(json['dimensionKey']),
      revision: serializer.fromJson<int>(json['revision']),
      label: serializer.fromJson<String>(json['label']),
      precision: serializer.fromJson<int>(json['precision']),
      minValue: serializer.fromJson<String?>(json['minValue']),
      maxValue: serializer.fromJson<String?>(json['maxValue']),
      isRequired: serializer.fromJson<bool>(json['isRequired']),
      sensitive: serializer.fromJson<bool>(json['sensitive']),
      categoryOptionsJson: serializer.fromJson<String?>(
        json['categoryOptionsJson'],
      ),
      defaultAggregation: serializer.fromJson<String>(
        json['defaultAggregation'],
      ),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'trackerId': serializer.toJson<int>(trackerId),
      'unit': serializer.toJson<String>(unit),
      'metricKey': serializer.toJson<String>(metricKey),
      'kind': serializer.toJson<String>(kind),
      'dimensionKey': serializer.toJson<String>(dimensionKey),
      'revision': serializer.toJson<int>(revision),
      'label': serializer.toJson<String>(label),
      'precision': serializer.toJson<int>(precision),
      'minValue': serializer.toJson<String?>(minValue),
      'maxValue': serializer.toJson<String?>(maxValue),
      'isRequired': serializer.toJson<bool>(isRequired),
      'sensitive': serializer.toJson<bool>(sensitive),
      'categoryOptionsJson': serializer.toJson<String?>(categoryOptionsJson),
      'defaultAggregation': serializer.toJson<String>(defaultAggregation),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  LocalMetricRow copyWith({
    String? id,
    int? trackerId,
    String? unit,
    String? metricKey,
    String? kind,
    String? dimensionKey,
    int? revision,
    String? label,
    int? precision,
    Value<String?> minValue = const Value.absent(),
    Value<String?> maxValue = const Value.absent(),
    bool? isRequired,
    bool? sensitive,
    Value<String?> categoryOptionsJson = const Value.absent(),
    String? defaultAggregation,
    int? sortOrder,
  }) => LocalMetricRow(
    id: id ?? this.id,
    trackerId: trackerId ?? this.trackerId,
    unit: unit ?? this.unit,
    metricKey: metricKey ?? this.metricKey,
    kind: kind ?? this.kind,
    dimensionKey: dimensionKey ?? this.dimensionKey,
    revision: revision ?? this.revision,
    label: label ?? this.label,
    precision: precision ?? this.precision,
    minValue: minValue.present ? minValue.value : this.minValue,
    maxValue: maxValue.present ? maxValue.value : this.maxValue,
    isRequired: isRequired ?? this.isRequired,
    sensitive: sensitive ?? this.sensitive,
    categoryOptionsJson: categoryOptionsJson.present
        ? categoryOptionsJson.value
        : this.categoryOptionsJson,
    defaultAggregation: defaultAggregation ?? this.defaultAggregation,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  LocalMetricRow copyWithCompanion(LocalMetricsCompanion data) {
    return LocalMetricRow(
      id: data.id.present ? data.id.value : this.id,
      trackerId: data.trackerId.present ? data.trackerId.value : this.trackerId,
      unit: data.unit.present ? data.unit.value : this.unit,
      metricKey: data.metricKey.present ? data.metricKey.value : this.metricKey,
      kind: data.kind.present ? data.kind.value : this.kind,
      dimensionKey: data.dimensionKey.present
          ? data.dimensionKey.value
          : this.dimensionKey,
      revision: data.revision.present ? data.revision.value : this.revision,
      label: data.label.present ? data.label.value : this.label,
      precision: data.precision.present ? data.precision.value : this.precision,
      minValue: data.minValue.present ? data.minValue.value : this.minValue,
      maxValue: data.maxValue.present ? data.maxValue.value : this.maxValue,
      isRequired: data.isRequired.present
          ? data.isRequired.value
          : this.isRequired,
      sensitive: data.sensitive.present ? data.sensitive.value : this.sensitive,
      categoryOptionsJson: data.categoryOptionsJson.present
          ? data.categoryOptionsJson.value
          : this.categoryOptionsJson,
      defaultAggregation: data.defaultAggregation.present
          ? data.defaultAggregation.value
          : this.defaultAggregation,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalMetricRow(')
          ..write('id: $id, ')
          ..write('trackerId: $trackerId, ')
          ..write('unit: $unit, ')
          ..write('metricKey: $metricKey, ')
          ..write('kind: $kind, ')
          ..write('dimensionKey: $dimensionKey, ')
          ..write('revision: $revision, ')
          ..write('label: $label, ')
          ..write('precision: $precision, ')
          ..write('minValue: $minValue, ')
          ..write('maxValue: $maxValue, ')
          ..write('isRequired: $isRequired, ')
          ..write('sensitive: $sensitive, ')
          ..write('categoryOptionsJson: $categoryOptionsJson, ')
          ..write('defaultAggregation: $defaultAggregation, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    trackerId,
    unit,
    metricKey,
    kind,
    dimensionKey,
    revision,
    label,
    precision,
    minValue,
    maxValue,
    isRequired,
    sensitive,
    categoryOptionsJson,
    defaultAggregation,
    sortOrder,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalMetricRow &&
          other.id == this.id &&
          other.trackerId == this.trackerId &&
          other.unit == this.unit &&
          other.metricKey == this.metricKey &&
          other.kind == this.kind &&
          other.dimensionKey == this.dimensionKey &&
          other.revision == this.revision &&
          other.label == this.label &&
          other.precision == this.precision &&
          other.minValue == this.minValue &&
          other.maxValue == this.maxValue &&
          other.isRequired == this.isRequired &&
          other.sensitive == this.sensitive &&
          other.categoryOptionsJson == this.categoryOptionsJson &&
          other.defaultAggregation == this.defaultAggregation &&
          other.sortOrder == this.sortOrder);
}

class LocalMetricsCompanion extends UpdateCompanion<LocalMetricRow> {
  final Value<String> id;
  final Value<int> trackerId;
  final Value<String> unit;
  final Value<String> metricKey;
  final Value<String> kind;
  final Value<String> dimensionKey;
  final Value<int> revision;
  final Value<String> label;
  final Value<int> precision;
  final Value<String?> minValue;
  final Value<String?> maxValue;
  final Value<bool> isRequired;
  final Value<bool> sensitive;
  final Value<String?> categoryOptionsJson;
  final Value<String> defaultAggregation;
  final Value<int> sortOrder;
  final Value<int> rowid;
  const LocalMetricsCompanion({
    this.id = const Value.absent(),
    this.trackerId = const Value.absent(),
    this.unit = const Value.absent(),
    this.metricKey = const Value.absent(),
    this.kind = const Value.absent(),
    this.dimensionKey = const Value.absent(),
    this.revision = const Value.absent(),
    this.label = const Value.absent(),
    this.precision = const Value.absent(),
    this.minValue = const Value.absent(),
    this.maxValue = const Value.absent(),
    this.isRequired = const Value.absent(),
    this.sensitive = const Value.absent(),
    this.categoryOptionsJson = const Value.absent(),
    this.defaultAggregation = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalMetricsCompanion.insert({
    required String id,
    required int trackerId,
    required String unit,
    this.metricKey = const Value.absent(),
    this.kind = const Value.absent(),
    this.dimensionKey = const Value.absent(),
    this.revision = const Value.absent(),
    this.label = const Value.absent(),
    this.precision = const Value.absent(),
    this.minValue = const Value.absent(),
    this.maxValue = const Value.absent(),
    this.isRequired = const Value.absent(),
    this.sensitive = const Value.absent(),
    this.categoryOptionsJson = const Value.absent(),
    this.defaultAggregation = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       trackerId = Value(trackerId),
       unit = Value(unit);
  static Insertable<LocalMetricRow> custom({
    Expression<String>? id,
    Expression<int>? trackerId,
    Expression<String>? unit,
    Expression<String>? metricKey,
    Expression<String>? kind,
    Expression<String>? dimensionKey,
    Expression<int>? revision,
    Expression<String>? label,
    Expression<int>? precision,
    Expression<String>? minValue,
    Expression<String>? maxValue,
    Expression<bool>? isRequired,
    Expression<bool>? sensitive,
    Expression<String>? categoryOptionsJson,
    Expression<String>? defaultAggregation,
    Expression<int>? sortOrder,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (trackerId != null) 'tracker_id': trackerId,
      if (unit != null) 'unit': unit,
      if (metricKey != null) 'metric_key': metricKey,
      if (kind != null) 'kind': kind,
      if (dimensionKey != null) 'dimension_key': dimensionKey,
      if (revision != null) 'revision': revision,
      if (label != null) 'label': label,
      if (precision != null) 'precision': precision,
      if (minValue != null) 'min_value': minValue,
      if (maxValue != null) 'max_value': maxValue,
      if (isRequired != null) 'is_required': isRequired,
      if (sensitive != null) 'sensitive': sensitive,
      if (categoryOptionsJson != null)
        'category_options_json': categoryOptionsJson,
      if (defaultAggregation != null) 'default_aggregation': defaultAggregation,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalMetricsCompanion copyWith({
    Value<String>? id,
    Value<int>? trackerId,
    Value<String>? unit,
    Value<String>? metricKey,
    Value<String>? kind,
    Value<String>? dimensionKey,
    Value<int>? revision,
    Value<String>? label,
    Value<int>? precision,
    Value<String?>? minValue,
    Value<String?>? maxValue,
    Value<bool>? isRequired,
    Value<bool>? sensitive,
    Value<String?>? categoryOptionsJson,
    Value<String>? defaultAggregation,
    Value<int>? sortOrder,
    Value<int>? rowid,
  }) {
    return LocalMetricsCompanion(
      id: id ?? this.id,
      trackerId: trackerId ?? this.trackerId,
      unit: unit ?? this.unit,
      metricKey: metricKey ?? this.metricKey,
      kind: kind ?? this.kind,
      dimensionKey: dimensionKey ?? this.dimensionKey,
      revision: revision ?? this.revision,
      label: label ?? this.label,
      precision: precision ?? this.precision,
      minValue: minValue ?? this.minValue,
      maxValue: maxValue ?? this.maxValue,
      isRequired: isRequired ?? this.isRequired,
      sensitive: sensitive ?? this.sensitive,
      categoryOptionsJson: categoryOptionsJson ?? this.categoryOptionsJson,
      defaultAggregation: defaultAggregation ?? this.defaultAggregation,
      sortOrder: sortOrder ?? this.sortOrder,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (trackerId.present) {
      map['tracker_id'] = Variable<int>(trackerId.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (metricKey.present) {
      map['metric_key'] = Variable<String>(metricKey.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (dimensionKey.present) {
      map['dimension_key'] = Variable<String>(dimensionKey.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (precision.present) {
      map['precision'] = Variable<int>(precision.value);
    }
    if (minValue.present) {
      map['min_value'] = Variable<String>(minValue.value);
    }
    if (maxValue.present) {
      map['max_value'] = Variable<String>(maxValue.value);
    }
    if (isRequired.present) {
      map['is_required'] = Variable<bool>(isRequired.value);
    }
    if (sensitive.present) {
      map['sensitive'] = Variable<bool>(sensitive.value);
    }
    if (categoryOptionsJson.present) {
      map['category_options_json'] = Variable<String>(
        categoryOptionsJson.value,
      );
    }
    if (defaultAggregation.present) {
      map['default_aggregation'] = Variable<String>(defaultAggregation.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalMetricsCompanion(')
          ..write('id: $id, ')
          ..write('trackerId: $trackerId, ')
          ..write('unit: $unit, ')
          ..write('metricKey: $metricKey, ')
          ..write('kind: $kind, ')
          ..write('dimensionKey: $dimensionKey, ')
          ..write('revision: $revision, ')
          ..write('label: $label, ')
          ..write('precision: $precision, ')
          ..write('minValue: $minValue, ')
          ..write('maxValue: $maxValue, ')
          ..write('isRequired: $isRequired, ')
          ..write('sensitive: $sensitive, ')
          ..write('categoryOptionsJson: $categoryOptionsJson, ')
          ..write('defaultAggregation: $defaultAggregation, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalEntriesTable extends LocalEntries
    with TableInfo<$LocalEntriesTable, LocalEntryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sequenceMeta = const VerificationMeta(
    'sequence',
  );
  @override
  late final GeneratedColumn<int> sequence = GeneratedColumn<int>(
    'sequence',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _trackerIdMeta = const VerificationMeta(
    'trackerId',
  );
  @override
  late final GeneratedColumn<int> trackerId = GeneratedColumn<int>(
    'tracker_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES local_trackers (id)',
    ),
  );
  static const VerificationMeta _recordedAtMicrosMeta = const VerificationMeta(
    'recordedAtMicros',
  );
  @override
  late final GeneratedColumn<int> recordedAtMicros = GeneratedColumn<int>(
    'recorded_at_micros',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _legacyRecordedAtMeta = const VerificationMeta(
    'legacyRecordedAt',
  );
  @override
  late final GeneratedColumn<String> legacyRecordedAt = GeneratedColumn<String>(
    'legacy_recorded_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _legacySourceIdMeta = const VerificationMeta(
    'legacySourceId',
  );
  @override
  late final GeneratedColumn<String> legacySourceId = GeneratedColumn<String>(
    'legacy_source_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _legacyOccurrenceMeta = const VerificationMeta(
    'legacyOccurrence',
  );
  @override
  late final GeneratedColumn<int> legacyOccurrence = GeneratedColumn<int>(
    'legacy_occurrence',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _trackerVersionMeta = const VerificationMeta(
    'trackerVersion',
  );
  @override
  late final GeneratedColumn<int> trackerVersion = GeneratedColumn<int>(
    'tracker_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('manual'),
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _editedAtMicrosMeta = const VerificationMeta(
    'editedAtMicros',
  );
  @override
  late final GeneratedColumn<int> editedAtMicros = GeneratedColumn<int>(
    'edited_at_micros',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    sequence,
    id,
    trackerId,
    recordedAtMicros,
    legacyRecordedAt,
    legacySourceId,
    legacyOccurrence,
    trackerVersion,
    source,
    note,
    editedAtMicros,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalEntryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('sequence')) {
      context.handle(
        _sequenceMeta,
        sequence.isAcceptableOrUnknown(data['sequence']!, _sequenceMeta),
      );
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('tracker_id')) {
      context.handle(
        _trackerIdMeta,
        trackerId.isAcceptableOrUnknown(data['tracker_id']!, _trackerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_trackerIdMeta);
    }
    if (data.containsKey('recorded_at_micros')) {
      context.handle(
        _recordedAtMicrosMeta,
        recordedAtMicros.isAcceptableOrUnknown(
          data['recorded_at_micros']!,
          _recordedAtMicrosMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_recordedAtMicrosMeta);
    }
    if (data.containsKey('legacy_recorded_at')) {
      context.handle(
        _legacyRecordedAtMeta,
        legacyRecordedAt.isAcceptableOrUnknown(
          data['legacy_recorded_at']!,
          _legacyRecordedAtMeta,
        ),
      );
    }
    if (data.containsKey('legacy_source_id')) {
      context.handle(
        _legacySourceIdMeta,
        legacySourceId.isAcceptableOrUnknown(
          data['legacy_source_id']!,
          _legacySourceIdMeta,
        ),
      );
    }
    if (data.containsKey('legacy_occurrence')) {
      context.handle(
        _legacyOccurrenceMeta,
        legacyOccurrence.isAcceptableOrUnknown(
          data['legacy_occurrence']!,
          _legacyOccurrenceMeta,
        ),
      );
    }
    if (data.containsKey('tracker_version')) {
      context.handle(
        _trackerVersionMeta,
        trackerVersion.isAcceptableOrUnknown(
          data['tracker_version']!,
          _trackerVersionMeta,
        ),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('edited_at_micros')) {
      context.handle(
        _editedAtMicrosMeta,
        editedAtMicros.isAcceptableOrUnknown(
          data['edited_at_micros']!,
          _editedAtMicrosMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sequence};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {id, trackerId},
  ];
  @override
  LocalEntryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalEntryRow(
      sequence: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sequence'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      trackerId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tracker_id'],
      )!,
      recordedAtMicros: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recorded_at_micros'],
      )!,
      legacyRecordedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}legacy_recorded_at'],
      ),
      legacySourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}legacy_source_id'],
      ),
      legacyOccurrence: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}legacy_occurrence'],
      ),
      trackerVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tracker_version'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      editedAtMicros: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}edited_at_micros'],
      ),
    );
  }

  @override
  $LocalEntriesTable createAlias(String alias) {
    return $LocalEntriesTable(attachedDatabase, alias);
  }
}

class LocalEntryRow extends DataClass implements Insertable<LocalEntryRow> {
  final int sequence;
  final String id;
  final int trackerId;
  final int recordedAtMicros;
  final String? legacyRecordedAt;
  final String? legacySourceId;
  final int? legacyOccurrence;
  final int trackerVersion;
  final String source;
  final String? note;
  final int? editedAtMicros;
  const LocalEntryRow({
    required this.sequence,
    required this.id,
    required this.trackerId,
    required this.recordedAtMicros,
    this.legacyRecordedAt,
    this.legacySourceId,
    this.legacyOccurrence,
    required this.trackerVersion,
    required this.source,
    this.note,
    this.editedAtMicros,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['sequence'] = Variable<int>(sequence);
    map['id'] = Variable<String>(id);
    map['tracker_id'] = Variable<int>(trackerId);
    map['recorded_at_micros'] = Variable<int>(recordedAtMicros);
    if (!nullToAbsent || legacyRecordedAt != null) {
      map['legacy_recorded_at'] = Variable<String>(legacyRecordedAt);
    }
    if (!nullToAbsent || legacySourceId != null) {
      map['legacy_source_id'] = Variable<String>(legacySourceId);
    }
    if (!nullToAbsent || legacyOccurrence != null) {
      map['legacy_occurrence'] = Variable<int>(legacyOccurrence);
    }
    map['tracker_version'] = Variable<int>(trackerVersion);
    map['source'] = Variable<String>(source);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || editedAtMicros != null) {
      map['edited_at_micros'] = Variable<int>(editedAtMicros);
    }
    return map;
  }

  LocalEntriesCompanion toCompanion(bool nullToAbsent) {
    return LocalEntriesCompanion(
      sequence: Value(sequence),
      id: Value(id),
      trackerId: Value(trackerId),
      recordedAtMicros: Value(recordedAtMicros),
      legacyRecordedAt: legacyRecordedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(legacyRecordedAt),
      legacySourceId: legacySourceId == null && nullToAbsent
          ? const Value.absent()
          : Value(legacySourceId),
      legacyOccurrence: legacyOccurrence == null && nullToAbsent
          ? const Value.absent()
          : Value(legacyOccurrence),
      trackerVersion: Value(trackerVersion),
      source: Value(source),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      editedAtMicros: editedAtMicros == null && nullToAbsent
          ? const Value.absent()
          : Value(editedAtMicros),
    );
  }

  factory LocalEntryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalEntryRow(
      sequence: serializer.fromJson<int>(json['sequence']),
      id: serializer.fromJson<String>(json['id']),
      trackerId: serializer.fromJson<int>(json['trackerId']),
      recordedAtMicros: serializer.fromJson<int>(json['recordedAtMicros']),
      legacyRecordedAt: serializer.fromJson<String?>(json['legacyRecordedAt']),
      legacySourceId: serializer.fromJson<String?>(json['legacySourceId']),
      legacyOccurrence: serializer.fromJson<int?>(json['legacyOccurrence']),
      trackerVersion: serializer.fromJson<int>(json['trackerVersion']),
      source: serializer.fromJson<String>(json['source']),
      note: serializer.fromJson<String?>(json['note']),
      editedAtMicros: serializer.fromJson<int?>(json['editedAtMicros']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sequence': serializer.toJson<int>(sequence),
      'id': serializer.toJson<String>(id),
      'trackerId': serializer.toJson<int>(trackerId),
      'recordedAtMicros': serializer.toJson<int>(recordedAtMicros),
      'legacyRecordedAt': serializer.toJson<String?>(legacyRecordedAt),
      'legacySourceId': serializer.toJson<String?>(legacySourceId),
      'legacyOccurrence': serializer.toJson<int?>(legacyOccurrence),
      'trackerVersion': serializer.toJson<int>(trackerVersion),
      'source': serializer.toJson<String>(source),
      'note': serializer.toJson<String?>(note),
      'editedAtMicros': serializer.toJson<int?>(editedAtMicros),
    };
  }

  LocalEntryRow copyWith({
    int? sequence,
    String? id,
    int? trackerId,
    int? recordedAtMicros,
    Value<String?> legacyRecordedAt = const Value.absent(),
    Value<String?> legacySourceId = const Value.absent(),
    Value<int?> legacyOccurrence = const Value.absent(),
    int? trackerVersion,
    String? source,
    Value<String?> note = const Value.absent(),
    Value<int?> editedAtMicros = const Value.absent(),
  }) => LocalEntryRow(
    sequence: sequence ?? this.sequence,
    id: id ?? this.id,
    trackerId: trackerId ?? this.trackerId,
    recordedAtMicros: recordedAtMicros ?? this.recordedAtMicros,
    legacyRecordedAt: legacyRecordedAt.present
        ? legacyRecordedAt.value
        : this.legacyRecordedAt,
    legacySourceId: legacySourceId.present
        ? legacySourceId.value
        : this.legacySourceId,
    legacyOccurrence: legacyOccurrence.present
        ? legacyOccurrence.value
        : this.legacyOccurrence,
    trackerVersion: trackerVersion ?? this.trackerVersion,
    source: source ?? this.source,
    note: note.present ? note.value : this.note,
    editedAtMicros: editedAtMicros.present
        ? editedAtMicros.value
        : this.editedAtMicros,
  );
  LocalEntryRow copyWithCompanion(LocalEntriesCompanion data) {
    return LocalEntryRow(
      sequence: data.sequence.present ? data.sequence.value : this.sequence,
      id: data.id.present ? data.id.value : this.id,
      trackerId: data.trackerId.present ? data.trackerId.value : this.trackerId,
      recordedAtMicros: data.recordedAtMicros.present
          ? data.recordedAtMicros.value
          : this.recordedAtMicros,
      legacyRecordedAt: data.legacyRecordedAt.present
          ? data.legacyRecordedAt.value
          : this.legacyRecordedAt,
      legacySourceId: data.legacySourceId.present
          ? data.legacySourceId.value
          : this.legacySourceId,
      legacyOccurrence: data.legacyOccurrence.present
          ? data.legacyOccurrence.value
          : this.legacyOccurrence,
      trackerVersion: data.trackerVersion.present
          ? data.trackerVersion.value
          : this.trackerVersion,
      source: data.source.present ? data.source.value : this.source,
      note: data.note.present ? data.note.value : this.note,
      editedAtMicros: data.editedAtMicros.present
          ? data.editedAtMicros.value
          : this.editedAtMicros,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalEntryRow(')
          ..write('sequence: $sequence, ')
          ..write('id: $id, ')
          ..write('trackerId: $trackerId, ')
          ..write('recordedAtMicros: $recordedAtMicros, ')
          ..write('legacyRecordedAt: $legacyRecordedAt, ')
          ..write('legacySourceId: $legacySourceId, ')
          ..write('legacyOccurrence: $legacyOccurrence, ')
          ..write('trackerVersion: $trackerVersion, ')
          ..write('source: $source, ')
          ..write('note: $note, ')
          ..write('editedAtMicros: $editedAtMicros')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    sequence,
    id,
    trackerId,
    recordedAtMicros,
    legacyRecordedAt,
    legacySourceId,
    legacyOccurrence,
    trackerVersion,
    source,
    note,
    editedAtMicros,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalEntryRow &&
          other.sequence == this.sequence &&
          other.id == this.id &&
          other.trackerId == this.trackerId &&
          other.recordedAtMicros == this.recordedAtMicros &&
          other.legacyRecordedAt == this.legacyRecordedAt &&
          other.legacySourceId == this.legacySourceId &&
          other.legacyOccurrence == this.legacyOccurrence &&
          other.trackerVersion == this.trackerVersion &&
          other.source == this.source &&
          other.note == this.note &&
          other.editedAtMicros == this.editedAtMicros);
}

class LocalEntriesCompanion extends UpdateCompanion<LocalEntryRow> {
  final Value<int> sequence;
  final Value<String> id;
  final Value<int> trackerId;
  final Value<int> recordedAtMicros;
  final Value<String?> legacyRecordedAt;
  final Value<String?> legacySourceId;
  final Value<int?> legacyOccurrence;
  final Value<int> trackerVersion;
  final Value<String> source;
  final Value<String?> note;
  final Value<int?> editedAtMicros;
  const LocalEntriesCompanion({
    this.sequence = const Value.absent(),
    this.id = const Value.absent(),
    this.trackerId = const Value.absent(),
    this.recordedAtMicros = const Value.absent(),
    this.legacyRecordedAt = const Value.absent(),
    this.legacySourceId = const Value.absent(),
    this.legacyOccurrence = const Value.absent(),
    this.trackerVersion = const Value.absent(),
    this.source = const Value.absent(),
    this.note = const Value.absent(),
    this.editedAtMicros = const Value.absent(),
  });
  LocalEntriesCompanion.insert({
    this.sequence = const Value.absent(),
    required String id,
    required int trackerId,
    required int recordedAtMicros,
    this.legacyRecordedAt = const Value.absent(),
    this.legacySourceId = const Value.absent(),
    this.legacyOccurrence = const Value.absent(),
    this.trackerVersion = const Value.absent(),
    this.source = const Value.absent(),
    this.note = const Value.absent(),
    this.editedAtMicros = const Value.absent(),
  }) : id = Value(id),
       trackerId = Value(trackerId),
       recordedAtMicros = Value(recordedAtMicros);
  static Insertable<LocalEntryRow> custom({
    Expression<int>? sequence,
    Expression<String>? id,
    Expression<int>? trackerId,
    Expression<int>? recordedAtMicros,
    Expression<String>? legacyRecordedAt,
    Expression<String>? legacySourceId,
    Expression<int>? legacyOccurrence,
    Expression<int>? trackerVersion,
    Expression<String>? source,
    Expression<String>? note,
    Expression<int>? editedAtMicros,
  }) {
    return RawValuesInsertable({
      if (sequence != null) 'sequence': sequence,
      if (id != null) 'id': id,
      if (trackerId != null) 'tracker_id': trackerId,
      if (recordedAtMicros != null) 'recorded_at_micros': recordedAtMicros,
      if (legacyRecordedAt != null) 'legacy_recorded_at': legacyRecordedAt,
      if (legacySourceId != null) 'legacy_source_id': legacySourceId,
      if (legacyOccurrence != null) 'legacy_occurrence': legacyOccurrence,
      if (trackerVersion != null) 'tracker_version': trackerVersion,
      if (source != null) 'source': source,
      if (note != null) 'note': note,
      if (editedAtMicros != null) 'edited_at_micros': editedAtMicros,
    });
  }

  LocalEntriesCompanion copyWith({
    Value<int>? sequence,
    Value<String>? id,
    Value<int>? trackerId,
    Value<int>? recordedAtMicros,
    Value<String?>? legacyRecordedAt,
    Value<String?>? legacySourceId,
    Value<int?>? legacyOccurrence,
    Value<int>? trackerVersion,
    Value<String>? source,
    Value<String?>? note,
    Value<int?>? editedAtMicros,
  }) {
    return LocalEntriesCompanion(
      sequence: sequence ?? this.sequence,
      id: id ?? this.id,
      trackerId: trackerId ?? this.trackerId,
      recordedAtMicros: recordedAtMicros ?? this.recordedAtMicros,
      legacyRecordedAt: legacyRecordedAt ?? this.legacyRecordedAt,
      legacySourceId: legacySourceId ?? this.legacySourceId,
      legacyOccurrence: legacyOccurrence ?? this.legacyOccurrence,
      trackerVersion: trackerVersion ?? this.trackerVersion,
      source: source ?? this.source,
      note: note ?? this.note,
      editedAtMicros: editedAtMicros ?? this.editedAtMicros,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sequence.present) {
      map['sequence'] = Variable<int>(sequence.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (trackerId.present) {
      map['tracker_id'] = Variable<int>(trackerId.value);
    }
    if (recordedAtMicros.present) {
      map['recorded_at_micros'] = Variable<int>(recordedAtMicros.value);
    }
    if (legacyRecordedAt.present) {
      map['legacy_recorded_at'] = Variable<String>(legacyRecordedAt.value);
    }
    if (legacySourceId.present) {
      map['legacy_source_id'] = Variable<String>(legacySourceId.value);
    }
    if (legacyOccurrence.present) {
      map['legacy_occurrence'] = Variable<int>(legacyOccurrence.value);
    }
    if (trackerVersion.present) {
      map['tracker_version'] = Variable<int>(trackerVersion.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (editedAtMicros.present) {
      map['edited_at_micros'] = Variable<int>(editedAtMicros.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalEntriesCompanion(')
          ..write('sequence: $sequence, ')
          ..write('id: $id, ')
          ..write('trackerId: $trackerId, ')
          ..write('recordedAtMicros: $recordedAtMicros, ')
          ..write('legacyRecordedAt: $legacyRecordedAt, ')
          ..write('legacySourceId: $legacySourceId, ')
          ..write('legacyOccurrence: $legacyOccurrence, ')
          ..write('trackerVersion: $trackerVersion, ')
          ..write('source: $source, ')
          ..write('note: $note, ')
          ..write('editedAtMicros: $editedAtMicros')
          ..write(')'))
        .toString();
  }
}

class $LocalEntryValuesTable extends LocalEntryValues
    with TableInfo<$LocalEntryValuesTable, LocalEntryValueRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalEntryValuesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _entryIdMeta = const VerificationMeta(
    'entryId',
  );
  @override
  late final GeneratedColumn<String> entryId = GeneratedColumn<String>(
    'entry_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _metricIdMeta = const VerificationMeta(
    'metricId',
  );
  @override
  late final GeneratedColumn<String> metricId = GeneratedColumn<String>(
    'metric_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _trackerIdMeta = const VerificationMeta(
    'trackerId',
  );
  @override
  late final GeneratedColumn<int> trackerId = GeneratedColumn<int>(
    'tracker_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _metricRevisionMeta = const VerificationMeta(
    'metricRevision',
  );
  @override
  late final GeneratedColumn<int> metricRevision = GeneratedColumn<int>(
    'metric_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('number'),
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<String> amount = GeneratedColumn<String>(
    'amount',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _boolValueMeta = const VerificationMeta(
    'boolValue',
  );
  @override
  late final GeneratedColumn<bool> boolValue = GeneratedColumn<bool>(
    'bool_value',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("bool_value" IN (0, 1))',
    ),
  );
  static const VerificationMeta _textValueMeta = const VerificationMeta(
    'textValue',
  );
  @override
  late final GeneratedColumn<String> textValue = GeneratedColumn<String>(
    'text_value',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dateTimeMicrosMeta = const VerificationMeta(
    'dateTimeMicros',
  );
  @override
  late final GeneratedColumn<int> dateTimeMicros = GeneratedColumn<int>(
    'date_time_micros',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    entryId,
    metricId,
    trackerId,
    metricRevision,
    kind,
    amount,
    boolValue,
    textValue,
    dateTimeMicros,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_entry_values';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalEntryValueRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('entry_id')) {
      context.handle(
        _entryIdMeta,
        entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('metric_id')) {
      context.handle(
        _metricIdMeta,
        metricId.isAcceptableOrUnknown(data['metric_id']!, _metricIdMeta),
      );
    } else if (isInserting) {
      context.missing(_metricIdMeta);
    }
    if (data.containsKey('tracker_id')) {
      context.handle(
        _trackerIdMeta,
        trackerId.isAcceptableOrUnknown(data['tracker_id']!, _trackerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_trackerIdMeta);
    }
    if (data.containsKey('metric_revision')) {
      context.handle(
        _metricRevisionMeta,
        metricRevision.isAcceptableOrUnknown(
          data['metric_revision']!,
          _metricRevisionMeta,
        ),
      );
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    }
    if (data.containsKey('bool_value')) {
      context.handle(
        _boolValueMeta,
        boolValue.isAcceptableOrUnknown(data['bool_value']!, _boolValueMeta),
      );
    }
    if (data.containsKey('text_value')) {
      context.handle(
        _textValueMeta,
        textValue.isAcceptableOrUnknown(data['text_value']!, _textValueMeta),
      );
    }
    if (data.containsKey('date_time_micros')) {
      context.handle(
        _dateTimeMicrosMeta,
        dateTimeMicros.isAcceptableOrUnknown(
          data['date_time_micros']!,
          _dateTimeMicrosMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {entryId, metricId};
  @override
  LocalEntryValueRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalEntryValueRow(
      entryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry_id'],
      )!,
      metricId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}metric_id'],
      )!,
      trackerId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tracker_id'],
      )!,
      metricRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}metric_revision'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}amount'],
      ),
      boolValue: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}bool_value'],
      ),
      textValue: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}text_value'],
      ),
      dateTimeMicros: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}date_time_micros'],
      ),
    );
  }

  @override
  $LocalEntryValuesTable createAlias(String alias) {
    return $LocalEntryValuesTable(attachedDatabase, alias);
  }
}

class LocalEntryValueRow extends DataClass
    implements Insertable<LocalEntryValueRow> {
  final String entryId;
  final String metricId;
  final int trackerId;
  final int metricRevision;
  final String kind;
  final String? amount;
  final bool? boolValue;
  final String? textValue;
  final int? dateTimeMicros;
  const LocalEntryValueRow({
    required this.entryId,
    required this.metricId,
    required this.trackerId,
    required this.metricRevision,
    required this.kind,
    this.amount,
    this.boolValue,
    this.textValue,
    this.dateTimeMicros,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['entry_id'] = Variable<String>(entryId);
    map['metric_id'] = Variable<String>(metricId);
    map['tracker_id'] = Variable<int>(trackerId);
    map['metric_revision'] = Variable<int>(metricRevision);
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || amount != null) {
      map['amount'] = Variable<String>(amount);
    }
    if (!nullToAbsent || boolValue != null) {
      map['bool_value'] = Variable<bool>(boolValue);
    }
    if (!nullToAbsent || textValue != null) {
      map['text_value'] = Variable<String>(textValue);
    }
    if (!nullToAbsent || dateTimeMicros != null) {
      map['date_time_micros'] = Variable<int>(dateTimeMicros);
    }
    return map;
  }

  LocalEntryValuesCompanion toCompanion(bool nullToAbsent) {
    return LocalEntryValuesCompanion(
      entryId: Value(entryId),
      metricId: Value(metricId),
      trackerId: Value(trackerId),
      metricRevision: Value(metricRevision),
      kind: Value(kind),
      amount: amount == null && nullToAbsent
          ? const Value.absent()
          : Value(amount),
      boolValue: boolValue == null && nullToAbsent
          ? const Value.absent()
          : Value(boolValue),
      textValue: textValue == null && nullToAbsent
          ? const Value.absent()
          : Value(textValue),
      dateTimeMicros: dateTimeMicros == null && nullToAbsent
          ? const Value.absent()
          : Value(dateTimeMicros),
    );
  }

  factory LocalEntryValueRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalEntryValueRow(
      entryId: serializer.fromJson<String>(json['entryId']),
      metricId: serializer.fromJson<String>(json['metricId']),
      trackerId: serializer.fromJson<int>(json['trackerId']),
      metricRevision: serializer.fromJson<int>(json['metricRevision']),
      kind: serializer.fromJson<String>(json['kind']),
      amount: serializer.fromJson<String?>(json['amount']),
      boolValue: serializer.fromJson<bool?>(json['boolValue']),
      textValue: serializer.fromJson<String?>(json['textValue']),
      dateTimeMicros: serializer.fromJson<int?>(json['dateTimeMicros']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'entryId': serializer.toJson<String>(entryId),
      'metricId': serializer.toJson<String>(metricId),
      'trackerId': serializer.toJson<int>(trackerId),
      'metricRevision': serializer.toJson<int>(metricRevision),
      'kind': serializer.toJson<String>(kind),
      'amount': serializer.toJson<String?>(amount),
      'boolValue': serializer.toJson<bool?>(boolValue),
      'textValue': serializer.toJson<String?>(textValue),
      'dateTimeMicros': serializer.toJson<int?>(dateTimeMicros),
    };
  }

  LocalEntryValueRow copyWith({
    String? entryId,
    String? metricId,
    int? trackerId,
    int? metricRevision,
    String? kind,
    Value<String?> amount = const Value.absent(),
    Value<bool?> boolValue = const Value.absent(),
    Value<String?> textValue = const Value.absent(),
    Value<int?> dateTimeMicros = const Value.absent(),
  }) => LocalEntryValueRow(
    entryId: entryId ?? this.entryId,
    metricId: metricId ?? this.metricId,
    trackerId: trackerId ?? this.trackerId,
    metricRevision: metricRevision ?? this.metricRevision,
    kind: kind ?? this.kind,
    amount: amount.present ? amount.value : this.amount,
    boolValue: boolValue.present ? boolValue.value : this.boolValue,
    textValue: textValue.present ? textValue.value : this.textValue,
    dateTimeMicros: dateTimeMicros.present
        ? dateTimeMicros.value
        : this.dateTimeMicros,
  );
  LocalEntryValueRow copyWithCompanion(LocalEntryValuesCompanion data) {
    return LocalEntryValueRow(
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      metricId: data.metricId.present ? data.metricId.value : this.metricId,
      trackerId: data.trackerId.present ? data.trackerId.value : this.trackerId,
      metricRevision: data.metricRevision.present
          ? data.metricRevision.value
          : this.metricRevision,
      kind: data.kind.present ? data.kind.value : this.kind,
      amount: data.amount.present ? data.amount.value : this.amount,
      boolValue: data.boolValue.present ? data.boolValue.value : this.boolValue,
      textValue: data.textValue.present ? data.textValue.value : this.textValue,
      dateTimeMicros: data.dateTimeMicros.present
          ? data.dateTimeMicros.value
          : this.dateTimeMicros,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalEntryValueRow(')
          ..write('entryId: $entryId, ')
          ..write('metricId: $metricId, ')
          ..write('trackerId: $trackerId, ')
          ..write('metricRevision: $metricRevision, ')
          ..write('kind: $kind, ')
          ..write('amount: $amount, ')
          ..write('boolValue: $boolValue, ')
          ..write('textValue: $textValue, ')
          ..write('dateTimeMicros: $dateTimeMicros')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    entryId,
    metricId,
    trackerId,
    metricRevision,
    kind,
    amount,
    boolValue,
    textValue,
    dateTimeMicros,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalEntryValueRow &&
          other.entryId == this.entryId &&
          other.metricId == this.metricId &&
          other.trackerId == this.trackerId &&
          other.metricRevision == this.metricRevision &&
          other.kind == this.kind &&
          other.amount == this.amount &&
          other.boolValue == this.boolValue &&
          other.textValue == this.textValue &&
          other.dateTimeMicros == this.dateTimeMicros);
}

class LocalEntryValuesCompanion extends UpdateCompanion<LocalEntryValueRow> {
  final Value<String> entryId;
  final Value<String> metricId;
  final Value<int> trackerId;
  final Value<int> metricRevision;
  final Value<String> kind;
  final Value<String?> amount;
  final Value<bool?> boolValue;
  final Value<String?> textValue;
  final Value<int?> dateTimeMicros;
  final Value<int> rowid;
  const LocalEntryValuesCompanion({
    this.entryId = const Value.absent(),
    this.metricId = const Value.absent(),
    this.trackerId = const Value.absent(),
    this.metricRevision = const Value.absent(),
    this.kind = const Value.absent(),
    this.amount = const Value.absent(),
    this.boolValue = const Value.absent(),
    this.textValue = const Value.absent(),
    this.dateTimeMicros = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalEntryValuesCompanion.insert({
    required String entryId,
    required String metricId,
    required int trackerId,
    this.metricRevision = const Value.absent(),
    this.kind = const Value.absent(),
    this.amount = const Value.absent(),
    this.boolValue = const Value.absent(),
    this.textValue = const Value.absent(),
    this.dateTimeMicros = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : entryId = Value(entryId),
       metricId = Value(metricId),
       trackerId = Value(trackerId);
  static Insertable<LocalEntryValueRow> custom({
    Expression<String>? entryId,
    Expression<String>? metricId,
    Expression<int>? trackerId,
    Expression<int>? metricRevision,
    Expression<String>? kind,
    Expression<String>? amount,
    Expression<bool>? boolValue,
    Expression<String>? textValue,
    Expression<int>? dateTimeMicros,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (entryId != null) 'entry_id': entryId,
      if (metricId != null) 'metric_id': metricId,
      if (trackerId != null) 'tracker_id': trackerId,
      if (metricRevision != null) 'metric_revision': metricRevision,
      if (kind != null) 'kind': kind,
      if (amount != null) 'amount': amount,
      if (boolValue != null) 'bool_value': boolValue,
      if (textValue != null) 'text_value': textValue,
      if (dateTimeMicros != null) 'date_time_micros': dateTimeMicros,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalEntryValuesCompanion copyWith({
    Value<String>? entryId,
    Value<String>? metricId,
    Value<int>? trackerId,
    Value<int>? metricRevision,
    Value<String>? kind,
    Value<String?>? amount,
    Value<bool?>? boolValue,
    Value<String?>? textValue,
    Value<int?>? dateTimeMicros,
    Value<int>? rowid,
  }) {
    return LocalEntryValuesCompanion(
      entryId: entryId ?? this.entryId,
      metricId: metricId ?? this.metricId,
      trackerId: trackerId ?? this.trackerId,
      metricRevision: metricRevision ?? this.metricRevision,
      kind: kind ?? this.kind,
      amount: amount ?? this.amount,
      boolValue: boolValue ?? this.boolValue,
      textValue: textValue ?? this.textValue,
      dateTimeMicros: dateTimeMicros ?? this.dateTimeMicros,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (entryId.present) {
      map['entry_id'] = Variable<String>(entryId.value);
    }
    if (metricId.present) {
      map['metric_id'] = Variable<String>(metricId.value);
    }
    if (trackerId.present) {
      map['tracker_id'] = Variable<int>(trackerId.value);
    }
    if (metricRevision.present) {
      map['metric_revision'] = Variable<int>(metricRevision.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (amount.present) {
      map['amount'] = Variable<String>(amount.value);
    }
    if (boolValue.present) {
      map['bool_value'] = Variable<bool>(boolValue.value);
    }
    if (textValue.present) {
      map['text_value'] = Variable<String>(textValue.value);
    }
    if (dateTimeMicros.present) {
      map['date_time_micros'] = Variable<int>(dateTimeMicros.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalEntryValuesCompanion(')
          ..write('entryId: $entryId, ')
          ..write('metricId: $metricId, ')
          ..write('trackerId: $trackerId, ')
          ..write('metricRevision: $metricRevision, ')
          ..write('kind: $kind, ')
          ..write('amount: $amount, ')
          ..write('boolValue: $boolValue, ')
          ..write('textValue: $textValue, ')
          ..write('dateTimeMicros: $dateTimeMicros, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalGoalsTable extends LocalGoals
    with TableInfo<$LocalGoalsTable, LocalGoalRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalGoalsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _trackerIdMeta = const VerificationMeta(
    'trackerId',
  );
  @override
  late final GeneratedColumn<int> trackerId = GeneratedColumn<int>(
    'tracker_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES local_trackers (id)',
    ),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _targetMeta = const VerificationMeta('target');
  @override
  late final GeneratedColumn<String> target = GeneratedColumn<String>(
    'target',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [trackerId, id, target];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_goals';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalGoalRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('tracker_id')) {
      context.handle(
        _trackerIdMeta,
        trackerId.isAcceptableOrUnknown(data['tracker_id']!, _trackerIdMeta),
      );
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('target')) {
      context.handle(
        _targetMeta,
        target.isAcceptableOrUnknown(data['target']!, _targetMeta),
      );
    } else if (isInserting) {
      context.missing(_targetMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {trackerId};
  @override
  LocalGoalRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalGoalRow(
      trackerId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tracker_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      target: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target'],
      )!,
    );
  }

  @override
  $LocalGoalsTable createAlias(String alias) {
    return $LocalGoalsTable(attachedDatabase, alias);
  }
}

class LocalGoalRow extends DataClass implements Insertable<LocalGoalRow> {
  final int trackerId;
  final String id;
  final String target;
  const LocalGoalRow({
    required this.trackerId,
    required this.id,
    required this.target,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['tracker_id'] = Variable<int>(trackerId);
    map['id'] = Variable<String>(id);
    map['target'] = Variable<String>(target);
    return map;
  }

  LocalGoalsCompanion toCompanion(bool nullToAbsent) {
    return LocalGoalsCompanion(
      trackerId: Value(trackerId),
      id: Value(id),
      target: Value(target),
    );
  }

  factory LocalGoalRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalGoalRow(
      trackerId: serializer.fromJson<int>(json['trackerId']),
      id: serializer.fromJson<String>(json['id']),
      target: serializer.fromJson<String>(json['target']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'trackerId': serializer.toJson<int>(trackerId),
      'id': serializer.toJson<String>(id),
      'target': serializer.toJson<String>(target),
    };
  }

  LocalGoalRow copyWith({int? trackerId, String? id, String? target}) =>
      LocalGoalRow(
        trackerId: trackerId ?? this.trackerId,
        id: id ?? this.id,
        target: target ?? this.target,
      );
  LocalGoalRow copyWithCompanion(LocalGoalsCompanion data) {
    return LocalGoalRow(
      trackerId: data.trackerId.present ? data.trackerId.value : this.trackerId,
      id: data.id.present ? data.id.value : this.id,
      target: data.target.present ? data.target.value : this.target,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalGoalRow(')
          ..write('trackerId: $trackerId, ')
          ..write('id: $id, ')
          ..write('target: $target')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(trackerId, id, target);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalGoalRow &&
          other.trackerId == this.trackerId &&
          other.id == this.id &&
          other.target == this.target);
}

class LocalGoalsCompanion extends UpdateCompanion<LocalGoalRow> {
  final Value<int> trackerId;
  final Value<String> id;
  final Value<String> target;
  const LocalGoalsCompanion({
    this.trackerId = const Value.absent(),
    this.id = const Value.absent(),
    this.target = const Value.absent(),
  });
  LocalGoalsCompanion.insert({
    this.trackerId = const Value.absent(),
    required String id,
    required String target,
  }) : id = Value(id),
       target = Value(target);
  static Insertable<LocalGoalRow> custom({
    Expression<int>? trackerId,
    Expression<String>? id,
    Expression<String>? target,
  }) {
    return RawValuesInsertable({
      if (trackerId != null) 'tracker_id': trackerId,
      if (id != null) 'id': id,
      if (target != null) 'target': target,
    });
  }

  LocalGoalsCompanion copyWith({
    Value<int>? trackerId,
    Value<String>? id,
    Value<String>? target,
  }) {
    return LocalGoalsCompanion(
      trackerId: trackerId ?? this.trackerId,
      id: id ?? this.id,
      target: target ?? this.target,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (trackerId.present) {
      map['tracker_id'] = Variable<int>(trackerId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (target.present) {
      map['target'] = Variable<String>(target.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalGoalsCompanion(')
          ..write('trackerId: $trackerId, ')
          ..write('id: $id, ')
          ..write('target: $target')
          ..write(')'))
        .toString();
  }
}

class $LegacyTrackingImportsTable extends LegacyTrackingImports
    with TableInfo<$LegacyTrackingImportsTable, LegacyTrackingImportRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LegacyTrackingImportsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sourceKeyMeta = const VerificationMeta(
    'sourceKey',
  );
  @override
  late final GeneratedColumn<String> sourceKey = GeneratedColumn<String>(
    'source_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _namespaceMeta = const VerificationMeta(
    'namespace',
  );
  @override
  late final GeneratedColumn<String> namespace = GeneratedColumn<String>(
    'namespace',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sha256Meta = const VerificationMeta('sha256');
  @override
  late final GeneratedColumn<String> sha256 = GeneratedColumn<String>(
    'sha256',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [sourceKey, namespace, sha256];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'legacy_tracking_imports';
  @override
  VerificationContext validateIntegrity(
    Insertable<LegacyTrackingImportRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('source_key')) {
      context.handle(
        _sourceKeyMeta,
        sourceKey.isAcceptableOrUnknown(data['source_key']!, _sourceKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceKeyMeta);
    }
    if (data.containsKey('namespace')) {
      context.handle(
        _namespaceMeta,
        namespace.isAcceptableOrUnknown(data['namespace']!, _namespaceMeta),
      );
    } else if (isInserting) {
      context.missing(_namespaceMeta);
    }
    if (data.containsKey('sha256')) {
      context.handle(
        _sha256Meta,
        sha256.isAcceptableOrUnknown(data['sha256']!, _sha256Meta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sourceKey};
  @override
  LegacyTrackingImportRow map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LegacyTrackingImportRow(
      sourceKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_key'],
      )!,
      namespace: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}namespace'],
      )!,
      sha256: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sha256'],
      ),
    );
  }

  @override
  $LegacyTrackingImportsTable createAlias(String alias) {
    return $LegacyTrackingImportsTable(attachedDatabase, alias);
  }
}

class LegacyTrackingImportRow extends DataClass
    implements Insertable<LegacyTrackingImportRow> {
  final String sourceKey;
  final String namespace;
  final String? sha256;
  const LegacyTrackingImportRow({
    required this.sourceKey,
    required this.namespace,
    this.sha256,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['source_key'] = Variable<String>(sourceKey);
    map['namespace'] = Variable<String>(namespace);
    if (!nullToAbsent || sha256 != null) {
      map['sha256'] = Variable<String>(sha256);
    }
    return map;
  }

  LegacyTrackingImportsCompanion toCompanion(bool nullToAbsent) {
    return LegacyTrackingImportsCompanion(
      sourceKey: Value(sourceKey),
      namespace: Value(namespace),
      sha256: sha256 == null && nullToAbsent
          ? const Value.absent()
          : Value(sha256),
    );
  }

  factory LegacyTrackingImportRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LegacyTrackingImportRow(
      sourceKey: serializer.fromJson<String>(json['sourceKey']),
      namespace: serializer.fromJson<String>(json['namespace']),
      sha256: serializer.fromJson<String?>(json['sha256']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sourceKey': serializer.toJson<String>(sourceKey),
      'namespace': serializer.toJson<String>(namespace),
      'sha256': serializer.toJson<String?>(sha256),
    };
  }

  LegacyTrackingImportRow copyWith({
    String? sourceKey,
    String? namespace,
    Value<String?> sha256 = const Value.absent(),
  }) => LegacyTrackingImportRow(
    sourceKey: sourceKey ?? this.sourceKey,
    namespace: namespace ?? this.namespace,
    sha256: sha256.present ? sha256.value : this.sha256,
  );
  LegacyTrackingImportRow copyWithCompanion(
    LegacyTrackingImportsCompanion data,
  ) {
    return LegacyTrackingImportRow(
      sourceKey: data.sourceKey.present ? data.sourceKey.value : this.sourceKey,
      namespace: data.namespace.present ? data.namespace.value : this.namespace,
      sha256: data.sha256.present ? data.sha256.value : this.sha256,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LegacyTrackingImportRow(')
          ..write('sourceKey: $sourceKey, ')
          ..write('namespace: $namespace, ')
          ..write('sha256: $sha256')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(sourceKey, namespace, sha256);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LegacyTrackingImportRow &&
          other.sourceKey == this.sourceKey &&
          other.namespace == this.namespace &&
          other.sha256 == this.sha256);
}

class LegacyTrackingImportsCompanion
    extends UpdateCompanion<LegacyTrackingImportRow> {
  final Value<String> sourceKey;
  final Value<String> namespace;
  final Value<String?> sha256;
  final Value<int> rowid;
  const LegacyTrackingImportsCompanion({
    this.sourceKey = const Value.absent(),
    this.namespace = const Value.absent(),
    this.sha256 = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LegacyTrackingImportsCompanion.insert({
    required String sourceKey,
    required String namespace,
    this.sha256 = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : sourceKey = Value(sourceKey),
       namespace = Value(namespace);
  static Insertable<LegacyTrackingImportRow> custom({
    Expression<String>? sourceKey,
    Expression<String>? namespace,
    Expression<String>? sha256,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sourceKey != null) 'source_key': sourceKey,
      if (namespace != null) 'namespace': namespace,
      if (sha256 != null) 'sha256': sha256,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LegacyTrackingImportsCompanion copyWith({
    Value<String>? sourceKey,
    Value<String>? namespace,
    Value<String?>? sha256,
    Value<int>? rowid,
  }) {
    return LegacyTrackingImportsCompanion(
      sourceKey: sourceKey ?? this.sourceKey,
      namespace: namespace ?? this.namespace,
      sha256: sha256 ?? this.sha256,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sourceKey.present) {
      map['source_key'] = Variable<String>(sourceKey.value);
    }
    if (namespace.present) {
      map['namespace'] = Variable<String>(namespace.value);
    }
    if (sha256.present) {
      map['sha256'] = Variable<String>(sha256.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LegacyTrackingImportsCompanion(')
          ..write('sourceKey: $sourceKey, ')
          ..write('namespace: $namespace, ')
          ..write('sha256: $sha256, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LegacyTrackingIssuesTable extends LegacyTrackingIssues
    with TableInfo<$LegacyTrackingIssuesTable, LegacyTrackingIssueRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LegacyTrackingIssuesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _sectionMeta = const VerificationMeta(
    'section',
  );
  @override
  late final GeneratedColumn<String> section = GeneratedColumn<String>(
    'section',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, section, key, code];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'legacy_tracking_issues';
  @override
  VerificationContext validateIntegrity(
    Insertable<LegacyTrackingIssueRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('section')) {
      context.handle(
        _sectionMeta,
        section.isAcceptableOrUnknown(data['section']!, _sectionMeta),
      );
    } else if (isInserting) {
      context.missing(_sectionMeta);
    }
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LegacyTrackingIssueRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LegacyTrackingIssueRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      section: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}section'],
      )!,
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
    );
  }

  @override
  $LegacyTrackingIssuesTable createAlias(String alias) {
    return $LegacyTrackingIssuesTable(attachedDatabase, alias);
  }
}

class LegacyTrackingIssueRow extends DataClass
    implements Insertable<LegacyTrackingIssueRow> {
  final int id;
  final String section;
  final String key;
  final String code;
  const LegacyTrackingIssueRow({
    required this.id,
    required this.section,
    required this.key,
    required this.code,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['section'] = Variable<String>(section);
    map['key'] = Variable<String>(key);
    map['code'] = Variable<String>(code);
    return map;
  }

  LegacyTrackingIssuesCompanion toCompanion(bool nullToAbsent) {
    return LegacyTrackingIssuesCompanion(
      id: Value(id),
      section: Value(section),
      key: Value(key),
      code: Value(code),
    );
  }

  factory LegacyTrackingIssueRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LegacyTrackingIssueRow(
      id: serializer.fromJson<int>(json['id']),
      section: serializer.fromJson<String>(json['section']),
      key: serializer.fromJson<String>(json['key']),
      code: serializer.fromJson<String>(json['code']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'section': serializer.toJson<String>(section),
      'key': serializer.toJson<String>(key),
      'code': serializer.toJson<String>(code),
    };
  }

  LegacyTrackingIssueRow copyWith({
    int? id,
    String? section,
    String? key,
    String? code,
  }) => LegacyTrackingIssueRow(
    id: id ?? this.id,
    section: section ?? this.section,
    key: key ?? this.key,
    code: code ?? this.code,
  );
  LegacyTrackingIssueRow copyWithCompanion(LegacyTrackingIssuesCompanion data) {
    return LegacyTrackingIssueRow(
      id: data.id.present ? data.id.value : this.id,
      section: data.section.present ? data.section.value : this.section,
      key: data.key.present ? data.key.value : this.key,
      code: data.code.present ? data.code.value : this.code,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LegacyTrackingIssueRow(')
          ..write('id: $id, ')
          ..write('section: $section, ')
          ..write('key: $key, ')
          ..write('code: $code')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, section, key, code);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LegacyTrackingIssueRow &&
          other.id == this.id &&
          other.section == this.section &&
          other.key == this.key &&
          other.code == this.code);
}

class LegacyTrackingIssuesCompanion
    extends UpdateCompanion<LegacyTrackingIssueRow> {
  final Value<int> id;
  final Value<String> section;
  final Value<String> key;
  final Value<String> code;
  const LegacyTrackingIssuesCompanion({
    this.id = const Value.absent(),
    this.section = const Value.absent(),
    this.key = const Value.absent(),
    this.code = const Value.absent(),
  });
  LegacyTrackingIssuesCompanion.insert({
    this.id = const Value.absent(),
    required String section,
    required String key,
    required String code,
  }) : section = Value(section),
       key = Value(key),
       code = Value(code);
  static Insertable<LegacyTrackingIssueRow> custom({
    Expression<int>? id,
    Expression<String>? section,
    Expression<String>? key,
    Expression<String>? code,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (section != null) 'section': section,
      if (key != null) 'key': key,
      if (code != null) 'code': code,
    });
  }

  LegacyTrackingIssuesCompanion copyWith({
    Value<int>? id,
    Value<String>? section,
    Value<String>? key,
    Value<String>? code,
  }) {
    return LegacyTrackingIssuesCompanion(
      id: id ?? this.id,
      section: section ?? this.section,
      key: key ?? this.key,
      code: code ?? this.code,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (section.present) {
      map['section'] = Variable<String>(section.value);
    }
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LegacyTrackingIssuesCompanion(')
          ..write('id: $id, ')
          ..write('section: $section, ')
          ..write('key: $key, ')
          ..write('code: $code')
          ..write(')'))
        .toString();
  }
}

class $PendingTrackingChangesTable extends PendingTrackingChanges
    with TableInfo<$PendingTrackingChangesTable, PendingTrackingChangeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PendingTrackingChangesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sequenceMeta = const VerificationMeta(
    'sequence',
  );
  @override
  late final GeneratedColumn<int> sequence = GeneratedColumn<int>(
    'sequence',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _mutationIdMeta = const VerificationMeta(
    'mutationId',
  );
  @override
  late final GeneratedColumn<String> mutationId = GeneratedColumn<String>(
    'mutation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _entityTypeMeta = const VerificationMeta(
    'entityType',
  );
  @override
  late final GeneratedColumn<String> entityType = GeneratedColumn<String>(
    'entity_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _operationMeta = const VerificationMeta(
    'operation',
  );
  @override
  late final GeneratedColumn<String> operation = GeneratedColumn<String>(
    'operation',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityIdMeta = const VerificationMeta(
    'entityId',
  );
  @override
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
    'entity_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    sequence,
    mutationId,
    entityType,
    operation,
    entityId,
    payload,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pending_tracking_changes';
  @override
  VerificationContext validateIntegrity(
    Insertable<PendingTrackingChangeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('sequence')) {
      context.handle(
        _sequenceMeta,
        sequence.isAcceptableOrUnknown(data['sequence']!, _sequenceMeta),
      );
    }
    if (data.containsKey('mutation_id')) {
      context.handle(
        _mutationIdMeta,
        mutationId.isAcceptableOrUnknown(data['mutation_id']!, _mutationIdMeta),
      );
    } else if (isInserting) {
      context.missing(_mutationIdMeta);
    }
    if (data.containsKey('entity_type')) {
      context.handle(
        _entityTypeMeta,
        entityType.isAcceptableOrUnknown(data['entity_type']!, _entityTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_entityTypeMeta);
    }
    if (data.containsKey('operation')) {
      context.handle(
        _operationMeta,
        operation.isAcceptableOrUnknown(data['operation']!, _operationMeta),
      );
    } else if (isInserting) {
      context.missing(_operationMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(
        _entityIdMeta,
        entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sequence};
  @override
  PendingTrackingChangeRow map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PendingTrackingChangeRow(
      sequence: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sequence'],
      )!,
      mutationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mutation_id'],
      )!,
      entityType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_type'],
      )!,
      operation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation'],
      )!,
      entityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_id'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
    );
  }

  @override
  $PendingTrackingChangesTable createAlias(String alias) {
    return $PendingTrackingChangesTable(attachedDatabase, alias);
  }
}

class PendingTrackingChangeRow extends DataClass
    implements Insertable<PendingTrackingChangeRow> {
  final int sequence;
  final String mutationId;
  final String entityType;
  final String operation;
  final String entityId;
  final String payload;
  const PendingTrackingChangeRow({
    required this.sequence,
    required this.mutationId,
    required this.entityType,
    required this.operation,
    required this.entityId,
    required this.payload,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['sequence'] = Variable<int>(sequence);
    map['mutation_id'] = Variable<String>(mutationId);
    map['entity_type'] = Variable<String>(entityType);
    map['operation'] = Variable<String>(operation);
    map['entity_id'] = Variable<String>(entityId);
    map['payload'] = Variable<String>(payload);
    return map;
  }

  PendingTrackingChangesCompanion toCompanion(bool nullToAbsent) {
    return PendingTrackingChangesCompanion(
      sequence: Value(sequence),
      mutationId: Value(mutationId),
      entityType: Value(entityType),
      operation: Value(operation),
      entityId: Value(entityId),
      payload: Value(payload),
    );
  }

  factory PendingTrackingChangeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PendingTrackingChangeRow(
      sequence: serializer.fromJson<int>(json['sequence']),
      mutationId: serializer.fromJson<String>(json['mutationId']),
      entityType: serializer.fromJson<String>(json['entityType']),
      operation: serializer.fromJson<String>(json['operation']),
      entityId: serializer.fromJson<String>(json['entityId']),
      payload: serializer.fromJson<String>(json['payload']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sequence': serializer.toJson<int>(sequence),
      'mutationId': serializer.toJson<String>(mutationId),
      'entityType': serializer.toJson<String>(entityType),
      'operation': serializer.toJson<String>(operation),
      'entityId': serializer.toJson<String>(entityId),
      'payload': serializer.toJson<String>(payload),
    };
  }

  PendingTrackingChangeRow copyWith({
    int? sequence,
    String? mutationId,
    String? entityType,
    String? operation,
    String? entityId,
    String? payload,
  }) => PendingTrackingChangeRow(
    sequence: sequence ?? this.sequence,
    mutationId: mutationId ?? this.mutationId,
    entityType: entityType ?? this.entityType,
    operation: operation ?? this.operation,
    entityId: entityId ?? this.entityId,
    payload: payload ?? this.payload,
  );
  PendingTrackingChangeRow copyWithCompanion(
    PendingTrackingChangesCompanion data,
  ) {
    return PendingTrackingChangeRow(
      sequence: data.sequence.present ? data.sequence.value : this.sequence,
      mutationId: data.mutationId.present
          ? data.mutationId.value
          : this.mutationId,
      entityType: data.entityType.present
          ? data.entityType.value
          : this.entityType,
      operation: data.operation.present ? data.operation.value : this.operation,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      payload: data.payload.present ? data.payload.value : this.payload,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PendingTrackingChangeRow(')
          ..write('sequence: $sequence, ')
          ..write('mutationId: $mutationId, ')
          ..write('entityType: $entityType, ')
          ..write('operation: $operation, ')
          ..write('entityId: $entityId, ')
          ..write('payload: $payload')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    sequence,
    mutationId,
    entityType,
    operation,
    entityId,
    payload,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingTrackingChangeRow &&
          other.sequence == this.sequence &&
          other.mutationId == this.mutationId &&
          other.entityType == this.entityType &&
          other.operation == this.operation &&
          other.entityId == this.entityId &&
          other.payload == this.payload);
}

class PendingTrackingChangesCompanion
    extends UpdateCompanion<PendingTrackingChangeRow> {
  final Value<int> sequence;
  final Value<String> mutationId;
  final Value<String> entityType;
  final Value<String> operation;
  final Value<String> entityId;
  final Value<String> payload;
  const PendingTrackingChangesCompanion({
    this.sequence = const Value.absent(),
    this.mutationId = const Value.absent(),
    this.entityType = const Value.absent(),
    this.operation = const Value.absent(),
    this.entityId = const Value.absent(),
    this.payload = const Value.absent(),
  });
  PendingTrackingChangesCompanion.insert({
    this.sequence = const Value.absent(),
    required String mutationId,
    required String entityType,
    required String operation,
    required String entityId,
    required String payload,
  }) : mutationId = Value(mutationId),
       entityType = Value(entityType),
       operation = Value(operation),
       entityId = Value(entityId),
       payload = Value(payload);
  static Insertable<PendingTrackingChangeRow> custom({
    Expression<int>? sequence,
    Expression<String>? mutationId,
    Expression<String>? entityType,
    Expression<String>? operation,
    Expression<String>? entityId,
    Expression<String>? payload,
  }) {
    return RawValuesInsertable({
      if (sequence != null) 'sequence': sequence,
      if (mutationId != null) 'mutation_id': mutationId,
      if (entityType != null) 'entity_type': entityType,
      if (operation != null) 'operation': operation,
      if (entityId != null) 'entity_id': entityId,
      if (payload != null) 'payload': payload,
    });
  }

  PendingTrackingChangesCompanion copyWith({
    Value<int>? sequence,
    Value<String>? mutationId,
    Value<String>? entityType,
    Value<String>? operation,
    Value<String>? entityId,
    Value<String>? payload,
  }) {
    return PendingTrackingChangesCompanion(
      sequence: sequence ?? this.sequence,
      mutationId: mutationId ?? this.mutationId,
      entityType: entityType ?? this.entityType,
      operation: operation ?? this.operation,
      entityId: entityId ?? this.entityId,
      payload: payload ?? this.payload,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sequence.present) {
      map['sequence'] = Variable<int>(sequence.value);
    }
    if (mutationId.present) {
      map['mutation_id'] = Variable<String>(mutationId.value);
    }
    if (entityType.present) {
      map['entity_type'] = Variable<String>(entityType.value);
    }
    if (operation.present) {
      map['operation'] = Variable<String>(operation.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PendingTrackingChangesCompanion(')
          ..write('sequence: $sequence, ')
          ..write('mutationId: $mutationId, ')
          ..write('entityType: $entityType, ')
          ..write('operation: $operation, ')
          ..write('entityId: $entityId, ')
          ..write('payload: $payload')
          ..write(')'))
        .toString();
  }
}

class $LocalTimerDraftsTable extends LocalTimerDrafts
    with TableInfo<$LocalTimerDraftsTable, LocalTimerDraftRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalTimerDraftsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _trackerIdMeta = const VerificationMeta(
    'trackerId',
  );
  @override
  late final GeneratedColumn<int> trackerId = GeneratedColumn<int>(
    'tracker_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES local_trackers (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _metricKeyMeta = const VerificationMeta(
    'metricKey',
  );
  @override
  late final GeneratedColumn<String> metricKey = GeneratedColumn<String>(
    'metric_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _activeStartedAtMicrosMeta =
      const VerificationMeta('activeStartedAtMicros');
  @override
  late final GeneratedColumn<int> activeStartedAtMicros = GeneratedColumn<int>(
    'active_started_at_micros',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _segmentsJsonMeta = const VerificationMeta(
    'segmentsJson',
  );
  @override
  late final GeneratedColumn<String> segmentsJson = GeneratedColumn<String>(
    'segments_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _updatedAtMicrosMeta = const VerificationMeta(
    'updatedAtMicros',
  );
  @override
  late final GeneratedColumn<int> updatedAtMicros = GeneratedColumn<int>(
    'updated_at_micros',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    trackerId,
    metricKey,
    activeStartedAtMicros,
    segmentsJson,
    updatedAtMicros,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_timer_drafts';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalTimerDraftRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('tracker_id')) {
      context.handle(
        _trackerIdMeta,
        trackerId.isAcceptableOrUnknown(data['tracker_id']!, _trackerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_trackerIdMeta);
    }
    if (data.containsKey('metric_key')) {
      context.handle(
        _metricKeyMeta,
        metricKey.isAcceptableOrUnknown(data['metric_key']!, _metricKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_metricKeyMeta);
    }
    if (data.containsKey('active_started_at_micros')) {
      context.handle(
        _activeStartedAtMicrosMeta,
        activeStartedAtMicros.isAcceptableOrUnknown(
          data['active_started_at_micros']!,
          _activeStartedAtMicrosMeta,
        ),
      );
    }
    if (data.containsKey('segments_json')) {
      context.handle(
        _segmentsJsonMeta,
        segmentsJson.isAcceptableOrUnknown(
          data['segments_json']!,
          _segmentsJsonMeta,
        ),
      );
    }
    if (data.containsKey('updated_at_micros')) {
      context.handle(
        _updatedAtMicrosMeta,
        updatedAtMicros.isAcceptableOrUnknown(
          data['updated_at_micros']!,
          _updatedAtMicrosMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMicrosMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {trackerId, metricKey},
  ];
  @override
  LocalTimerDraftRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalTimerDraftRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      trackerId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tracker_id'],
      )!,
      metricKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}metric_key'],
      )!,
      activeStartedAtMicros: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}active_started_at_micros'],
      ),
      segmentsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}segments_json'],
      )!,
      updatedAtMicros: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_micros'],
      )!,
    );
  }

  @override
  $LocalTimerDraftsTable createAlias(String alias) {
    return $LocalTimerDraftsTable(attachedDatabase, alias);
  }
}

class LocalTimerDraftRow extends DataClass
    implements Insertable<LocalTimerDraftRow> {
  final String id;
  final int trackerId;
  final String metricKey;
  final int? activeStartedAtMicros;
  final String segmentsJson;
  final int updatedAtMicros;
  const LocalTimerDraftRow({
    required this.id,
    required this.trackerId,
    required this.metricKey,
    this.activeStartedAtMicros,
    required this.segmentsJson,
    required this.updatedAtMicros,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['tracker_id'] = Variable<int>(trackerId);
    map['metric_key'] = Variable<String>(metricKey);
    if (!nullToAbsent || activeStartedAtMicros != null) {
      map['active_started_at_micros'] = Variable<int>(activeStartedAtMicros);
    }
    map['segments_json'] = Variable<String>(segmentsJson);
    map['updated_at_micros'] = Variable<int>(updatedAtMicros);
    return map;
  }

  LocalTimerDraftsCompanion toCompanion(bool nullToAbsent) {
    return LocalTimerDraftsCompanion(
      id: Value(id),
      trackerId: Value(trackerId),
      metricKey: Value(metricKey),
      activeStartedAtMicros: activeStartedAtMicros == null && nullToAbsent
          ? const Value.absent()
          : Value(activeStartedAtMicros),
      segmentsJson: Value(segmentsJson),
      updatedAtMicros: Value(updatedAtMicros),
    );
  }

  factory LocalTimerDraftRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalTimerDraftRow(
      id: serializer.fromJson<String>(json['id']),
      trackerId: serializer.fromJson<int>(json['trackerId']),
      metricKey: serializer.fromJson<String>(json['metricKey']),
      activeStartedAtMicros: serializer.fromJson<int?>(
        json['activeStartedAtMicros'],
      ),
      segmentsJson: serializer.fromJson<String>(json['segmentsJson']),
      updatedAtMicros: serializer.fromJson<int>(json['updatedAtMicros']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'trackerId': serializer.toJson<int>(trackerId),
      'metricKey': serializer.toJson<String>(metricKey),
      'activeStartedAtMicros': serializer.toJson<int?>(activeStartedAtMicros),
      'segmentsJson': serializer.toJson<String>(segmentsJson),
      'updatedAtMicros': serializer.toJson<int>(updatedAtMicros),
    };
  }

  LocalTimerDraftRow copyWith({
    String? id,
    int? trackerId,
    String? metricKey,
    Value<int?> activeStartedAtMicros = const Value.absent(),
    String? segmentsJson,
    int? updatedAtMicros,
  }) => LocalTimerDraftRow(
    id: id ?? this.id,
    trackerId: trackerId ?? this.trackerId,
    metricKey: metricKey ?? this.metricKey,
    activeStartedAtMicros: activeStartedAtMicros.present
        ? activeStartedAtMicros.value
        : this.activeStartedAtMicros,
    segmentsJson: segmentsJson ?? this.segmentsJson,
    updatedAtMicros: updatedAtMicros ?? this.updatedAtMicros,
  );
  LocalTimerDraftRow copyWithCompanion(LocalTimerDraftsCompanion data) {
    return LocalTimerDraftRow(
      id: data.id.present ? data.id.value : this.id,
      trackerId: data.trackerId.present ? data.trackerId.value : this.trackerId,
      metricKey: data.metricKey.present ? data.metricKey.value : this.metricKey,
      activeStartedAtMicros: data.activeStartedAtMicros.present
          ? data.activeStartedAtMicros.value
          : this.activeStartedAtMicros,
      segmentsJson: data.segmentsJson.present
          ? data.segmentsJson.value
          : this.segmentsJson,
      updatedAtMicros: data.updatedAtMicros.present
          ? data.updatedAtMicros.value
          : this.updatedAtMicros,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalTimerDraftRow(')
          ..write('id: $id, ')
          ..write('trackerId: $trackerId, ')
          ..write('metricKey: $metricKey, ')
          ..write('activeStartedAtMicros: $activeStartedAtMicros, ')
          ..write('segmentsJson: $segmentsJson, ')
          ..write('updatedAtMicros: $updatedAtMicros')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    trackerId,
    metricKey,
    activeStartedAtMicros,
    segmentsJson,
    updatedAtMicros,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalTimerDraftRow &&
          other.id == this.id &&
          other.trackerId == this.trackerId &&
          other.metricKey == this.metricKey &&
          other.activeStartedAtMicros == this.activeStartedAtMicros &&
          other.segmentsJson == this.segmentsJson &&
          other.updatedAtMicros == this.updatedAtMicros);
}

class LocalTimerDraftsCompanion extends UpdateCompanion<LocalTimerDraftRow> {
  final Value<String> id;
  final Value<int> trackerId;
  final Value<String> metricKey;
  final Value<int?> activeStartedAtMicros;
  final Value<String> segmentsJson;
  final Value<int> updatedAtMicros;
  final Value<int> rowid;
  const LocalTimerDraftsCompanion({
    this.id = const Value.absent(),
    this.trackerId = const Value.absent(),
    this.metricKey = const Value.absent(),
    this.activeStartedAtMicros = const Value.absent(),
    this.segmentsJson = const Value.absent(),
    this.updatedAtMicros = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalTimerDraftsCompanion.insert({
    required String id,
    required int trackerId,
    required String metricKey,
    this.activeStartedAtMicros = const Value.absent(),
    this.segmentsJson = const Value.absent(),
    required int updatedAtMicros,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       trackerId = Value(trackerId),
       metricKey = Value(metricKey),
       updatedAtMicros = Value(updatedAtMicros);
  static Insertable<LocalTimerDraftRow> custom({
    Expression<String>? id,
    Expression<int>? trackerId,
    Expression<String>? metricKey,
    Expression<int>? activeStartedAtMicros,
    Expression<String>? segmentsJson,
    Expression<int>? updatedAtMicros,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (trackerId != null) 'tracker_id': trackerId,
      if (metricKey != null) 'metric_key': metricKey,
      if (activeStartedAtMicros != null)
        'active_started_at_micros': activeStartedAtMicros,
      if (segmentsJson != null) 'segments_json': segmentsJson,
      if (updatedAtMicros != null) 'updated_at_micros': updatedAtMicros,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalTimerDraftsCompanion copyWith({
    Value<String>? id,
    Value<int>? trackerId,
    Value<String>? metricKey,
    Value<int?>? activeStartedAtMicros,
    Value<String>? segmentsJson,
    Value<int>? updatedAtMicros,
    Value<int>? rowid,
  }) {
    return LocalTimerDraftsCompanion(
      id: id ?? this.id,
      trackerId: trackerId ?? this.trackerId,
      metricKey: metricKey ?? this.metricKey,
      activeStartedAtMicros:
          activeStartedAtMicros ?? this.activeStartedAtMicros,
      segmentsJson: segmentsJson ?? this.segmentsJson,
      updatedAtMicros: updatedAtMicros ?? this.updatedAtMicros,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (trackerId.present) {
      map['tracker_id'] = Variable<int>(trackerId.value);
    }
    if (metricKey.present) {
      map['metric_key'] = Variable<String>(metricKey.value);
    }
    if (activeStartedAtMicros.present) {
      map['active_started_at_micros'] = Variable<int>(
        activeStartedAtMicros.value,
      );
    }
    if (segmentsJson.present) {
      map['segments_json'] = Variable<String>(segmentsJson.value);
    }
    if (updatedAtMicros.present) {
      map['updated_at_micros'] = Variable<int>(updatedAtMicros.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalTimerDraftsCompanion(')
          ..write('id: $id, ')
          ..write('trackerId: $trackerId, ')
          ..write('metricKey: $metricKey, ')
          ..write('activeStartedAtMicros: $activeStartedAtMicros, ')
          ..write('segmentsJson: $segmentsJson, ')
          ..write('updatedAtMicros: $updatedAtMicros, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalTimerSegmentsTable extends LocalTimerSegments
    with TableInfo<$LocalTimerSegmentsTable, LocalTimerSegmentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalTimerSegmentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _entryIdMeta = const VerificationMeta(
    'entryId',
  );
  @override
  late final GeneratedColumn<String> entryId = GeneratedColumn<String>(
    'entry_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _trackerIdMeta = const VerificationMeta(
    'trackerId',
  );
  @override
  late final GeneratedColumn<int> trackerId = GeneratedColumn<int>(
    'tracker_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ordinalMeta = const VerificationMeta(
    'ordinal',
  );
  @override
  late final GeneratedColumn<int> ordinal = GeneratedColumn<int>(
    'ordinal',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startedAtMicrosMeta = const VerificationMeta(
    'startedAtMicros',
  );
  @override
  late final GeneratedColumn<int> startedAtMicros = GeneratedColumn<int>(
    'started_at_micros',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endedAtMicrosMeta = const VerificationMeta(
    'endedAtMicros',
  );
  @override
  late final GeneratedColumn<int> endedAtMicros = GeneratedColumn<int>(
    'ended_at_micros',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _elapsedMsMeta = const VerificationMeta(
    'elapsedMs',
  );
  @override
  late final GeneratedColumn<int> elapsedMs = GeneratedColumn<int>(
    'elapsed_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    entryId,
    trackerId,
    ordinal,
    startedAtMicros,
    endedAtMicros,
    elapsedMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_timer_segments';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalTimerSegmentRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('entry_id')) {
      context.handle(
        _entryIdMeta,
        entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('tracker_id')) {
      context.handle(
        _trackerIdMeta,
        trackerId.isAcceptableOrUnknown(data['tracker_id']!, _trackerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_trackerIdMeta);
    }
    if (data.containsKey('ordinal')) {
      context.handle(
        _ordinalMeta,
        ordinal.isAcceptableOrUnknown(data['ordinal']!, _ordinalMeta),
      );
    } else if (isInserting) {
      context.missing(_ordinalMeta);
    }
    if (data.containsKey('started_at_micros')) {
      context.handle(
        _startedAtMicrosMeta,
        startedAtMicros.isAcceptableOrUnknown(
          data['started_at_micros']!,
          _startedAtMicrosMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_startedAtMicrosMeta);
    }
    if (data.containsKey('ended_at_micros')) {
      context.handle(
        _endedAtMicrosMeta,
        endedAtMicros.isAcceptableOrUnknown(
          data['ended_at_micros']!,
          _endedAtMicrosMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_endedAtMicrosMeta);
    }
    if (data.containsKey('elapsed_ms')) {
      context.handle(
        _elapsedMsMeta,
        elapsedMs.isAcceptableOrUnknown(data['elapsed_ms']!, _elapsedMsMeta),
      );
    } else if (isInserting) {
      context.missing(_elapsedMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {entryId, ordinal};
  @override
  LocalTimerSegmentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalTimerSegmentRow(
      entryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry_id'],
      )!,
      trackerId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tracker_id'],
      )!,
      ordinal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ordinal'],
      )!,
      startedAtMicros: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}started_at_micros'],
      )!,
      endedAtMicros: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ended_at_micros'],
      )!,
      elapsedMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}elapsed_ms'],
      )!,
    );
  }

  @override
  $LocalTimerSegmentsTable createAlias(String alias) {
    return $LocalTimerSegmentsTable(attachedDatabase, alias);
  }
}

class LocalTimerSegmentRow extends DataClass
    implements Insertable<LocalTimerSegmentRow> {
  final String entryId;
  final int trackerId;
  final int ordinal;
  final int startedAtMicros;
  final int endedAtMicros;
  final int elapsedMs;
  const LocalTimerSegmentRow({
    required this.entryId,
    required this.trackerId,
    required this.ordinal,
    required this.startedAtMicros,
    required this.endedAtMicros,
    required this.elapsedMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['entry_id'] = Variable<String>(entryId);
    map['tracker_id'] = Variable<int>(trackerId);
    map['ordinal'] = Variable<int>(ordinal);
    map['started_at_micros'] = Variable<int>(startedAtMicros);
    map['ended_at_micros'] = Variable<int>(endedAtMicros);
    map['elapsed_ms'] = Variable<int>(elapsedMs);
    return map;
  }

  LocalTimerSegmentsCompanion toCompanion(bool nullToAbsent) {
    return LocalTimerSegmentsCompanion(
      entryId: Value(entryId),
      trackerId: Value(trackerId),
      ordinal: Value(ordinal),
      startedAtMicros: Value(startedAtMicros),
      endedAtMicros: Value(endedAtMicros),
      elapsedMs: Value(elapsedMs),
    );
  }

  factory LocalTimerSegmentRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalTimerSegmentRow(
      entryId: serializer.fromJson<String>(json['entryId']),
      trackerId: serializer.fromJson<int>(json['trackerId']),
      ordinal: serializer.fromJson<int>(json['ordinal']),
      startedAtMicros: serializer.fromJson<int>(json['startedAtMicros']),
      endedAtMicros: serializer.fromJson<int>(json['endedAtMicros']),
      elapsedMs: serializer.fromJson<int>(json['elapsedMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'entryId': serializer.toJson<String>(entryId),
      'trackerId': serializer.toJson<int>(trackerId),
      'ordinal': serializer.toJson<int>(ordinal),
      'startedAtMicros': serializer.toJson<int>(startedAtMicros),
      'endedAtMicros': serializer.toJson<int>(endedAtMicros),
      'elapsedMs': serializer.toJson<int>(elapsedMs),
    };
  }

  LocalTimerSegmentRow copyWith({
    String? entryId,
    int? trackerId,
    int? ordinal,
    int? startedAtMicros,
    int? endedAtMicros,
    int? elapsedMs,
  }) => LocalTimerSegmentRow(
    entryId: entryId ?? this.entryId,
    trackerId: trackerId ?? this.trackerId,
    ordinal: ordinal ?? this.ordinal,
    startedAtMicros: startedAtMicros ?? this.startedAtMicros,
    endedAtMicros: endedAtMicros ?? this.endedAtMicros,
    elapsedMs: elapsedMs ?? this.elapsedMs,
  );
  LocalTimerSegmentRow copyWithCompanion(LocalTimerSegmentsCompanion data) {
    return LocalTimerSegmentRow(
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      trackerId: data.trackerId.present ? data.trackerId.value : this.trackerId,
      ordinal: data.ordinal.present ? data.ordinal.value : this.ordinal,
      startedAtMicros: data.startedAtMicros.present
          ? data.startedAtMicros.value
          : this.startedAtMicros,
      endedAtMicros: data.endedAtMicros.present
          ? data.endedAtMicros.value
          : this.endedAtMicros,
      elapsedMs: data.elapsedMs.present ? data.elapsedMs.value : this.elapsedMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalTimerSegmentRow(')
          ..write('entryId: $entryId, ')
          ..write('trackerId: $trackerId, ')
          ..write('ordinal: $ordinal, ')
          ..write('startedAtMicros: $startedAtMicros, ')
          ..write('endedAtMicros: $endedAtMicros, ')
          ..write('elapsedMs: $elapsedMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    entryId,
    trackerId,
    ordinal,
    startedAtMicros,
    endedAtMicros,
    elapsedMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalTimerSegmentRow &&
          other.entryId == this.entryId &&
          other.trackerId == this.trackerId &&
          other.ordinal == this.ordinal &&
          other.startedAtMicros == this.startedAtMicros &&
          other.endedAtMicros == this.endedAtMicros &&
          other.elapsedMs == this.elapsedMs);
}

class LocalTimerSegmentsCompanion
    extends UpdateCompanion<LocalTimerSegmentRow> {
  final Value<String> entryId;
  final Value<int> trackerId;
  final Value<int> ordinal;
  final Value<int> startedAtMicros;
  final Value<int> endedAtMicros;
  final Value<int> elapsedMs;
  final Value<int> rowid;
  const LocalTimerSegmentsCompanion({
    this.entryId = const Value.absent(),
    this.trackerId = const Value.absent(),
    this.ordinal = const Value.absent(),
    this.startedAtMicros = const Value.absent(),
    this.endedAtMicros = const Value.absent(),
    this.elapsedMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalTimerSegmentsCompanion.insert({
    required String entryId,
    required int trackerId,
    required int ordinal,
    required int startedAtMicros,
    required int endedAtMicros,
    required int elapsedMs,
    this.rowid = const Value.absent(),
  }) : entryId = Value(entryId),
       trackerId = Value(trackerId),
       ordinal = Value(ordinal),
       startedAtMicros = Value(startedAtMicros),
       endedAtMicros = Value(endedAtMicros),
       elapsedMs = Value(elapsedMs);
  static Insertable<LocalTimerSegmentRow> custom({
    Expression<String>? entryId,
    Expression<int>? trackerId,
    Expression<int>? ordinal,
    Expression<int>? startedAtMicros,
    Expression<int>? endedAtMicros,
    Expression<int>? elapsedMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (entryId != null) 'entry_id': entryId,
      if (trackerId != null) 'tracker_id': trackerId,
      if (ordinal != null) 'ordinal': ordinal,
      if (startedAtMicros != null) 'started_at_micros': startedAtMicros,
      if (endedAtMicros != null) 'ended_at_micros': endedAtMicros,
      if (elapsedMs != null) 'elapsed_ms': elapsedMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalTimerSegmentsCompanion copyWith({
    Value<String>? entryId,
    Value<int>? trackerId,
    Value<int>? ordinal,
    Value<int>? startedAtMicros,
    Value<int>? endedAtMicros,
    Value<int>? elapsedMs,
    Value<int>? rowid,
  }) {
    return LocalTimerSegmentsCompanion(
      entryId: entryId ?? this.entryId,
      trackerId: trackerId ?? this.trackerId,
      ordinal: ordinal ?? this.ordinal,
      startedAtMicros: startedAtMicros ?? this.startedAtMicros,
      endedAtMicros: endedAtMicros ?? this.endedAtMicros,
      elapsedMs: elapsedMs ?? this.elapsedMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (entryId.present) {
      map['entry_id'] = Variable<String>(entryId.value);
    }
    if (trackerId.present) {
      map['tracker_id'] = Variable<int>(trackerId.value);
    }
    if (ordinal.present) {
      map['ordinal'] = Variable<int>(ordinal.value);
    }
    if (startedAtMicros.present) {
      map['started_at_micros'] = Variable<int>(startedAtMicros.value);
    }
    if (endedAtMicros.present) {
      map['ended_at_micros'] = Variable<int>(endedAtMicros.value);
    }
    if (elapsedMs.present) {
      map['elapsed_ms'] = Variable<int>(elapsedMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalTimerSegmentsCompanion(')
          ..write('entryId: $entryId, ')
          ..write('trackerId: $trackerId, ')
          ..write('ordinal: $ordinal, ')
          ..write('startedAtMicros: $startedAtMicros, ')
          ..write('endedAtMicros: $endedAtMicros, ')
          ..write('elapsedMs: $elapsedMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalTrackingExtrasTable extends LocalTrackingExtras
    with TableInfo<$LocalTrackingExtrasTable, LocalTrackingExtra> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalTrackingExtrasTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sectionMeta = const VerificationMeta(
    'section',
  );
  @override
  late final GeneratedColumn<String> section = GeneratedColumn<String>(
    'section',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [section, payload];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_tracking_extras';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalTrackingExtra> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('section')) {
      context.handle(
        _sectionMeta,
        section.isAcceptableOrUnknown(data['section']!, _sectionMeta),
      );
    } else if (isInserting) {
      context.missing(_sectionMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {section};
  @override
  LocalTrackingExtra map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalTrackingExtra(
      section: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}section'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
    );
  }

  @override
  $LocalTrackingExtrasTable createAlias(String alias) {
    return $LocalTrackingExtrasTable(attachedDatabase, alias);
  }
}

class LocalTrackingExtra extends DataClass
    implements Insertable<LocalTrackingExtra> {
  final String section;
  final String payload;
  const LocalTrackingExtra({required this.section, required this.payload});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['section'] = Variable<String>(section);
    map['payload'] = Variable<String>(payload);
    return map;
  }

  LocalTrackingExtrasCompanion toCompanion(bool nullToAbsent) {
    return LocalTrackingExtrasCompanion(
      section: Value(section),
      payload: Value(payload),
    );
  }

  factory LocalTrackingExtra.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalTrackingExtra(
      section: serializer.fromJson<String>(json['section']),
      payload: serializer.fromJson<String>(json['payload']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'section': serializer.toJson<String>(section),
      'payload': serializer.toJson<String>(payload),
    };
  }

  LocalTrackingExtra copyWith({String? section, String? payload}) =>
      LocalTrackingExtra(
        section: section ?? this.section,
        payload: payload ?? this.payload,
      );
  LocalTrackingExtra copyWithCompanion(LocalTrackingExtrasCompanion data) {
    return LocalTrackingExtra(
      section: data.section.present ? data.section.value : this.section,
      payload: data.payload.present ? data.payload.value : this.payload,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalTrackingExtra(')
          ..write('section: $section, ')
          ..write('payload: $payload')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(section, payload);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalTrackingExtra &&
          other.section == this.section &&
          other.payload == this.payload);
}

class LocalTrackingExtrasCompanion extends UpdateCompanion<LocalTrackingExtra> {
  final Value<String> section;
  final Value<String> payload;
  final Value<int> rowid;
  const LocalTrackingExtrasCompanion({
    this.section = const Value.absent(),
    this.payload = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalTrackingExtrasCompanion.insert({
    required String section,
    required String payload,
    this.rowid = const Value.absent(),
  }) : section = Value(section),
       payload = Value(payload);
  static Insertable<LocalTrackingExtra> custom({
    Expression<String>? section,
    Expression<String>? payload,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (section != null) 'section': section,
      if (payload != null) 'payload': payload,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalTrackingExtrasCompanion copyWith({
    Value<String>? section,
    Value<String>? payload,
    Value<int>? rowid,
  }) {
    return LocalTrackingExtrasCompanion(
      section: section ?? this.section,
      payload: payload ?? this.payload,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (section.present) {
      map['section'] = Variable<String>(section.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalTrackingExtrasCompanion(')
          ..write('section: $section, ')
          ..write('payload: $payload, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalGroupSnapshotsTable extends LocalGroupSnapshots
    with TableInfo<$LocalGroupSnapshotsTable, LocalGroupSnapshot> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalGroupSnapshotsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _snapshotMeta = const VerificationMeta(
    'snapshot',
  );
  @override
  late final GeneratedColumn<String> snapshot = GeneratedColumn<String>(
    'snapshot',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, snapshot];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_group_snapshots';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalGroupSnapshot> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('snapshot')) {
      context.handle(
        _snapshotMeta,
        snapshot.isAcceptableOrUnknown(data['snapshot']!, _snapshotMeta),
      );
    } else if (isInserting) {
      context.missing(_snapshotMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalGroupSnapshot map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalGroupSnapshot(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      snapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot'],
      )!,
    );
  }

  @override
  $LocalGroupSnapshotsTable createAlias(String alias) {
    return $LocalGroupSnapshotsTable(attachedDatabase, alias);
  }
}

class LocalGroupSnapshot extends DataClass
    implements Insertable<LocalGroupSnapshot> {
  final int id;
  final String snapshot;
  const LocalGroupSnapshot({required this.id, required this.snapshot});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['snapshot'] = Variable<String>(snapshot);
    return map;
  }

  LocalGroupSnapshotsCompanion toCompanion(bool nullToAbsent) {
    return LocalGroupSnapshotsCompanion(
      id: Value(id),
      snapshot: Value(snapshot),
    );
  }

  factory LocalGroupSnapshot.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalGroupSnapshot(
      id: serializer.fromJson<int>(json['id']),
      snapshot: serializer.fromJson<String>(json['snapshot']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'snapshot': serializer.toJson<String>(snapshot),
    };
  }

  LocalGroupSnapshot copyWith({int? id, String? snapshot}) =>
      LocalGroupSnapshot(
        id: id ?? this.id,
        snapshot: snapshot ?? this.snapshot,
      );
  LocalGroupSnapshot copyWithCompanion(LocalGroupSnapshotsCompanion data) {
    return LocalGroupSnapshot(
      id: data.id.present ? data.id.value : this.id,
      snapshot: data.snapshot.present ? data.snapshot.value : this.snapshot,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalGroupSnapshot(')
          ..write('id: $id, ')
          ..write('snapshot: $snapshot')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, snapshot);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalGroupSnapshot &&
          other.id == this.id &&
          other.snapshot == this.snapshot);
}

class LocalGroupSnapshotsCompanion extends UpdateCompanion<LocalGroupSnapshot> {
  final Value<int> id;
  final Value<String> snapshot;
  const LocalGroupSnapshotsCompanion({
    this.id = const Value.absent(),
    this.snapshot = const Value.absent(),
  });
  LocalGroupSnapshotsCompanion.insert({
    this.id = const Value.absent(),
    required String snapshot,
  }) : snapshot = Value(snapshot);
  static Insertable<LocalGroupSnapshot> custom({
    Expression<int>? id,
    Expression<String>? snapshot,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (snapshot != null) 'snapshot': snapshot,
    });
  }

  LocalGroupSnapshotsCompanion copyWith({
    Value<int>? id,
    Value<String>? snapshot,
  }) {
    return LocalGroupSnapshotsCompanion(
      id: id ?? this.id,
      snapshot: snapshot ?? this.snapshot,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (snapshot.present) {
      map['snapshot'] = Variable<String>(snapshot.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalGroupSnapshotsCompanion(')
          ..write('id: $id, ')
          ..write('snapshot: $snapshot')
          ..write(')'))
        .toString();
  }
}

abstract class _$TrackingDatabase extends GeneratedDatabase {
  _$TrackingDatabase(QueryExecutor e) : super(e);
  $TrackingDatabaseManager get managers => $TrackingDatabaseManager(this);
  late final $LocalTrackersTable localTrackers = $LocalTrackersTable(this);
  late final $LocalMetricsTable localMetrics = $LocalMetricsTable(this);
  late final $LocalEntriesTable localEntries = $LocalEntriesTable(this);
  late final $LocalEntryValuesTable localEntryValues = $LocalEntryValuesTable(
    this,
  );
  late final $LocalGoalsTable localGoals = $LocalGoalsTable(this);
  late final $LegacyTrackingImportsTable legacyTrackingImports =
      $LegacyTrackingImportsTable(this);
  late final $LegacyTrackingIssuesTable legacyTrackingIssues =
      $LegacyTrackingIssuesTable(this);
  late final $PendingTrackingChangesTable pendingTrackingChanges =
      $PendingTrackingChangesTable(this);
  late final $LocalTimerDraftsTable localTimerDrafts = $LocalTimerDraftsTable(
    this,
  );
  late final $LocalTimerSegmentsTable localTimerSegments =
      $LocalTimerSegmentsTable(this);
  late final $LocalTrackingExtrasTable localTrackingExtras =
      $LocalTrackingExtrasTable(this);
  late final $LocalGroupSnapshotsTable localGroupSnapshots =
      $LocalGroupSnapshotsTable(this);
  late final Index localEntriesChronological = Index(
    'local_entries_chronological',
    'CREATE INDEX local_entries_chronological ON local_entries (recorded_at_micros, sequence)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    localTrackers,
    localMetrics,
    localEntries,
    localEntryValues,
    localGoals,
    legacyTrackingImports,
    legacyTrackingIssues,
    pendingTrackingChanges,
    localTimerDrafts,
    localTimerSegments,
    localTrackingExtras,
    localGroupSnapshots,
    localEntriesChronological,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'local_trackers',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('local_timer_drafts', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$LocalTrackersTableCreateCompanionBuilder =
    LocalTrackersCompanion Function({
      Value<int> id,
      required String syncId,
      required String name,
      Value<String> privacyClass,
      Value<String?> templateId,
      Value<int?> templateRevision,
      Value<int?> archivedAtMicros,
      Value<int> version,
    });
typedef $$LocalTrackersTableUpdateCompanionBuilder =
    LocalTrackersCompanion Function({
      Value<int> id,
      Value<String> syncId,
      Value<String> name,
      Value<String> privacyClass,
      Value<String?> templateId,
      Value<int?> templateRevision,
      Value<int?> archivedAtMicros,
      Value<int> version,
    });

final class $$LocalTrackersTableReferences
    extends
        BaseReferences<
          _$TrackingDatabase,
          $LocalTrackersTable,
          LocalTrackerRow
        > {
  $$LocalTrackersTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$LocalMetricsTable, List<LocalMetricRow>>
  _localMetricsRefsTable(_$TrackingDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.localMetrics,
        aliasName: 'local_trackers__id__local_metrics__tracker_id',
      );

  $$LocalMetricsTableProcessedTableManager get localMetricsRefs {
    final manager = $$LocalMetricsTableTableManager(
      $_db,
      $_db.localMetrics,
    ).filter((f) => f.trackerId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_localMetricsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$LocalEntriesTable, List<LocalEntryRow>>
  _localEntriesRefsTable(_$TrackingDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.localEntries,
        aliasName: 'local_trackers__id__local_entries__tracker_id',
      );

  $$LocalEntriesTableProcessedTableManager get localEntriesRefs {
    final manager = $$LocalEntriesTableTableManager(
      $_db,
      $_db.localEntries,
    ).filter((f) => f.trackerId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_localEntriesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$LocalGoalsTable, List<LocalGoalRow>>
  _localGoalsRefsTable(_$TrackingDatabase db) => MultiTypedResultKey.fromTable(
    db.localGoals,
    aliasName: 'local_trackers__id__local_goals__tracker_id',
  );

  $$LocalGoalsTableProcessedTableManager get localGoalsRefs {
    final manager = $$LocalGoalsTableTableManager(
      $_db,
      $_db.localGoals,
    ).filter((f) => f.trackerId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_localGoalsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$LocalTimerDraftsTable, List<LocalTimerDraftRow>>
  _localTimerDraftsRefsTable(_$TrackingDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.localTimerDrafts,
        aliasName: 'local_trackers__id__local_timer_drafts__tracker_id',
      );

  $$LocalTimerDraftsTableProcessedTableManager get localTimerDraftsRefs {
    final manager = $$LocalTimerDraftsTableTableManager(
      $_db,
      $_db.localTimerDrafts,
    ).filter((f) => f.trackerId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _localTimerDraftsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$LocalTrackersTableFilterComposer
    extends Composer<_$TrackingDatabase, $LocalTrackersTable> {
  $$LocalTrackersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get privacyClass => $composableBuilder(
    column: $table.privacyClass,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get templateRevision => $composableBuilder(
    column: $table.templateRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get archivedAtMicros => $composableBuilder(
    column: $table.archivedAtMicros,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> localMetricsRefs(
    Expression<bool> Function($$LocalMetricsTableFilterComposer f) f,
  ) {
    final $$LocalMetricsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.localMetrics,
      getReferencedColumn: (t) => t.trackerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LocalMetricsTableFilterComposer(
            $db: $db,
            $table: $db.localMetrics,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> localEntriesRefs(
    Expression<bool> Function($$LocalEntriesTableFilterComposer f) f,
  ) {
    final $$LocalEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.localEntries,
      getReferencedColumn: (t) => t.trackerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LocalEntriesTableFilterComposer(
            $db: $db,
            $table: $db.localEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> localGoalsRefs(
    Expression<bool> Function($$LocalGoalsTableFilterComposer f) f,
  ) {
    final $$LocalGoalsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.localGoals,
      getReferencedColumn: (t) => t.trackerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LocalGoalsTableFilterComposer(
            $db: $db,
            $table: $db.localGoals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> localTimerDraftsRefs(
    Expression<bool> Function($$LocalTimerDraftsTableFilterComposer f) f,
  ) {
    final $$LocalTimerDraftsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.localTimerDrafts,
      getReferencedColumn: (t) => t.trackerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LocalTimerDraftsTableFilterComposer(
            $db: $db,
            $table: $db.localTimerDrafts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LocalTrackersTableOrderingComposer
    extends Composer<_$TrackingDatabase, $LocalTrackersTable> {
  $$LocalTrackersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get privacyClass => $composableBuilder(
    column: $table.privacyClass,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get templateRevision => $composableBuilder(
    column: $table.templateRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get archivedAtMicros => $composableBuilder(
    column: $table.archivedAtMicros,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalTrackersTableAnnotationComposer
    extends Composer<_$TrackingDatabase, $LocalTrackersTable> {
  $$LocalTrackersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get syncId =>
      $composableBuilder(column: $table.syncId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get privacyClass => $composableBuilder(
    column: $table.privacyClass,
    builder: (column) => column,
  );

  GeneratedColumn<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get templateRevision => $composableBuilder(
    column: $table.templateRevision,
    builder: (column) => column,
  );

  GeneratedColumn<int> get archivedAtMicros => $composableBuilder(
    column: $table.archivedAtMicros,
    builder: (column) => column,
  );

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  Expression<T> localMetricsRefs<T extends Object>(
    Expression<T> Function($$LocalMetricsTableAnnotationComposer a) f,
  ) {
    final $$LocalMetricsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.localMetrics,
      getReferencedColumn: (t) => t.trackerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LocalMetricsTableAnnotationComposer(
            $db: $db,
            $table: $db.localMetrics,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> localEntriesRefs<T extends Object>(
    Expression<T> Function($$LocalEntriesTableAnnotationComposer a) f,
  ) {
    final $$LocalEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.localEntries,
      getReferencedColumn: (t) => t.trackerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LocalEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.localEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> localGoalsRefs<T extends Object>(
    Expression<T> Function($$LocalGoalsTableAnnotationComposer a) f,
  ) {
    final $$LocalGoalsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.localGoals,
      getReferencedColumn: (t) => t.trackerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LocalGoalsTableAnnotationComposer(
            $db: $db,
            $table: $db.localGoals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> localTimerDraftsRefs<T extends Object>(
    Expression<T> Function($$LocalTimerDraftsTableAnnotationComposer a) f,
  ) {
    final $$LocalTimerDraftsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.localTimerDrafts,
      getReferencedColumn: (t) => t.trackerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LocalTimerDraftsTableAnnotationComposer(
            $db: $db,
            $table: $db.localTimerDrafts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LocalTrackersTableTableManager
    extends
        RootTableManager<
          _$TrackingDatabase,
          $LocalTrackersTable,
          LocalTrackerRow,
          $$LocalTrackersTableFilterComposer,
          $$LocalTrackersTableOrderingComposer,
          $$LocalTrackersTableAnnotationComposer,
          $$LocalTrackersTableCreateCompanionBuilder,
          $$LocalTrackersTableUpdateCompanionBuilder,
          (LocalTrackerRow, $$LocalTrackersTableReferences),
          LocalTrackerRow,
          PrefetchHooks Function({
            bool localMetricsRefs,
            bool localEntriesRefs,
            bool localGoalsRefs,
            bool localTimerDraftsRefs,
          })
        > {
  $$LocalTrackersTableTableManager(
    _$TrackingDatabase db,
    $LocalTrackersTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalTrackersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalTrackersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalTrackersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> syncId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> privacyClass = const Value.absent(),
                Value<String?> templateId = const Value.absent(),
                Value<int?> templateRevision = const Value.absent(),
                Value<int?> archivedAtMicros = const Value.absent(),
                Value<int> version = const Value.absent(),
              }) => LocalTrackersCompanion(
                id: id,
                syncId: syncId,
                name: name,
                privacyClass: privacyClass,
                templateId: templateId,
                templateRevision: templateRevision,
                archivedAtMicros: archivedAtMicros,
                version: version,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String syncId,
                required String name,
                Value<String> privacyClass = const Value.absent(),
                Value<String?> templateId = const Value.absent(),
                Value<int?> templateRevision = const Value.absent(),
                Value<int?> archivedAtMicros = const Value.absent(),
                Value<int> version = const Value.absent(),
              }) => LocalTrackersCompanion.insert(
                id: id,
                syncId: syncId,
                name: name,
                privacyClass: privacyClass,
                templateId: templateId,
                templateRevision: templateRevision,
                archivedAtMicros: archivedAtMicros,
                version: version,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalTrackersTable, LocalTrackerRow>(table),
                  $$LocalTrackersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                localMetricsRefs = false,
                localEntriesRefs = false,
                localGoalsRefs = false,
                localTimerDraftsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (localMetricsRefs) db.localMetrics,
                    if (localEntriesRefs) db.localEntries,
                    if (localGoalsRefs) db.localGoals,
                    if (localTimerDraftsRefs) db.localTimerDrafts,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (localMetricsRefs)
                        await $_getPrefetchedDataByColumns<
                          LocalTrackerRow,
                          $LocalTrackersTable,
                          LocalMetricRow,
                          $LocalMetricsTable
                        >(
                          currentTable: table,
                          referencedTable: $$LocalTrackersTableReferences
                              ._localMetricsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$LocalTrackersTableReferences(
                                db,
                                table,
                                p0,
                              ).localMetricsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'tracker_id',
                          typedResults: items,
                        ),
                      if (localEntriesRefs)
                        await $_getPrefetchedDataByColumns<
                          LocalTrackerRow,
                          $LocalTrackersTable,
                          LocalEntryRow,
                          $LocalEntriesTable
                        >(
                          currentTable: table,
                          referencedTable: $$LocalTrackersTableReferences
                              ._localEntriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$LocalTrackersTableReferences(
                                db,
                                table,
                                p0,
                              ).localEntriesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'tracker_id',
                          typedResults: items,
                        ),
                      if (localGoalsRefs)
                        await $_getPrefetchedDataByColumns<
                          LocalTrackerRow,
                          $LocalTrackersTable,
                          LocalGoalRow,
                          $LocalGoalsTable
                        >(
                          currentTable: table,
                          referencedTable: $$LocalTrackersTableReferences
                              ._localGoalsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$LocalTrackersTableReferences(
                                db,
                                table,
                                p0,
                              ).localGoalsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'tracker_id',
                          typedResults: items,
                        ),
                      if (localTimerDraftsRefs)
                        await $_getPrefetchedDataByColumns<
                          LocalTrackerRow,
                          $LocalTrackersTable,
                          LocalTimerDraftRow,
                          $LocalTimerDraftsTable
                        >(
                          currentTable: table,
                          referencedTable: $$LocalTrackersTableReferences
                              ._localTimerDraftsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$LocalTrackersTableReferences(
                                db,
                                table,
                                p0,
                              ).localTimerDraftsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'tracker_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$LocalTrackersTableProcessedTableManager =
    ProcessedTableManager<
      _$TrackingDatabase,
      $LocalTrackersTable,
      LocalTrackerRow,
      $$LocalTrackersTableFilterComposer,
      $$LocalTrackersTableOrderingComposer,
      $$LocalTrackersTableAnnotationComposer,
      $$LocalTrackersTableCreateCompanionBuilder,
      $$LocalTrackersTableUpdateCompanionBuilder,
      (LocalTrackerRow, $$LocalTrackersTableReferences),
      LocalTrackerRow,
      PrefetchHooks Function({
        bool localMetricsRefs,
        bool localEntriesRefs,
        bool localGoalsRefs,
        bool localTimerDraftsRefs,
      })
    >;
typedef $$LocalMetricsTableCreateCompanionBuilder =
    LocalMetricsCompanion Function({
      required String id,
      required int trackerId,
      required String unit,
      Value<String> metricKey,
      Value<String> kind,
      Value<String> dimensionKey,
      Value<int> revision,
      Value<String> label,
      Value<int> precision,
      Value<String?> minValue,
      Value<String?> maxValue,
      Value<bool> isRequired,
      Value<bool> sensitive,
      Value<String?> categoryOptionsJson,
      Value<String> defaultAggregation,
      Value<int> sortOrder,
      Value<int> rowid,
    });
typedef $$LocalMetricsTableUpdateCompanionBuilder =
    LocalMetricsCompanion Function({
      Value<String> id,
      Value<int> trackerId,
      Value<String> unit,
      Value<String> metricKey,
      Value<String> kind,
      Value<String> dimensionKey,
      Value<int> revision,
      Value<String> label,
      Value<int> precision,
      Value<String?> minValue,
      Value<String?> maxValue,
      Value<bool> isRequired,
      Value<bool> sensitive,
      Value<String?> categoryOptionsJson,
      Value<String> defaultAggregation,
      Value<int> sortOrder,
      Value<int> rowid,
    });

final class $$LocalMetricsTableReferences
    extends
        BaseReferences<_$TrackingDatabase, $LocalMetricsTable, LocalMetricRow> {
  $$LocalMetricsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $LocalTrackersTable _trackerIdTable(_$TrackingDatabase db) => db
      .localTrackers
      .createAlias('local_metrics__tracker_id__local_trackers__id');

  $$LocalTrackersTableProcessedTableManager get trackerId {
    final $_column = $_itemColumn<int>('tracker_id')!;

    final manager = $$LocalTrackersTableTableManager(
      $_db,
      $_db.localTrackers,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_trackerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$LocalMetricsTableFilterComposer
    extends Composer<_$TrackingDatabase, $LocalMetricsTable> {
  $$LocalMetricsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get metricKey => $composableBuilder(
    column: $table.metricKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dimensionKey => $composableBuilder(
    column: $table.dimensionKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get precision => $composableBuilder(
    column: $table.precision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get minValue => $composableBuilder(
    column: $table.minValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get maxValue => $composableBuilder(
    column: $table.maxValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isRequired => $composableBuilder(
    column: $table.isRequired,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get sensitive => $composableBuilder(
    column: $table.sensitive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryOptionsJson => $composableBuilder(
    column: $table.categoryOptionsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get defaultAggregation => $composableBuilder(
    column: $table.defaultAggregation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  $$LocalTrackersTableFilterComposer get trackerId {
    final $$LocalTrackersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackerId,
      referencedTable: $db.localTrackers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LocalTrackersTableFilterComposer(
            $db: $db,
            $table: $db.localTrackers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LocalMetricsTableOrderingComposer
    extends Composer<_$TrackingDatabase, $LocalMetricsTable> {
  $$LocalMetricsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get metricKey => $composableBuilder(
    column: $table.metricKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dimensionKey => $composableBuilder(
    column: $table.dimensionKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get precision => $composableBuilder(
    column: $table.precision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get minValue => $composableBuilder(
    column: $table.minValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get maxValue => $composableBuilder(
    column: $table.maxValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isRequired => $composableBuilder(
    column: $table.isRequired,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get sensitive => $composableBuilder(
    column: $table.sensitive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryOptionsJson => $composableBuilder(
    column: $table.categoryOptionsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get defaultAggregation => $composableBuilder(
    column: $table.defaultAggregation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  $$LocalTrackersTableOrderingComposer get trackerId {
    final $$LocalTrackersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackerId,
      referencedTable: $db.localTrackers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LocalTrackersTableOrderingComposer(
            $db: $db,
            $table: $db.localTrackers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LocalMetricsTableAnnotationComposer
    extends Composer<_$TrackingDatabase, $LocalMetricsTable> {
  $$LocalMetricsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumn<String> get metricKey =>
      $composableBuilder(column: $table.metricKey, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get dimensionKey => $composableBuilder(
    column: $table.dimensionKey,
    builder: (column) => column,
  );

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<int> get precision =>
      $composableBuilder(column: $table.precision, builder: (column) => column);

  GeneratedColumn<String> get minValue =>
      $composableBuilder(column: $table.minValue, builder: (column) => column);

  GeneratedColumn<String> get maxValue =>
      $composableBuilder(column: $table.maxValue, builder: (column) => column);

  GeneratedColumn<bool> get isRequired => $composableBuilder(
    column: $table.isRequired,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get sensitive =>
      $composableBuilder(column: $table.sensitive, builder: (column) => column);

  GeneratedColumn<String> get categoryOptionsJson => $composableBuilder(
    column: $table.categoryOptionsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get defaultAggregation => $composableBuilder(
    column: $table.defaultAggregation,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  $$LocalTrackersTableAnnotationComposer get trackerId {
    final $$LocalTrackersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackerId,
      referencedTable: $db.localTrackers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LocalTrackersTableAnnotationComposer(
            $db: $db,
            $table: $db.localTrackers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LocalMetricsTableTableManager
    extends
        RootTableManager<
          _$TrackingDatabase,
          $LocalMetricsTable,
          LocalMetricRow,
          $$LocalMetricsTableFilterComposer,
          $$LocalMetricsTableOrderingComposer,
          $$LocalMetricsTableAnnotationComposer,
          $$LocalMetricsTableCreateCompanionBuilder,
          $$LocalMetricsTableUpdateCompanionBuilder,
          (LocalMetricRow, $$LocalMetricsTableReferences),
          LocalMetricRow,
          PrefetchHooks Function({bool trackerId})
        > {
  $$LocalMetricsTableTableManager(
    _$TrackingDatabase db,
    $LocalMetricsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalMetricsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalMetricsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalMetricsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int> trackerId = const Value.absent(),
                Value<String> unit = const Value.absent(),
                Value<String> metricKey = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> dimensionKey = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<int> precision = const Value.absent(),
                Value<String?> minValue = const Value.absent(),
                Value<String?> maxValue = const Value.absent(),
                Value<bool> isRequired = const Value.absent(),
                Value<bool> sensitive = const Value.absent(),
                Value<String?> categoryOptionsJson = const Value.absent(),
                Value<String> defaultAggregation = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalMetricsCompanion(
                id: id,
                trackerId: trackerId,
                unit: unit,
                metricKey: metricKey,
                kind: kind,
                dimensionKey: dimensionKey,
                revision: revision,
                label: label,
                precision: precision,
                minValue: minValue,
                maxValue: maxValue,
                isRequired: isRequired,
                sensitive: sensitive,
                categoryOptionsJson: categoryOptionsJson,
                defaultAggregation: defaultAggregation,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required int trackerId,
                required String unit,
                Value<String> metricKey = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> dimensionKey = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<int> precision = const Value.absent(),
                Value<String?> minValue = const Value.absent(),
                Value<String?> maxValue = const Value.absent(),
                Value<bool> isRequired = const Value.absent(),
                Value<bool> sensitive = const Value.absent(),
                Value<String?> categoryOptionsJson = const Value.absent(),
                Value<String> defaultAggregation = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalMetricsCompanion.insert(
                id: id,
                trackerId: trackerId,
                unit: unit,
                metricKey: metricKey,
                kind: kind,
                dimensionKey: dimensionKey,
                revision: revision,
                label: label,
                precision: precision,
                minValue: minValue,
                maxValue: maxValue,
                isRequired: isRequired,
                sensitive: sensitive,
                categoryOptionsJson: categoryOptionsJson,
                defaultAggregation: defaultAggregation,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalMetricsTable, LocalMetricRow>(table),
                  $$LocalMetricsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({trackerId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (trackerId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.trackerId,
                        referencedTable: $$LocalMetricsTableReferences
                            ._trackerIdTable(db),
                        referencedColumn: $$LocalMetricsTableReferences
                            ._trackerIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$LocalMetricsTableProcessedTableManager =
    ProcessedTableManager<
      _$TrackingDatabase,
      $LocalMetricsTable,
      LocalMetricRow,
      $$LocalMetricsTableFilterComposer,
      $$LocalMetricsTableOrderingComposer,
      $$LocalMetricsTableAnnotationComposer,
      $$LocalMetricsTableCreateCompanionBuilder,
      $$LocalMetricsTableUpdateCompanionBuilder,
      (LocalMetricRow, $$LocalMetricsTableReferences),
      LocalMetricRow,
      PrefetchHooks Function({bool trackerId})
    >;
typedef $$LocalEntriesTableCreateCompanionBuilder =
    LocalEntriesCompanion Function({
      Value<int> sequence,
      required String id,
      required int trackerId,
      required int recordedAtMicros,
      Value<String?> legacyRecordedAt,
      Value<String?> legacySourceId,
      Value<int?> legacyOccurrence,
      Value<int> trackerVersion,
      Value<String> source,
      Value<String?> note,
      Value<int?> editedAtMicros,
    });
typedef $$LocalEntriesTableUpdateCompanionBuilder =
    LocalEntriesCompanion Function({
      Value<int> sequence,
      Value<String> id,
      Value<int> trackerId,
      Value<int> recordedAtMicros,
      Value<String?> legacyRecordedAt,
      Value<String?> legacySourceId,
      Value<int?> legacyOccurrence,
      Value<int> trackerVersion,
      Value<String> source,
      Value<String?> note,
      Value<int?> editedAtMicros,
    });

final class $$LocalEntriesTableReferences
    extends
        BaseReferences<_$TrackingDatabase, $LocalEntriesTable, LocalEntryRow> {
  $$LocalEntriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $LocalTrackersTable _trackerIdTable(_$TrackingDatabase db) => db
      .localTrackers
      .createAlias('local_entries__tracker_id__local_trackers__id');

  $$LocalTrackersTableProcessedTableManager get trackerId {
    final $_column = $_itemColumn<int>('tracker_id')!;

    final manager = $$LocalTrackersTableTableManager(
      $_db,
      $_db.localTrackers,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_trackerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$LocalEntriesTableFilterComposer
    extends Composer<_$TrackingDatabase, $LocalEntriesTable> {
  $$LocalEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recordedAtMicros => $composableBuilder(
    column: $table.recordedAtMicros,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get legacyRecordedAt => $composableBuilder(
    column: $table.legacyRecordedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get legacySourceId => $composableBuilder(
    column: $table.legacySourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get legacyOccurrence => $composableBuilder(
    column: $table.legacyOccurrence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get trackerVersion => $composableBuilder(
    column: $table.trackerVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get editedAtMicros => $composableBuilder(
    column: $table.editedAtMicros,
    builder: (column) => ColumnFilters(column),
  );

  $$LocalTrackersTableFilterComposer get trackerId {
    final $$LocalTrackersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackerId,
      referencedTable: $db.localTrackers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LocalTrackersTableFilterComposer(
            $db: $db,
            $table: $db.localTrackers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LocalEntriesTableOrderingComposer
    extends Composer<_$TrackingDatabase, $LocalEntriesTable> {
  $$LocalEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recordedAtMicros => $composableBuilder(
    column: $table.recordedAtMicros,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get legacyRecordedAt => $composableBuilder(
    column: $table.legacyRecordedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get legacySourceId => $composableBuilder(
    column: $table.legacySourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get legacyOccurrence => $composableBuilder(
    column: $table.legacyOccurrence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get trackerVersion => $composableBuilder(
    column: $table.trackerVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get editedAtMicros => $composableBuilder(
    column: $table.editedAtMicros,
    builder: (column) => ColumnOrderings(column),
  );

  $$LocalTrackersTableOrderingComposer get trackerId {
    final $$LocalTrackersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackerId,
      referencedTable: $db.localTrackers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LocalTrackersTableOrderingComposer(
            $db: $db,
            $table: $db.localTrackers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LocalEntriesTableAnnotationComposer
    extends Composer<_$TrackingDatabase, $LocalEntriesTable> {
  $$LocalEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get sequence =>
      $composableBuilder(column: $table.sequence, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get recordedAtMicros => $composableBuilder(
    column: $table.recordedAtMicros,
    builder: (column) => column,
  );

  GeneratedColumn<String> get legacyRecordedAt => $composableBuilder(
    column: $table.legacyRecordedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get legacySourceId => $composableBuilder(
    column: $table.legacySourceId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get legacyOccurrence => $composableBuilder(
    column: $table.legacyOccurrence,
    builder: (column) => column,
  );

  GeneratedColumn<int> get trackerVersion => $composableBuilder(
    column: $table.trackerVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<int> get editedAtMicros => $composableBuilder(
    column: $table.editedAtMicros,
    builder: (column) => column,
  );

  $$LocalTrackersTableAnnotationComposer get trackerId {
    final $$LocalTrackersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackerId,
      referencedTable: $db.localTrackers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LocalTrackersTableAnnotationComposer(
            $db: $db,
            $table: $db.localTrackers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LocalEntriesTableTableManager
    extends
        RootTableManager<
          _$TrackingDatabase,
          $LocalEntriesTable,
          LocalEntryRow,
          $$LocalEntriesTableFilterComposer,
          $$LocalEntriesTableOrderingComposer,
          $$LocalEntriesTableAnnotationComposer,
          $$LocalEntriesTableCreateCompanionBuilder,
          $$LocalEntriesTableUpdateCompanionBuilder,
          (LocalEntryRow, $$LocalEntriesTableReferences),
          LocalEntryRow,
          PrefetchHooks Function({bool trackerId})
        > {
  $$LocalEntriesTableTableManager(
    _$TrackingDatabase db,
    $LocalEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> sequence = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<int> trackerId = const Value.absent(),
                Value<int> recordedAtMicros = const Value.absent(),
                Value<String?> legacyRecordedAt = const Value.absent(),
                Value<String?> legacySourceId = const Value.absent(),
                Value<int?> legacyOccurrence = const Value.absent(),
                Value<int> trackerVersion = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int?> editedAtMicros = const Value.absent(),
              }) => LocalEntriesCompanion(
                sequence: sequence,
                id: id,
                trackerId: trackerId,
                recordedAtMicros: recordedAtMicros,
                legacyRecordedAt: legacyRecordedAt,
                legacySourceId: legacySourceId,
                legacyOccurrence: legacyOccurrence,
                trackerVersion: trackerVersion,
                source: source,
                note: note,
                editedAtMicros: editedAtMicros,
              ),
          createCompanionCallback:
              ({
                Value<int> sequence = const Value.absent(),
                required String id,
                required int trackerId,
                required int recordedAtMicros,
                Value<String?> legacyRecordedAt = const Value.absent(),
                Value<String?> legacySourceId = const Value.absent(),
                Value<int?> legacyOccurrence = const Value.absent(),
                Value<int> trackerVersion = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int?> editedAtMicros = const Value.absent(),
              }) => LocalEntriesCompanion.insert(
                sequence: sequence,
                id: id,
                trackerId: trackerId,
                recordedAtMicros: recordedAtMicros,
                legacyRecordedAt: legacyRecordedAt,
                legacySourceId: legacySourceId,
                legacyOccurrence: legacyOccurrence,
                trackerVersion: trackerVersion,
                source: source,
                note: note,
                editedAtMicros: editedAtMicros,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalEntriesTable, LocalEntryRow>(table),
                  $$LocalEntriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({trackerId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (trackerId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.trackerId,
                        referencedTable: $$LocalEntriesTableReferences
                            ._trackerIdTable(db),
                        referencedColumn: $$LocalEntriesTableReferences
                            ._trackerIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$LocalEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$TrackingDatabase,
      $LocalEntriesTable,
      LocalEntryRow,
      $$LocalEntriesTableFilterComposer,
      $$LocalEntriesTableOrderingComposer,
      $$LocalEntriesTableAnnotationComposer,
      $$LocalEntriesTableCreateCompanionBuilder,
      $$LocalEntriesTableUpdateCompanionBuilder,
      (LocalEntryRow, $$LocalEntriesTableReferences),
      LocalEntryRow,
      PrefetchHooks Function({bool trackerId})
    >;
typedef $$LocalEntryValuesTableCreateCompanionBuilder =
    LocalEntryValuesCompanion Function({
      required String entryId,
      required String metricId,
      required int trackerId,
      Value<int> metricRevision,
      Value<String> kind,
      Value<String?> amount,
      Value<bool?> boolValue,
      Value<String?> textValue,
      Value<int?> dateTimeMicros,
      Value<int> rowid,
    });
typedef $$LocalEntryValuesTableUpdateCompanionBuilder =
    LocalEntryValuesCompanion Function({
      Value<String> entryId,
      Value<String> metricId,
      Value<int> trackerId,
      Value<int> metricRevision,
      Value<String> kind,
      Value<String?> amount,
      Value<bool?> boolValue,
      Value<String?> textValue,
      Value<int?> dateTimeMicros,
      Value<int> rowid,
    });

class $$LocalEntryValuesTableFilterComposer
    extends Composer<_$TrackingDatabase, $LocalEntryValuesTable> {
  $$LocalEntryValuesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get metricId => $composableBuilder(
    column: $table.metricId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get trackerId => $composableBuilder(
    column: $table.trackerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get metricRevision => $composableBuilder(
    column: $table.metricRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get boolValue => $composableBuilder(
    column: $table.boolValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get textValue => $composableBuilder(
    column: $table.textValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dateTimeMicros => $composableBuilder(
    column: $table.dateTimeMicros,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalEntryValuesTableOrderingComposer
    extends Composer<_$TrackingDatabase, $LocalEntryValuesTable> {
  $$LocalEntryValuesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get metricId => $composableBuilder(
    column: $table.metricId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get trackerId => $composableBuilder(
    column: $table.trackerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get metricRevision => $composableBuilder(
    column: $table.metricRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get boolValue => $composableBuilder(
    column: $table.boolValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get textValue => $composableBuilder(
    column: $table.textValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dateTimeMicros => $composableBuilder(
    column: $table.dateTimeMicros,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalEntryValuesTableAnnotationComposer
    extends Composer<_$TrackingDatabase, $LocalEntryValuesTable> {
  $$LocalEntryValuesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get entryId =>
      $composableBuilder(column: $table.entryId, builder: (column) => column);

  GeneratedColumn<String> get metricId =>
      $composableBuilder(column: $table.metricId, builder: (column) => column);

  GeneratedColumn<int> get trackerId =>
      $composableBuilder(column: $table.trackerId, builder: (column) => column);

  GeneratedColumn<int> get metricRevision => $composableBuilder(
    column: $table.metricRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<bool> get boolValue =>
      $composableBuilder(column: $table.boolValue, builder: (column) => column);

  GeneratedColumn<String> get textValue =>
      $composableBuilder(column: $table.textValue, builder: (column) => column);

  GeneratedColumn<int> get dateTimeMicros => $composableBuilder(
    column: $table.dateTimeMicros,
    builder: (column) => column,
  );
}

class $$LocalEntryValuesTableTableManager
    extends
        RootTableManager<
          _$TrackingDatabase,
          $LocalEntryValuesTable,
          LocalEntryValueRow,
          $$LocalEntryValuesTableFilterComposer,
          $$LocalEntryValuesTableOrderingComposer,
          $$LocalEntryValuesTableAnnotationComposer,
          $$LocalEntryValuesTableCreateCompanionBuilder,
          $$LocalEntryValuesTableUpdateCompanionBuilder,
          (
            LocalEntryValueRow,
            BaseReferences<
              _$TrackingDatabase,
              $LocalEntryValuesTable,
              LocalEntryValueRow
            >,
          ),
          LocalEntryValueRow,
          PrefetchHooks Function()
        > {
  $$LocalEntryValuesTableTableManager(
    _$TrackingDatabase db,
    $LocalEntryValuesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalEntryValuesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalEntryValuesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalEntryValuesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> entryId = const Value.absent(),
                Value<String> metricId = const Value.absent(),
                Value<int> trackerId = const Value.absent(),
                Value<int> metricRevision = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String?> amount = const Value.absent(),
                Value<bool?> boolValue = const Value.absent(),
                Value<String?> textValue = const Value.absent(),
                Value<int?> dateTimeMicros = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalEntryValuesCompanion(
                entryId: entryId,
                metricId: metricId,
                trackerId: trackerId,
                metricRevision: metricRevision,
                kind: kind,
                amount: amount,
                boolValue: boolValue,
                textValue: textValue,
                dateTimeMicros: dateTimeMicros,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String entryId,
                required String metricId,
                required int trackerId,
                Value<int> metricRevision = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String?> amount = const Value.absent(),
                Value<bool?> boolValue = const Value.absent(),
                Value<String?> textValue = const Value.absent(),
                Value<int?> dateTimeMicros = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalEntryValuesCompanion.insert(
                entryId: entryId,
                metricId: metricId,
                trackerId: trackerId,
                metricRevision: metricRevision,
                kind: kind,
                amount: amount,
                boolValue: boolValue,
                textValue: textValue,
                dateTimeMicros: dateTimeMicros,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalEntryValuesTable, LocalEntryValueRow>(
                    table,
                  ),
                  BaseReferences<
                    _$TrackingDatabase,
                    $LocalEntryValuesTable,
                    LocalEntryValueRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalEntryValuesTableProcessedTableManager =
    ProcessedTableManager<
      _$TrackingDatabase,
      $LocalEntryValuesTable,
      LocalEntryValueRow,
      $$LocalEntryValuesTableFilterComposer,
      $$LocalEntryValuesTableOrderingComposer,
      $$LocalEntryValuesTableAnnotationComposer,
      $$LocalEntryValuesTableCreateCompanionBuilder,
      $$LocalEntryValuesTableUpdateCompanionBuilder,
      (
        LocalEntryValueRow,
        BaseReferences<
          _$TrackingDatabase,
          $LocalEntryValuesTable,
          LocalEntryValueRow
        >,
      ),
      LocalEntryValueRow,
      PrefetchHooks Function()
    >;
typedef $$LocalGoalsTableCreateCompanionBuilder = LocalGoalsCompanion Function({
  Value<int> trackerId,
  required String id,
  required String target,
});
typedef $$LocalGoalsTableUpdateCompanionBuilder = LocalGoalsCompanion Function({
  Value<int> trackerId,
  Value<String> id,
  Value<String> target,
});

final class $$LocalGoalsTableReferences
    extends BaseReferences<_$TrackingDatabase, $LocalGoalsTable, LocalGoalRow> {
  $$LocalGoalsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $LocalTrackersTable _trackerIdTable(_$TrackingDatabase db) => db
      .localTrackers
      .createAlias('local_goals__tracker_id__local_trackers__id');

  $$LocalTrackersTableProcessedTableManager get trackerId {
    final $_column = $_itemColumn<int>('tracker_id')!;

    final manager = $$LocalTrackersTableTableManager(
      $_db,
      $_db.localTrackers,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_trackerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$LocalGoalsTableFilterComposer
    extends Composer<_$TrackingDatabase, $LocalGoalsTable> {
  $$LocalGoalsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get target => $composableBuilder(
    column: $table.target,
    builder: (column) => ColumnFilters(column),
  );

  $$LocalTrackersTableFilterComposer get trackerId {
    final $$LocalTrackersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackerId,
      referencedTable: $db.localTrackers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LocalTrackersTableFilterComposer(
            $db: $db,
            $table: $db.localTrackers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LocalGoalsTableOrderingComposer
    extends Composer<_$TrackingDatabase, $LocalGoalsTable> {
  $$LocalGoalsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get target => $composableBuilder(
    column: $table.target,
    builder: (column) => ColumnOrderings(column),
  );

  $$LocalTrackersTableOrderingComposer get trackerId {
    final $$LocalTrackersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackerId,
      referencedTable: $db.localTrackers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LocalTrackersTableOrderingComposer(
            $db: $db,
            $table: $db.localTrackers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LocalGoalsTableAnnotationComposer
    extends Composer<_$TrackingDatabase, $LocalGoalsTable> {
  $$LocalGoalsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get target =>
      $composableBuilder(column: $table.target, builder: (column) => column);

  $$LocalTrackersTableAnnotationComposer get trackerId {
    final $$LocalTrackersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackerId,
      referencedTable: $db.localTrackers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LocalTrackersTableAnnotationComposer(
            $db: $db,
            $table: $db.localTrackers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LocalGoalsTableTableManager
    extends
        RootTableManager<
          _$TrackingDatabase,
          $LocalGoalsTable,
          LocalGoalRow,
          $$LocalGoalsTableFilterComposer,
          $$LocalGoalsTableOrderingComposer,
          $$LocalGoalsTableAnnotationComposer,
          $$LocalGoalsTableCreateCompanionBuilder,
          $$LocalGoalsTableUpdateCompanionBuilder,
          (LocalGoalRow, $$LocalGoalsTableReferences),
          LocalGoalRow,
          PrefetchHooks Function({bool trackerId})
        > {
  $$LocalGoalsTableTableManager(_$TrackingDatabase db, $LocalGoalsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalGoalsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalGoalsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalGoalsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> trackerId = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> target = const Value.absent(),
              }) => LocalGoalsCompanion(
                trackerId: trackerId,
                id: id,
                target: target,
              ),
          createCompanionCallback:
              ({
                Value<int> trackerId = const Value.absent(),
                required String id,
                required String target,
              }) => LocalGoalsCompanion.insert(
                trackerId: trackerId,
                id: id,
                target: target,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalGoalsTable, LocalGoalRow>(table),
                  $$LocalGoalsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({trackerId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (trackerId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.trackerId,
                        referencedTable: $$LocalGoalsTableReferences
                            ._trackerIdTable(db),
                        referencedColumn: $$LocalGoalsTableReferences
                            ._trackerIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$LocalGoalsTableProcessedTableManager =
    ProcessedTableManager<
      _$TrackingDatabase,
      $LocalGoalsTable,
      LocalGoalRow,
      $$LocalGoalsTableFilterComposer,
      $$LocalGoalsTableOrderingComposer,
      $$LocalGoalsTableAnnotationComposer,
      $$LocalGoalsTableCreateCompanionBuilder,
      $$LocalGoalsTableUpdateCompanionBuilder,
      (LocalGoalRow, $$LocalGoalsTableReferences),
      LocalGoalRow,
      PrefetchHooks Function({bool trackerId})
    >;
typedef $$LegacyTrackingImportsTableCreateCompanionBuilder =
    LegacyTrackingImportsCompanion Function({
      required String sourceKey,
      required String namespace,
      Value<String?> sha256,
      Value<int> rowid,
    });
typedef $$LegacyTrackingImportsTableUpdateCompanionBuilder =
    LegacyTrackingImportsCompanion Function({
      Value<String> sourceKey,
      Value<String> namespace,
      Value<String?> sha256,
      Value<int> rowid,
    });

class $$LegacyTrackingImportsTableFilterComposer
    extends Composer<_$TrackingDatabase, $LegacyTrackingImportsTable> {
  $$LegacyTrackingImportsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sourceKey => $composableBuilder(
    column: $table.sourceKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get namespace => $composableBuilder(
    column: $table.namespace,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sha256 => $composableBuilder(
    column: $table.sha256,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LegacyTrackingImportsTableOrderingComposer
    extends Composer<_$TrackingDatabase, $LegacyTrackingImportsTable> {
  $$LegacyTrackingImportsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sourceKey => $composableBuilder(
    column: $table.sourceKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get namespace => $composableBuilder(
    column: $table.namespace,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sha256 => $composableBuilder(
    column: $table.sha256,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LegacyTrackingImportsTableAnnotationComposer
    extends Composer<_$TrackingDatabase, $LegacyTrackingImportsTable> {
  $$LegacyTrackingImportsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sourceKey =>
      $composableBuilder(column: $table.sourceKey, builder: (column) => column);

  GeneratedColumn<String> get namespace =>
      $composableBuilder(column: $table.namespace, builder: (column) => column);

  GeneratedColumn<String> get sha256 =>
      $composableBuilder(column: $table.sha256, builder: (column) => column);
}

class $$LegacyTrackingImportsTableTableManager
    extends
        RootTableManager<
          _$TrackingDatabase,
          $LegacyTrackingImportsTable,
          LegacyTrackingImportRow,
          $$LegacyTrackingImportsTableFilterComposer,
          $$LegacyTrackingImportsTableOrderingComposer,
          $$LegacyTrackingImportsTableAnnotationComposer,
          $$LegacyTrackingImportsTableCreateCompanionBuilder,
          $$LegacyTrackingImportsTableUpdateCompanionBuilder,
          (
            LegacyTrackingImportRow,
            BaseReferences<
              _$TrackingDatabase,
              $LegacyTrackingImportsTable,
              LegacyTrackingImportRow
            >,
          ),
          LegacyTrackingImportRow,
          PrefetchHooks Function()
        > {
  $$LegacyTrackingImportsTableTableManager(
    _$TrackingDatabase db,
    $LegacyTrackingImportsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LegacyTrackingImportsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$LegacyTrackingImportsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$LegacyTrackingImportsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> sourceKey = const Value.absent(),
                Value<String> namespace = const Value.absent(),
                Value<String?> sha256 = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LegacyTrackingImportsCompanion(
                sourceKey: sourceKey,
                namespace: namespace,
                sha256: sha256,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sourceKey,
                required String namespace,
                Value<String?> sha256 = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LegacyTrackingImportsCompanion.insert(
                sourceKey: sourceKey,
                namespace: namespace,
                sha256: sha256,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $LegacyTrackingImportsTable,
                    LegacyTrackingImportRow
                  >(table),
                  BaseReferences<
                    _$TrackingDatabase,
                    $LegacyTrackingImportsTable,
                    LegacyTrackingImportRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LegacyTrackingImportsTableProcessedTableManager =
    ProcessedTableManager<
      _$TrackingDatabase,
      $LegacyTrackingImportsTable,
      LegacyTrackingImportRow,
      $$LegacyTrackingImportsTableFilterComposer,
      $$LegacyTrackingImportsTableOrderingComposer,
      $$LegacyTrackingImportsTableAnnotationComposer,
      $$LegacyTrackingImportsTableCreateCompanionBuilder,
      $$LegacyTrackingImportsTableUpdateCompanionBuilder,
      (
        LegacyTrackingImportRow,
        BaseReferences<
          _$TrackingDatabase,
          $LegacyTrackingImportsTable,
          LegacyTrackingImportRow
        >,
      ),
      LegacyTrackingImportRow,
      PrefetchHooks Function()
    >;
typedef $$LegacyTrackingIssuesTableCreateCompanionBuilder =
    LegacyTrackingIssuesCompanion Function({
      Value<int> id,
      required String section,
      required String key,
      required String code,
    });
typedef $$LegacyTrackingIssuesTableUpdateCompanionBuilder =
    LegacyTrackingIssuesCompanion Function({
      Value<int> id,
      Value<String> section,
      Value<String> key,
      Value<String> code,
    });

class $$LegacyTrackingIssuesTableFilterComposer
    extends Composer<_$TrackingDatabase, $LegacyTrackingIssuesTable> {
  $$LegacyTrackingIssuesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get section => $composableBuilder(
    column: $table.section,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LegacyTrackingIssuesTableOrderingComposer
    extends Composer<_$TrackingDatabase, $LegacyTrackingIssuesTable> {
  $$LegacyTrackingIssuesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get section => $composableBuilder(
    column: $table.section,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LegacyTrackingIssuesTableAnnotationComposer
    extends Composer<_$TrackingDatabase, $LegacyTrackingIssuesTable> {
  $$LegacyTrackingIssuesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get section =>
      $composableBuilder(column: $table.section, builder: (column) => column);

  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);
}

class $$LegacyTrackingIssuesTableTableManager
    extends
        RootTableManager<
          _$TrackingDatabase,
          $LegacyTrackingIssuesTable,
          LegacyTrackingIssueRow,
          $$LegacyTrackingIssuesTableFilterComposer,
          $$LegacyTrackingIssuesTableOrderingComposer,
          $$LegacyTrackingIssuesTableAnnotationComposer,
          $$LegacyTrackingIssuesTableCreateCompanionBuilder,
          $$LegacyTrackingIssuesTableUpdateCompanionBuilder,
          (
            LegacyTrackingIssueRow,
            BaseReferences<
              _$TrackingDatabase,
              $LegacyTrackingIssuesTable,
              LegacyTrackingIssueRow
            >,
          ),
          LegacyTrackingIssueRow,
          PrefetchHooks Function()
        > {
  $$LegacyTrackingIssuesTableTableManager(
    _$TrackingDatabase db,
    $LegacyTrackingIssuesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LegacyTrackingIssuesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LegacyTrackingIssuesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$LegacyTrackingIssuesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> section = const Value.absent(),
                Value<String> key = const Value.absent(),
                Value<String> code = const Value.absent(),
              }) => LegacyTrackingIssuesCompanion(
                id: id,
                section: section,
                key: key,
                code: code,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String section,
                required String key,
                required String code,
              }) => LegacyTrackingIssuesCompanion.insert(
                id: id,
                section: section,
                key: key,
                code: code,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $LegacyTrackingIssuesTable,
                    LegacyTrackingIssueRow
                  >(table),
                  BaseReferences<
                    _$TrackingDatabase,
                    $LegacyTrackingIssuesTable,
                    LegacyTrackingIssueRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LegacyTrackingIssuesTableProcessedTableManager =
    ProcessedTableManager<
      _$TrackingDatabase,
      $LegacyTrackingIssuesTable,
      LegacyTrackingIssueRow,
      $$LegacyTrackingIssuesTableFilterComposer,
      $$LegacyTrackingIssuesTableOrderingComposer,
      $$LegacyTrackingIssuesTableAnnotationComposer,
      $$LegacyTrackingIssuesTableCreateCompanionBuilder,
      $$LegacyTrackingIssuesTableUpdateCompanionBuilder,
      (
        LegacyTrackingIssueRow,
        BaseReferences<
          _$TrackingDatabase,
          $LegacyTrackingIssuesTable,
          LegacyTrackingIssueRow
        >,
      ),
      LegacyTrackingIssueRow,
      PrefetchHooks Function()
    >;
typedef $$PendingTrackingChangesTableCreateCompanionBuilder =
    PendingTrackingChangesCompanion Function({
      Value<int> sequence,
      required String mutationId,
      required String entityType,
      required String operation,
      required String entityId,
      required String payload,
    });
typedef $$PendingTrackingChangesTableUpdateCompanionBuilder =
    PendingTrackingChangesCompanion Function({
      Value<int> sequence,
      Value<String> mutationId,
      Value<String> entityType,
      Value<String> operation,
      Value<String> entityId,
      Value<String> payload,
    });

class $$PendingTrackingChangesTableFilterComposer
    extends Composer<_$TrackingDatabase, $PendingTrackingChangesTable> {
  $$PendingTrackingChangesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mutationId => $composableBuilder(
    column: $table.mutationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get operation => $composableBuilder(
    column: $table.operation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PendingTrackingChangesTableOrderingComposer
    extends Composer<_$TrackingDatabase, $PendingTrackingChangesTable> {
  $$PendingTrackingChangesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mutationId => $composableBuilder(
    column: $table.mutationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get operation => $composableBuilder(
    column: $table.operation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PendingTrackingChangesTableAnnotationComposer
    extends Composer<_$TrackingDatabase, $PendingTrackingChangesTable> {
  $$PendingTrackingChangesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get sequence =>
      $composableBuilder(column: $table.sequence, builder: (column) => column);

  GeneratedColumn<String> get mutationId => $composableBuilder(
    column: $table.mutationId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get operation =>
      $composableBuilder(column: $table.operation, builder: (column) => column);

  GeneratedColumn<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);
}

class $$PendingTrackingChangesTableTableManager
    extends
        RootTableManager<
          _$TrackingDatabase,
          $PendingTrackingChangesTable,
          PendingTrackingChangeRow,
          $$PendingTrackingChangesTableFilterComposer,
          $$PendingTrackingChangesTableOrderingComposer,
          $$PendingTrackingChangesTableAnnotationComposer,
          $$PendingTrackingChangesTableCreateCompanionBuilder,
          $$PendingTrackingChangesTableUpdateCompanionBuilder,
          (
            PendingTrackingChangeRow,
            BaseReferences<
              _$TrackingDatabase,
              $PendingTrackingChangesTable,
              PendingTrackingChangeRow
            >,
          ),
          PendingTrackingChangeRow,
          PrefetchHooks Function()
        > {
  $$PendingTrackingChangesTableTableManager(
    _$TrackingDatabase db,
    $PendingTrackingChangesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PendingTrackingChangesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$PendingTrackingChangesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$PendingTrackingChangesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> sequence = const Value.absent(),
                Value<String> mutationId = const Value.absent(),
                Value<String> entityType = const Value.absent(),
                Value<String> operation = const Value.absent(),
                Value<String> entityId = const Value.absent(),
                Value<String> payload = const Value.absent(),
              }) => PendingTrackingChangesCompanion(
                sequence: sequence,
                mutationId: mutationId,
                entityType: entityType,
                operation: operation,
                entityId: entityId,
                payload: payload,
              ),
          createCompanionCallback:
              ({
                Value<int> sequence = const Value.absent(),
                required String mutationId,
                required String entityType,
                required String operation,
                required String entityId,
                required String payload,
              }) => PendingTrackingChangesCompanion.insert(
                sequence: sequence,
                mutationId: mutationId,
                entityType: entityType,
                operation: operation,
                entityId: entityId,
                payload: payload,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $PendingTrackingChangesTable,
                    PendingTrackingChangeRow
                  >(table),
                  BaseReferences<
                    _$TrackingDatabase,
                    $PendingTrackingChangesTable,
                    PendingTrackingChangeRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PendingTrackingChangesTableProcessedTableManager =
    ProcessedTableManager<
      _$TrackingDatabase,
      $PendingTrackingChangesTable,
      PendingTrackingChangeRow,
      $$PendingTrackingChangesTableFilterComposer,
      $$PendingTrackingChangesTableOrderingComposer,
      $$PendingTrackingChangesTableAnnotationComposer,
      $$PendingTrackingChangesTableCreateCompanionBuilder,
      $$PendingTrackingChangesTableUpdateCompanionBuilder,
      (
        PendingTrackingChangeRow,
        BaseReferences<
          _$TrackingDatabase,
          $PendingTrackingChangesTable,
          PendingTrackingChangeRow
        >,
      ),
      PendingTrackingChangeRow,
      PrefetchHooks Function()
    >;
typedef $$LocalTimerDraftsTableCreateCompanionBuilder =
    LocalTimerDraftsCompanion Function({
      required String id,
      required int trackerId,
      required String metricKey,
      Value<int?> activeStartedAtMicros,
      Value<String> segmentsJson,
      required int updatedAtMicros,
      Value<int> rowid,
    });
typedef $$LocalTimerDraftsTableUpdateCompanionBuilder =
    LocalTimerDraftsCompanion Function({
      Value<String> id,
      Value<int> trackerId,
      Value<String> metricKey,
      Value<int?> activeStartedAtMicros,
      Value<String> segmentsJson,
      Value<int> updatedAtMicros,
      Value<int> rowid,
    });

final class $$LocalTimerDraftsTableReferences
    extends
        BaseReferences<
          _$TrackingDatabase,
          $LocalTimerDraftsTable,
          LocalTimerDraftRow
        > {
  $$LocalTimerDraftsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $LocalTrackersTable _trackerIdTable(_$TrackingDatabase db) => db
      .localTrackers
      .createAlias('local_timer_drafts__tracker_id__local_trackers__id');

  $$LocalTrackersTableProcessedTableManager get trackerId {
    final $_column = $_itemColumn<int>('tracker_id')!;

    final manager = $$LocalTrackersTableTableManager(
      $_db,
      $_db.localTrackers,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_trackerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$LocalTimerDraftsTableFilterComposer
    extends Composer<_$TrackingDatabase, $LocalTimerDraftsTable> {
  $$LocalTimerDraftsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get metricKey => $composableBuilder(
    column: $table.metricKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get activeStartedAtMicros => $composableBuilder(
    column: $table.activeStartedAtMicros,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get segmentsJson => $composableBuilder(
    column: $table.segmentsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMicros => $composableBuilder(
    column: $table.updatedAtMicros,
    builder: (column) => ColumnFilters(column),
  );

  $$LocalTrackersTableFilterComposer get trackerId {
    final $$LocalTrackersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackerId,
      referencedTable: $db.localTrackers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LocalTrackersTableFilterComposer(
            $db: $db,
            $table: $db.localTrackers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LocalTimerDraftsTableOrderingComposer
    extends Composer<_$TrackingDatabase, $LocalTimerDraftsTable> {
  $$LocalTimerDraftsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get metricKey => $composableBuilder(
    column: $table.metricKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get activeStartedAtMicros => $composableBuilder(
    column: $table.activeStartedAtMicros,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get segmentsJson => $composableBuilder(
    column: $table.segmentsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMicros => $composableBuilder(
    column: $table.updatedAtMicros,
    builder: (column) => ColumnOrderings(column),
  );

  $$LocalTrackersTableOrderingComposer get trackerId {
    final $$LocalTrackersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackerId,
      referencedTable: $db.localTrackers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LocalTrackersTableOrderingComposer(
            $db: $db,
            $table: $db.localTrackers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LocalTimerDraftsTableAnnotationComposer
    extends Composer<_$TrackingDatabase, $LocalTimerDraftsTable> {
  $$LocalTimerDraftsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get metricKey =>
      $composableBuilder(column: $table.metricKey, builder: (column) => column);

  GeneratedColumn<int> get activeStartedAtMicros => $composableBuilder(
    column: $table.activeStartedAtMicros,
    builder: (column) => column,
  );

  GeneratedColumn<String> get segmentsJson => $composableBuilder(
    column: $table.segmentsJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtMicros => $composableBuilder(
    column: $table.updatedAtMicros,
    builder: (column) => column,
  );

  $$LocalTrackersTableAnnotationComposer get trackerId {
    final $$LocalTrackersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackerId,
      referencedTable: $db.localTrackers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LocalTrackersTableAnnotationComposer(
            $db: $db,
            $table: $db.localTrackers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LocalTimerDraftsTableTableManager
    extends
        RootTableManager<
          _$TrackingDatabase,
          $LocalTimerDraftsTable,
          LocalTimerDraftRow,
          $$LocalTimerDraftsTableFilterComposer,
          $$LocalTimerDraftsTableOrderingComposer,
          $$LocalTimerDraftsTableAnnotationComposer,
          $$LocalTimerDraftsTableCreateCompanionBuilder,
          $$LocalTimerDraftsTableUpdateCompanionBuilder,
          (LocalTimerDraftRow, $$LocalTimerDraftsTableReferences),
          LocalTimerDraftRow,
          PrefetchHooks Function({bool trackerId})
        > {
  $$LocalTimerDraftsTableTableManager(
    _$TrackingDatabase db,
    $LocalTimerDraftsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalTimerDraftsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalTimerDraftsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalTimerDraftsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int> trackerId = const Value.absent(),
                Value<String> metricKey = const Value.absent(),
                Value<int?> activeStartedAtMicros = const Value.absent(),
                Value<String> segmentsJson = const Value.absent(),
                Value<int> updatedAtMicros = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalTimerDraftsCompanion(
                id: id,
                trackerId: trackerId,
                metricKey: metricKey,
                activeStartedAtMicros: activeStartedAtMicros,
                segmentsJson: segmentsJson,
                updatedAtMicros: updatedAtMicros,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required int trackerId,
                required String metricKey,
                Value<int?> activeStartedAtMicros = const Value.absent(),
                Value<String> segmentsJson = const Value.absent(),
                required int updatedAtMicros,
                Value<int> rowid = const Value.absent(),
              }) => LocalTimerDraftsCompanion.insert(
                id: id,
                trackerId: trackerId,
                metricKey: metricKey,
                activeStartedAtMicros: activeStartedAtMicros,
                segmentsJson: segmentsJson,
                updatedAtMicros: updatedAtMicros,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalTimerDraftsTable, LocalTimerDraftRow>(
                    table,
                  ),
                  $$LocalTimerDraftsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({trackerId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (trackerId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.trackerId,
                        referencedTable: $$LocalTimerDraftsTableReferences
                            ._trackerIdTable(db),
                        referencedColumn: $$LocalTimerDraftsTableReferences
                            ._trackerIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$LocalTimerDraftsTableProcessedTableManager =
    ProcessedTableManager<
      _$TrackingDatabase,
      $LocalTimerDraftsTable,
      LocalTimerDraftRow,
      $$LocalTimerDraftsTableFilterComposer,
      $$LocalTimerDraftsTableOrderingComposer,
      $$LocalTimerDraftsTableAnnotationComposer,
      $$LocalTimerDraftsTableCreateCompanionBuilder,
      $$LocalTimerDraftsTableUpdateCompanionBuilder,
      (LocalTimerDraftRow, $$LocalTimerDraftsTableReferences),
      LocalTimerDraftRow,
      PrefetchHooks Function({bool trackerId})
    >;
typedef $$LocalTimerSegmentsTableCreateCompanionBuilder =
    LocalTimerSegmentsCompanion Function({
      required String entryId,
      required int trackerId,
      required int ordinal,
      required int startedAtMicros,
      required int endedAtMicros,
      required int elapsedMs,
      Value<int> rowid,
    });
typedef $$LocalTimerSegmentsTableUpdateCompanionBuilder =
    LocalTimerSegmentsCompanion Function({
      Value<String> entryId,
      Value<int> trackerId,
      Value<int> ordinal,
      Value<int> startedAtMicros,
      Value<int> endedAtMicros,
      Value<int> elapsedMs,
      Value<int> rowid,
    });

class $$LocalTimerSegmentsTableFilterComposer
    extends Composer<_$TrackingDatabase, $LocalTimerSegmentsTable> {
  $$LocalTimerSegmentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get trackerId => $composableBuilder(
    column: $table.trackerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ordinal => $composableBuilder(
    column: $table.ordinal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startedAtMicros => $composableBuilder(
    column: $table.startedAtMicros,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endedAtMicros => $composableBuilder(
    column: $table.endedAtMicros,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get elapsedMs => $composableBuilder(
    column: $table.elapsedMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalTimerSegmentsTableOrderingComposer
    extends Composer<_$TrackingDatabase, $LocalTimerSegmentsTable> {
  $$LocalTimerSegmentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get trackerId => $composableBuilder(
    column: $table.trackerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ordinal => $composableBuilder(
    column: $table.ordinal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startedAtMicros => $composableBuilder(
    column: $table.startedAtMicros,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endedAtMicros => $composableBuilder(
    column: $table.endedAtMicros,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get elapsedMs => $composableBuilder(
    column: $table.elapsedMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalTimerSegmentsTableAnnotationComposer
    extends Composer<_$TrackingDatabase, $LocalTimerSegmentsTable> {
  $$LocalTimerSegmentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get entryId =>
      $composableBuilder(column: $table.entryId, builder: (column) => column);

  GeneratedColumn<int> get trackerId =>
      $composableBuilder(column: $table.trackerId, builder: (column) => column);

  GeneratedColumn<int> get ordinal =>
      $composableBuilder(column: $table.ordinal, builder: (column) => column);

  GeneratedColumn<int> get startedAtMicros => $composableBuilder(
    column: $table.startedAtMicros,
    builder: (column) => column,
  );

  GeneratedColumn<int> get endedAtMicros => $composableBuilder(
    column: $table.endedAtMicros,
    builder: (column) => column,
  );

  GeneratedColumn<int> get elapsedMs =>
      $composableBuilder(column: $table.elapsedMs, builder: (column) => column);
}

class $$LocalTimerSegmentsTableTableManager
    extends
        RootTableManager<
          _$TrackingDatabase,
          $LocalTimerSegmentsTable,
          LocalTimerSegmentRow,
          $$LocalTimerSegmentsTableFilterComposer,
          $$LocalTimerSegmentsTableOrderingComposer,
          $$LocalTimerSegmentsTableAnnotationComposer,
          $$LocalTimerSegmentsTableCreateCompanionBuilder,
          $$LocalTimerSegmentsTableUpdateCompanionBuilder,
          (
            LocalTimerSegmentRow,
            BaseReferences<
              _$TrackingDatabase,
              $LocalTimerSegmentsTable,
              LocalTimerSegmentRow
            >,
          ),
          LocalTimerSegmentRow,
          PrefetchHooks Function()
        > {
  $$LocalTimerSegmentsTableTableManager(
    _$TrackingDatabase db,
    $LocalTimerSegmentsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalTimerSegmentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalTimerSegmentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalTimerSegmentsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> entryId = const Value.absent(),
                Value<int> trackerId = const Value.absent(),
                Value<int> ordinal = const Value.absent(),
                Value<int> startedAtMicros = const Value.absent(),
                Value<int> endedAtMicros = const Value.absent(),
                Value<int> elapsedMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalTimerSegmentsCompanion(
                entryId: entryId,
                trackerId: trackerId,
                ordinal: ordinal,
                startedAtMicros: startedAtMicros,
                endedAtMicros: endedAtMicros,
                elapsedMs: elapsedMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String entryId,
                required int trackerId,
                required int ordinal,
                required int startedAtMicros,
                required int endedAtMicros,
                required int elapsedMs,
                Value<int> rowid = const Value.absent(),
              }) => LocalTimerSegmentsCompanion.insert(
                entryId: entryId,
                trackerId: trackerId,
                ordinal: ordinal,
                startedAtMicros: startedAtMicros,
                endedAtMicros: endedAtMicros,
                elapsedMs: elapsedMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalTimerSegmentsTable, LocalTimerSegmentRow>(
                    table,
                  ),
                  BaseReferences<
                    _$TrackingDatabase,
                    $LocalTimerSegmentsTable,
                    LocalTimerSegmentRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalTimerSegmentsTableProcessedTableManager =
    ProcessedTableManager<
      _$TrackingDatabase,
      $LocalTimerSegmentsTable,
      LocalTimerSegmentRow,
      $$LocalTimerSegmentsTableFilterComposer,
      $$LocalTimerSegmentsTableOrderingComposer,
      $$LocalTimerSegmentsTableAnnotationComposer,
      $$LocalTimerSegmentsTableCreateCompanionBuilder,
      $$LocalTimerSegmentsTableUpdateCompanionBuilder,
      (
        LocalTimerSegmentRow,
        BaseReferences<
          _$TrackingDatabase,
          $LocalTimerSegmentsTable,
          LocalTimerSegmentRow
        >,
      ),
      LocalTimerSegmentRow,
      PrefetchHooks Function()
    >;
typedef $$LocalTrackingExtrasTableCreateCompanionBuilder =
    LocalTrackingExtrasCompanion Function({
      required String section,
      required String payload,
      Value<int> rowid,
    });
typedef $$LocalTrackingExtrasTableUpdateCompanionBuilder =
    LocalTrackingExtrasCompanion Function({
      Value<String> section,
      Value<String> payload,
      Value<int> rowid,
    });

class $$LocalTrackingExtrasTableFilterComposer
    extends Composer<_$TrackingDatabase, $LocalTrackingExtrasTable> {
  $$LocalTrackingExtrasTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get section => $composableBuilder(
    column: $table.section,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalTrackingExtrasTableOrderingComposer
    extends Composer<_$TrackingDatabase, $LocalTrackingExtrasTable> {
  $$LocalTrackingExtrasTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get section => $composableBuilder(
    column: $table.section,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalTrackingExtrasTableAnnotationComposer
    extends Composer<_$TrackingDatabase, $LocalTrackingExtrasTable> {
  $$LocalTrackingExtrasTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get section =>
      $composableBuilder(column: $table.section, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);
}

class $$LocalTrackingExtrasTableTableManager
    extends
        RootTableManager<
          _$TrackingDatabase,
          $LocalTrackingExtrasTable,
          LocalTrackingExtra,
          $$LocalTrackingExtrasTableFilterComposer,
          $$LocalTrackingExtrasTableOrderingComposer,
          $$LocalTrackingExtrasTableAnnotationComposer,
          $$LocalTrackingExtrasTableCreateCompanionBuilder,
          $$LocalTrackingExtrasTableUpdateCompanionBuilder,
          (
            LocalTrackingExtra,
            BaseReferences<
              _$TrackingDatabase,
              $LocalTrackingExtrasTable,
              LocalTrackingExtra
            >,
          ),
          LocalTrackingExtra,
          PrefetchHooks Function()
        > {
  $$LocalTrackingExtrasTableTableManager(
    _$TrackingDatabase db,
    $LocalTrackingExtrasTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalTrackingExtrasTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalTrackingExtrasTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$LocalTrackingExtrasTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> section = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalTrackingExtrasCompanion(
                section: section,
                payload: payload,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String section,
                required String payload,
                Value<int> rowid = const Value.absent(),
              }) => LocalTrackingExtrasCompanion.insert(
                section: section,
                payload: payload,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalTrackingExtrasTable, LocalTrackingExtra>(
                    table,
                  ),
                  BaseReferences<
                    _$TrackingDatabase,
                    $LocalTrackingExtrasTable,
                    LocalTrackingExtra
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalTrackingExtrasTableProcessedTableManager =
    ProcessedTableManager<
      _$TrackingDatabase,
      $LocalTrackingExtrasTable,
      LocalTrackingExtra,
      $$LocalTrackingExtrasTableFilterComposer,
      $$LocalTrackingExtrasTableOrderingComposer,
      $$LocalTrackingExtrasTableAnnotationComposer,
      $$LocalTrackingExtrasTableCreateCompanionBuilder,
      $$LocalTrackingExtrasTableUpdateCompanionBuilder,
      (
        LocalTrackingExtra,
        BaseReferences<
          _$TrackingDatabase,
          $LocalTrackingExtrasTable,
          LocalTrackingExtra
        >,
      ),
      LocalTrackingExtra,
      PrefetchHooks Function()
    >;
typedef $$LocalGroupSnapshotsTableCreateCompanionBuilder =
    LocalGroupSnapshotsCompanion Function({
      Value<int> id,
      required String snapshot,
    });
typedef $$LocalGroupSnapshotsTableUpdateCompanionBuilder =
    LocalGroupSnapshotsCompanion Function({
      Value<int> id,
      Value<String> snapshot,
    });

class $$LocalGroupSnapshotsTableFilterComposer
    extends Composer<_$TrackingDatabase, $LocalGroupSnapshotsTable> {
  $$LocalGroupSnapshotsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshot => $composableBuilder(
    column: $table.snapshot,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalGroupSnapshotsTableOrderingComposer
    extends Composer<_$TrackingDatabase, $LocalGroupSnapshotsTable> {
  $$LocalGroupSnapshotsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshot => $composableBuilder(
    column: $table.snapshot,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalGroupSnapshotsTableAnnotationComposer
    extends Composer<_$TrackingDatabase, $LocalGroupSnapshotsTable> {
  $$LocalGroupSnapshotsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get snapshot =>
      $composableBuilder(column: $table.snapshot, builder: (column) => column);
}

class $$LocalGroupSnapshotsTableTableManager
    extends
        RootTableManager<
          _$TrackingDatabase,
          $LocalGroupSnapshotsTable,
          LocalGroupSnapshot,
          $$LocalGroupSnapshotsTableFilterComposer,
          $$LocalGroupSnapshotsTableOrderingComposer,
          $$LocalGroupSnapshotsTableAnnotationComposer,
          $$LocalGroupSnapshotsTableCreateCompanionBuilder,
          $$LocalGroupSnapshotsTableUpdateCompanionBuilder,
          (
            LocalGroupSnapshot,
            BaseReferences<
              _$TrackingDatabase,
              $LocalGroupSnapshotsTable,
              LocalGroupSnapshot
            >,
          ),
          LocalGroupSnapshot,
          PrefetchHooks Function()
        > {
  $$LocalGroupSnapshotsTableTableManager(
    _$TrackingDatabase db,
    $LocalGroupSnapshotsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalGroupSnapshotsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalGroupSnapshotsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$LocalGroupSnapshotsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> snapshot = const Value.absent(),
          }) => LocalGroupSnapshotsCompanion(id: id, snapshot: snapshot),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String snapshot,
          }) => LocalGroupSnapshotsCompanion.insert(id: id, snapshot: snapshot),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalGroupSnapshotsTable, LocalGroupSnapshot>(
                    table,
                  ),
                  BaseReferences<
                    _$TrackingDatabase,
                    $LocalGroupSnapshotsTable,
                    LocalGroupSnapshot
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalGroupSnapshotsTableProcessedTableManager =
    ProcessedTableManager<
      _$TrackingDatabase,
      $LocalGroupSnapshotsTable,
      LocalGroupSnapshot,
      $$LocalGroupSnapshotsTableFilterComposer,
      $$LocalGroupSnapshotsTableOrderingComposer,
      $$LocalGroupSnapshotsTableAnnotationComposer,
      $$LocalGroupSnapshotsTableCreateCompanionBuilder,
      $$LocalGroupSnapshotsTableUpdateCompanionBuilder,
      (
        LocalGroupSnapshot,
        BaseReferences<
          _$TrackingDatabase,
          $LocalGroupSnapshotsTable,
          LocalGroupSnapshot
        >,
      ),
      LocalGroupSnapshot,
      PrefetchHooks Function()
    >;

class $TrackingDatabaseManager {
  final _$TrackingDatabase _db;
  $TrackingDatabaseManager(this._db);
  $$LocalTrackersTableTableManager get localTrackers =>
      $$LocalTrackersTableTableManager(_db, _db.localTrackers);
  $$LocalMetricsTableTableManager get localMetrics =>
      $$LocalMetricsTableTableManager(_db, _db.localMetrics);
  $$LocalEntriesTableTableManager get localEntries =>
      $$LocalEntriesTableTableManager(_db, _db.localEntries);
  $$LocalEntryValuesTableTableManager get localEntryValues =>
      $$LocalEntryValuesTableTableManager(_db, _db.localEntryValues);
  $$LocalGoalsTableTableManager get localGoals =>
      $$LocalGoalsTableTableManager(_db, _db.localGoals);
  $$LegacyTrackingImportsTableTableManager get legacyTrackingImports =>
      $$LegacyTrackingImportsTableTableManager(_db, _db.legacyTrackingImports);
  $$LegacyTrackingIssuesTableTableManager get legacyTrackingIssues =>
      $$LegacyTrackingIssuesTableTableManager(_db, _db.legacyTrackingIssues);
  $$PendingTrackingChangesTableTableManager get pendingTrackingChanges =>
      $$PendingTrackingChangesTableTableManager(
        _db,
        _db.pendingTrackingChanges,
      );
  $$LocalTimerDraftsTableTableManager get localTimerDrafts =>
      $$LocalTimerDraftsTableTableManager(_db, _db.localTimerDrafts);
  $$LocalTimerSegmentsTableTableManager get localTimerSegments =>
      $$LocalTimerSegmentsTableTableManager(_db, _db.localTimerSegments);
  $$LocalTrackingExtrasTableTableManager get localTrackingExtras =>
      $$LocalTrackingExtrasTableTableManager(_db, _db.localTrackingExtras);
  $$LocalGroupSnapshotsTableTableManager get localGroupSnapshots =>
      $$LocalGroupSnapshotsTableTableManager(_db, _db.localGroupSnapshots);
}
