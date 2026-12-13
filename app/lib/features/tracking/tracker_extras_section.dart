import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../core/components/tally_components.dart';
import '../../core/design/tally_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import 'domain/checklist_and_derived.dart';
import 'domain/goal_engine.dart';
import 'domain/metric_catalog.dart';
import 'domain/recurring_and_reminders.dart';
import 'domain/tracking_models.dart';
import 'domain/unit_preferences.dart';
import 'tracking_extras_controller.dart';
import '../notifications/local_reminders.dart';

class TrackerExtrasSection extends ConsumerStatefulWidget {
  const TrackerExtrasSection({
    super.key,
    required this.tracker,
    required this.entries,
    required this.day,
    required this.unitSystem,
    this.weekStart = DateTime.monday,
  });

  final Tracker tracker;
  final List<TrackingEntry> entries;
  final DateTime day;
  final UnitSystem unitSystem;
  final int weekStart;

  @override
  ConsumerState<TrackerExtrasSection> createState() =>
      _TrackerExtrasSectionState();
}

class _TrackerExtrasSectionState extends ConsumerState<TrackerExtrasSection> {
  final _checklistController = TextEditingController();

  @override
  void dispose() {
    _checklistController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final t = context.tallyTokens;
    final extras = ref.watch(trackingExtrasProvider);
    final controller = ref.read(trackingExtrasProvider.notifier);

    final trackerId = widget.tracker.id;
    final restDays = extras.restDaysByTracker[trackerId] ?? const <DateTime>{};
    final usedThisMonth = controller.restDaysUsedInMonth(trackerId, widget.day);
    final remaining = (2 - usedThisMonth).clamp(0, 2);
    final isTodayRest = controller.isRestDay(trackerId, widget.day);

    final advGoal = extras.advancedGoals[trackerId];
    final goalEval = advGoal == null
        ? null
        : evaluateTrackerGoal(
            advGoal,
            widget.entries,
            zone: deviceLocation,
            widget.tracker,
            widget.day,
            restDays: restDays,
            weekStart: widget.weekStart,
          );
    final derivedPreview = _computeDerivedPreview();

    final schedule = extras.schedules[trackerId];
    final reminder = extras.reminders[trackerId];
    final checklist = extras.checklists[trackerId] ?? const <ChecklistItem>[];
    final checklistProgress = evaluateChecklist(checklist);

    final nextScheduleDay = schedule == null
        ? null
        : nextRecurringDates(schedule, widget.day, count: 1).firstOrNull;
    Future<void> updateReminder(int id, LocalReminderRule? rule) async {
      controller.setReminder(id, rule);
      final request =
          rule ??
          LocalReminderRule(
            id: reminder!.id,
            trackerId: id,
            hour: 0,
            minute: 0,
            enabled: false,
          );
      final ok = await LocalReminders.instance.replace(
        request,
        strings.localReminderToggle,
      );
      if (!ok && context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.reminderUnavailable)));
      }
    }

    final nextReminderAt = reminder == null
        ? null
        : nextLocalReminderTrigger(reminder, widget.day);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                strings.advancedGoalTitle,
                style: TallyTypography.cardTitle(t),
              ),
              const SizedBox(height: TallySpacing.xs),
              Wrap(
                spacing: TallySpacing.xs,
                runSpacing: TallySpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TallyChip(
                    selected: isTodayRest,
                    label: isTodayRest
                        ? strings.unmarkTodayRestDay
                        : strings.markTodayRestDay,
                    onTap: (remaining == 0 && !isTodayRest)
                        ? null
                        : () => controller.toggleRestDay(trackerId, widget.day),
                  ),
                  Text(
                    strings.restDaysRemaining(remaining),
                    style: TallyTypography.caption(t),
                  ),
                ],
              ),
              const SizedBox(height: TallySpacing.sm),
              if (advGoal == null || goalEval == null)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: SecondaryButton(
                    label: strings.configureAdvancedGoal,
                    icon: Icons.flag_outlined,
                    onPressed: () => _openGoalDialog(context, advGoal),
                  ),
                )
              else ...[
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        advGoal.frequencyDaysPerWeek != null
                            ? strings.goalFrequencyProgress(
                                goalEval.activeDays,
                                advGoal.frequencyDaysPerWeek!,
                              )
                            : '${_formatAmount(goalEval.observedTotal)} / ${_formatGoalTarget(advGoal, strings.decimalSeparator)}',
                        style: TallyTypography.bodyMedium(t),
                      ),
                    ),
                    TallyChip(
                      compact: true,
                      selected: true,
                      label: _goalStatusLabel(strings, goalEval.status),
                    ),
                  ],
                ),
                const SizedBox(height: TallySpacing.xs),
                ClipRRect(
                  borderRadius: TallyRadii.pillRadius,
                  child: LinearProgressIndicator(
                    value: goalEval.progress,
                    color: t.accent,
                    backgroundColor: t.surface2,
                    semanticsLabel: strings.goalProgress,
                  ),
                ),
                const SizedBox(height: TallySpacing.xs),
                Wrap(
                  spacing: TallySpacing.xs,
                  children: [
                    SecondaryButton(
                      label: strings.editGoal,
                      onPressed: () => _openGoalDialog(context, advGoal),
                    ),
                    SecondaryButton(
                      label: strings.clearAdvancedGoal,
                      destructive: true,
                      onPressed: () =>
                          controller.setAdvancedGoal(trackerId, null),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: TallySpacing.cardGap),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                strings.scheduleAndChecklistTitle,
                style: TallyTypography.cardTitle(t),
              ),
              const SizedBox(height: TallySpacing.xs),
              Wrap(
                spacing: TallySpacing.xs,
                runSpacing: TallySpacing.xs,
                children: [
                  TallyChip(
                    selected: schedule == null || !schedule.enabled,
                    label: strings.scheduleOff,
                    onTap: () => controller.setSchedule(trackerId, null),
                  ),
                  for (final option in [
                    (RecurrenceFrequency.daily, strings.scheduleDaily),
                    (RecurrenceFrequency.weekdays, strings.scheduleWeekdays),
                    (RecurrenceFrequency.weekly, strings.scheduleWeekly),
                  ])
                    TallyChip(
                      selected:
                          schedule != null &&
                          schedule.enabled &&
                          schedule.frequency == option.$1,
                      label: option.$2,
                      onTap: () => controller.setSchedule(
                        trackerId,
                        RecurringSchedule(
                          trackerId: trackerId,
                          frequency: option.$1,
                          weekdays: option.$1 == RecurrenceFrequency.weekly
                              ? {widget.day.weekday}
                              : const {1, 2, 3, 4, 5, 6, 7},
                          startDateLocal: widget.day,
                        ),
                      ),
                    ),
                ],
              ),
              if (nextScheduleDay != null) ...[
                const SizedBox(height: TallySpacing.xs),
                Text(
                  strings.nextDueLabel(
                    MaterialLocalizations.of(context)
                        .formatCompactDate(nextScheduleDay),
                  ),
                  style: TallyTypography.caption(t),
                ),
              ],
              const Divider(height: TallySpacing.lg),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  strings.localReminderToggle,
                  style: TallyTypography.bodyMedium(t),
                ),
                subtitle: nextReminderAt == null
                    ? null
                    : Text(
                        strings.reminderTimeLabel(
                          MaterialLocalizations.of(context).formatTimeOfDay(
                            TimeOfDay(
                              hour: nextReminderAt.hour,
                              minute: nextReminderAt.minute,
                            ),
                            alwaysUse24HourFormat: true,
                          ),
                        ),
                        style: TallyTypography.caption(t),
                      ),
                value: reminder?.enabled == true,
                onChanged: (enabled) {
                  if (!enabled) {
                    updateReminder(trackerId, null);
                  } else {
                    updateReminder(
                      trackerId,
                      LocalReminderRule(
                        id: reminder?.id ?? const Uuid().v4(),
                        trackerId: trackerId,
                        hour: reminder?.hour ?? 20,
                        minute: reminder?.minute ?? 0,
                      ),
                    );
                  }
                },
              ),
              if (reminder?.enabled == true)
                Wrap(
                  spacing: TallySpacing.xs,
                  children: [
                    for (final slot in [(8, 0), (13, 0), (20, 0), (21, 30)])
                      TallyChip(
                        compact: true,
                        selected:
                            reminder!.hour == slot.$1 &&
                            reminder.minute == slot.$2,
                        label:
                            '${slot.$1.toString().padLeft(2, '0')}:${slot.$2.toString().padLeft(2, '0')}',
                        onTap: () => updateReminder(
                          trackerId,
                          LocalReminderRule(
                            id: reminder.id,
                            trackerId: trackerId,
                            hour: slot.$1,
                            minute: slot.$2,
                            weekdays: reminder.weekdays,
                          ),
                        ),
                      ),
                  ],
                ),
              const Divider(height: TallySpacing.lg),
              Text(strings.checklistTitle, style: TallyTypography.cardTitle(t)),
              if (checklist.isNotEmpty) ...[
                const SizedBox(height: TallySpacing.xs),
                ClipRRect(
                  borderRadius: TallyRadii.pillRadius,
                  child: LinearProgressIndicator(
                    value: checklistProgress.ratio,
                    color: t.accent,
                    backgroundColor: t.surface2,
                  ),
                ),
                const SizedBox(height: TallySpacing.xxs),
                Text(
                  strings.checklistProgressLabel(
                    checklistProgress.completedCount,
                    checklistProgress.totalCount,
                  ),
                  style: TallyTypography.caption(t),
                ),
                for (final item in checklist)
                  Row(
                    children: [
                      Expanded(
                        child: CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          title: Text(
                            item.label,
                            style: TallyTypography.body(t),
                          ),
                          value: item.completed,
                          onChanged: (_) => controller.toggleChecklistItem(
                            trackerId,
                            item.id,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () =>
                            controller.removeChecklistItem(trackerId, item.id),
                        icon: Icon(Icons.close_rounded, color: t.textSecondary),
                        tooltip: strings.delete,
                      ),
                    ],
                  ),
              ],
              const SizedBox(height: TallySpacing.xs),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _checklistController,
                      decoration: InputDecoration(
                        labelText: strings.addChecklistItemHint,
                        isDense: true,
                      ),
                      onSubmitted: (_) => _appendChecklist(controller),
                    ),
                  ),
                  const SizedBox(width: TallySpacing.xs),
                  IconButton.filledTonal(
                    onPressed: () => _appendChecklist(controller),
                    style: IconButton.styleFrom(
                      backgroundColor: t.accentPillBg,
                      foregroundColor: t.accent,
                    ),
                    icon: const Icon(Icons.add_task_rounded),
                    tooltip: strings.addChecklistItemAction,
                  ),
                ],
              ),
              if (derivedPreview != null) ...[
                const Divider(height: TallySpacing.lg),
                Wrap(
                  spacing: TallySpacing.xs,
                  runSpacing: TallySpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      strings.derivedSummaryTitle,
                      style: TallyTypography.cardTitle(t),
                    ),
                    TallyChip(
                      compact: true,
                      icon: derivedPreview.isSensitive
                          ? Icons.lock_outline_rounded
                          : Icons.functions_rounded,
                      label: derivedPreview.value.format(
                        decimalSeparator: strings.decimalSeparator,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  DerivedMetricResult? _computeDerivedPreview() {
    if (widget.entries.isEmpty) return null;
    final numericMetrics = [
      for (final m in widget.tracker.metrics)
        if (m.kind.isNumeric) m,
    ];
    if (numericMetrics.length < 2) return null;
    final latest = widget.entries.first;
    final first = numericMetrics[0];
    final second = numericMetrics[1];
    if (!latest.values.containsKey(first.key) ||
        !latest.values.containsKey(second.key)) {
      return null;
    }
    final op = first.dimensionKey == second.dimensionKey
        ? DerivedFormulaOp.sumOf
        : DerivedFormulaOp.ratioOf;
    try {
      return evaluateDerivedMetric(
        spec: DerivedMetricSpec(
          key: 'derived_${first.key}_${second.key}',
          label: 'Derived',
          op: op,
          inputKeys: [first.key, second.key],
        ),
        metrics: widget.tracker.metrics,
        values: latest.values,
      );
    } catch (_) {
      return null;
    }
  }

  void _appendChecklist(TrackingExtrasController controller) {
    final text = _checklistController.text.trim();
    if (text.isEmpty) return;
    controller.addChecklistItem(widget.tracker.id, text);
    _checklistController.clear();
  }

  String _formatAmount(ExactDecimal val) {
    final sep = AppLocalizations.of(context).decimalSeparator;
    final primary = widget.tracker.primaryMetric;
    if (primary.kind == MetricKind.distance ||
        primary.kind == MetricKind.mass) {
      return formatDisplayMeasurement(
        canonicalValue: val,
        kind: primary.kind,
        canonicalUnit: primary.unit,
        system: widget.unitSystem,
        decimalSeparator: sep,
      );
    }
    return widget.tracker.formatDecimalTotal(val, decimalSeparator: sep);
  }

  String _formatGoalTarget(TrackerGoal goal, String sep) {
    final primaryText = widget.tracker.formatDecimalTotal(
      goal.target,
      decimalSeparator: sep,
    );
    if (goal.comparator == GoalComparator.between && goal.upperTarget != null) {
      return '${goal.target.format(decimalSeparator: sep)}–${widget.tracker.formatDecimalTotal(goal.upperTarget!, decimalSeparator: sep)}';
    }
    return primaryText;
  }

  String _goalStatusLabel(AppLocalizations strings, GoalStatus status) =>
      switch (status) {
        GoalStatus.noData => strings.goalStatusNoData,
        GoalStatus.inProgress => strings.goalStatusInProgress,
        GoalStatus.completed => strings.goalStatusCompleted,
        GoalStatus.failed => strings.goalStatusFailed,
      };

  Future<void> _openGoalDialog(
    BuildContext context,
    TrackerGoal? existing,
  ) async {
    final result = await showDialog<TrackerGoal>(
      context: context,
      builder: (_) =>
          _AdvancedGoalDialog(tracker: widget.tracker, existing: existing),
    );
    if (result != null && mounted) {
      ref
          .read(trackingExtrasProvider.notifier)
          .setAdvancedGoal(widget.tracker.id, result);
    }
  }
}

class _AdvancedGoalDialog extends StatefulWidget {
  const _AdvancedGoalDialog({required this.tracker, this.existing});

  final Tracker tracker;
  final TrackerGoal? existing;

  @override
  State<_AdvancedGoalDialog> createState() => _AdvancedGoalDialogState();
}

class _AdvancedGoalDialogState extends State<_AdvancedGoalDialog> {
  late GoalPeriod _period = widget.existing?.period ?? GoalPeriod.week;
  late GoalComparator _comparator =
      widget.existing?.comparator ?? GoalComparator.gte;
  late final _targetCtrl = TextEditingController(
    text: widget.existing?.target.format(decimalSeparator: '.') ?? '10',
  );
  late final _upperCtrl = TextEditingController(
    text: widget.existing?.upperTarget?.format(decimalSeparator: '.') ?? '20',
  );
  late final _freqCtrl = TextEditingController(
    text: widget.existing?.frequencyDaysPerWeek?.toString() ?? '',
  );

  @override
  void dispose() {
    _targetCtrl.dispose();
    _upperCtrl.dispose();
    _freqCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final t = context.tallyTokens;
    return AlertDialog(
      scrollable: true,
      title: Text(
        strings.configureAdvancedGoal,
        style: TallyTypography.sectionTitle(t),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: TallySpacing.xs,
            runSpacing: TallySpacing.xs,
            children: [
              for (final p in [
                (GoalPeriod.day, strings.goalPeriodDay),
                (GoalPeriod.week, strings.goalPeriodWeek),
                (GoalPeriod.month, strings.goalPeriodMonth),
              ])
                TallyChip(
                  selected: _period == p.$1,
                  label: p.$2,
                  onTap: () => setState(() => _period = p.$1),
                ),
            ],
          ),
          const SizedBox(height: TallySpacing.sm),
          Wrap(
            spacing: TallySpacing.xs,
            runSpacing: TallySpacing.xs,
            children: [
              for (final c in [
                (GoalComparator.gte, strings.goalCompGte),
                (GoalComparator.lte, strings.goalCompLte),
                (GoalComparator.between, strings.goalCompBetween),
                (GoalComparator.eq, strings.goalCompEq),
              ])
                TallyChip(
                  selected: _comparator == c.$1,
                  label: c.$2,
                  onTap: () => setState(() => _comparator = c.$1),
                ),
            ],
          ),
          const SizedBox(height: TallySpacing.sm),
          TextField(
            controller: _targetCtrl,
            decoration: InputDecoration(labelText: strings.goalTargetLabel),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          if (_comparator == GoalComparator.between) ...[
            const SizedBox(height: TallySpacing.xs),
            TextField(
              controller: _upperCtrl,
              decoration: InputDecoration(
                labelText: strings.goalUpperTargetLabel,
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
          ],
          if (_period == GoalPeriod.week) ...[
            const SizedBox(height: TallySpacing.xs),
            TextField(
              controller: _freqCtrl,
              decoration: InputDecoration(
                labelText: strings.goalFrequencyDaysLabel,
              ),
              keyboardType: TextInputType.number,
            ),
          ],
        ],
      ),
      actions: [
        SecondaryButton(
          label: strings.cancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PrimaryButton(
          label: strings.save,
          onPressed: () {
            final parsedTarget = ExactDecimal.tryParse(
              _targetCtrl.text.trim().replaceAll(',', '.'),
              maxScale: 2,
            );
            if (parsedTarget == null || parsedTarget.isNegative) return;
            ExactDecimal? parsedUpper;
            if (_comparator == GoalComparator.between) {
              parsedUpper = ExactDecimal.tryParse(
                _upperCtrl.text.trim().replaceAll(',', '.'),
                maxScale: 2,
              );
              if (parsedUpper == null ||
                  parsedUpper.compareTo(parsedTarget) < 0) {
                return;
              }
            }
            final rawFreq = int.tryParse(_freqCtrl.text.trim());
            final freq =
                (_period == GoalPeriod.week &&
                    rawFreq != null &&
                    rawFreq >= 1 &&
                    rawFreq <= 7)
                ? rawFreq
                : null;
            Navigator.of(context).pop(
              TrackerGoal(
                id: widget.existing?.id ?? const Uuid().v4(),
                trackerId: widget.tracker.id,
                metricKey: widget.tracker.primaryMetric.key,
                comparator: _comparator,
                period: _period,
                target: parsedTarget,
                upperTarget: parsedUpper,
                frequencyDaysPerWeek: freq,
              ),
            );
          },
        ),
      ],
    );
  }
}
