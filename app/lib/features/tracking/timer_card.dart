import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/components/tally_components.dart';
import '../../core/design/tally_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import 'domain/metric_catalog.dart';
import 'domain/timer_engine.dart';
import 'domain/tracking_models.dart';
import 'tracking_controller.dart';

enum FocusTimerMode { stopwatch, pomodoro25, pomodoro50 }

String formatTimerElapsed(int elapsedMs) {
  final totalSeconds = elapsedMs < 0 ? 0 : elapsedMs ~/ 1000;
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  return '${hours.toString().padLeft(2, '0')}:'
      '${minutes.toString().padLeft(2, '0')}:'
      '${seconds.toString().padLeft(2, '0')}';
}

class TimerCard extends StatefulWidget {
  const TimerCard({
    super.key,
    required this.tracker,
    required this.durationMetric,
    required this.draft,
    required this.commands,
  });

  final Tracker tracker;
  final MetricDefinition durationMetric;
  final TimerDraft? draft;
  final TrackingController commands;

  @override
  State<TimerCard> createState() => _TimerCardState();
}

class _TimerCardState extends State<TimerCard> {
  final _topicController = TextEditingController();
  Timer? _uiTicker;
  FocusTimerMode _mode = FocusTimerMode.stopwatch;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _syncTicker();
  }

  @override
  void didUpdateWidget(TimerCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.draft?.isRunning != widget.draft?.isRunning) {
      _syncTicker();
    }
  }

  @override
  void dispose() {
    _uiTicker?.cancel();
    _topicController.dispose();
    super.dispose();
  }

  void _syncTicker() {
    _uiTicker?.cancel();
    _uiTicker = null;
    if (widget.draft?.isRunning == true) {
      // Display-only refresh; elapsed time is always derived from persisted UTC/monotonic anchors.
      _uiTicker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  int? get _targetCountdownMs => switch (_mode) {
    FocusTimerMode.stopwatch => null,
    FocusTimerMode.pomodoro25 => 25 * 60 * 1000,
    FocusTimerMode.pomodoro50 => 50 * 60 * 1000,
  };

  Future<void> _runAction(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).saveFailed)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _finishTimer() async {
    final draft = widget.draft;
    if (draft == null || _busy) return;
    final nowUtc = widget.commands.currentTime().toUtc();
    final monoMs = widget.commands.currentMonotonicMs();
    final hasDrift = draft.hasClockDrift(
      nowUtc: nowUtc,
      currentMonotonicMs: monoMs,
    );
    final topicNote = _topicController.text.trim().isEmpty
        ? null
        : _topicController.text.trim();
    final extraRequired = widget.tracker.metrics
        .where(
          (m) =>
              m.key != widget.durationMetric.key &&
              m.isRequired &&
              m.kind.isNumeric,
        )
        .toList();

    if (!hasDrift && extraRequired.isEmpty) {
      await _runAction(
        () => widget.commands.completeTimer(widget.tracker, note: topicNote),
      );
      if (mounted) _topicController.clear();
      return;
    }

    final estimatedMs = draft.totalElapsedMs(
      nowUtc: nowUtc,
      currentMonotonicMs: monoMs,
    );
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => _TimerCompletionDialog(
        tracker: widget.tracker,
        durationMetric: widget.durationMetric,
        estimatedSeconds: timerSecondsDecimal(
          estimatedMs,
          precision: widget.durationMetric.precision,
        ),
        hasClockDrift: hasDrift,
        extraRequiredMetrics: extraRequired,
        onConfirm: (overrideSeconds, extraValues) =>
            widget.commands.completeTimer(
              widget.tracker,
              manualOverrideSeconds: overrideSeconds,
              extraValues: extraValues,
              note: topicNote,
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tallyTokens;
    final strings = AppLocalizations.of(context);
    final draft = widget.draft;
    final nowUtc = widget.commands.currentTime().toUtc();
    final monoMs = widget.commands.currentMonotonicMs();
    final elapsedMs =
        draft?.totalElapsedMs(nowUtc: nowUtc, currentMonotonicMs: monoMs) ?? 0;
    final targetMs = _targetCountdownMs;
    final displayMs = targetMs == null
        ? elapsedMs
        : (targetMs - elapsedMs).clamp(0, targetMs);
    final hasDrift =
        draft?.hasClockDrift(nowUtc: nowUtc, currentMonotonicMs: monoMs) ??
        false;
    final recoveredAfterRestart =
        draft != null &&
        draft.isRunning &&
        draft.activeMonotonicStartMs == null &&
        widget.commands.currentMonotonicMs() != null;

    return AppCard(
      highlighted: draft?.isRunning == true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.timer_outlined, color: t.accent),
              const SizedBox(width: TallySpacing.xs),
              Expanded(
                child: Text(
                  strings.timerTitle,
                  style: TallyTypography.cardTitle(t),
                ),
              ),
              if (draft != null)
                TallyChip(
                  compact: true,
                  selected: draft.isRunning,
                  label: draft.isRunning
                      ? strings.timerRunning
                      : strings.timerPaused,
                ),
            ],
          ),
          const SizedBox(height: TallySpacing.sm),
          Wrap(
            spacing: TallySpacing.xs,
            runSpacing: TallySpacing.xs,
            children: [
              TallyChip(
                compact: true,
                selected: _mode == FocusTimerMode.stopwatch,
                label: strings.focusModeStopwatch,
                onTap: () => setState(() => _mode = FocusTimerMode.stopwatch),
              ),
              TallyChip(
                compact: true,
                selected: _mode == FocusTimerMode.pomodoro25,
                label: strings.focusModePomodoro25,
                onTap: () => setState(() => _mode = FocusTimerMode.pomodoro25),
              ),
              TallyChip(
                compact: true,
                selected: _mode == FocusTimerMode.pomodoro50,
                label: strings.focusModePomodoro50,
                onTap: () => setState(() => _mode = FocusTimerMode.pomodoro50),
              ),
            ],
          ),
          const SizedBox(height: TallySpacing.sm),
          MetricText(
            value: formatTimerElapsed(displayMs),
            color: draft?.isRunning == true ? t.accent : t.textPrimary,
          ),
          if (recoveredAfterRestart) ...[
            const SizedBox(height: TallySpacing.xs),
            Text(
              strings.recoveredSessionBanner,
              style: TallyTypography.caption(t, color: t.accent),
            ),
          ],
          if (hasDrift) ...[
            const SizedBox(height: TallySpacing.xs),
            Text(
              strings.timerClockDriftWarning,
              style: TallyTypography.caption(t, color: t.danger),
            ),
          ],
          if (draft != null) ...[
            const SizedBox(height: TallySpacing.sm),
            TextField(
              controller: _topicController,
              decoration: InputDecoration(
                labelText: strings.topicTagLabel,
                isDense: true,
              ),
            ),
          ],
          const SizedBox(height: TallySpacing.sm),
          Wrap(
            spacing: TallySpacing.xs,
            runSpacing: TallySpacing.xs,
            children: [
              if (draft == null)
                PrimaryButton(
                  label: strings.timerStart,
                  icon: Icons.play_arrow_rounded,
                  onPressed: _busy
                      ? null
                      : () => _runAction(
                          () => widget.commands.startTimer(
                            widget.tracker,
                            widget.durationMetric.key,
                          ),
                        ),
                )
              else ...[
                if (draft.isRunning)
                  SecondaryButton(
                    label: strings.timerPause,
                    icon: Icons.pause_rounded,
                    onPressed: _busy
                        ? null
                        : () => _runAction(
                            () => widget.commands.pauseTimer(widget.tracker),
                          ),
                  )
                else
                  SecondaryButton(
                    label: strings.timerResume,
                    icon: Icons.play_arrow_rounded,
                    onPressed: _busy
                        ? null
                        : () => _runAction(
                            () => widget.commands.resumeTimer(widget.tracker),
                          ),
                  ),
                PrimaryButton(
                  label: strings.timerFinish,
                  icon: Icons.check_rounded,
                  onPressed: _busy ? null : _finishTimer,
                ),
                SecondaryButton(
                  label: strings.timerDiscard,
                  destructive: true,
                  onPressed: _busy
                      ? null
                      : () => _runAction(
                          () => widget.commands.discardTimer(widget.tracker),
                        ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _TimerCompletionDialog extends StatefulWidget {
  const _TimerCompletionDialog({
    required this.tracker,
    required this.durationMetric,
    required this.estimatedSeconds,
    required this.hasClockDrift,
    required this.extraRequiredMetrics,
    required this.onConfirm,
  });

  final Tracker tracker;
  final MetricDefinition durationMetric;
  final ExactDecimal estimatedSeconds;
  final bool hasClockDrift;
  final List<MetricDefinition> extraRequiredMetrics;
  final Future<void> Function(
    ExactDecimal? manualOverrideSeconds,
    Map<String, TypedMetricValue> extraValues,
  )
  onConfirm;

  @override
  State<_TimerCompletionDialog> createState() => _TimerCompletionDialogState();
}

class _TimerCompletionDialogState extends State<_TimerCompletionDialog> {
  final _form = GlobalKey<FormState>();
  final _durationController = TextEditingController();
  final _extraControllers = <String, TextEditingController>{};
  bool _initialized = false;
  bool _saving = false;
  bool _failed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final strings = AppLocalizations.of(context);
    _durationController.text = widget.estimatedSeconds.format(
      decimalSeparator: strings.decimalSeparator,
    );
    for (final metric in widget.extraRequiredMetrics) {
      _extraControllers[metric.key] = TextEditingController();
    }
  }

  @override
  void dispose() {
    _durationController.dispose();
    for (final controller in _extraControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
    ExactDecimal? overrideSeconds;
    if (widget.hasClockDrift) {
      overrideSeconds = ExactDecimal.tryParseForDefinition(
        _durationController.text,
        widget.durationMetric,
      );
    }
    final extras = <String, TypedMetricValue>{};
    for (final metric in widget.extraRequiredMetrics) {
      final parsed = ExactDecimal.tryParseForDefinition(
        _extraControllers[metric.key]!.text,
        metric,
      );
      if (parsed != null) {
        extras[metric.key] = NumericMetricValue(parsed);
      }
    }
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await widget.onConfirm(overrideSeconds, extras);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _failed = true;
      });
      return;
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final t = context.tallyTokens;
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        scrollable: true,
        title: Text(
          strings.timerReviewDuration,
          style: TallyTypography.sectionTitle(t),
        ),
        content: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.hasClockDrift) ...[
                Text(
                  strings.timerClockDriftWarning,
                  style: TallyTypography.body(t, color: t.danger),
                ),
                const SizedBox(height: TallySpacing.sm),
                TextFormField(
                  controller: _durationController,
                  decoration: InputDecoration(
                    labelText: strings.timerDurationSeconds,
                    suffixText: widget.durationMetric.unit,
                  ),
                  keyboardType: TextInputType.numberWithOptions(
                    decimal: widget.durationMetric.precision > 0,
                  ),
                  validator: (raw) {
                    final parsed = ExactDecimal.tryParseForDefinition(
                      raw ?? '',
                      widget.durationMetric,
                    );
                    if (parsed == null || parsed.isZero) {
                      return strings.invalidTypedValue;
                    }
                    return null;
                  },
                ),
              ],
              for (final metric in widget.extraRequiredMetrics) ...[
                const SizedBox(height: TallySpacing.sm),
                TextFormField(
                  controller: _extraControllers[metric.key],
                  decoration: InputDecoration(
                    labelText: metric.label,
                    suffixText: metric.unit.isEmpty ? null : metric.unit,
                  ),
                  keyboardType: TextInputType.numberWithOptions(
                    decimal: metric.precision > 0,
                    signed: metric.kind == MetricKind.number,
                  ),
                  validator: (raw) {
                    final parsed = ExactDecimal.tryParseForDefinition(
                      raw ?? '',
                      metric,
                    );
                    if (parsed == null) return strings.missingRequiredValue;
                    return validateMetricValue(
                              metric,
                              NumericMetricValue(parsed),
                            ) ==
                            null
                        ? null
                        : strings.invalidTypedValue;
                  },
                ),
              ],
              if (_failed)
                Padding(
                  padding: const EdgeInsets.only(top: TallySpacing.sm),
                  child: Text(
                    strings.saveFailed,
                    style: TallyTypography.body(t, color: t.danger),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          SecondaryButton(
            label: strings.cancel,
            onPressed: _saving ? null : () => Navigator.of(context).pop(),
          ),
          PrimaryButton(
            label: strings.save,
            onPressed: _saving ? null : _submit,
          ),
        ],
      ),
    );
  }
}
