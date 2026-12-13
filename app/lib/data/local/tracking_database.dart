import 'package:drift/drift.dart';

part 'tracking_database.g.dart';

@DataClassName('LocalTrackerRow')
class LocalTrackers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get syncId => text().unique()();
  TextColumn get name => text()();
  TextColumn get privacyClass => text().withDefault(const Constant('normal'))();
  TextColumn get templateId => text().nullable()();
  IntColumn get templateRevision => integer().nullable()();
  IntColumn get archivedAtMicros => integer().nullable()();
  IntColumn get version => integer().withDefault(const Constant(1))();
}

@DataClassName('LocalMetricRow')
class LocalMetrics extends Table {
  TextColumn get id => text()();
  IntColumn get trackerId => integer().references(LocalTrackers, #id)();
  TextColumn get unit => text()();
  TextColumn get metricKey => text().withDefault(const Constant('value'))();
  TextColumn get kind => text().withDefault(const Constant('number'))();
  TextColumn get dimensionKey => text().withDefault(const Constant('value'))();
  IntColumn get revision => integer().withDefault(const Constant(1))();
  TextColumn get label => text().withDefault(const Constant(''))();
  IntColumn get precision => integer().withDefault(const Constant(2))();
  TextColumn get minValue => text().nullable()();
  TextColumn get maxValue => text().nullable()();
  BoolColumn get isRequired => boolean().withDefault(const Constant(true))();
  BoolColumn get sensitive => boolean().withDefault(const Constant(false))();
  TextColumn get categoryOptionsJson => text().nullable()();
  TextColumn get defaultAggregation =>
      text().withDefault(const Constant('sum'))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {id, trackerId},
    {trackerId, metricKey},
  ];
}

@DataClassName('LocalEntryRow')
@TableIndex(
  name: 'local_entries_chronological',
  columns: {#recordedAtMicros, #sequence},
)
class LocalEntries extends Table {
  IntColumn get sequence => integer().autoIncrement()();
  TextColumn get id => text().unique()();
  IntColumn get trackerId => integer().references(LocalTrackers, #id)();
  IntColumn get recordedAtMicros => integer()();
  TextColumn get legacyRecordedAt => text().nullable()();
  TextColumn get legacySourceId => text().nullable()();
  IntColumn get legacyOccurrence => integer().nullable()();
  IntColumn get trackerVersion => integer().withDefault(const Constant(1))();
  TextColumn get source => text().withDefault(const Constant('manual'))();
  TextColumn get note => text().nullable()();
  IntColumn get editedAtMicros => integer().nullable()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {id, trackerId},
  ];
}

@DataClassName('LocalEntryValueRow')
class LocalEntryValues extends Table {
  TextColumn get entryId => text()();
  TextColumn get metricId => text()();
  IntColumn get trackerId => integer()();
  IntColumn get metricRevision => integer().withDefault(const Constant(1))();
  TextColumn get kind => text().withDefault(const Constant('number'))();
  TextColumn get amount => text().nullable()();
  BoolColumn get boolValue => boolean().nullable()();
  TextColumn get textValue => text().nullable()();
  IntColumn get dateTimeMicros => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {entryId, metricId};

  @override
  List<String> get customConstraints => [
    'FOREIGN KEY (entry_id, tracker_id) REFERENCES local_entries (id, tracker_id) ON DELETE CASCADE',
    'FOREIGN KEY (metric_id, tracker_id) REFERENCES local_metrics (id, tracker_id)',
  ];
}

@DataClassName('LocalGoalRow')
class LocalGoals extends Table {
  IntColumn get trackerId => integer().references(LocalTrackers, #id)();
  TextColumn get id => text().unique()();
  TextColumn get target => text()();

  @override
  Set<Column<Object>> get primaryKey => {trackerId};
}

@DataClassName('LegacyTrackingImportRow')
class LegacyTrackingImports extends Table {
  TextColumn get sourceKey => text()();
  TextColumn get namespace => text()();
  TextColumn get sha256 => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {sourceKey};
}

@DataClassName('LegacyTrackingIssueRow')
class LegacyTrackingIssues extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get section => text()();
  TextColumn get key => text()();
  TextColumn get code => text()();
}

/// Intents in the guest database require explicit account claiming before sync.
@DataClassName('PendingTrackingChangeRow')
class PendingTrackingChanges extends Table {
  IntColumn get sequence => integer().autoIncrement()();
  TextColumn get mutationId => text().unique()();
  TextColumn get entityType => text()();
  TextColumn get operation => text()();
  TextColumn get entityId => text()();
  TextColumn get payload => text()();
}

@DataClassName('LocalTimerDraftRow')
class LocalTimerDrafts extends Table {
  TextColumn get id => text()();
  IntColumn get trackerId =>
      integer().references(LocalTrackers, #id, onDelete: KeyAction.cascade)();
  TextColumn get metricKey => text()();
  IntColumn get activeStartedAtMicros => integer().nullable()();
  TextColumn get segmentsJson => text().withDefault(const Constant('[]'))();
  IntColumn get updatedAtMicros => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {trackerId, metricKey},
  ];
}

@DataClassName('LocalTimerSegmentRow')
class LocalTimerSegments extends Table {
  TextColumn get entryId => text()();
  IntColumn get trackerId => integer()();
  IntColumn get ordinal => integer()();
  IntColumn get startedAtMicros => integer()();
  IntColumn get endedAtMicros => integer()();
  IntColumn get elapsedMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => {entryId, ordinal};

  @override
  List<String> get customConstraints => [
    'FOREIGN KEY (entry_id, tracker_id) REFERENCES local_entries (id, tracker_id) ON DELETE CASCADE',
  ];
}

class LocalGroupSnapshots extends Table {
  IntColumn get id => integer()();
  TextColumn get snapshot => text()();
  @override
  Set<Column> get primaryKey => {id};
}

class LocalTrackingExtras extends Table {
  TextColumn get section => text()();
  TextColumn get payload => text()();
  @override
  Set<Column> get primaryKey => {section};
}

@DriftDatabase(
  tables: [
    LocalTrackers,
    LocalMetrics,
    LocalEntries,
    LocalEntryValues,
    LocalGoals,
    LegacyTrackingImports,
    LegacyTrackingIssues,
    PendingTrackingChanges,
    LocalTimerDrafts,
    LocalTimerSegments,
    LocalTrackingExtras,
    LocalGroupSnapshots,
  ],
)
class TrackingDatabase extends _$TrackingDatabase {
  TrackingDatabase(super.executor);

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) => migrator.createAll(),
    onUpgrade: (migrator, from, to) async {
      if (from < 1 || to > 4 || from > to) {
        throw UnsupportedError('Unsupported local schema version: $from → $to');
      }
      if (from < 2) {
        await migrator.addColumn(localTrackers, localTrackers.privacyClass);
        await migrator.addColumn(localTrackers, localTrackers.templateId);
        await migrator.addColumn(localTrackers, localTrackers.templateRevision);
        await migrator.addColumn(localTrackers, localTrackers.archivedAtMicros);
        await migrator.addColumn(localTrackers, localTrackers.version);

        await migrator.addColumn(localEntries, localEntries.trackerVersion);
        await migrator.addColumn(localEntries, localEntries.source);
        await migrator.addColumn(localEntries, localEntries.note);
        await migrator.addColumn(localEntries, localEntries.editedAtMicros);

        await customStatement(
          'CREATE TABLE _legacy_entry_values_v1 AS '
          'SELECT entry_id, metric_id, tracker_id, amount FROM local_entry_values',
        );
        await customStatement('DROP TABLE local_entry_values');
        await customStatement(
          'CREATE TABLE _legacy_metrics_v1 AS '
          'SELECT id, tracker_id, unit FROM local_metrics',
        );
        await customStatement('DROP TABLE local_metrics');

        await migrator.createTable(localMetrics);
        await customStatement(
          'INSERT INTO local_metrics '
          '(id, tracker_id, unit, metric_key, kind, dimension_key, revision, '
          'label, precision, min_value, is_required, sensitive, '
          'default_aggregation, sort_order) '
          "SELECT id, tracker_id, unit, 'value', 'number', 'value', 1, "
          "unit, 2, '0.01', 1, 0, 'sum', 0 FROM _legacy_metrics_v1",
        );

        await migrator.createTable(localEntryValues);
        await customStatement(
          'INSERT INTO local_entry_values '
          '(entry_id, metric_id, tracker_id, metric_revision, kind, amount) '
          "SELECT entry_id, metric_id, tracker_id, 1, 'number', amount "
          'FROM _legacy_entry_values_v1',
        );

        await customStatement('DROP TABLE _legacy_entry_values_v1');
        await customStatement('DROP TABLE _legacy_metrics_v1');
      }
      if (from < 4) {
        await migrator.createTable(localTrackingExtras);
        await migrator.createTable(localGroupSnapshots);
      }
      if (from < 3) {
        await migrator.createTable(localTimerDrafts);
        await migrator.createTable(localTimerSegments);
      }
    },
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );
}
