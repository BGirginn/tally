import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'features/tracking/domain/metric_catalog.dart';
import 'features/tracking/domain/timer_engine.dart';
import 'features/tracking/domain/tracking_models.dart';
import 'features/tracking/tracking_repository.dart';
import 'goal.dart';
import 'tracking_lock.dart'
    if (dart.library.js_interop) 'tracking_lock_web.dart';

export 'features/tracking/domain/tracking_models.dart';

final _entryRandom = Random.secure();

typedef _Snapshot = ({
  List<Tracker> trackers,
  List<TrackingEntry> entries,
  Map<int, DailyGoal> goals,
  Map<int, TimerDraft> timerDrafts,
});

class TrackingStore extends ChangeNotifier implements TrackingRepository {
  TrackingStore(this._preferences) {
    _snapshot = _readSnapshot();
  }

  static const _key = 'tally_tracking_v1';
  static Future<void>? _pendingWrite;
  final SharedPreferences _preferences;
  final Map<String, int> _monotonicAnchors = {};
  late _Snapshot _snapshot;

  _Snapshot _readSnapshot() {
    final raw = _preferences.getString(_key);
    if (raw == null) {
      return (trackers: [], entries: [], goals: {}, timerDrafts: {});
    }

    final data = jsonDecode(raw) as Map<String, dynamic>;
    final savedGoals = data['dailyGoals'] as Map<String, dynamic>? ?? {};
    final savedDrafts = data['timerDrafts'] as Map<String, dynamic>? ?? {};
    return (
      trackers: [
        for (final item in data['trackers'] as List<dynamic>)
          Tracker.fromJson(item as Map<String, dynamic>),
      ],
      entries: [
        for (final (index, item) in (data['entries'] as List<dynamic>).indexed)
          TrackingEntry.fromJson(
            item as Map<String, dynamic>,
            legacyId: 'legacy-$index',
          ),
      ],
      goals: savedGoals.map(
        (id, target) => MapEntry(int.parse(id), DailyGoal(target as int)),
      ),
      timerDrafts: savedDrafts.map(
        (id, draftJson) => MapEntry(
          int.parse(id),
          _draftFromJson(draftJson as Map<String, dynamic>, _monotonicAnchors),
        ),
      ),
    );
  }

  @override
  List<Tracker> get trackers => List.unmodifiable(_snapshot.trackers);
  @override
  Iterable<TrackingEntry> get newestEntries {
    final ordered = _snapshot.entries.indexed.toList()
      ..sort((a, b) {
        final byDate = b.$2.recordedAt.compareTo(a.$2.recordedAt);
        return byDate == 0 ? b.$1.compareTo(a.$1) : byDate;
      });
    return ordered.map((entry) => entry.$2);
  }

  @override
  DailyGoal? dailyGoalFor(Tracker tracker) => _snapshot.goals[tracker.id];

  @override
  BigInt dailyTotalFor(Tracker tracker, DateTime now) {
    return dailyTotalForEntries(_snapshot.entries, tracker.id, now);
  }

  @override
  TimerDraft? timerDraftFor(Tracker tracker) =>
      _snapshot.timerDrafts[tracker.id];

  @override
  Future<void> addTracker(String name, String unit) => _update((data) {
    final id = data.trackers.isEmpty ? 1 : data.trackers.last.id + 1;
    return (
      trackers: [
        ...data.trackers,
        Tracker(id: id, name: name, unit: unit),
      ],
      entries: data.entries,
      goals: data.goals,
      timerDrafts: data.timerDrafts,
    );
  });

  @override
  Future<void> addRichTracker(TrackerDraft draft) => _update((data) {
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
    final id = data.trackers.isEmpty ? 1 : data.trackers.last.id + 1;
    final seenKeys = <String>{};
    final definitions = <MetricDefinition>[];
    for (final (index, metricDraft) in draft.metrics.indexed) {
      if (!seenKeys.add(metricDraft.key)) {
        throw InvalidMetricKeyFailure(
          'Duplicate metric key "${metricDraft.key}".',
          metricKey: metricDraft.key,
        );
      }
      final definition = metricDraft.toDefinition(
        id: 'web-$id-${metricDraft.key}',
        sortOrder: index,
      );
      final error = definition.validateDefinition();
      if (error != null) throw error;
      definitions.add(definition);
    }
    return (
      trackers: [
        ...data.trackers,
        Tracker(
          id: id,
          name: trimmedName,
          unit: definitions.first.unit,
          metrics: List.unmodifiable(definitions),
          privacyClass: draft.privacyClass,
          templateId: draft.templateId,
          templateRevision: draft.templateRevision,
        ),
      ],
      entries: data.entries,
      goals: data.goals,
      timerDrafts: data.timerDrafts,
    );
  });

  @override
  Future<void> setTrackerArchived(Tracker tracker, bool archived) =>
      _update((data) {
        final index = data.trackers.indexWhere((t) => t.id == tracker.id);
        if (index == -1) return null;
        final current = data.trackers[index];
        final trackers = [...data.trackers];
        trackers[index] = Tracker(
          id: current.id,
          name: current.name,
          unit: current.unit,
          metrics: current.metrics,
          privacyClass: current.privacyClass,
          archivedAt: archived ? DateTime.now().toUtc() : null,
          templateId: current.templateId,
          templateRevision: current.templateRevision,
        );
        return (
          trackers: trackers,
          entries: data.entries,
          goals: data.goals,
          timerDrafts: data.timerDrafts,
        );
      });

  @override
  Future<void> addEntry(Tracker tracker, int hundredths, DateTime now) =>
      _update(
        (data) => (
          trackers: data.trackers,
          entries: [
            ...data.entries,
            TrackingEntry(
              tracker.id,
              hundredths,
              now.toUtc(),
              id: base64UrlEncode(
                List.generate(16, (_) => _entryRandom.nextInt(256)),
              ),
            ),
          ],
          goals: data.goals,
          timerDrafts: data.timerDrafts,
        ),
      );

  @override
  Future<void> addTypedEntry(
    Tracker tracker,
    Map<String, TypedMetricValue> values,
    DateTime occurredAt, {
    String? note,
    EntrySource source = EntrySource.manual,
  }) => _update((data) {
    final current = data.trackers.firstWhere((t) => t.id == tracker.id);
    final metrics = current.metrics.isEmpty
        ? [current.primaryMetric]
        : current.metrics;
    final error = validateEntryValues(metrics, values);
    if (error != null) throw error;
    final primaryValue = values[current.primaryMetric.key];
    final hundredths = primaryValue is NumericMetricValue
        ? (primaryValue.value.toHundredthsOrNull() ?? 0)
        : 0;
    final trimmedNote = note?.trim();
    final normalizedNote = (trimmedNote == null || trimmedNote.isEmpty)
        ? null
        : trimmedNote;
    return (
      trackers: data.trackers,
      entries: [
        ...data.entries,
        TrackingEntry(
          current.id,
          hundredths,
          occurredAt.toUtc(),
          id: base64UrlEncode(
            List.generate(16, (_) => _entryRandom.nextInt(256)),
          ),
          values: Map.unmodifiable(values),
          source: source,
          note: normalizedNote,
        ),
      ],
      goals: data.goals,
      timerDrafts: data.timerDrafts,
    );
  });

  @override
  Future<void> updateEntry(TrackingEntry original, int hundredths) =>
      _changeEntry(
        original,
        (entry) => TrackingEntry(
          entry.trackerId,
          hundredths,
          entry.recordedAt,
          id: entry.id,
        ),
      );

  @override
  Future<void> updateTypedEntry(
    TrackingEntry original,
    Map<String, TypedMetricValue> values, {
    DateTime? occurredAt,
    String? note,
  }) => _update((data) {
    final index = data.entries.indexWhere(
      (entry) =>
          entry.id == original.id && entry.trackerId == original.trackerId,
    );
    if (index == -1) return null;
    final tracker = data.trackers.firstWhere((t) => t.id == original.trackerId);
    final metrics = tracker.metrics.isEmpty
        ? [tracker.primaryMetric]
        : tracker.metrics;
    final error = validateEntryValues(metrics, values);
    if (error != null) throw error;

    final current = data.entries[index];
    final primaryValue = values[tracker.primaryMetric.key];
    final hundredths = primaryValue is NumericMetricValue
        ? (primaryValue.value.toHundredthsOrNull() ?? 0)
        : 0;
    final effectiveNote = note == null
        ? current.note
        : (note.trim().isEmpty ? null : note.trim());

    final entries = [...data.entries];
    entries[index] = TrackingEntry(
      current.trackerId,
      hundredths,
      (occurredAt ?? current.recordedAt).toUtc(),
      id: current.id,
      values: Map.unmodifiable(values),
      source: current.source,
      note: effectiveNote,
      editedAt: DateTime.now().toUtc(),
      timerSegments: current.timerSegments,
    );
    return (
      trackers: data.trackers,
      entries: entries,
      goals: data.goals,
      timerDrafts: data.timerDrafts,
    );
  });

  @override
  Future<void> deleteEntry(TrackingEntry original) =>
      _changeEntry(original, (_) => null);

  Future<void> _changeEntry(
    TrackingEntry original,
    TrackingEntry? Function(TrackingEntry) change,
  ) => _update((data) {
    final index = data.entries.indexWhere(
      (entry) =>
          entry.id == original.id && entry.trackerId == original.trackerId,
    );
    if (index == -1) return null;

    final entries = [...data.entries];
    final replacement = change(entries[index]);
    if (replacement == null) {
      entries.removeAt(index);
    } else {
      entries[index] = replacement;
    }
    return (
      trackers: data.trackers,
      entries: entries,
      goals: data.goals,
      timerDrafts: data.timerDrafts,
    );
  });

  @override
  Future<void> setDailyGoal(Tracker tracker, int? targetHundredths) =>
      _update((data) {
        final goals = {...data.goals};
        if (targetHundredths == null) {
          goals.remove(tracker.id);
        } else {
          RangeError.checkValueInInterval(
            targetHundredths,
            1,
            maxStoredHundredths,
            'targetHundredths',
          );
          goals[tracker.id] = DailyGoal(targetHundredths);
        }
        return (
          trackers: data.trackers,
          entries: data.entries,
          goals: goals,
          timerDrafts: data.timerDrafts,
        );
      });

  @override
  Future<void> startTimer(
    Tracker tracker,
    String metricKey,
    DateTime nowUtc, {
    int? monotonicMs,
  }) => _update((data) {
    if (data.timerDrafts.containsKey(tracker.id)) {
      throw StateError(
        'A timer draft already exists for tracker ${tracker.id}.',
      );
    }
    final draftId = base64UrlEncode(
      List.generate(12, (_) => _entryRandom.nextInt(256)),
    );
    if (monotonicMs != null) {
      _monotonicAnchors[draftId] = monotonicMs;
    }
    final utcNow = nowUtc.toUtc();
    return (
      trackers: data.trackers,
      entries: data.entries,
      goals: data.goals,
      timerDrafts: {
        ...data.timerDrafts,
        tracker.id: TimerDraft(
          id: draftId,
          trackerId: tracker.id,
          metricKey: metricKey,
          activeStartedAtUtc: utcNow,
          activeMonotonicStartMs: monotonicMs,
          updatedAtUtc: utcNow,
        ),
      },
    );
  });

  @override
  Future<void> pauseTimer(
    Tracker tracker,
    DateTime nowUtc, {
    int? monotonicMs,
  }) => _update((data) {
    final draft = data.timerDrafts[tracker.id];
    if (draft == null || !draft.isRunning) {
      throw StateError('No running timer for tracker ${tracker.id}.');
    }
    final utcNow = nowUtc.toUtc();
    final elapsedMs = draft.activeElapsedMs(
      nowUtc: utcNow,
      currentMonotonicMs: monotonicMs,
    );
    final segment = TimerSegment(
      ordinal: draft.completedSegments.length,
      startedAtUtc: draft.activeStartedAtUtc!,
      endedAtUtc: utcNow,
      elapsedMs: elapsedMs < 1 ? 1 : elapsedMs,
    );
    _monotonicAnchors.remove(draft.id);
    return (
      trackers: data.trackers,
      entries: data.entries,
      goals: data.goals,
      timerDrafts: {
        ...data.timerDrafts,
        tracker.id: TimerDraft(
          id: draft.id,
          trackerId: draft.trackerId,
          metricKey: draft.metricKey,
          completedSegments: [...draft.completedSegments, segment],
          updatedAtUtc: utcNow,
        ),
      },
    );
  });

  @override
  Future<void> resumeTimer(
    Tracker tracker,
    DateTime nowUtc, {
    int? monotonicMs,
  }) => _update((data) {
    final draft = data.timerDrafts[tracker.id];
    if (draft == null || draft.isRunning) {
      throw StateError('No paused timer for tracker ${tracker.id}.');
    }
    final utcNow = nowUtc.toUtc();
    if (monotonicMs != null) {
      _monotonicAnchors[draft.id] = monotonicMs;
    }
    return (
      trackers: data.trackers,
      entries: data.entries,
      goals: data.goals,
      timerDrafts: {
        ...data.timerDrafts,
        tracker.id: TimerDraft(
          id: draft.id,
          trackerId: draft.trackerId,
          metricKey: draft.metricKey,
          activeStartedAtUtc: utcNow,
          activeMonotonicStartMs: monotonicMs,
          completedSegments: draft.completedSegments,
          updatedAtUtc: utcNow,
        ),
      },
    );
  });

  @override
  Future<void> discardTimer(Tracker tracker) => _update((data) {
    final draft = data.timerDrafts[tracker.id];
    if (draft != null) _monotonicAnchors.remove(draft.id);
    final drafts = {...data.timerDrafts}..remove(tracker.id);
    return (
      trackers: data.trackers,
      entries: data.entries,
      goals: data.goals,
      timerDrafts: drafts,
    );
  });

  @override
  Future<void> completeTimer(
    Tracker tracker,
    DateTime nowUtc, {
    int? monotonicMs,
    ExactDecimal? manualOverrideSeconds,
    Map<String, TypedMetricValue> extraValues = const {},
    String? note,
  }) => _update((data) {
    final draft = data.timerDrafts[tracker.id];
    if (draft == null) {
      throw StateError('No timer draft found for tracker ${tracker.id}.');
    }
    final current = data.trackers.firstWhere((t) => t.id == tracker.id);
    final metrics = current.metrics.isEmpty
        ? [current.primaryMetric]
        : current.metrics;
    final durationMetric = metrics.firstWhere((m) => m.key == draft.metricKey);
    final utcNow = nowUtc.toUtc();
    final segments = [...draft.completedSegments];
    if (draft.isRunning) {
      final elapsedMs = draft.activeElapsedMs(
        nowUtc: utcNow,
        currentMonotonicMs: monotonicMs,
      );
      segments.add(
        TimerSegment(
          ordinal: segments.length,
          startedAtUtc: draft.activeStartedAtUtc!,
          endedAtUtc: utcNow,
          elapsedMs: elapsedMs < 1 ? 1 : elapsedMs,
        ),
      );
    }

    final recordedAtUtc = segments.isNotEmpty
        ? segments.first.startedAtUtc
        : utcNow;
    final isManual = manualOverrideSeconds != null;
    if (!isManual) {
      final segmentError = validateTimerSegments(segments);
      if (segmentError != null) throw segmentError;
      for (final segment in segments) {
        if (!segment.isConsistent) {
          throw const TimerClockDriftFailure(
            'Timer segments failed clock consistency verification.',
          );
        }
      }
    }

    final totalMs = segments.fold<int>(0, (sum, s) => sum + s.elapsedMs);
    final durationValue =
        manualOverrideSeconds ??
        timerSecondsDecimal(totalMs, precision: durationMetric.precision);
    final allValues = <String, TypedMetricValue>{
      ...extraValues,
      durationMetric.key: NumericMetricValue(durationValue),
    };
    final valueError = validateEntryValues(metrics, allValues);
    if (valueError != null) throw valueError;

    _monotonicAnchors.remove(draft.id);
    final drafts = {...data.timerDrafts}..remove(tracker.id);
    final primaryValue = allValues[current.primaryMetric.key];
    final hundredths = primaryValue is NumericMetricValue
        ? (primaryValue.value.toHundredthsOrNull() ?? 0)
        : 0;

    return (
      trackers: data.trackers,
      entries: [
        ...data.entries,
        TrackingEntry(
          current.id,
          hundredths,
          recordedAtUtc,
          id: base64UrlEncode(
            List.generate(16, (_) => _entryRandom.nextInt(256)),
          ),
          values: Map.unmodifiable(allValues),
          source: isManual ? EntrySource.manual : EntrySource.timer,
          note: note?.trim().isEmpty == true ? null : note?.trim(),
          timerSegments: isManual ? const [] : List.unmodifiable(segments),
        ),
      ],
      goals: data.goals,
      timerDrafts: drafts,
    );
  });

  Future<void> _update(_Snapshot? Function(_Snapshot) change) {
    final previous = _pendingWrite ?? Future<void>.value();
    late final Future<void> settled;
    final operation = previous.then((_) async {
      try {
        var entryMissing = false;
        await withTrackingLock(() async {
          await _preferences.reload();
          final current = _readSnapshot();
          final updated = change(current);
          if (updated == null) {
            entryMissing = true;
          } else {
            await _save(updated);
          }
          _snapshot = updated ?? current;
          notifyListeners();
        });
        // Keep the typed error on the Dart side of the browser's lock promise.
        if (entryMissing) throw EntryNotFound();
      } finally {
        if (identical(_pendingWrite, settled)) _pendingWrite = null;
      }
    });
    settled = operation.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    _pendingWrite = settled;
    return operation;
  }

  Future<void> _save(_Snapshot snapshot) async {
    final data = jsonEncode({
      'trackers': snapshot.trackers,
      'entries': snapshot.entries,
      'dailyGoals': {
        for (final goal in snapshot.goals.entries)
          goal.key.toString(): goal.value.targetHundredths,
      },
      if (snapshot.timerDrafts.isNotEmpty)
        'timerDrafts': {
          for (final draft in snapshot.timerDrafts.entries)
            draft.key.toString(): _draftToJson(draft.value),
        },
    });
    try {
      final saved = await _preferences.setString(_key, data);
      if (!saved) throw StateError('Yerel veri kaydedilemedi.');
    } catch (_) {
      // SharedPreferences updates its cache before the platform confirms the write.
      await _preferences.reload();
      rethrow;
    }
  }
}

Map<String, Object> _draftToJson(TimerDraft draft) => {
  'id': draft.id,
  'trackerId': draft.trackerId,
  'metricKey': draft.metricKey,
  if (draft.activeStartedAtUtc != null)
    'activeStartedAtUtc': draft.activeStartedAtUtc!.toUtc().toIso8601String(),
  'completedSegments': [for (final s in draft.completedSegments) s.toJson()],
  'updatedAtUtc': draft.updatedAtUtc.toUtc().toIso8601String(),
};

TimerDraft _draftFromJson(
  Map<String, dynamic> json,
  Map<String, int> monotonicAnchors,
) {
  final id = json['id'] as String;
  return TimerDraft(
    id: id,
    trackerId: json['trackerId'] as int,
    metricKey: json['metricKey'] as String,
    activeStartedAtUtc: json['activeStartedAtUtc'] == null
        ? null
        : DateTime.parse(json['activeStartedAtUtc'] as String),
    activeMonotonicStartMs: monotonicAnchors[id],
    completedSegments: [
      for (final item in json['completedSegments'] as List<dynamic>)
        TimerSegment.fromJson(item as Map<String, dynamic>),
    ],
    updatedAtUtc: DateTime.parse(json['updatedAtUtc'] as String),
  );
}
