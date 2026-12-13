import 'package:flutter/foundation.dart';

import '../../goal.dart';
import 'domain/metric_catalog.dart';
import 'domain/timer_engine.dart';
import 'domain/tracking_models.dart';

typedef TrackingView = ({
  List<Tracker> trackers,
  List<TrackingEntry> entries,
  Map<int, DailyGoal> goals,
  Map<int, TimerDraft> timerDrafts,
});

/// The local tracking data observed and edited by the tracker screens.
abstract interface class ExtrasStorage {
  String? get extrasJson;
  Future<void> saveExtras(String raw);
}

abstract interface class TrackingRepository implements Listenable {
  List<Tracker> get trackers;
  Iterable<TrackingEntry> get newestEntries;

  DailyGoal? dailyGoalFor(Tracker tracker);
  BigInt dailyTotalFor(Tracker tracker, DateTime now);
  TimerDraft? timerDraftFor(Tracker tracker);

  Future<void> addTracker(String name, String unit);
  Future<void> addRichTracker(TrackerDraft draft);
  Future<void> setTrackerArchived(Tracker tracker, bool archived);

  Future<void> addEntry(Tracker tracker, int hundredths, DateTime now);
  Future<void> addTypedEntry(
    Tracker tracker,
    Map<String, TypedMetricValue> values,
    DateTime occurredAt, {
    String? note,
    EntrySource source = EntrySource.manual,
  });
  Future<void> updateEntry(TrackingEntry original, int hundredths);
  Future<void> updateTypedEntry(
    TrackingEntry original,
    Map<String, TypedMetricValue> values, {
    DateTime? occurredAt,
    String? note,
  });
  Future<void> deleteEntry(TrackingEntry original);
  Future<void> setDailyGoal(Tracker tracker, int? targetHundredths);

  Future<void> startTimer(
    Tracker tracker,
    String metricKey,
    DateTime nowUtc, {
    int? monotonicMs,
  });
  Future<void> pauseTimer(Tracker tracker, DateTime nowUtc, {int? monotonicMs});
  Future<void> resumeTimer(
    Tracker tracker,
    DateTime nowUtc, {
    int? monotonicMs,
  });
  Future<void> discardTimer(Tracker tracker);
  Future<void> completeTimer(
    Tracker tracker,
    DateTime nowUtc, {
    int? monotonicMs,
    ExactDecimal? manualOverrideSeconds,
    Map<String, TypedMetricValue> extraValues = const {},
    String? note,
  });
}
