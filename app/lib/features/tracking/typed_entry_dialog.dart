import 'package:material_ui/material_ui.dart';

import '../../core/components/tally_components.dart';
import '../../core/design/tally_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import 'domain/metric_catalog.dart';
import 'domain/tracking_models.dart';

typedef ShareTarget = ({
  String groupId,
  String groupName,
  String groupTrackerId,
  String groupTrackerName,
});

Future<void> showTypedEntryDialog(
  BuildContext context, {
  required String title,
  required Tracker tracker,
  required DateTime defaultOccurredAt,
  List<ShareTarget> shareTargets = const [],
  required Future<void> Function(
    Map<String, TypedMetricValue> values,
    DateTime occurredAt,
    String? note,
    List<ShareTarget> selectedShares,
  )
  onSave,
  TrackingEntry? existing,
}) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  animationStyle: MediaQuery.disableAnimationsOf(context)
      ? AnimationStyle.noAnimation
      : const AnimationStyle(
          duration: Duration(milliseconds: 180),
          reverseDuration: Duration(milliseconds: 180),
        ),
  builder: (context) => _TypedEntryDialog(
    title: title,
    tracker: tracker,
    defaultOccurredAt: defaultOccurredAt,
    shareTargets: shareTargets,
    onSave: onSave,
    existing: existing,
  ),
);

bool isLegacySingleNumericTracker(Tracker tracker) {
  if (tracker.metrics.length > 1) return false;
  final primary = tracker.primaryMetric;
  return primary.kind == MetricKind.number &&
      primary.precision == 2 &&
      primary.minValue != null &&
      primary.minValue!.compareTo(ExactDecimal.zero) > 0;
}

class _TypedEntryDialog extends StatefulWidget {
  const _TypedEntryDialog({
    required this.title,
    required this.tracker,
    required this.defaultOccurredAt,
    required this.shareTargets,
    required this.onSave,
    this.existing,
  });

  final String title;
  final Tracker tracker;
  final DateTime defaultOccurredAt;
  final List<ShareTarget> shareTargets;
  final Future<void> Function(
    Map<String, TypedMetricValue> values,
    DateTime occurredAt,
    String? note,
    List<ShareTarget> selectedShares,
  )
  onSave;
  final TrackingEntry? existing;

  @override
  State<_TypedEntryDialog> createState() => _TypedEntryDialogState();
}

class _TypedEntryDialogState extends State<_TypedEntryDialog> {
  final _form = GlobalKey<FormState>();
  final _textControllers = <String, TextEditingController>{};
  final _boolValues = <String, bool>{};
  final _categoryValues = <String, String?>{};
  final _dateTimeValues = <String, DateTime?>{};
  final _noteController = TextEditingController();
  final _selectedShareIds = <String>{};

  late DateTime _occurredAt;
  late bool _showNoteField;
  bool _initialized = false;
  bool _dirty = false;
  bool _saving = false;
  bool _failed = false;

  Future<bool> _confirmDiscard(AppLocalizations strings) async {
    if (_saving) return false;
    if (!_dirty) return true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final t = ctx.tallyTokens;
        return AlertDialog(
          title: Text(
            strings.discardDraftTitle,
            style: TallyTypography.sectionTitle(t),
          ),
          content: Text(
            strings.discardDraftMessage,
            style: TallyTypography.body(t),
          ),
          actions: [
            SecondaryButton(
              label: strings.stayInEditorAction,
              onPressed: () => Navigator.of(ctx).pop(false),
            ),
            SecondaryButton(
              label: strings.discardDraftAction,
              destructive: true,
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
          ],
        );
      },
    );
    return discard ?? false;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final strings = AppLocalizations.of(context);
    final existing = widget.existing;
    _occurredAt = (existing?.recordedAt ?? widget.defaultOccurredAt).toLocal();
    _noteController.text = existing?.note ?? '';
    _showNoteField = (existing?.note ?? '').isNotEmpty;

    final metrics = widget.tracker.metrics.isEmpty
        ? [widget.tracker.primaryMetric]
        : widget.tracker.metrics;

    for (final metric in metrics) {
      final current = existing?.values[metric.key];
      switch (metric.kind) {
        case MetricKind.number:
        case MetricKind.counter:
        case MetricKind.duration:
        case MetricKind.distance:
        case MetricKind.mass:
        case MetricKind.energy:
          var initialText = '';
          if (current is NumericMetricValue) {
            initialText = current.value.format(
              decimalSeparator: strings.decimalSeparator,
            );
          } else if (existing != null &&
              existing.hundredths > 0 &&
              metric.key == widget.tracker.primaryMetric.key) {
            initialText = formatHundredths(
              BigInt.from(existing.hundredths),
              decimalSeparator: strings.decimalSeparator,
            );
          }
          _textControllers[metric.key] = TextEditingController(
            text: initialText,
          );
        case MetricKind.text:
          _textControllers[metric.key] = TextEditingController(
            text: current is TextMetricValue ? current.value : '',
          );
        case MetricKind.boolean:
          _boolValues[metric.key] = current is BooleanMetricValue
              ? current.value
              : false;
        case MetricKind.category:
          _categoryValues[metric.key] = current is CategoryMetricValue
              ? current.optionKey
              : null;
        case MetricKind.datetime:
          _dateTimeValues[metric.key] = current is DateTimeMetricValue
              ? current.utcValue.toLocal()
              : (metric.isRequired ? _occurredAt : null);
      }
    }
  }

  @override
  void dispose() {
    for (final controller in _textControllers.values) {
      controller.dispose();
    }
    _noteController.dispose();
    super.dispose();
  }

  List<MetricDefinition> get _metrics => widget.tracker.metrics.isEmpty
      ? [widget.tracker.primaryMetric]
      : widget.tracker.metrics;

  Future<DateTime?> _pickDateTime(DateTime initial) async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (pickedDate == null || !mounted) return null;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    final time = pickedTime ?? TimeOfDay.fromDateTime(initial);
    return DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      time.hour,
      time.minute,
    );
  }

  String _formatDateTime(BuildContext context, DateTime dt) {
    final localizations = MaterialLocalizations.of(context);
    final local = dt.toLocal();
    final day = localizations.formatCompactDate(local);
    final time = localizations.formatTimeOfDay(
      TimeOfDay.fromDateTime(local),
      alwaysUse24HourFormat: true,
    );
    return '$day $time';
  }

  String _sourceLabel(AppLocalizations strings, EntrySource source) =>
      switch (source) {
        EntrySource.manual => strings.sourceManual,
        EntrySource.timer => strings.sourceTimer,
        EntrySource.importCsv => strings.sourceImportCsv,
        EntrySource.device => strings.sourceDevice,
        EntrySource.external => strings.sourceExternal,
      };

  Map<String, TypedMetricValue> _collectValues() {
    final result = <String, TypedMetricValue>{};
    for (final metric in _metrics) {
      switch (metric.kind) {
        case MetricKind.number:
        case MetricKind.counter:
        case MetricKind.duration:
        case MetricKind.distance:
        case MetricKind.mass:
        case MetricKind.energy:
          final raw = _textControllers[metric.key]!.text.trim();
          if (raw.isEmpty) continue;
          final parsed = ExactDecimal.tryParseForDefinition(raw, metric);
          if (parsed != null) {
            result[metric.key] = NumericMetricValue(parsed);
          }
        case MetricKind.boolean:
          result[metric.key] = BooleanMetricValue(
            _boolValues[metric.key] ?? false,
          );
        case MetricKind.category:
          final option = _categoryValues[metric.key];
          if (option != null) {
            result[metric.key] = CategoryMetricValue(option);
          }
        case MetricKind.text:
          final text = _textControllers[metric.key]!.text.trim();
          if (text.isNotEmpty) {
            result[metric.key] = TextMetricValue(text);
          }
        case MetricKind.datetime:
          final dt = _dateTimeValues[metric.key];
          if (dt != null) {
            result[metric.key] = DateTimeMetricValue(dt);
          }
      }
    }
    return result;
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    final values = _collectValues();
    if (validateEntryValues(_metrics, values) != null) {
      setState(() => _failed = true);
      return;
    }
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      final note = _showNoteField
          ? _noteController.text
          : widget.existing?.note;
      final selectedShares = [
        for (final target in widget.shareTargets)
          if (_selectedShareIds.contains(target.groupTrackerId)) target,
      ];
      await widget.onSave(values, _occurredAt.toUtc(), note, selectedShares);
    } on EntryNotFound {
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).entryMissing)),
      );
      return;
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
    final existing = widget.existing;
    final legacySingle = isLegacySingleNumericTracker(widget.tracker);

    return PopScope(
      canPop: !_saving && !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final shouldDiscard = await _confirmDiscard(strings);
        if (shouldDiscard && context.mounted) {
          setState(() => _dirty = false);
          Navigator.of(context).pop();
        }
      },
      child: AlertDialog(
        scrollable: true,
        title: Text(widget.title, style: TallyTypography.sectionTitle(t)),
        content: Form(
          key: _form,
          onChanged: () {
            if (!_dirty) setState(() => _dirty = true);
          },
          child: FocusScope(
            canRequestFocus: !_saving,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (existing != null && existing.source != EntrySource.manual)
                  Padding(
                    padding: const EdgeInsets.only(bottom: TallySpacing.sm),
                    child: TallyChip(
                      compact: true,
                      label: strings.sourceReadonly(
                        _sourceLabel(strings, existing.source),
                      ),
                    ),
                  ),
                for (final (index, metric) in _metrics.indexed) ...[
                  if (index > 0) const SizedBox(height: TallySpacing.sm),
                  _buildMetricInput(
                    context,
                    strings,
                    metric,
                    autofocus: index == 0,
                    legacySingle: legacySingle,
                  ),
                ],
                const SizedBox(height: TallySpacing.sm),
                SecondaryButton(
                  label:
                      '${strings.entryDateTime}: ${_formatDateTime(context, _occurredAt)}',
                  icon: Icons.schedule_rounded,
                  onPressed: () async {
                    final picked = await _pickDateTime(_occurredAt);
                    if (picked != null && mounted) {
                      setState(() => _occurredAt = picked);
                    }
                  },
                ),
                if (_showNoteField) ...[
                  const SizedBox(height: TallySpacing.xs),
                  TextFormField(
                    controller: _noteController,
                    maxLength: 1000,
                    decoration: InputDecoration(labelText: strings.entryNote),
                  ),
                ] else ...[
                  const SizedBox(height: TallySpacing.xs),
                  SecondaryButton(
                    label: strings.addNote,
                    icon: Icons.note_add_outlined,
                    onPressed: () => setState(() => _showNoteField = true),
                  ),
                ],
                if (widget.shareTargets.isNotEmpty &&
                    !widget.tracker.isSensitive) ...[
                  const SizedBox(height: TallySpacing.sm),
                  Text(strings.shareToGroups, style: TallyTypography.label(t)),
                  const SizedBox(height: TallySpacing.xs),
                  Wrap(
                    spacing: TallySpacing.xs,
                    runSpacing: TallySpacing.xs,
                    children: [
                      for (final target in widget.shareTargets)
                        TallyChip(
                          selected: _selectedShareIds.contains(
                            target.groupTrackerId,
                          ),
                          label:
                              '${target.groupName} · ${target.groupTrackerName}',
                          onTap: () => setState(() {
                            if (_selectedShareIds.contains(
                              target.groupTrackerId,
                            )) {
                              _selectedShareIds.remove(target.groupTrackerId);
                            } else {
                              _selectedShareIds.add(target.groupTrackerId);
                            }
                          }),
                        ),
                    ],
                  ),
                ],
                if (_failed)
                  Padding(
                    padding: const EdgeInsets.only(top: TallySpacing.sm),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        strings.saveFailed,
                        style: TallyTypography.body(t, color: t.danger),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          SecondaryButton(
            label: strings.cancel,
            onPressed: _saving
                ? null
                : () async {
                    if (await _confirmDiscard(strings) && context.mounted) {
                      Navigator.of(context).pop();
                    }
                  },
          ),
          PrimaryButton(
            label: _saving ? strings.saving : strings.save,
            onPressed: _saving ? null : _save,
          ),
        ],
      ),
    );
  }

  Widget _buildMetricInput(
    BuildContext context,
    AppLocalizations strings,
    MetricDefinition metric, {
    required bool autofocus,
    required bool legacySingle,
  }) {
    switch (metric.kind) {
      case MetricKind.number:
      case MetricKind.counter:
      case MetricKind.duration:
      case MetricKind.distance:
      case MetricKind.mass:
      case MetricKind.energy:
        return TextFormField(
          controller: _textControllers[metric.key],
          autofocus: autofocus,
          decoration: InputDecoration(
            labelText: legacySingle ? strings.amount : metric.label,
            suffixText: metric.unit.isEmpty ? null : metric.unit,
          ),
          keyboardType: TextInputType.numberWithOptions(
            decimal: metric.precision > 0,
            signed: metric.kind == MetricKind.number,
          ),
          validator: (raw) {
            final text = (raw ?? '').trim();
            if (legacySingle) {
              return parseHundredths(text) == null
                  ? strings.invalidAmount
                  : null;
            }
            if (text.isEmpty) {
              return metric.isRequired ? strings.missingRequiredValue : null;
            }
            final parsed = ExactDecimal.tryParseForDefinition(text, metric);
            if (parsed == null) return strings.invalidTypedValue;
            final failure = validateMetricValue(
              metric,
              NumericMetricValue(parsed),
            );
            return failure == null ? null : strings.invalidTypedValue;
          },
        );
      case MetricKind.boolean:
        return SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            metric.label,
            style: TallyTypography.body(context.tallyTokens),
          ),
          value: _boolValues[metric.key] ?? false,
          onChanged: (value) => setState(() => _boolValues[metric.key] = value),
        );
      case MetricKind.category:
        final options = metric.categoryOptions ?? const [];
        return DropdownButtonFormField<String>(
          initialValue: _categoryValues[metric.key],
          decoration: InputDecoration(
            labelText: metric.label,
            hintText: strings.selectOption,
          ),
          items: [
            for (final option in options)
              DropdownMenuItem(value: option, child: Text(option)),
          ],
          onChanged: (value) =>
              setState(() => _categoryValues[metric.key] = value),
          validator: (value) =>
              metric.isRequired && (value == null || value.isEmpty)
              ? strings.missingRequiredValue
              : null,
        );
      case MetricKind.text:
        return TextFormField(
          controller: _textControllers[metric.key],
          autofocus: autofocus,
          maxLength: 1000,
          decoration: InputDecoration(labelText: metric.label),
          validator: (raw) => metric.isRequired && (raw ?? '').trim().isEmpty
              ? strings.missingRequiredValue
              : null,
        );
      case MetricKind.datetime:
        final selected = _dateTimeValues[metric.key];
        return FormField<DateTime>(
          initialValue: selected,
          validator: (_) =>
              metric.isRequired && _dateTimeValues[metric.key] == null
              ? strings.missingRequiredValue
              : null,
          builder: (field) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                metric.label,
                style: TallyTypography.label(context.tallyTokens),
              ),
              const SizedBox(height: TallySpacing.xxs),
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SecondaryButton(
                    label: selected == null
                        ? strings.selectDateTime
                        : _formatDateTime(context, selected),
                    icon: Icons.event_rounded,
                    onPressed: () async {
                      final picked = await _pickDateTime(
                        _dateTimeValues[metric.key] ?? _occurredAt,
                      );
                      if (picked != null && mounted) {
                        setState(() {
                          _dateTimeValues[metric.key] = picked;
                          field.didChange(picked);
                        });
                      }
                    },
                  ),
                  if (!metric.isRequired && selected != null)
                    SecondaryButton(
                      label: strings.clearSelection,
                      onPressed: () => setState(() {
                        _dateTimeValues[metric.key] = null;
                        field.didChange(null);
                      }),
                    ),
                ],
              ),
              if (field.hasError)
                Text(
                  field.errorText!,
                  style: TallyTypography.caption(
                    context.tallyTokens,
                    color: context.tallyTokens.danger,
                  ),
                ),
            ],
          ),
        );
    }
  }
}
