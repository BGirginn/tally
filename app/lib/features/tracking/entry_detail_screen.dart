import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/components/tally_components.dart';
import '../../core/design/tally_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import '../groups/domain/group_models.dart';
import '../groups/group_controller.dart';
import 'domain/metric_catalog.dart';
import 'domain/tracking_models.dart';
import 'tracking_controller.dart';
import 'typed_entry_dialog.dart';

/// Screen #10: Individual entry details, edit/delete, provenance, and group shares.
class EntryDetailScreen extends ConsumerWidget {
  const EntryDetailScreen({
    super.key,
    required this.tracker,
    required this.entry,
  });

  final Tracker tracker;
  final TrackingEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final view = ref.watch(trackingProvider);
    final currentEntry =
        view.entries.where((item) => item.id == entry.id).firstOrNull ?? entry;
    final groups = ref.watch(groupsProvider);
    final groupCommands = ref.read(groupsProvider.notifier);

    final sharedIn = <({Group group, SharedContribution contribution})>[
      for (final group in groups)
        for (final contribution in group.contributions)
          if (entry.id != null && contribution.entryId == entry.id)
            (group: group, contribution: contribution),
    ];

    final metrics = tracker.metrics.isEmpty
        ? [tracker.primaryMetric]
        : tracker.metrics;
    final loc = MaterialLocalizations.of(context);
    final localDt = currentEntry.recordedAt.toLocal();
    final timeStr =
        '${loc.formatCompactDate(localDt)} ${loc.formatTimeOfDay(TimeOfDay.fromDateTime(localDt), alwaysUse24HourFormat: true)}';

    final sourceLabel = switch (currentEntry.source) {
      EntrySource.manual => strings.sourceManual,
      EntrySource.timer => strings.sourceTimer,
      EntrySource.importCsv => strings.sourceImportCsv,
      EntrySource.device => strings.sourceDevice,
      EntrySource.external => strings.sourceExternal,
    };

    final t = context.tallyTokens;
    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(
        title: Text(
          strings.entryDetailTitle,
          style: TallyTypography.sectionTitle(t),
        ),
        actions: [
          IconButton(
            tooltip: strings.edit,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => showTypedEntryDialog(
              context,
              title: strings.editEntry,
              tracker: tracker,
              defaultOccurredAt: currentEntry.recordedAt,
              existing: currentEntry,
              onSave: (values, occurredAt, note, _) => ref
                  .read(trackingProvider.notifier)
                  .updateTypedEntry(
                    currentEntry,
                    values,
                    occurredAt: occurredAt,
                    note: note,
                  ),
            ),
          ),
          IconButton(
            tooltip: strings.delete,
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () async {
              final navigator = Navigator.of(context);
              await ref
                  .read(trackingProvider.notifier)
                  .deleteEntry(currentEntry);
              if (context.mounted) navigator.pop();
            },
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: TallySpacing.contentMaxWidth,
          ),
          child: ListView(
            padding: const EdgeInsets.all(TallySpacing.screenH),
            children: [
              AppCard(
                elevated: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tracker.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TallyTypography.display(t),
                    ),
                    const SizedBox(height: TallySpacing.xs),
                    Text(timeStr, style: TallyTypography.caption(t)),
                    const SizedBox(height: TallySpacing.sm),
                    Wrap(
                      spacing: TallySpacing.xs,
                      runSpacing: TallySpacing.xs,
                      children: [
                        TallyChip(
                          compact: true,
                          selected: currentEntry.source == EntrySource.timer,
                          label: '${strings.entrySourceHeading}: $sourceLabel',
                        ),
                        if (currentEntry.editedAt != null)
                          TallyChip(compact: true, label: strings.editedTag),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: TallySpacing.cardGap),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.entryValuesHeading,
                      style: TallyTypography.cardTitle(t),
                    ),
                    const SizedBox(height: TallySpacing.xs),
                    for (final metric in metrics)
                      if (currentEntry.values.containsKey(metric.key))
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: TallySpacing.xs / 2,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  metric.label,
                                  style: TallyTypography.body(t),
                                ),
                              ),
                              MetricText(
                                compact: true,
                                value: _formatMetricValue(
                                  context,
                                  strings,
                                  metric,
                                  currentEntry.values[metric.key]!,
                                ),
                              ),
                            ],
                          ),
                        ),
                    if ((currentEntry.note ?? '').isNotEmpty) ...[
                      const Divider(),
                      Text(
                        strings.entryNote,
                        style: TallyTypography.label(t, color: t.textSecondary),
                      ),
                      const SizedBox(height: TallySpacing.xxs),
                      Text(currentEntry.note!, style: TallyTypography.body(t)),
                    ],
                  ],
                ),
              ),
              if (!tracker.isSensitive) ...[
                const SizedBox(height: TallySpacing.cardGap),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strings.shareToGroups,
                        style: TallyTypography.cardTitle(t),
                      ),
                      const SizedBox(height: TallySpacing.xs),
                      if (sharedIn.isEmpty)
                        Text(
                          strings.noGroupContributions,
                          style: TallyTypography.body(
                            t,
                            color: t.textSecondary,
                          ),
                        )
                      else
                        for (final item in sharedIn)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              item.group.name,
                              style: TallyTypography.cardTitle(t),
                            ),
                            subtitle: Text(
                              item.contribution.amount.format(
                                decimalSeparator: strings.decimalSeparator,
                              ),
                              style: TallyTypography.caption(t),
                            ),
                            trailing: SecondaryButton(
                              label: strings.revokeShareAction,
                              onPressed: () => groupCommands.revokeContribution(
                                item.group.id,
                                item.contribution.id,
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _formatMetricValue(
    BuildContext context,
    AppLocalizations strings,
    MetricDefinition metric,
    TypedMetricValue value,
  ) => switch (value) {
    NumericMetricValue(:final value) =>
      metric.unit.isEmpty
          ? value.format(decimalSeparator: strings.decimalSeparator)
          : '${value.format(decimalSeparator: strings.decimalSeparator)} ${metric.unit}',
    BooleanMetricValue(:final value) =>
      value ? strings.booleanYes : strings.booleanNo,
    CategoryMetricValue(:final optionKey) => optionKey,
    TextMetricValue(:final value) => value,
    DateTimeMetricValue(:final utcValue) => MaterialLocalizations.of(
      context,
    ).formatCompactDate(utcValue.toLocal()),
  };
}
