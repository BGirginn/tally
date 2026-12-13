import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../core/components/tally_components.dart';
import '../../core/theme/tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import '../analytics/analytics_registry.dart';
import '../groups/group_controller.dart';
import 'domain/metric_catalog.dart';
import 'domain/tracking_models.dart';
import 'tracking_controller.dart';
import 'typed_entry_dialog.dart' show ShareTarget, isLegacySingleNumericTracker;

class LatestFeedLogNotifier extends Notifier<({int trackerId, int revision})?> {
  @override
  ({int trackerId, int revision})? build() => null;

  void markLogged(int trackerId) {
    state = (trackerId: trackerId, revision: (state?.revision ?? 0) + 1);
  }
}

final latestFeedLogProvider =
    NotifierProvider<LatestFeedLogNotifier, ({int trackerId, int revision})?>(
      LatestFeedLogNotifier.new,
    );

/// Bottom sheet for quick logging from the `+` FAB or any tracker card.
Future<void> showLogSheet(BuildContext context, {int? initialTrackerId}) =>
    showTallySheet<void>(
      context,
      builder: (_) => LogSheet(initialTrackerId: initialTrackerId),
    );

class LogSheet extends ConsumerStatefulWidget {
  const LogSheet({super.key, this.initialTrackerId});

  final int? initialTrackerId;

  @override
  ConsumerState<LogSheet> createState() => _LogSheetState();
}

class _LogSheetState extends ConsumerState<LogSheet> {
  final _form = GlobalKey<FormState>();
  final _primaryNumericController = TextEditingController();
  final _primaryTextController = TextEditingController();
  final _secondaryControllers = <String, TextEditingController>{};
  final _noteController = TextEditingController();
  final _selectedShares = <String>{};

  int? _selectedTrackerId;
  bool _boolValue = true;
  String? _categoryValue;
  bool _noteExpanded = false;
  bool _saving = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _selectedTrackerId = widget.initialTrackerId;
  }

  @override
  void dispose() {
    _primaryNumericController.dispose();
    _primaryTextController.dispose();
    for (final c in _secondaryControllers.values) {
      c.dispose();
    }
    _noteController.dispose();
    super.dispose();
  }

  void _selectTracker(Tracker tracker) {
    if (_selectedTrackerId == tracker.id) return;
    setState(() {
      _selectedTrackerId = tracker.id;
      _primaryNumericController.clear();
      _primaryTextController.clear();
      for (final c in _secondaryControllers.values) {
        c.dispose();
      }
      _secondaryControllers.clear();
      _boolValue = true;
      _categoryValue = tracker.primaryMetric.categoryOptions?.firstOrNull;
      _selectedShares.clear();
      _failed = false;
    });
  }

  TextEditingController _secondaryControllerFor(MetricDefinition metric) =>
      _secondaryControllers.putIfAbsent(metric.key, TextEditingController.new);

  List<int> _quickIncrementsFor(MetricDefinition metric) {
    final unit = metric.unit.toLowerCase().trim();
    if (unit.contains('ml')) return const [100, 250, 500];
    if (metric.kind == MetricKind.duration &&
        (unit == 'min' || unit == 'dk' || unit == 'm')) {
      return const [5, 15, 30];
    }
    if (metric.kind == MetricKind.duration && (unit == 's' || unit == 'sn')) {
      return const [60, 300, 900];
    }
    return const [1, 5, 10];
  }

  void _incrementBy(int delta, MetricDefinition metric) {
    final raw = _primaryNumericController.text.trim().replaceAll(',', '.');
    final current = ExactDecimal.tryParse(
      raw.isEmpty ? '0' : raw,
      maxScale: metric.precision,
    );
    final deltaDecimal =
        ExactDecimal.tryParse('$delta', maxScale: metric.precision) ??
        ExactDecimal.zero;
    final next = (current ?? ExactDecimal.zero) + deltaDecimal;
    setState(() {
      _primaryNumericController.text = next.toCanonicalString();
    });
  }

  List<ShareTarget> _compatibleShareTargets(
    Tracker tracker,
    List<dynamic> groups,
  ) {
    if (tracker.isSensitive) return const [];
    final primary = tracker.primaryMetric;
    if (!primary.kind.isNumeric) return const [];
    final targets = <ShareTarget>[];
    for (final group in groups) {
      for (final gt in group.trackers) {
        if (!gt.joinedByCurrentUser || !gt.allowsGroupSharing) continue;
        final matchesKind = gt.metricKind == primary.kind;
        final matchesDimension =
            primary.kind != MetricKind.number ||
            gt.dimensionKey == primary.dimensionKey ||
            gt.unit == primary.unit;
        if (matchesKind && matchesDimension) {
          targets.add((
            groupId: group.id as String,
            groupName: group.name as String,
            groupTrackerId: gt.id as String,
            groupTrackerName: gt.name as String,
          ));
        }
      }
    }
    return targets;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final t = context.tallyTokens;
    final view = ref.watch(trackingProvider);
    final groups = ref.watch(groupsProvider);
    final activeTrackers = view.trackers.where((tr) => !tr.isArchived).toList();
    if (activeTrackers.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(TallySpacing.lg),
        child: Text(
          strings.noTrackers,
          style: TallyTypography.body(t, color: t.textSecondary),
        ),
      );
    }

    final recentTrackerId = view.entries
        .where((e) => activeTrackers.any((tr) => tr.id == e.trackerId))
        .firstOrNull
        ?.trackerId;
    final selected =
        activeTrackers.where((tr) => tr.id == _selectedTrackerId).firstOrNull ??
        activeTrackers.where((tr) => tr.id == recentTrackerId).firstOrNull ??
        activeTrackers.first;

    final primary = selected.primaryMetric;
    final secondaryMetrics = selected.metrics.skip(1).toList();
    final shareTargets = _compatibleShareTargets(selected, groups);
    final increments = _quickIncrementsFor(primary);
    final media = MediaQuery.of(context);
    final availableHeight = (media.size.height * 0.88 - media.viewInsets.bottom)
        .clamp(260.0, 720.0);

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: availableHeight),
      child: Form(
        key: _form,
        child: FocusScope(
          canRequestFocus: !_saving,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      strings.quickEntryTitle,
                      style: TallyTypography.sectionTitle(t),
                    ),
                  ),
                  IconButton(
                    tooltip: strings.cancel,
                    onPressed: _saving
                        ? null
                        : () => Navigator.of(context).pop(),
                    icon: Icon(LucideIcons.x, size: 20, color: t.icon),
                  ),
                ],
              ),
              const SizedBox(height: TallySpacing.xs),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final tr in activeTrackers) ...[
                      AppCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: TallySpacing.sm,
                          vertical: TallySpacing.xs,
                        ),
                        elevated: tr.id != selected.id,
                        highlighted: tr.id == selected.id,
                        onTap: _saving ? null : () => _selectTracker(tr),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            StreakAvatar(
                              name: tr.name,
                              size: 28,
                              hasStreakRing: tr.id == selected.id,
                            ),
                            const SizedBox(width: TallySpacing.xs),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 112),
                              child: Text(
                                tr.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TallyTypography.label(
                                  t,
                                  color: tr.id == selected.id
                                      ? t.textPrimary
                                      : t.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: TallySpacing.xs),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: TallySpacing.md),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildPrimaryInput(context, strings, primary),
                      if (secondaryMetrics.isNotEmpty) ...[
                        const SizedBox(height: TallySpacing.md),
                        for (final metric in secondaryMetrics) ...[
                          _buildSecondaryField(context, strings, metric),
                          const SizedBox(height: TallySpacing.sm),
                        ],
                      ],
                      if (primary.kind.isNumeric) ...[
                        const SizedBox(height: TallySpacing.md),
                        Wrap(
                          spacing: TallySpacing.xs,
                          runSpacing: TallySpacing.xs,
                          alignment: WrapAlignment.center,
                          children: [
                            for (final inc in increments)
                              AppChip(
                                label: '+$inc',
                                onTap: _saving
                                    ? null
                                    : () => _incrementBy(inc, primary),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: TallySpacing.md),
                      if (!_noteExpanded)
                        AppCard(
                          padding: EdgeInsets.zero,
                          child: ListRow(
                            title: strings.addOptionalNote,
                            leadingIcon: LucideIcons.fileText,
                            showChevron: false,
                            onTap: _saving
                                ? null
                                : () => setState(() => _noteExpanded = true),
                          ),
                        )
                      else
                        TextField(
                          controller: _noteController,
                          maxLines: 1,
                          autofocus: true,
                          textInputAction: TextInputAction.done,
                          decoration: InputDecoration(
                            labelText: strings.entryNote,
                            hintText: strings.addOptionalNote,
                          ),
                        ),
                      if (shareTargets.isNotEmpty) ...[
                        const SizedBox(height: TallySpacing.md),
                        Text(
                          strings.shareToGroups,
                          style: TallyTypography.label(t),
                        ),
                        const SizedBox(height: TallySpacing.xs),
                        Wrap(
                          spacing: TallySpacing.xs,
                          runSpacing: TallySpacing.xs,
                          children: [
                            for (final target in shareTargets)
                              AppChip(
                                label:
                                    '${target.groupName} · ${target.groupTrackerName}',
                                selected: _selectedShares.contains(
                                  target.groupTrackerId,
                                ),
                                onTap: _saving
                                    ? null
                                    : () => setState(() {
                                        if (_selectedShares.contains(
                                          target.groupTrackerId,
                                        )) {
                                          _selectedShares.remove(
                                            target.groupTrackerId,
                                          );
                                        } else {
                                          _selectedShares.add(
                                            target.groupTrackerId,
                                          );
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
              const SizedBox(height: TallySpacing.md),
              PrimaryButton(
                label: _saving ? strings.saving : strings.logAction,
                expand: true,
                onPressed: _saving
                    ? null
                    : () => _save(selected, [
                        primary,
                        ...secondaryMetrics,
                      ], shareTargets),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPrimaryInput(
    BuildContext context,
    AppLocalizations strings,
    MetricDefinition metric,
  ) {
    final t = context.tallyTokens;
    if (metric.kind == MetricKind.boolean) {
      return AppCard(
        padding: EdgeInsets.zero,
        child: ListRow(
          title: metric.label,
          showChevron: false,
          trailing: Switch(
            value: _boolValue,
            onChanged: _saving ? null : (v) => setState(() => _boolValue = v),
          ),
        ),
      );
    }
    if (metric.kind == MetricKind.category) {
      final options = metric.categoryOptions ?? const ['default'];
      final current = _categoryValue ?? options.first;
      return Wrap(
        spacing: TallySpacing.xs,
        runSpacing: TallySpacing.xs,
        alignment: WrapAlignment.center,
        children: [
          for (final opt in options)
            AppChip(
              label: opt,
              selected: current == opt,
              onTap: _saving
                  ? null
                  : () => setState(() => _categoryValue = opt),
            ),
        ],
      );
    }
    if (metric.kind == MetricKind.text || metric.kind == MetricKind.datetime) {
      return TextFormField(
        controller: _primaryTextController,
        decoration: InputDecoration(labelText: metric.label),
        validator: (value) {
          final raw = (value ?? '').trim();
          if (metric.isRequired && raw.isEmpty) {
            return strings.missingRequiredValue;
          }
          if (metric.kind == MetricKind.datetime &&
              raw.isNotEmpty &&
              DateTime.tryParse(raw) == null) {
            return strings.invalidTypedValue;
          }
          return null;
        },
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextFormField(
          controller: _primaryNumericController,
          textAlign: TextAlign.center,
          style: TallyTypography.metricInput(t),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          cursorColor: t.accent,
          decoration: InputDecoration(
            hintText: '0',
            hintStyle: TallyTypography.metricInput(t, color: t.textSecondary),
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            contentPadding: EdgeInsets.zero,
          ),
          validator: (value) {
            final raw = (value ?? '').trim();
            if (raw.isEmpty) {
              return metric.isRequired ? strings.invalidAmount : null;
            }
            final parsed = ExactDecimal.tryParse(
              raw.replaceAll(',', '.'),
              maxScale: metric.precision,
            );
            if (parsed == null) return strings.invalidAmount;
            if (metric.minValue != null &&
                parsed.compareTo(metric.minValue!) < 0) {
              return strings.invalidAmount;
            }
            if (metric.maxValue != null &&
                parsed.compareTo(metric.maxValue!) > 0) {
              return strings.invalidAmount;
            }
            return null;
          },
        ),
        if (metric.unit.isNotEmpty) ...[
          const SizedBox(height: TallySpacing.xxs),
          Text(
            metric.unit,
            style: TallyTypography.caption(t),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }

  Widget _buildSecondaryField(
    BuildContext context,
    AppLocalizations strings,
    MetricDefinition metric,
  ) {
    final unitSuffix = metric.unit.isEmpty ? null : metric.unit;
    return TextFormField(
      controller: _secondaryControllerFor(metric),
      keyboardType: metric.kind.isNumeric
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      decoration: InputDecoration(
        labelText: metric.label,
        suffixText: unitSuffix,
      ),
      validator: (value) {
        final raw = (value ?? '').trim();
        if (raw.isEmpty) {
          return metric.isRequired ? strings.missingRequiredValue : null;
        }
        if (metric.kind.isNumeric) {
          final parsed = ExactDecimal.tryParse(
            raw.replaceAll(',', '.'),
            maxScale: metric.precision,
          );
          if (parsed == null) return strings.invalidAmount;
        }
        return null;
      },
    );
  }

  Future<void> _save(
    Tracker tracker,
    List<MetricDefinition> metrics,
    List<ShareTarget> shareTargets,
  ) async {
    if (_saving || !(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _failed = false;
    });
    final commands = ref.read(trackingProvider.notifier);
    final groupCommands = ref.read(groupsProvider.notifier);
    final analytics = ref.read(analyticsRecorderProvider);
    final navigator = Navigator.of(context);
    final occurredAt = commands.currentTime();
    final note = _noteController.text.trim().isEmpty
        ? null
        : _noteController.text.trim();

    try {
      final values = <String, TypedMetricValue>{};
      for (var i = 0; i < metrics.length; i++) {
        final metric = metrics[i];
        if (i == 0) {
          if (metric.kind == MetricKind.boolean) {
            values[metric.key] = BooleanMetricValue(_boolValue);
          } else if (metric.kind == MetricKind.category) {
            values[metric.key] = CategoryMetricValue(
              _categoryValue ??
                  (metric.categoryOptions ?? const ['default']).first,
            );
          } else if (metric.kind == MetricKind.text) {
            values[metric.key] = TextMetricValue(
              _primaryTextController.text.trim(),
            );
          } else if (metric.kind == MetricKind.datetime) {
            values[metric.key] = DateTimeMetricValue(
              DateTime.tryParse(_primaryTextController.text.trim()) ??
                  occurredAt,
            );
          } else {
            final parsed = ExactDecimal.tryParse(
              _primaryNumericController.text.trim().replaceAll(',', '.'),
              maxScale: metric.precision,
            );
            if (parsed != null) values[metric.key] = NumericMetricValue(parsed);
          }
        } else {
          final raw = _secondaryControllerFor(metric).text.trim();
          if (raw.isEmpty) continue;
          if (metric.kind.isNumeric) {
            final parsed = ExactDecimal.tryParse(
              raw.replaceAll(',', '.'),
              maxScale: metric.precision,
            );
            if (parsed != null) values[metric.key] = NumericMetricValue(parsed);
          } else {
            values[metric.key] = TextMetricValue(raw);
          }
        }
      }

      final primary = tracker.primaryMetric;
      final primaryValue = values[primary.key];
      if (isLegacySingleNumericTracker(tracker) &&
          note == null &&
          primaryValue is NumericMetricValue) {
        final hundredths = primaryValue.value.toHundredthsOrNull();
        if (hundredths != null) {
          await commands.addEntry(tracker, hundredths);
        } else {
          await commands.addTypedEntry(
            tracker,
            values,
            occurredAt: occurredAt,
            note: note,
          );
        }
      } else {
        await commands.addTypedEntry(
          tracker,
          values,
          occurredAt: occurredAt,
          note: note,
        );
      }

      if (_selectedShares.isNotEmpty && primaryValue is NumericMetricValue) {
        final sharedEntryId = const Uuid().v4();
        for (final target in shareTargets) {
          if (!_selectedShares.contains(target.groupTrackerId)) continue;
          await groupCommands.shareContribution(
            groupId: target.groupId,
            groupTrackerId: target.groupTrackerId,
            entryId: sharedEntryId,
            amount: primaryValue.value,
            occurredAtUtc: occurredAt.toUtc(),
          );
        }
      }

      analytics.record(
        TallyAnalyticsEvent.entryLogged,
        properties: {
          'metric_kind': primary.kind.name,
          'shared_count': _selectedShares.length,
        },
        isSensitiveContext: tracker.isSensitive,
      );
      ref.read(latestFeedLogProvider.notifier).markLogged(tracker.id);
      TallyHaptics.logEntry();
      if (mounted) navigator.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _failed = true;
      });
    }
  }
}
