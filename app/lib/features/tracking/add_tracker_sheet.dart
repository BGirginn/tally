import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/components/tally_components.dart';
import '../../core/theme/tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import 'domain/metric_catalog.dart';
import 'domain/tracker_templates.dart';
import 'tracking_controller.dart';

/// Two-step bottom sheet replacing the old centered "Add tracker" dialog.
Future<void> showAddTrackerSheet(
  BuildContext context, {
  required TrackingController commands,
  TrackerTemplate? initialTemplate,
}) => showTallySheet<void>(
  context,
  builder: (_) =>
      AddTrackerSheet(commands: commands, initialTemplate: initialTemplate),
);

class _EditableMetric {
  _EditableMetric({
    required this.key,
    required this.kind,
    required String label,
    required String unit,
    this.precision = 2,
    this.minValue,
    this.maxValue,
    this.isRequired = true,
    this.sensitive = false,
    String categoryOptionsText = '',
    this.defaultAggregation,
    this.isDefaultLegacy = false,
  }) : labelController = TextEditingController(text: label),
       unitController = TextEditingController(text: unit),
       categoryController = TextEditingController(text: categoryOptionsText);

  factory _EditableMetric.fromDraft(MetricDraft draft) => _EditableMetric(
    key: draft.key,
    kind: draft.kind,
    label: draft.label,
    unit: draft.unit ?? canonicalUnitForKind(draft.kind) ?? '',
    precision: draft.precision,
    minValue: draft.minValue,
    maxValue: draft.maxValue,
    isRequired: draft.isRequired,
    sensitive: draft.sensitive,
    categoryOptionsText: draft.categoryOptions?.join(', ') ?? '',
    defaultAggregation: draft.defaultAggregation,
  );

  String key;
  MetricKind kind;
  final TextEditingController labelController;
  final TextEditingController unitController;
  final TextEditingController categoryController;
  int precision;
  ExactDecimal? minValue;
  ExactDecimal? maxValue;
  bool isRequired;
  bool sensitive;
  MetricAggregation? defaultAggregation;
  bool isDefaultLegacy;

  void dispose() {
    labelController.dispose();
    unitController.dispose();
    categoryController.dispose();
  }
}

class AddTrackerSheet extends StatefulWidget {
  const AddTrackerSheet({
    super.key,
    required this.commands,
    this.initialTemplate,
    this.initialCustomStep = false,
  });

  final TrackingController commands;
  final TrackerTemplate? initialTemplate;
  final bool initialCustomStep;

  @override
  State<AddTrackerSheet> createState() => _AddTrackerSheetState();
}

class _AddTrackerSheetState extends State<AddTrackerSheet> {
  final _form = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _metrics = <_EditableMetric>[];

  late int _step = (widget.initialTemplate != null || widget.initialCustomStep)
      ? 1
      : 0;
  TrackerTemplate? _selectedTemplate;
  String? _templateId;
  int? _templateRevision;
  TrackerPrivacyClass _privacyClass = TrackerPrivacyClass.normal;
  bool _customizeExpanded = false;
  bool _initialized = false;
  bool _saving = false;
  bool _failed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final template = widget.initialTemplate;
    if (template != null) {
      _selectTemplate(template, advance: false, notify: false);
    } else if (widget.initialCustomStep) {
      _selectCustom(advance: false, notify: false);
    } else {
      _seedDefaultMetric(notify: false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    for (final metric in _metrics) {
      metric.dispose();
    }
    super.dispose();
  }

  void _clearMetrics() {
    for (final metric in _metrics) {
      metric.dispose();
    }
    _metrics.clear();
  }

  void _seedDefaultMetric({bool notify = true}) {
    final strings = AppLocalizations.of(context);
    void apply() {
      _selectedTemplate = null;
      _templateId = null;
      _templateRevision = null;
      _privacyClass = TrackerPrivacyClass.normal;
      _nameController.text = '';
      _clearMetrics();
      _metrics.add(
        _EditableMetric(
          key: 'value',
          kind: MetricKind.number,
          label: strings.defaultUnit,
          unit: strings.defaultUnit,
          precision: 2,
          minValue: ExactDecimal.tryParse('0.01', maxScale: 2),
          isRequired: true,
          isDefaultLegacy: true,
        ),
      );
    }

    if (notify) {
      setState(apply);
    } else {
      apply();
    }
  }

  void _selectCustom({bool advance = true, bool notify = true}) {
    _seedDefaultMetric(notify: false);
    if (advance) _step = 1;
    if (notify) setState(() {});
  }

  void _selectTemplate(
    TrackerTemplate template, {
    bool advance = true,
    bool notify = true,
  }) {
    final localeCode = Localizations.localeOf(context).languageCode;
    final draft = instantiateTemplate(template, localeCode: localeCode);
    void apply() {
      _selectedTemplate = template;
      _templateId = draft.templateId;
      _templateRevision = draft.templateRevision;
      _privacyClass = draft.privacyClass;
      _nameController.text = draft.name;
      _customizeExpanded = false;
      _clearMetrics();
      _metrics.addAll(draft.metrics.map(_EditableMetric.fromDraft));
      if (advance) _step = 1;
    }

    if (notify) {
      setState(apply);
    } else {
      apply();
    }
  }

  void _addMetric() {
    final strings = AppLocalizations.of(context);
    setState(() {
      _templateId = null;
      _templateRevision = null;
      for (final metric in _metrics) {
        metric.isDefaultLegacy = false;
      }
      _metrics.add(
        _EditableMetric(
          key: 'metric_${_metrics.length + 1}',
          kind: MetricKind.number,
          label: '${strings.amount} ${_metrics.length + 1}',
          unit: strings.defaultUnit,
          precision: 2,
          isRequired: false,
        ),
      );
    });
  }

  void _removeMetric(int index) {
    if (_metrics.length <= 1) return;
    setState(() {
      _metrics.removeAt(index).dispose();
    });
  }

  Future<void> _save() async {
    if (_saving || !(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      final name = _nameController.text.trim();
      final singleDefault =
          _metrics.length == 1 &&
          _metrics.first.isDefaultLegacy &&
          _metrics.first.kind == MetricKind.number &&
          _privacyClass == TrackerPrivacyClass.normal &&
          _templateId == null;
      if (singleDefault) {
        await widget.commands.addTracker(
          name,
          _metrics.first.unitController.text.trim(),
        );
      } else {
        final usedKeys = <String>{};
        final metricDrafts = <MetricDraft>[];
        for (final (index, metric) in _metrics.indexed) {
          final key = _uniqueKey(metric.key, index, usedKeys);
          final label = metric.labelController.text.trim().isEmpty
              ? metric.unitController.text.trim()
              : metric.labelController.text.trim();
          final rawUnit = metric.unitController.text.trim();
          final unit = rawUnit.isEmpty
              ? canonicalUnitForKind(metric.kind)
              : rawUnit;
          final categories = metric.kind == MetricKind.category
              ? metric.categoryController.text
                    .split(',')
                    .map((item) => item.trim())
                    .where((item) => item.isNotEmpty)
                    .toSet()
                    .toList()
              : null;
          metricDrafts.add(
            MetricDraft(
              key: key,
              kind: metric.kind,
              dimensionKey: metric.kind == MetricKind.number
                  ? key
                  : metric.kind.name,
              label: label,
              unit: unit,
              precision: metric.precision.clamp(
                0,
                maxPrecisionForKind(metric.kind),
              ),
              minValue: metric.kind.isNumeric ? metric.minValue : null,
              maxValue: metric.kind.isNumeric ? metric.maxValue : null,
              isRequired: metric.isRequired,
              sensitive:
                  metric.sensitive ||
                  _privacyClass == TrackerPrivacyClass.sensitive,
              categoryOptions: categories,
              defaultAggregation: metric.defaultAggregation,
            ),
          );
        }
        await widget.commands.addRichTracker(
          TrackerDraft(
            name: name,
            privacyClass: _privacyClass,
            templateId: _templateId,
            templateRevision: _templateRevision,
            metrics: metricDrafts,
          ),
        );
      }
      TallyHaptics.logEntry();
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

  String _uniqueKey(String candidate, int index, Set<String> used) {
    final normalized = candidate.toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9_]'),
      '_',
    );
    var base = RegExp(r'^[a-z]').hasMatch(normalized)
        ? normalized
        : 'metric_${index + 1}';
    if (base.length > 60) base = base.substring(0, 60);
    var key = base;
    var suffix = 2;
    while (!used.add(key)) {
      key = '${base}_$suffix';
      suffix++;
    }
    return key;
  }

  String _kindLabel(AppLocalizations strings, MetricKind kind) =>
      switch (kind) {
        MetricKind.number => strings.kindNumber,
        MetricKind.counter => strings.kindCounter,
        MetricKind.duration => strings.kindDuration,
        MetricKind.distance => strings.kindDistance,
        MetricKind.mass => strings.kindMass,
        MetricKind.energy => strings.kindEnergy,
        MetricKind.boolean => strings.kindBoolean,
        MetricKind.category => strings.kindCategory,
        MetricKind.text => strings.kindText,
        MetricKind.datetime => strings.kindDatetime,
      };

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final media = MediaQuery.of(context);
    final availableHeight = (media.size.height * 0.88 - media.viewInsets.bottom)
        .clamp(260.0, 720.0);

    return PopScope(
      canPop: !_saving,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: availableHeight),
        child: _step == 0
            ? _buildStepOne(context, strings)
            : _buildStepTwo(context, strings),
      ),
    );
  }

  Widget _buildStepOne(BuildContext context, AppLocalizations strings) {
    final t = context.tallyTokens;
    final localeCode = Localizations.localeOf(context).languageCode;

    final tiles = <Widget>[
      for (final template in mvpTrackerTemplates)
        TemplateTile(
          title: template.titleForLocale(localeCode),
          icon: trackerIconFor(
            keyOrName: template.key,
            kind: template.metrics.first.kind,
          ),
          subtitle: template.isSensitive ? strings.privateBadge : null,
          onTap: () => _selectTemplate(template),
        ),
      TemplateTile(
        title: strings.customTemplateLabel,
        icon: LucideIcons.plus,
        onTap: _selectCustom,
      ),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                strings.addTrackerSheetTitle,
                style: TallyTypography.sectionTitle(t),
              ),
            ),
            IconButton(
              tooltip: strings.cancel,
              onPressed: () => Navigator.of(context).pop(),
              icon: Icon(LucideIcons.x, size: 20, color: t.icon),
            ),
          ],
        ),
        const SizedBox(height: TallySpacing.sm),
        Flexible(
          child: SingleChildScrollView(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final tileWidth =
                    (constraints.maxWidth - TallySpacing.cardGap) / 2;
                return Wrap(
                  spacing: TallySpacing.cardGap,
                  runSpacing: TallySpacing.cardGap,
                  children: [
                    for (final tile in tiles)
                      SizedBox(width: tileWidth, child: tile),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStepTwo(BuildContext context, AppLocalizations strings) {
    final t = context.tallyTokens;
    final localeCode = Localizations.localeOf(context).languageCode;
    final selected = _selectedTemplate;
    final lockedPrivate = selected?.isSensitive ?? false;
    final templateLabel = selected == null
        ? strings.customTemplateLabel
        : selected.titleForLocale(localeCode);
    final templateIcon = selected == null
        ? LucideIcons.plus
        : trackerIconFor(
            keyOrName: selected.key,
            kind: selected.metrics.first.kind,
          );

    return Form(
      key: _form,
      child: FocusScope(
        canRequestFocus: !_saving,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(templateIcon, size: 20, color: t.accent),
                const SizedBox(width: TallySpacing.xs),
                Expanded(
                  child: Text(
                    templateLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TallyTypography.sectionTitle(t),
                  ),
                ),
                TextButton(
                  onPressed: _saving ? null : () => setState(() => _step = 0),
                  child: Text(
                    strings.changeTemplateAction,
                    style: TallyTypography.label(t, color: t.textSecondary),
                  ),
                ),
                IconButton(
                  tooltip: strings.cancel,
                  onPressed: _saving ? null : () => Navigator.of(context).pop(),
                  icon: Icon(LucideIcons.x, size: 20, color: t.icon),
                ),
              ],
            ),
            const SizedBox(height: TallySpacing.sm),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _nameController,
                      autofocus: true,
                      decoration: InputDecoration(
                        labelText: strings.trackerName,
                        hintText: strings.trackerNamePlaceholder,
                      ),
                      textInputAction: TextInputAction.done,
                      validator: (value) => (value ?? '').trim().isEmpty
                          ? strings.missingName
                          : null,
                    ),
                    const SizedBox(height: TallySpacing.sm),
                    AppCard(
                      padding: EdgeInsets.zero,
                      child: ListRow(
                        title: strings.onlyVisibleToMe,
                        leadingIcon: lockedPrivate
                            ? LucideIcons.lock
                            : LucideIcons.eyeOff,
                        showChevron: false,
                        trailing: Switch(
                          value:
                              lockedPrivate ||
                              _privacyClass == TrackerPrivacyClass.sensitive,
                          onChanged: lockedPrivate
                              ? null
                              : (value) => setState(() {
                                  _privacyClass = value
                                      ? TrackerPrivacyClass.sensitive
                                      : TrackerPrivacyClass.normal;
                                }),
                        ),
                      ),
                    ),
                    const SizedBox(height: TallySpacing.xs),
                    AppCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ListRow(
                            title: strings.customizeMetricsLabel,
                            leadingIcon: LucideIcons.slidersHorizontal,
                            trailing: Icon(
                              _customizeExpanded
                                  ? LucideIcons.chevronDown
                                  : LucideIcons.chevronRight,
                              size: 18,
                              color: t.textSecondary,
                            ),
                            onTap: () => setState(
                              () => _customizeExpanded = !_customizeExpanded,
                            ),
                          ),
                          if (_customizeExpanded) ...[
                            Divider(height: 1, thickness: 1, color: t.border),
                            Padding(
                              padding: const EdgeInsets.all(
                                TallySpacing.cardPadding,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (final (index, metric)
                                      in _metrics.indexed) ...[
                                    if (index > 0)
                                      const Divider(height: TallySpacing.lg),
                                    _buildMetricEditor(
                                      context,
                                      strings,
                                      index,
                                      metric,
                                    ),
                                  ],
                                  const SizedBox(height: TallySpacing.xs),
                                  GhostButton(
                                    label: strings.addMetric,
                                    icon: LucideIcons.plus,
                                    onPressed: _addMetric,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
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
            const SizedBox(height: TallySpacing.md),
            PrimaryButton(
              label: _saving ? strings.saving : strings.create,
              expand: true,
              onPressed: _saving ? null : _save,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricEditor(
    BuildContext context,
    AppLocalizations strings,
    int index,
    _EditableMetric metric,
  ) {
    final showUnitField =
        metric.kind == MetricKind.number ||
        canonicalUnitForKind(metric.kind) != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!metric.isDefaultLegacy || _metrics.length > 1) ...[
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<MetricKind>(
                  initialValue: metric.kind,
                  decoration: InputDecoration(labelText: strings.metricType),
                  items: [
                    for (final kind in MetricKind.values)
                      DropdownMenuItem(
                        value: kind,
                        child: Text(_kindLabel(strings, kind)),
                      ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      metric.isDefaultLegacy = false;
                      metric.kind = value;
                      metric.precision = maxPrecisionForKind(value) > 2
                          ? 2
                          : maxPrecisionForKind(value);
                      metric.minValue = value.isNumeric
                          ? ExactDecimal.zero
                          : null;
                      metric.maxValue = null;
                      metric.defaultAggregation = null;
                      final canonical = canonicalUnitForKind(value);
                      if (canonical != null) {
                        metric.unitController.text = canonical;
                      }
                    });
                  },
                ),
              ),
              if (_metrics.length > 1)
                IconButton(
                  tooltip: strings.removeMetric,
                  onPressed: () => _removeMetric(index),
                  icon: Icon(
                    LucideIcons.trash2,
                    size: 18,
                    color: context.tallyTokens.textSecondary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: TallySpacing.xs),
          TextFormField(
            controller: metric.labelController,
            decoration: InputDecoration(labelText: strings.metricLabel),
            validator: (value) => (value ?? '').trim().isEmpty
                ? strings.missingMetricLabel
                : null,
          ),
          const SizedBox(height: TallySpacing.xs),
        ],
        if (showUnitField)
          TextFormField(
            controller: metric.unitController,
            decoration: InputDecoration(labelText: strings.unit),
            validator: (value) =>
                metric.kind == MetricKind.number && (value ?? '').trim().isEmpty
                ? strings.missingUnit
                : null,
          ),
        if (metric.kind == MetricKind.category) ...[
          const SizedBox(height: TallySpacing.xs),
          TextFormField(
            controller: metric.categoryController,
            decoration: InputDecoration(
              labelText: strings.categoryOptionsLabel,
            ),
            validator: (value) {
              final options = (value ?? '')
                  .split(',')
                  .map((item) => item.trim())
                  .where((item) => item.isNotEmpty)
                  .toList();
              return options.isEmpty ? strings.missingCategoryOptions : null;
            },
          ),
        ],
        if (!metric.isDefaultLegacy || _metrics.length > 1)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              strings.requiredMetric,
              style: TallyTypography.body(context.tallyTokens),
            ),
            value: metric.isRequired,
            onChanged: (value) =>
                setState(() => metric.isRequired = value ?? false),
          ),
      ],
    );
  }
}
