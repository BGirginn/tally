import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../features/tracking/domain/metric_catalog.dart';
import '../../features/tracking/domain/timer_engine.dart';
import '../../features/tracking/domain/tracking_models.dart';
import '../../features/tracking/tracking_repository.dart';
import '../../goal.dart';
import 'legacy_tracking_import.dart';
import 'tracking_database.dart';

class DriftTrackingRepository extends ChangeNotifier
    implements TrackingRepository, ExtrasStorage {
  @override
  String? extrasJson;
  @override
  Future<void> saveExtras(String raw) {
    final data = jsonDecode(raw) as Map<String, dynamic>;
    return _write(() async {
      await _db.delete(_db.localTrackingExtras).go();
      for (final entry in data.entries) {
        await _db
            .into(_db.localTrackingExtras)
            .insert(
              LocalTrackingExtra(
                section: entry.key,
                payload: jsonEncode(entry.value),
              ),
            );
      }
    }).then((_) {
      extrasJson = raw;
    });
  }

  DriftTrackingRepository._(this._db);

  static Future<DriftTrackingRepository> open(
    TrackingDatabase db, {
    String? legacySnapshot,
  }) async {
    final repository = DriftTrackingRepository._(db);
    await importLegacyTracking(db, legacySnapshot);
    repository._view = await db.transaction(repository._load);
    final sections = await db.select(db.localTrackingExtras).get();
    if (sections.isNotEmpty) {
      repository.extrasJson = jsonEncode({
        for (final row in sections) row.section: jsonDecode(row.payload),
      });
    }
    return repository;
  }

  final TrackingDatabase _db;
  final Map<String, int> _monotonicAnchors = {};
  late TrackingView _view;
  Future<void> _writes = Future.value();
  Future<void>? _closing;

  @override
  List<Tracker> get trackers => List.unmodifiable(_view.trackers);

  @override
  Iterable<TrackingEntry> get newestEntries => List.unmodifiable(_view.entries);

  @override
  DailyGoal? dailyGoalFor(Tracker tracker) => _view.goals[tracker.id];

  @override
  BigInt dailyTotalFor(Tracker tracker, DateTime now) =>
      dailyTotalForEntries(_view.entries, tracker.id, now);

  @override
  TimerDraft? timerDraftFor(Tracker tracker) => _view.timerDrafts[tracker.id];

  @override
  Future<void> addTracker(String name, String unit) => addRichTracker(
    TrackerDraft(
      name: name,
      metrics: [
        MetricDraft(
          key: 'value',
          kind: MetricKind.number,
          dimensionKey: 'value',
          label: unit,
          unit: unit,
          precision: 2,
          minValue: ExactDecimal.tryParse('0.01', maxScale: 2),
          isRequired: true,
        ),
      ],
    ),
  );

  @override
  Future<void> addRichTracker(TrackerDraft draft) => _write(() async {
    final trimmedName = draft.name.trim();
    if (trimmedName.isEmpty || trimmedName.length > 100) {
      throw const InvalidMetricLabelFailure(
        'Tracker name must be 1..100 non-blank characters.',
      );
    }
    if (draft.metrics.isEmpty) {
      throw const MissingRequiredMetricFailure(
        'Tracker must have at least one metric.',
      );
    }
    final trackerId = const Uuid().v4();
    final seenKeys = <String>{};
    final definitions = <MetricDefinition>[];
    for (final (index, metricDraft) in draft.metrics.indexed) {
      if (!seenKeys.add(metricDraft.key)) {
        throw InvalidMetricKeyFailure(
          'Duplicate metric key "${metricDraft.key}".',
          metricKey: metricDraft.key,
        );
      }
      final metricId = const Uuid().v5(trackerId, metricDraft.key);
      final definition = metricDraft.toDefinition(
        id: metricId,
        sortOrder: index,
      );
      final error = definition.validateDefinition();
      if (error != null) throw error;
      definitions.add(definition);
    }

    final localId = await _db
        .into(_db.localTrackers)
        .insert(
          LocalTrackersCompanion.insert(
            syncId: trackerId,
            name: trimmedName,
            privacyClass: Value(draft.privacyClass.name),
            templateId: Value(draft.templateId),
            templateRevision: Value(draft.templateRevision),
          ),
        );

    for (final definition in definitions) {
      await _db
          .into(_db.localMetrics)
          .insert(
            LocalMetricsCompanion.insert(
              id: definition.id,
              trackerId: localId,
              unit: definition.unit,
              metricKey: Value(definition.key),
              kind: Value(definition.kind.name),
              dimensionKey: Value(definition.dimensionKey),
              revision: Value(definition.revision),
              label: Value(definition.label),
              precision: Value(definition.precision),
              minValue: Value(definition.minValue?.toCanonicalString()),
              maxValue: Value(definition.maxValue?.toCanonicalString()),
              isRequired: Value(definition.isRequired),
              sensitive: Value(definition.sensitive),
              categoryOptionsJson: Value(
                definition.categoryOptions == null
                    ? null
                    : jsonEncode(definition.categoryOptions),
              ),
              defaultAggregation: Value(definition.defaultAggregation.dbName),
              sortOrder: Value(definition.sortOrder),
            ),
          );
    }

    await _enqueue('tracker', 'upsert', trackerId, {
      'id': trackerId,
      'name': trimmedName,
      'privacy_class': draft.privacyClass.name,
      'template_id': ?draft.templateId,
      'template_revision': ?draft.templateRevision,
      'unit': definitions.first.unit,
      'metric_id': definitions.first.id,
      'metrics': [
        for (final definition in definitions)
          {
            'id': definition.id,
            'key': definition.key,
            'kind': definition.kind.name,
            'dimension_key': definition.dimensionKey,
            'revision': definition.revision,
            'label': definition.label,
            'unit': definition.unit,
            'precision': definition.precision,
            'required': definition.isRequired,
            'sensitive': definition.sensitive,
            'default_aggregation': definition.defaultAggregation.dbName,
          },
      ],
    });
  });

  @override
  Future<void> setTrackerArchived(Tracker tracker, bool archived) =>
      _write(() async {
        final definition = await _trackerDefinition(tracker.id);
        final archivedAt = archived ? DateTime.now().toUtc() : null;
        await (_db.update(
          _db.localTrackers,
        )..where((row) => row.id.equals(tracker.id))).write(
          LocalTrackersCompanion(
            archivedAtMicros: Value(archivedAt?.microsecondsSinceEpoch),
          ),
        );
        await _enqueue('tracker', 'upsert', definition.tracker.syncId, {
          'id': definition.tracker.syncId,
          'name': definition.tracker.name,
          'archived_at': archivedAt?.toIso8601String(),
        });
      });

  @override
  Future<void> addEntry(Tracker tracker, int hundredths, DateTime now) =>
      _write(() async {
        final definition = await _trackerDefinition(tracker.id);
        final primary = definition.metrics.first;
        final amount = localAmount(hundredths);
        final entryId = const Uuid().v4();
        final occurredUtc = now.toUtc();
        await _db
            .into(_db.localEntries)
            .insert(
              LocalEntriesCompanion.insert(
                id: entryId,
                trackerId: tracker.id,
                recordedAtMicros: occurredUtc.microsecondsSinceEpoch,
                trackerVersion: Value(definition.tracker.version),
                source: Value(EntrySource.manual.dbName),
              ),
            );
        await _db
            .into(_db.localEntryValues)
            .insert(
              LocalEntryValuesCompanion.insert(
                entryId: entryId,
                metricId: primary.id,
                trackerId: tracker.id,
                metricRevision: Value(primary.revision),
                kind: Value(primary.kind.name),
                amount: Value(amount),
              ),
            );
        await _enqueueEntry(
          entryId,
          definition.tracker,
          occurredUtc,
          EntrySource.manual,
          {primary.key: NumericMetricValue(ExactDecimal.tryParse(amount)!)},
          definition.metrics,
        );
      });

  @override
  Future<void> addTypedEntry(
    Tracker tracker,
    Map<String, TypedMetricValue> values,
    DateTime occurredAt, {
    String? note,
    EntrySource source = EntrySource.manual,
  }) => _write(() async {
    final definition = await _trackerDefinition(tracker.id);
    final error = validateEntryValues(definition.metrics, values);
    if (error != null) throw error;
    final trimmedNote = note?.trim();
    if (trimmedNote != null && trimmedNote.length > 1000) {
      throw const MetricTextTooLongFailure('Note exceeds 1000 characters.');
    }
    final normalizedNote = (trimmedNote == null || trimmedNote.isEmpty)
        ? null
        : trimmedNote;

    final entryId = const Uuid().v4();
    final occurredUtc = occurredAt.toUtc();
    await _db
        .into(_db.localEntries)
        .insert(
          LocalEntriesCompanion.insert(
            id: entryId,
            trackerId: tracker.id,
            recordedAtMicros: occurredUtc.microsecondsSinceEpoch,
            trackerVersion: Value(definition.tracker.version),
            source: Value(source.dbName),
            note: Value(normalizedNote),
          ),
        );

    await _insertTypedValues(entryId, tracker.id, definition.metrics, values);

    await _enqueueEntry(
      entryId,
      definition.tracker,
      occurredUtc,
      source,
      values,
      definition.metrics,
      note: normalizedNote,
    );
  });

  @override
  Future<void> updateEntry(
    TrackingEntry original,
    int hundredths,
  ) => _write(() async {
    final entry = await _existingEntry(original);
    final definition = await _trackerDefinition(entry.trackerId);
    final primary = definition.metrics.first;
    final amount = localAmount(hundredths);
    final editedUtc = DateTime.now().toUtc();
    await (_db.update(
      _db.localEntries,
    )..where((row) => row.id.equals(entry.id))).write(
      LocalEntriesCompanion(
        editedAtMicros: Value(editedUtc.microsecondsSinceEpoch),
      ),
    );
    await (_db.update(_db.localEntryValues)..where(
          (row) =>
              row.entryId.equals(entry.id) & row.metricId.equals(primary.id),
        ))
        .write(LocalEntryValuesCompanion(amount: Value(amount)));
    await _enqueueEntry(
      entry.id,
      definition.tracker,
      DateTime.fromMicrosecondsSinceEpoch(entry.recordedAtMicros, isUtc: true),
      EntrySource.tryParse(entry.source) ?? EntrySource.manual,
      {primary.key: NumericMetricValue(ExactDecimal.tryParse(amount)!)},
      definition.metrics,
      note: entry.note,
    );
  });

  @override
  Future<void> updateTypedEntry(
    TrackingEntry original,
    Map<String, TypedMetricValue> values, {
    DateTime? occurredAt,
    String? note,
  }) => _write(() async {
    final entry = await _existingEntry(original);
    final definition = await _trackerDefinition(entry.trackerId);
    final error = validateEntryValues(definition.metrics, values);
    if (error != null) throw error;

    final effectiveNote = note == null
        ? entry.note
        : (note.trim().isEmpty ? null : note.trim());
    if (effectiveNote != null && effectiveNote.length > 1000) {
      throw const MetricTextTooLongFailure('Note exceeds 1000 characters.');
    }

    final occurredUtc = (occurredAt ?? original.recordedAt).toUtc();
    final editedUtc = DateTime.now().toUtc();
    await (_db.update(
      _db.localEntries,
    )..where((row) => row.id.equals(entry.id))).write(
      LocalEntriesCompanion(
        recordedAtMicros: Value(occurredUtc.microsecondsSinceEpoch),
        note: Value(effectiveNote),
        editedAtMicros: Value(editedUtc.microsecondsSinceEpoch),
      ),
    );

    await (_db.delete(
      _db.localEntryValues,
    )..where((row) => row.entryId.equals(entry.id))).go();
    await _insertTypedValues(
      entry.id,
      entry.trackerId,
      definition.metrics,
      values,
    );

    await _enqueueEntry(
      entry.id,
      definition.tracker,
      occurredUtc,
      EntrySource.tryParse(entry.source) ?? EntrySource.manual,
      values,
      definition.metrics,
      note: effectiveNote,
    );
  });

  @override
  Future<void> deleteEntry(TrackingEntry original) => _write(() async {
    final entry = await _existingEntry(original);
    await (_db.delete(
      _db.localEntries,
    )..where((row) => row.id.equals(entry.id))).go();
    await _enqueue('entry', 'delete', entry.id, {'id': entry.id});
  });

  @override
  Future<void> setDailyGoal(Tracker tracker, int? targetHundredths) =>
      _write(() async {
        final definition = await _trackerDefinition(tracker.id);
        final primary = definition.metrics.first;
        final goalId = const Uuid().v5(definition.tracker.syncId, 'daily-goal');
        if (targetHundredths == null) {
          final deleted = await (_db.delete(
            _db.localGoals,
          )..where((row) => row.trackerId.equals(tracker.id))).go();
          if (deleted != 0) {
            await _enqueue('goal', 'delete', goalId, {'id': goalId});
          }
          return;
        }
        final target = localAmount(targetHundredths);
        await _db
            .into(_db.localGoals)
            .insertOnConflictUpdate(
              LocalGoalsCompanion.insert(
                trackerId: Value(tracker.id),
                id: goalId,
                target: target,
              ),
            );
        await _enqueue('goal', 'upsert', goalId, {
          'id': goalId,
          'tracker_id': definition.tracker.syncId,
          'metric_id': primary.id,
          'target': target,
        });
      });

  @override
  Future<void> startTimer(
    Tracker tracker,
    String metricKey,
    DateTime nowUtc, {
    int? monotonicMs,
  }) => _write(() async {
    final existing = await _draftForTracker(tracker.id);
    if (existing != null) {
      throw StateError(
        'A timer draft already exists for tracker ${tracker.id}.',
      );
    }
    final definition = await _trackerDefinition(tracker.id);
    final metric = definition.metrics
        .where((m) => m.key == metricKey && m.kind == MetricKind.duration)
        .firstOrNull;
    if (metric == null) {
      throw InvalidMetricKeyFailure(
        'No duration metric found for key "$metricKey".',
        metricKey: metricKey,
      );
    }
    final draftId = const Uuid().v4();
    final utcNow = nowUtc.toUtc();
    await _db
        .into(_db.localTimerDrafts)
        .insert(
          LocalTimerDraftsCompanion.insert(
            id: draftId,
            trackerId: tracker.id,
            metricKey: metricKey,
            activeStartedAtMicros: Value(utcNow.microsecondsSinceEpoch),
            segmentsJson: const Value('[]'),
            updatedAtMicros: utcNow.microsecondsSinceEpoch,
          ),
        );
    if (monotonicMs != null) {
      _monotonicAnchors[draftId] = monotonicMs;
    } else {
      _monotonicAnchors.remove(draftId);
    }
  });

  @override
  Future<void> pauseTimer(
    Tracker tracker,
    DateTime nowUtc, {
    int? monotonicMs,
  }) => _write(() async {
    final row = await _draftForTracker(tracker.id);
    if (row == null || row.activeStartedAtMicros == null) {
      throw StateError('No running timer for tracker ${tracker.id}.');
    }
    final segments = _decodeSegments(row.segmentsJson);
    if (segments.length >= maxTimerSegments) {
      throw const TimerSegmentValidationFailure(
        'Maximum timer segment count reached.',
      );
    }
    final segment = _closeActiveSegment(
      ordinal: segments.length,
      startedAtUtc: DateTime.fromMicrosecondsSinceEpoch(
        row.activeStartedAtMicros!,
        isUtc: true,
      ),
      nowUtc: nowUtc.toUtc(),
      monotonicStartMs: _monotonicAnchors[row.id],
      currentMonotonicMs: monotonicMs,
    );
    final updatedSegments = [...segments, segment];
    await (_db.update(
      _db.localTimerDrafts,
    )..where((item) => item.id.equals(row.id))).write(
      LocalTimerDraftsCompanion(
        activeStartedAtMicros: const Value(null),
        segmentsJson: Value(
          jsonEncode([for (final s in updatedSegments) s.toJson()]),
        ),
        updatedAtMicros: Value(nowUtc.toUtc().microsecondsSinceEpoch),
      ),
    );
    _monotonicAnchors.remove(row.id);
  });

  @override
  Future<void> resumeTimer(
    Tracker tracker,
    DateTime nowUtc, {
    int? monotonicMs,
  }) => _write(() async {
    final row = await _draftForTracker(tracker.id);
    if (row == null || row.activeStartedAtMicros != null) {
      throw StateError('No paused timer for tracker ${tracker.id}.');
    }
    final segments = _decodeSegments(row.segmentsJson);
    if (segments.length >= maxTimerSegments) {
      throw const TimerSegmentValidationFailure(
        'Maximum timer segment count reached.',
      );
    }
    final utcNow = nowUtc.toUtc();
    await (_db.update(
      _db.localTimerDrafts,
    )..where((item) => item.id.equals(row.id))).write(
      LocalTimerDraftsCompanion(
        activeStartedAtMicros: Value(utcNow.microsecondsSinceEpoch),
        updatedAtMicros: Value(utcNow.microsecondsSinceEpoch),
      ),
    );
    if (monotonicMs != null) {
      _monotonicAnchors[row.id] = monotonicMs;
    } else {
      _monotonicAnchors.remove(row.id);
    }
  });

  @override
  Future<void> discardTimer(Tracker tracker) => _write(() async {
    final row = await _draftForTracker(tracker.id);
    if (row == null) return;
    await (_db.delete(
      _db.localTimerDrafts,
    )..where((item) => item.id.equals(row.id))).go();
    _monotonicAnchors.remove(row.id);
  });

  @override
  Future<void> completeTimer(
    Tracker tracker,
    DateTime nowUtc, {
    int? monotonicMs,
    ExactDecimal? manualOverrideSeconds,
    Map<String, TypedMetricValue> extraValues = const {},
    String? note,
  }) => _write(() async {
    final row = await _draftForTracker(tracker.id);
    if (row == null) {
      throw StateError('No timer draft found for tracker ${tracker.id}.');
    }
    final definition = await _trackerDefinition(tracker.id);
    final durationMetric = definition.metrics
        .where((m) => m.key == row.metricKey)
        .firstOrNull;
    if (durationMetric == null) {
      throw InvalidMetricKeyFailure(
        'Duration metric "${row.metricKey}" not found.',
        metricKey: row.metricKey,
      );
    }

    final segments = _decodeSegments(row.segmentsJson);
    final utcNow = nowUtc.toUtc();
    if (row.activeStartedAtMicros != null) {
      if (segments.length >= maxTimerSegments) {
        throw const TimerSegmentValidationFailure(
          'Maximum timer segment count reached.',
        );
      }
      segments.add(
        _closeActiveSegment(
          ordinal: segments.length,
          startedAtUtc: DateTime.fromMicrosecondsSinceEpoch(
            row.activeStartedAtMicros!,
            isUtc: true,
          ),
          nowUtc: utcNow,
          monotonicStartMs: _monotonicAnchors[row.id],
          currentMonotonicMs: monotonicMs,
        ),
      );
    }

    final trimmedNote = note?.trim();
    if (trimmedNote != null && trimmedNote.length > 1000) {
      throw const MetricTextTooLongFailure('Note exceeds 1000 characters.');
    }
    final normalizedNote = (trimmedNote == null || trimmedNote.isEmpty)
        ? null
        : trimmedNote;

    final entryId = const Uuid().v4();
    final recordedAtUtc = segments.isNotEmpty
        ? segments.first.startedAtUtc
        : utcNow;

    if (manualOverrideSeconds != null) {
      final allValues = <String, TypedMetricValue>{
        ...extraValues,
        durationMetric.key: NumericMetricValue(manualOverrideSeconds),
      };
      final valueError = validateEntryValues(definition.metrics, allValues);
      if (valueError != null) throw valueError;

      await _db
          .into(_db.localEntries)
          .insert(
            LocalEntriesCompanion.insert(
              id: entryId,
              trackerId: tracker.id,
              recordedAtMicros: recordedAtUtc.microsecondsSinceEpoch,
              trackerVersion: Value(definition.tracker.version),
              source: Value(EntrySource.manual.dbName),
              note: Value(normalizedNote),
            ),
          );
      await _insertTypedValues(
        entryId,
        tracker.id,
        definition.metrics,
        allValues,
      );
      await (_db.delete(
        _db.localTimerDrafts,
      )..where((item) => item.id.equals(row.id))).go();
      _monotonicAnchors.remove(row.id);
      await _enqueueEntry(
        entryId,
        definition.tracker,
        recordedAtUtc,
        EntrySource.manual,
        allValues,
        definition.metrics,
        note: normalizedNote,
      );
      return;
    }

    final segmentError = validateTimerSegments(segments);
    if (segmentError != null) throw segmentError;
    for (final segment in segments) {
      if (!segment.isConsistent) {
        throw const TimerClockDriftFailure(
          'Timer segments failed clock consistency verification.',
        );
      }
    }

    final totalMs = segments.fold<int>(0, (sum, s) => sum + s.elapsedMs);
    final durationDecimal = timerSecondsDecimal(
      totalMs,
      precision: durationMetric.precision,
    );
    final allValues = <String, TypedMetricValue>{
      ...extraValues,
      durationMetric.key: NumericMetricValue(durationDecimal),
    };
    final valueError = validateEntryValues(definition.metrics, allValues);
    if (valueError != null) throw valueError;

    await _db
        .into(_db.localEntries)
        .insert(
          LocalEntriesCompanion.insert(
            id: entryId,
            trackerId: tracker.id,
            recordedAtMicros: recordedAtUtc.microsecondsSinceEpoch,
            trackerVersion: Value(definition.tracker.version),
            source: Value(EntrySource.timer.dbName),
            note: Value(normalizedNote),
          ),
        );
    await _insertTypedValues(
      entryId,
      tracker.id,
      definition.metrics,
      allValues,
    );
    for (final segment in segments) {
      await _db
          .into(_db.localTimerSegments)
          .insert(
            LocalTimerSegmentsCompanion.insert(
              entryId: entryId,
              trackerId: tracker.id,
              ordinal: segment.ordinal,
              startedAtMicros: segment.startedAtUtc.microsecondsSinceEpoch,
              endedAtMicros: segment.endedAtUtc.microsecondsSinceEpoch,
              elapsedMs: segment.elapsedMs,
            ),
          );
    }
    await (_db.delete(
      _db.localTimerDrafts,
    )..where((item) => item.id.equals(row.id))).go();
    _monotonicAnchors.remove(row.id);

    await _enqueueEntry(
      entryId,
      definition.tracker,
      recordedAtUtc,
      EntrySource.timer,
      allValues,
      definition.metrics,
      note: normalizedNote,
      timerSegments: segments,
    );
  });

  Future<LocalTimerDraftRow?> _draftForTracker(int trackerId) => (_db.select(
    _db.localTimerDrafts,
  )..where((row) => row.trackerId.equals(trackerId))).getSingleOrNull();

  List<TimerSegment> _decodeSegments(String rawJson) {
    final decoded = jsonDecode(rawJson) as List<dynamic>;
    return [
      for (final item in decoded)
        TimerSegment.fromJson(item as Map<String, dynamic>),
    ];
  }

  TimerSegment _closeActiveSegment({
    required int ordinal,
    required DateTime startedAtUtc,
    required DateTime nowUtc,
    required int? monotonicStartMs,
    required int? currentMonotonicMs,
  }) {
    final wallMs = nowUtc.difference(startedAtUtc).inMilliseconds;
    int elapsedMs;
    if (monotonicStartMs != null && currentMonotonicMs != null) {
      final monoMs = currentMonotonicMs - monotonicStartMs;
      elapsedMs = monoMs > 0 ? monoMs : (wallMs < 1 ? 1 : wallMs);
    } else {
      elapsedMs = wallMs < 1 ? 1 : wallMs;
    }
    return TimerSegment(
      ordinal: ordinal,
      startedAtUtc: startedAtUtc,
      endedAtUtc: nowUtc,
      elapsedMs: elapsedMs,
    );
  }

  Future<void> _insertTypedValues(
    String entryId,
    int trackerId,
    List<MetricDefinition> metrics,
    Map<String, TypedMetricValue> values,
  ) async {
    final byKey = {for (final m in metrics) m.key: m};
    for (final item in values.entries) {
      final metric = byKey[item.key]!;
      final companion = switch (item.value) {
        NumericMetricValue(:final value) => LocalEntryValuesCompanion.insert(
          entryId: entryId,
          metricId: metric.id,
          trackerId: trackerId,
          metricRevision: Value(metric.revision),
          kind: Value(metric.kind.name),
          amount: Value(value.toCanonicalString()),
        ),
        BooleanMetricValue(:final value) => LocalEntryValuesCompanion.insert(
          entryId: entryId,
          metricId: metric.id,
          trackerId: trackerId,
          metricRevision: Value(metric.revision),
          kind: Value(metric.kind.name),
          boolValue: Value(value),
        ),
        CategoryMetricValue(:final optionKey) =>
          LocalEntryValuesCompanion.insert(
            entryId: entryId,
            metricId: metric.id,
            trackerId: trackerId,
            metricRevision: Value(metric.revision),
            kind: Value(metric.kind.name),
            textValue: Value(optionKey),
          ),
        TextMetricValue(:final value) => LocalEntryValuesCompanion.insert(
          entryId: entryId,
          metricId: metric.id,
          trackerId: trackerId,
          metricRevision: Value(metric.revision),
          kind: Value(metric.kind.name),
          textValue: Value(value),
        ),
        DateTimeMetricValue(:final utcValue) =>
          LocalEntryValuesCompanion.insert(
            entryId: entryId,
            metricId: metric.id,
            trackerId: trackerId,
            metricRevision: Value(metric.revision),
            kind: Value(metric.kind.name),
            dateTimeMicros: Value(utcValue.microsecondsSinceEpoch),
          ),
      };
      await _db.into(_db.localEntryValues).insert(companion);
    }
  }

  Future<LocalEntryRow> _existingEntry(TrackingEntry entry) async {
    final id = entry.id;
    if (id == null) throw EntryNotFound();
    final row =
        await (_db.select(_db.localEntries)..where(
              (row) =>
                  row.id.equals(id) & row.trackerId.equals(entry.trackerId),
            ))
            .getSingleOrNull();
    return row ?? (throw EntryNotFound());
  }

  Future<({LocalTrackerRow tracker, List<MetricDefinition> metrics})>
  _trackerDefinition(int id) async {
    final tracker = await (_db.select(
      _db.localTrackers,
    )..where((row) => row.id.equals(id))).getSingle();
    final metricRows =
        await (_db.select(_db.localMetrics)
              ..where((row) => row.trackerId.equals(id))
              ..orderBy([(row) => OrderingTerm.asc(row.sortOrder)]))
            .get();
    return (
      tracker: tracker,
      metrics: [for (final row in metricRows) _toMetricDefinition(row)],
    );
  }

  MetricDefinition _toMetricDefinition(LocalMetricRow row) {
    final kind = MetricKind.tryParse(row.kind) ?? MetricKind.number;
    final options = row.categoryOptionsJson == null
        ? null
        : (jsonDecode(row.categoryOptionsJson!) as List<dynamic>)
              .cast<String>();
    return MetricDefinition(
      id: row.id,
      key: row.metricKey,
      kind: kind,
      dimensionKey: row.dimensionKey,
      revision: row.revision,
      label: row.label.isEmpty ? row.unit : row.label,
      unit: row.unit,
      precision: row.precision,
      minValue: row.minValue == null
          ? null
          : ExactDecimal.tryParse(row.minValue!, maxScale: 9),
      maxValue: row.maxValue == null
          ? null
          : ExactDecimal.tryParse(row.maxValue!, maxScale: 9),
      isRequired: row.isRequired,
      sensitive: row.sensitive,
      categoryOptions: options,
      defaultAggregation:
          MetricAggregation.tryParse(row.defaultAggregation) ??
          defaultAggregationForKind(kind),
      sortOrder: row.sortOrder,
    );
  }

  Future<void> _enqueueEntry(
    String id,
    LocalTrackerRow tracker,
    DateTime recordedAt,
    EntrySource source,
    Map<String, TypedMetricValue> values,
    List<MetricDefinition> metrics, {
    String? note,
    List<TimerSegment> timerSegments = const [],
  }) {
    final byKey = {for (final m in metrics) m.key: m};
    final primary = metrics.first;
    final primaryValue = values[primary.key];
    return _enqueue('entry', 'upsert', id, {
      'id': id,
      'tracker_id': tracker.syncId,
      'metric_id': primary.id,
      'occurred_at': recordedAt.toUtc().toIso8601String(),
      'source': source.dbName,
      'note': ?note,
      if (primaryValue is NumericMetricValue)
        'value': primaryValue.value.toCanonicalString(),
      if (timerSegments.isNotEmpty)
        'timer_segments': [
          for (final segment in timerSegments) segment.toJson(),
        ],
      'values': [
        for (final item in values.entries)
          {
            'metric_id': byKey[item.key]!.id,
            'metric_revision': byKey[item.key]!.revision,
            'kind': byKey[item.key]!.kind.name,
            ...switch (item.value) {
              NumericMetricValue(:final value) => {
                'value_num': value.toCanonicalString(),
              },
              BooleanMetricValue(:final value) => {'value_bool': value},
              CategoryMetricValue(:final optionKey) => {
                'value_text': optionKey,
              },
              TextMetricValue(:final value) => {'value_text': value},
              DateTimeMetricValue(:final utcValue) => {
                'value_at': utcValue.toUtc().toIso8601String(),
              },
            },
          },
      ],
    });
  }

  Future<void> _enqueue(
    String type,
    String operation,
    String id,
    Map<String, Object?> payload,
  ) => _db
      .into(_db.pendingTrackingChanges)
      .insert(
        PendingTrackingChangesCompanion.insert(
          mutationId: const Uuid().v4(),
          entityType: type,
          operation: operation,
          entityId: id,
          payload: jsonEncode(payload),
        ),
      );

  Future<TrackingView> _load() async {
    final trackerRows = await (_db.select(
      _db.localTrackers,
    )..orderBy([(row) => OrderingTerm.asc(row.id)])).get();
    final metricRows =
        await (_db.select(_db.localMetrics)..orderBy([
              (row) => OrderingTerm.asc(row.trackerId),
              (row) => OrderingTerm.asc(row.sortOrder),
            ]))
            .get();
    final entryRows =
        await (_db.select(_db.localEntries)..orderBy([
              (row) => OrderingTerm.desc(row.recordedAtMicros),
              (row) => OrderingTerm.desc(row.sequence),
            ]))
            .get();
    final valueRows = await _db.select(_db.localEntryValues).get();
    final goals = await _db.select(_db.localGoals).get();
    final draftRows = await _db.select(_db.localTimerDrafts).get();
    final segmentRows =
        await (_db.select(_db.localTimerSegments)..orderBy([
              (row) => OrderingTerm.asc(row.entryId),
              (row) => OrderingTerm.asc(row.ordinal),
            ]))
            .get();

    final metricsByTracker = <int, List<MetricDefinition>>{};
    final metricsById = <String, MetricDefinition>{};
    for (final row in metricRows) {
      final def = _toMetricDefinition(row);
      metricsByTracker.putIfAbsent(row.trackerId, () => []).add(def);
      metricsById[row.id] = def;
    }

    final valuesByEntry = <String, Map<String, TypedMetricValue>>{};
    for (final row in valueRows) {
      final metric = metricsById[row.metricId];
      if (metric == null) continue;
      final typed = _toTypedValue(row, metric);
      if (typed == null) continue;
      valuesByEntry.putIfAbsent(row.entryId, () => {})[metric.key] = typed;
    }

    final segmentsByEntry = <String, List<TimerSegment>>{};
    for (final row in segmentRows) {
      segmentsByEntry
          .putIfAbsent(row.entryId, () => [])
          .add(
            TimerSegment(
              ordinal: row.ordinal,
              startedAtUtc: DateTime.fromMicrosecondsSinceEpoch(
                row.startedAtMicros,
                isUtc: true,
              ),
              endedAtUtc: DateTime.fromMicrosecondsSinceEpoch(
                row.endedAtMicros,
                isUtc: true,
              ),
              elapsedMs: row.elapsedMs,
            ),
          );
    }

    final trackers = [
      for (final row in trackerRows)
        _toTracker(row, metricsByTracker[row.id] ?? const []),
    ];
    final trackerById = {for (final tracker in trackers) tracker.id: tracker};

    return (
      trackers: trackers,
      entries: [
        for (final row in entryRows)
          _toEntry(
            row,
            trackerById[row.trackerId],
            valuesByEntry[row.id] ?? const {},
            segmentsByEntry[row.id] ?? const [],
          ),
      ],
      goals: {
        for (final goal in goals)
          goal.trackerId: DailyGoal(parseHundredths(goal.target)!),
      },
      timerDrafts: {
        for (final row in draftRows)
          row.trackerId: TimerDraft(
            id: row.id,
            trackerId: row.trackerId,
            metricKey: row.metricKey,
            activeStartedAtUtc: row.activeStartedAtMicros == null
                ? null
                : DateTime.fromMicrosecondsSinceEpoch(
                    row.activeStartedAtMicros!,
                    isUtc: true,
                  ),
            activeMonotonicStartMs: _monotonicAnchors[row.id],
            completedSegments: _decodeSegments(row.segmentsJson),
            updatedAtUtc: DateTime.fromMicrosecondsSinceEpoch(
              row.updatedAtMicros,
              isUtc: true,
            ),
          ),
      },
    );
  }

  Tracker _toTracker(LocalTrackerRow row, List<MetricDefinition> metrics) =>
      Tracker(
        id: row.id,
        name: row.name,
        unit: metrics.isEmpty ? '' : metrics.first.unit,
        metrics: List.unmodifiable(metrics),
        privacyClass:
            TrackerPrivacyClass.tryParse(row.privacyClass) ??
            TrackerPrivacyClass.normal,
        archivedAt: row.archivedAtMicros == null
            ? null
            : DateTime.fromMicrosecondsSinceEpoch(
                row.archivedAtMicros!,
                isUtc: true,
              ),
        templateId: row.templateId,
        templateRevision: row.templateRevision,
      );

  TrackingEntry _toEntry(
    LocalEntryRow row,
    Tracker? tracker,
    Map<String, TypedMetricValue> values,
    List<TimerSegment> timerSegments,
  ) {
    var hundredths = 0;
    if (tracker != null && tracker.metrics.isNotEmpty) {
      final primaryValue = values[tracker.metrics.first.key];
      if (primaryValue is NumericMetricValue) {
        hundredths = primaryValue.value.toHundredthsOrNull() ?? 0;
      }
    }
    return TrackingEntry(
      row.trackerId,
      hundredths,
      DateTime.fromMicrosecondsSinceEpoch(row.recordedAtMicros, isUtc: true),
      id: row.id,
      values: Map.unmodifiable(values),
      source: EntrySource.tryParse(row.source) ?? EntrySource.manual,
      note: row.note,
      editedAt: row.editedAtMicros == null
          ? null
          : DateTime.fromMicrosecondsSinceEpoch(
              row.editedAtMicros!,
              isUtc: true,
            ),
      timerSegments: List.unmodifiable(timerSegments),
    );
  }

  TypedMetricValue? _toTypedValue(
    LocalEntryValueRow row,
    MetricDefinition metric,
  ) {
    final kind = MetricKind.tryParse(row.kind) ?? metric.kind;
    return switch (kind) {
      MetricKind.number ||
      MetricKind.counter ||
      MetricKind.duration ||
      MetricKind.distance ||
      MetricKind.mass ||
      MetricKind.energy =>
        row.amount == null
            ? null
            : NumericMetricValue(
                ExactDecimal.tryParse(row.amount!, maxScale: 9)!,
              ),
      MetricKind.boolean =>
        row.boolValue == null ? null : BooleanMetricValue(row.boolValue!),
      MetricKind.category =>
        row.textValue == null ? null : CategoryMetricValue(row.textValue!),
      MetricKind.text =>
        row.textValue == null ? null : TextMetricValue(row.textValue!),
      MetricKind.datetime =>
        row.dateTimeMicros == null
            ? null
            : DateTimeMetricValue(
                DateTime.fromMicrosecondsSinceEpoch(
                  row.dateTimeMicros!,
                  isUtc: true,
                ),
              ),
    };
  }

  Future<void> _write(Future<void> Function() command) {
    if (_closing != null) {
      return Future.error(StateError('Tracking database is closed.'));
    }
    final result = _writes.then((_) async {
      try {
        _view = await _db.transaction(() async {
          await command();
          return _load();
        });
      } on EntryNotFound {
        _view = await _db.transaction(_load);
        notifyListeners();
        rethrow;
      }
      notifyListeners();
    });
    _writes = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<void> close() => _closing ??= _writes.then((_) async {
    dispose();
    await _db.close();
  });
}
