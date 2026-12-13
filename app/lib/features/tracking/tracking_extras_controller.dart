import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import 'domain/checklist_and_derived.dart';
import 'domain/goal_engine.dart';
import 'domain/metric_catalog.dart';
import 'domain/recurring_and_reminders.dart';
import 'domain/tracking_models.dart';
import 'tracking_repository.dart';

final extrasStorageProvider = Provider<ExtrasStorage?>((_) => null);

const _trackingExtrasPrefsKey = 'tally.tracking_extras.v1';

final trackingExtrasPreferencesProvider = Provider<SharedPreferences?>(
  (_) => null,
);

class TrackingExtrasState {
  TrackingExtrasState({
    Map<int, TrackerGoal> advancedGoals = const {},
    Map<int, Set<DateTime>> restDaysByTracker = const {},
    Map<int, RecurringSchedule> schedules = const {},
    Map<int, LocalReminderRule> reminders = const {},
    Map<int, List<ChecklistItem>> checklists = const {},
    List<int> trackerOrder = const [],
  }) : advancedGoals = Map.unmodifiable(advancedGoals),
       restDaysByTracker = Map.unmodifiable({
         for (final e in restDaysByTracker.entries)
           e.key: Set<DateTime>.unmodifiable(e.value),
       }),
       schedules = Map.unmodifiable(schedules),
       reminders = Map.unmodifiable(reminders),
       checklists = Map.unmodifiable({
         for (final e in checklists.entries)
           e.key: List<ChecklistItem>.unmodifiable(e.value),
       }),
       trackerOrder = List<int>.unmodifiable(trackerOrder);

  final Map<int, TrackerGoal> advancedGoals;
  final Map<int, Set<DateTime>> restDaysByTracker;
  final Map<int, RecurringSchedule> schedules;
  final Map<int, LocalReminderRule> reminders;
  final Map<int, List<ChecklistItem>> checklists;
  final List<int> trackerOrder;

  List<Tracker> applyTrackerOrder(List<Tracker> source) {
    if (trackerOrder.isEmpty || source.length < 2) return source;
    final rank = <int, int>{
      for (var i = 0; i < trackerOrder.length; i++) trackerOrder[i]: i,
    };
    final ordered = List<Tracker>.from(source);
    ordered.sort((a, b) {
      final ra = rank[a.id];
      final rb = rank[b.id];
      if (ra != null && rb != null) return ra.compareTo(rb);
      if (ra != null) return -1;
      if (rb != null) return 1;
      return a.id.compareTo(b.id);
    });
    return List<Tracker>.unmodifiable(ordered);
  }

  TrackingExtrasState copyWith({
    Map<int, TrackerGoal>? advancedGoals,
    Map<int, Set<DateTime>>? restDaysByTracker,
    Map<int, RecurringSchedule>? schedules,
    Map<int, LocalReminderRule>? reminders,
    Map<int, List<ChecklistItem>>? checklists,
    List<int>? trackerOrder,
  }) => TrackingExtrasState(
    advancedGoals: advancedGoals ?? this.advancedGoals,
    restDaysByTracker: restDaysByTracker ?? this.restDaysByTracker,
    schedules: schedules ?? this.schedules,
    reminders: reminders ?? this.reminders,
    checklists: checklists ?? this.checklists,
    trackerOrder: trackerOrder ?? this.trackerOrder,
  );
}

final trackingExtrasProvider =
    NotifierProvider<TrackingExtrasController, TrackingExtrasState>(
      TrackingExtrasController.new,
      dependencies: [trackingExtrasPreferencesProvider, extrasStorageProvider],
    );

class TrackingExtrasController extends Notifier<TrackingExtrasState> {
  @override
  TrackingExtrasState build() {
    final prefs = ref.watch(trackingExtrasPreferencesProvider);
    final storage = ref.watch(extrasStorageProvider);
    final raw = storage == null
        ? prefs?.getString(_trackingExtrasPrefsKey)
        : storage.extrasJson;
    if (raw == null || raw.isEmpty) {
      return TrackingExtrasState();
    }
    return _decodeState(raw);
  }

  void setAdvancedGoal(int trackerId, TrackerGoal? goal) {
    final next = Map<int, TrackerGoal>.from(state.advancedGoals);
    if (goal == null) {
      next.remove(trackerId);
    } else {
      next[trackerId] = goal;
    }
    _commit(state.copyWith(advancedGoals: next));
  }

  int restDaysUsedInMonth(int trackerId, DateTime monthDate) {
    final existing = state.restDaysByTracker[trackerId] ?? const <DateTime>{};
    return existing
        .where((d) => d.year == monthDate.year && d.month == monthDate.month)
        .length;
  }

  bool isRestDay(int trackerId, DateTime localDay) {
    final normalized = DateTime(localDay.year, localDay.month, localDay.day);
    final existing = state.restDaysByTracker[trackerId] ?? const <DateTime>{};
    return existing.contains(normalized);
  }

  /// Toggles [localDay] as a rest-day joker (max 2 per calendar month).
  bool toggleRestDay(int trackerId, DateTime localDay) {
    final day = DateTime(localDay.year, localDay.month, localDay.day);
    final map = <int, Set<DateTime>>{
      for (final e in state.restDaysByTracker.entries)
        e.key: Set<DateTime>.from(e.value),
    };
    final trackerDays = map.putIfAbsent(trackerId, () => <DateTime>{});
    if (trackerDays.contains(day)) {
      trackerDays.remove(day);
      _commit(state.copyWith(restDaysByTracker: map));
      return true;
    }
    final monthCount = trackerDays
        .where((d) => d.year == day.year && d.month == day.month)
        .length;
    if (monthCount >= 2) {
      return false;
    }
    trackerDays.add(day);
    _commit(state.copyWith(restDaysByTracker: map));
    return true;
  }

  void setSchedule(int trackerId, RecurringSchedule? schedule) {
    final next = Map<int, RecurringSchedule>.from(state.schedules);
    if (schedule == null) {
      next.remove(trackerId);
    } else {
      next[trackerId] = schedule;
    }
    _commit(state.copyWith(schedules: next));
  }

  void setReminder(int trackerId, LocalReminderRule? rule) {
    final next = Map<int, LocalReminderRule>.from(state.reminders);
    if (rule == null) {
      next.remove(trackerId);
    } else {
      next[trackerId] = rule;
    }
    _commit(state.copyWith(reminders: next));
  }

  void addChecklistItem(int trackerId, String label) {
    final trimmed = label.trim();
    if (trimmed.isEmpty) return;
    final map = <int, List<ChecklistItem>>{
      for (final e in state.checklists.entries)
        e.key: List<ChecklistItem>.from(e.value),
    };
    final items = map.putIfAbsent(trackerId, () => <ChecklistItem>[]);
    items.add(ChecklistItem(id: const Uuid().v4(), label: trimmed));
    _commit(state.copyWith(checklists: map));
  }

  void toggleChecklistItem(int trackerId, String itemId) {
    final map = <int, List<ChecklistItem>>{
      for (final e in state.checklists.entries)
        e.key: List<ChecklistItem>.from(e.value),
    };
    final items = map[trackerId];
    if (items == null) return;
    for (var i = 0; i < items.length; i++) {
      if (items[i].id == itemId) {
        items[i] = items[i].copyWith(completed: !items[i].completed);
      }
    }
    _commit(state.copyWith(checklists: map));
  }

  void removeChecklistItem(int trackerId, String itemId) {
    final map = <int, List<ChecklistItem>>{
      for (final e in state.checklists.entries)
        e.key: List<ChecklistItem>.from(e.value),
    };
    final items = map[trackerId];
    if (items == null) return;
    items.removeWhere((item) => item.id == itemId);
    _commit(state.copyWith(checklists: map));
  }

  void moveTracker(List<Tracker> currentTrackers, int trackerId, int delta) {
    final ordered = state.applyTrackerOrder(currentTrackers);
    final ids = [for (final t in ordered) t.id];
    final idx = ids.indexOf(trackerId);
    if (idx < 0) return;
    final nextIdx = idx + delta;
    if (nextIdx < 0 || nextIdx >= ids.length) return;
    final moved = ids.removeAt(idx);
    ids.insert(nextIdx, moved);
    _commit(state.copyWith(trackerOrder: ids));
  }

  void _commit(TrackingExtrasState nextState) {
    state = nextState;
    final storage = ref.read(extrasStorageProvider);
    if (storage != null) {
      unawaited(storage.saveExtras(_encodeState(nextState)));
      return;
    }
    final prefs = ref.read(trackingExtrasPreferencesProvider);
    if (prefs != null) {
      unawaited(
        prefs.setString(_trackingExtrasPrefsKey, _encodeState(nextState)),
      );
    }
  }

  String _encodeState(TrackingExtrasState value) => jsonEncode({
    'v': 1,
    'goals': {
      for (final e in value.advancedGoals.entries)
        '${e.key}': {
          'id': e.value.id,
          'trackerId': e.value.trackerId,
          'metricKey': e.value.metricKey,
          'comparator': e.value.comparator.name,
          'period': e.value.period.name,
          'target': e.value.target.toCanonicalString(),
          'upperTarget': ?e.value.upperTarget?.toCanonicalString(),
          'frequencyDaysPerWeek': ?e.value.frequencyDaysPerWeek,
        },
    },
    'restDays': {
      for (final e in value.restDaysByTracker.entries)
        '${e.key}': [for (final d in e.value) d.toIso8601String()],
    },
    'schedules': {
      for (final e in value.schedules.entries)
        '${e.key}': {
          'trackerId': e.value.trackerId,
          'frequency': e.value.frequency.name,
          'weekdays': e.value.weekdays.toList(),
          'startDateLocal': e.value.startDateLocal.toIso8601String(),
          'enabled': e.value.enabled,
        },
    },
    'reminders': {
      for (final e in value.reminders.entries)
        '${e.key}': {
          'id': e.value.id,
          'trackerId': e.value.trackerId,
          'hour': e.value.hour,
          'minute': e.value.minute,
          'weekdays': e.value.weekdays.toList(),
          'enabled': e.value.enabled,
        },
    },
    'checklists': {
      for (final e in value.checklists.entries)
        '${e.key}': [
          for (final item in e.value)
            {'id': item.id, 'label': item.label, 'completed': item.completed},
        ],
    },
    'trackerOrder': value.trackerOrder,
  });

  TrackingExtrasState _decodeState(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return TrackingExtrasState();

      final goals = <int, TrackerGoal>{};
      final rawGoals = decoded['goals'] as Map<String, dynamic>? ?? const {};
      for (final e in rawGoals.entries) {
        final tid = int.tryParse(e.key);
        final map = e.value;
        if (tid == null || map is! Map<String, dynamic>) continue;
        goals[tid] = TrackerGoal(
          id: map['id'] as String,
          trackerId: (map['trackerId'] as num).toInt(),
          metricKey: map['metricKey'] as String,
          comparator: GoalComparator.values.byName(map['comparator'] as String),
          period: GoalPeriod.values.byName(map['period'] as String),
          target: ExactDecimal.tryParse(map['target'] as String, maxScale: 9)!,
          upperTarget: map['upperTarget'] == null
              ? null
              : ExactDecimal.tryParse(
                  map['upperTarget'] as String,
                  maxScale: 9,
                ),
          frequencyDaysPerWeek: (map['frequencyDaysPerWeek'] as num?)?.toInt(),
        );
      }

      final restDays = <int, Set<DateTime>>{};
      final rawRest = decoded['restDays'] as Map<String, dynamic>? ?? const {};
      for (final e in rawRest.entries) {
        final tid = int.tryParse(e.key);
        final list = e.value;
        if (tid == null || list is! List) continue;
        restDays[tid] = {
          for (final item in list)
            () {
              final dt = DateTime.parse(item as String);
              return DateTime(dt.year, dt.month, dt.day);
            }(),
        };
      }

      final schedules = <int, RecurringSchedule>{};
      final rawSchedules =
          decoded['schedules'] as Map<String, dynamic>? ?? const {};
      for (final e in rawSchedules.entries) {
        final tid = int.tryParse(e.key);
        final map = e.value;
        if (tid == null || map is! Map<String, dynamic>) continue;
        schedules[tid] = RecurringSchedule(
          trackerId: (map['trackerId'] as num).toInt(),
          frequency: RecurrenceFrequency.values.byName(
            map['frequency'] as String,
          ),
          weekdays: {
            for (final w in (map['weekdays'] as List<dynamic>? ?? const []))
              (w as num).toInt(),
          },
          startDateLocal: DateTime.parse(map['startDateLocal'] as String),
          enabled: map['enabled'] as bool? ?? true,
        );
      }

      final reminders = <int, LocalReminderRule>{};
      final rawReminders =
          decoded['reminders'] as Map<String, dynamic>? ?? const {};
      for (final e in rawReminders.entries) {
        final tid = int.tryParse(e.key);
        final map = e.value;
        if (tid == null || map is! Map<String, dynamic>) continue;
        reminders[tid] = LocalReminderRule(
          id: map['id'] as String,
          trackerId: (map['trackerId'] as num).toInt(),
          hour: (map['hour'] as num).toInt(),
          minute: (map['minute'] as num).toInt(),
          weekdays: {
            for (final w in (map['weekdays'] as List<dynamic>? ?? const []))
              (w as num).toInt(),
          },
          enabled: map['enabled'] as bool? ?? true,
        );
      }

      final checklists = <int, List<ChecklistItem>>{};
      final rawChecklists =
          decoded['checklists'] as Map<String, dynamic>? ?? const {};
      for (final e in rawChecklists.entries) {
        final tid = int.tryParse(e.key);
        final list = e.value;
        if (tid == null || list is! List) continue;
        checklists[tid] = [
          for (final item in list)
            if (item is Map<String, dynamic>)
              ChecklistItem(
                id: item['id'] as String,
                label: item['label'] as String,
                completed: item['completed'] as bool? ?? false,
              ),
        ];
      }

      final trackerOrder = [
        for (final rawId
            in (decoded['trackerOrder'] as List<dynamic>? ?? const []))
          (rawId as num).toInt(),
      ];

      return TrackingExtrasState(
        advancedGoals: goals,
        restDaysByTracker: restDays,
        schedules: schedules,
        reminders: reminders,
        checklists: checklists,
        trackerOrder: trackerOrder,
      );
    } catch (_) {
      return TrackingExtrasState();
    }
  }
}
