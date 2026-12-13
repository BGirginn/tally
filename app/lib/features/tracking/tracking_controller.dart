import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'domain/metric_catalog.dart';
import 'domain/tracking_models.dart';
import 'tracking_repository.dart';

final trackingRepositoryProvider = Provider<TrackingRepository>(
  (_) => throw StateError('A tracking repository must be provided.'),
);

final trackingClockProvider = Provider<DateTime Function()>(
  (_) => DateTime.now,
);

final trackingMonotonicMsProvider = Provider<int Function()?>((_) => null);

final trackingProvider = NotifierProvider<TrackingController, TrackingView>(
  TrackingController.new,
  dependencies: [
    trackingRepositoryProvider,
    trackingClockProvider,
    trackingMonotonicMsProvider,
  ],
);

class TrackingController extends Notifier<TrackingView> {
  @override
  TrackingView build() {
    final repository = ref.watch(trackingRepositoryProvider);
    void refresh() => state = _read(repository);
    repository.addListener(refresh);
    ref.onDispose(() => repository.removeListener(refresh));
    return _read(repository);
  }

  TrackingView _read(TrackingRepository repository) {
    final trackers = repository.trackers;
    return (
      trackers: List.unmodifiable(trackers),
      entries: List.unmodifiable(repository.newestEntries),
      goals: Map.unmodifiable({
        for (final tracker in trackers)
          tracker.id: ?repository.dailyGoalFor(tracker),
      }),
      timerDrafts: Map.unmodifiable({
        for (final tracker in trackers)
          tracker.id: ?repository.timerDraftFor(tracker),
      }),
    );
  }

  TrackingRepository get _repository => ref.read(trackingRepositoryProvider);

  DateTime currentTime() => ref.read(trackingClockProvider)();

  int? currentMonotonicMs() => ref.read(trackingMonotonicMsProvider)?.call();

  Future<void> addTracker(String name, String unit) =>
      _repository.addTracker(name, unit);

  Future<void> addRichTracker(TrackerDraft draft) =>
      _repository.addRichTracker(draft);

  Future<void> setTrackerArchived(Tracker tracker, bool archived) =>
      _repository.setTrackerArchived(tracker, archived);

  Future<void> addEntry(Tracker tracker, int amount) =>
      _repository.addEntry(tracker, amount, currentTime());

  Future<void> addTypedEntry(
    Tracker tracker,
    Map<String, TypedMetricValue> values, {
    DateTime? occurredAt,
    String? note,
    EntrySource source = EntrySource.manual,
  }) => _repository.addTypedEntry(
    tracker,
    values,
    occurredAt ?? currentTime(),
    note: note,
    source: source,
  );

  Future<void> updateEntry(TrackingEntry entry, int amount) =>
      _repository.updateEntry(entry, amount);

  Future<void> updateTypedEntry(
    TrackingEntry original,
    Map<String, TypedMetricValue> values, {
    DateTime? occurredAt,
    String? note,
  }) => _repository.updateTypedEntry(
    original,
    values,
    occurredAt: occurredAt,
    note: note,
  );

  Future<void> deleteEntry(TrackingEntry entry) =>
      _repository.deleteEntry(entry);

  Future<void> setDailyGoal(Tracker tracker, int? target) =>
      _repository.setDailyGoal(tracker, target);

  Future<void> startTimer(Tracker tracker, String metricKey) =>
      _repository.startTimer(
        tracker,
        metricKey,
        currentTime().toUtc(),
        monotonicMs: currentMonotonicMs(),
      );

  Future<void> pauseTimer(Tracker tracker) => _repository.pauseTimer(
    tracker,
    currentTime().toUtc(),
    monotonicMs: currentMonotonicMs(),
  );

  Future<void> resumeTimer(Tracker tracker) => _repository.resumeTimer(
    tracker,
    currentTime().toUtc(),
    monotonicMs: currentMonotonicMs(),
  );

  Future<void> discardTimer(Tracker tracker) =>
      _repository.discardTimer(tracker);

  Future<void> completeTimer(
    Tracker tracker, {
    ExactDecimal? manualOverrideSeconds,
    Map<String, TypedMetricValue> extraValues = const {},
    String? note,
  }) => _repository.completeTimer(
    tracker,
    currentTime().toUtc(),
    monotonicMs: currentMonotonicMs(),
    manualOverrideSeconds: manualOverrideSeconds,
    extraValues: extraValues,
    note: note,
  );
}
