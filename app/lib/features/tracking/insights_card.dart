import 'package:material_ui/material_ui.dart';

import '../../core/components/tally_components.dart';
import '../../core/design/tally_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import 'domain/insights_engine.dart';
import 'domain/metric_catalog.dart';
import 'domain/tracking_models.dart';
import 'domain/unit_preferences.dart';

class InsightsCard extends StatefulWidget {
  const InsightsCard({
    super.key,
    required this.tracker,
    required this.entries,
    required this.now,
    this.restDays = const {},
    this.unitSystem = UnitSystem.metric,
    this.monthlyTarget,
  });

  final Tracker tracker;
  final Iterable<TrackingEntry> entries;
  final DateTime now;
  final Set<DateTime> restDays;
  final UnitSystem unitSystem;
  final ExactDecimal? monthlyTarget;

  @override
  State<InsightsCard> createState() => _InsightsCardState();
}

class _InsightsCardState extends State<InsightsCard> {
  int _windowDays = 28;
  bool _showDataTable = false;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final t = context.tallyTokens;
    final insights = computeTrackerInsights(
      widget.tracker,
      widget.entries,
      widget.now,
      restDays: widget.restDays,
    );
    final sep = strings.decimalSeparator;
    final primary = widget.tracker.primaryMetric;
    final unit = primary.unit;

    String formatAmount(ExactDecimal decimal) {
      if (primary.kind == MetricKind.distance ||
          primary.kind == MetricKind.mass) {
        return formatDisplayMeasurement(
          canonicalValue: decimal,
          kind: primary.kind,
          canonicalUnit: unit,
          system: widget.unitSystem,
          decimalSeparator: sep,
        );
      }
      final numText = decimal.format(decimalSeparator: sep);
      return unit.isEmpty ? numText : '$numText $unit';
    }

    final pace = widget.monthlyTarget == null
        ? null
        : computeMonthlyPaceProjection(
            widget.tracker,
            widget.entries,
            widget.monthlyTarget!,
            widget.now,
          );

    final dailyTotals = <DateTime, ExactDecimal>{};
    for (final e in widget.entries) {
      if (e.trackerId != widget.tracker.id) continue;
      final d = e.recordedAt.toLocal();
      final dayKey = DateTime(d.year, d.month, d.day);
      final raw = e.values[primary.key];
      ExactDecimal amount = ExactDecimal.zero;
      if (raw is NumericMetricValue) {
        amount = raw.value;
      } else if (raw is BooleanMetricValue && raw.value) {
        amount = ExactDecimal.fromBigInt(BigInt.one);
      } else if (raw == null && e.hundredths > 0) {
        amount = ExactDecimal.fromScaled(BigInt.from(e.hundredths), scale: 2);
      }
      final prev = dailyTotals[dayKey];
      dailyTotals[dayKey] = prev == null ? amount : prev + amount;
    }

    final todayLocal = DateTime(
      widget.now.year,
      widget.now.month,
      widget.now.day,
    );
    final chartDays = [
      for (var i = _windowDays - 1; i >= 0; i--)
        todayLocal.subtract(Duration(days: i)),
    ];
    final recent14 = chartDays.length > 14
        ? chartDays.sublist(chartDays.length - 14)
        : chartDays;
    final maxBarVal = recent14
        .map(
          (d) =>
              double.tryParse(dailyTotals[d]?.toCanonicalString() ?? '0') ?? 0,
        )
        .fold<double>(0.0, (a, b) => a > b ? a : b);

    final daysInMonth = DateTime(widget.now.year, widget.now.month + 1, 0).day;
    final firstWeekdayOffset =
        (DateTime(widget.now.year, widget.now.month, 1).weekday - 1) % 7;
    final todayKey = DateTime(
      widget.now.year,
      widget.now.month,
      widget.now.day,
    );
    final weekdayHeaders = [
      _weekdayShort(strings.weekdayMon),
      _weekdayShort(strings.weekdayTue),
      _weekdayShort(strings.weekdayWed),
      _weekdayShort(strings.weekdayThu),
      _weekdayShort(strings.weekdayFri),
      _weekdayShort(strings.weekdaySat),
      _weekdayShort(strings.weekdaySun),
    ];

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.insights_outlined, size: 18, color: t.accent),
              const SizedBox(width: TallySpacing.xs),
              Expanded(
                child: Text(
                  strings.insightsTitle,
                  style: TallyTypography.cardTitle(t),
                ),
              ),
            ],
          ),
          const SizedBox(height: TallySpacing.sm),
          TallyResponsiveGrid(
            children: [
              _statTile(
                t: t,
                bg: t.accentPillBg,
                fg: t.accent,
                icon: Icons.local_fire_department_outlined,
                label: strings.currentStreakLabel(insights.currentStreakDays),
              ),
              _statTile(
                t: t,
                bg: t.surface2,
                fg: t.textPrimary,
                icon: Icons.emoji_events_outlined,
                label: strings.longestStreakLabel(insights.longestStreakDays),
              ),
              if (insights.personalRecord != null)
                _statTile(
                  t: t,
                  bg: t.surface2,
                  fg: t.textPrimary,
                  icon: Icons.military_tech_outlined,
                  label: strings.personalRecordLabel(
                    formatAmount(insights.personalRecord!),
                  ),
                ),
            ],
          ),
          if (insights.badges.isNotEmpty) ...[
            const SizedBox(height: TallySpacing.sm),
            Wrap(
              spacing: TallySpacing.xs,
              runSpacing: TallySpacing.xs,
              children: [
                for (final badge in insights.badges)
                  TallyChip(
                    compact: true,
                    selected: true,
                    icon: Icons.workspace_premium_outlined,
                    label: strings.milestoneBadgeDays(badge.requiredDays),
                  ),
              ],
            ),
          ],
          if (insights.mostProductiveWeekday != null &&
              insights.mostProductiveDayAvg != null) ...[
            const SizedBox(height: TallySpacing.sm),
            Text(
              strings.productiveDayLabel(
                _weekdayLabel(strings, insights.mostProductiveWeekday!),
                formatAmount(insights.mostProductiveDayAvg!),
              ),
              style: TallyTypography.caption(t),
            ),
          ],
          if (pace != null) ...[
            const SizedBox(height: TallySpacing.xs),
            Text(
              strings.paceProjectionLabel(
                formatAmount(pace.projectedTotal),
                pace.projectedPercent,
              ),
              style: TallyTypography.caption(t),
            ),
          ],
          const SizedBox(height: TallySpacing.md),
          Wrap(
            spacing: TallySpacing.xs,
            runSpacing: TallySpacing.xs,
            children: [
              for (final period in [
                (7, strings.chartPeriod7d),
                (28, strings.chartPeriod30d),
                (90, strings.chartPeriod90d),
              ])
                TallyChip(
                  compact: true,
                  label: period.$2,
                  selected: _windowDays == period.$1,
                  onTap: () => setState(() => _windowDays = period.$1),
                ),
              TallyChip(
                compact: true,
                icon: _showDataTable
                    ? Icons.bar_chart_outlined
                    : Icons.table_rows_outlined,
                label: _showDataTable
                    ? strings.viewModeChart
                    : strings.viewModeTable,
                selected: _showDataTable,
                onTap: () => setState(() => _showDataTable = !_showDataTable),
              ),
            ],
          ),
          const SizedBox(height: TallySpacing.md),
          if (_showDataTable)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final day in recent14.reversed)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: TallySpacing.xs / 2,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${day.day.toString().padLeft(2, '0')}.${day.month.toString().padLeft(2, '0')}.${day.year}',
                          style: TallyTypography.caption(
                            t,
                            color: t.textPrimary,
                          ),
                        ),
                        Text(
                          dailyTotals[day] == null
                              ? strings.noDataLabel
                              : formatAmount(dailyTotals[day]!),
                          style: TallyTypography.caption(
                            t,
                            color: dailyTotals[day] == null
                                ? t.textSecondary
                                : t.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            )
          else ...[
            Container(
              padding: const EdgeInsets.fromLTRB(
                TallySpacing.xs,
                TallySpacing.sm,
                TallySpacing.xs,
                TallySpacing.xs,
              ),
              decoration: BoxDecoration(
                color: t.surface2,
                borderRadius: TallyRadii.innerRadius,
                border: Border.all(color: t.border),
              ),
              child: SizedBox(
                height: 76,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final day in recent14)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: TallySpacing.xxs / 2,
                          ),
                          child: Semantics(
                            label: dailyTotals[day] == null
                                ? '${day.day}/${day.month}: ${strings.noDataLabel}'
                                : '${day.day}/${day.month}: ${formatAmount(dailyTotals[day]!)}',
                            child: FractionallySizedBox(
                              heightFactor: dailyTotals[day] == null
                                  ? 0.08
                                  : (maxBarVal <= 0
                                        ? 0.16
                                        : ((double.tryParse(
                                                        dailyTotals[day]!
                                                            .toCanonicalString(),
                                                      ) ??
                                                      0) /
                                                  maxBarVal)
                                              .clamp(0.16, 1.0)),
                              alignment: Alignment.bottomCenter,
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(6),
                                    bottom: Radius.circular(2),
                                  ),
                                  color: dailyTotals[day] == null
                                      ? t.border
                                      : (dailyTotals[day]!.isZero
                                            ? t.borderGlass
                                            : t.accent),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: TallySpacing.md),
            Text(strings.last28DaysLabel, style: TallyTypography.label(t)),
            const SizedBox(height: TallySpacing.xs),
            Column(
              children: [
                for (var row = 0; row < 4; row++)
                  Padding(
                    padding: EdgeInsets.only(
                      bottom: row < 3 ? TallySpacing.xxs + 2 : 0,
                    ),
                    child: Row(
                      children: [
                        for (var col = 0; col < 7; col++) ...[
                          Expanded(
                            child: Builder(
                              builder: (context) {
                                final idx = row * 7 + col;
                                if (idx >= insights.last28Days.length) {
                                  return const SizedBox.shrink();
                                }
                                final cell = insights.last28Days[idx];
                                return Tooltip(
                                  message: cell.total == null
                                      ? strings.noDataLabel
                                      : formatAmount(cell.total!),
                                  child: AspectRatio(
                                    aspectRatio: 1.25,
                                    child: Container(
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(6),
                                        border: cell.total == null
                                            ? Border.all(color: t.border)
                                            : (cell.total!.isZero
                                                  ? Border.all(
                                                      color: t.borderGlass,
                                                      width: 1.5,
                                                    )
                                                  : null),
                                        color: cell.total == null
                                            ? t.surface
                                            : (cell.total!.isZero
                                                  ? t.surface2
                                                  : t.accent),
                                      ),
                                      child: cell.total == null
                                          ? Text(
                                              '–',
                                              style: TallyTypography.micro(t),
                                            )
                                          : (cell.total!.isZero
                                                ? Text(
                                                    '0',
                                                    style:
                                                        TallyTypography.micro(
                                                          t,
                                                          color: t.textPrimary,
                                                        ),
                                                  )
                                                : null),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          if (col < 6)
                            const SizedBox(width: TallySpacing.xxs + 2),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: TallySpacing.xs),
            Wrap(
              spacing: TallySpacing.sm,
              runSpacing: TallySpacing.xxs,
              children: [
                Text(
                  strings.heatmapNoDataLegend,
                  style: TallyTypography.caption(t),
                ),
                Text(
                  strings.heatmapZeroLegend,
                  style: TallyTypography.caption(t),
                ),
              ],
            ),
            const SizedBox(height: TallySpacing.md),
            Text(strings.monthCalendarTitle, style: TallyTypography.label(t)),
            const SizedBox(height: TallySpacing.xs),
            Row(
              children: [
                for (final hdr in weekdayHeaders)
                  Expanded(
                    child: Center(
                      child: Text(hdr, style: TallyTypography.micro(t)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: TallySpacing.xxs + 2),
            Column(
              children: [
                for (
                  var start = 0;
                  start < firstWeekdayOffset + daysInMonth;
                  start += 7
                )
                  Padding(
                    padding: const EdgeInsets.only(
                      bottom: TallySpacing.xxs + 1,
                    ),
                    child: Row(
                      children: [
                        for (var col = 0; col < 7; col++) ...[
                          Expanded(
                            child: Builder(
                              builder: (context) {
                                final dayNum =
                                    start + col - firstWeekdayOffset + 1;
                                if (dayNum < 1 || dayNum > daysInMonth) {
                                  return const SizedBox(height: 30);
                                }
                                final cellDate = DateTime(
                                  widget.now.year,
                                  widget.now.month,
                                  dayNum,
                                );
                                final isToday = cellDate == todayKey;
                                final val = dailyTotals[cellDate];
                                final bg = val == null
                                    ? t.surface
                                    : (val.isZero
                                          ? t.surface2
                                          : t.accentPillBg);
                                final fg = val == null
                                    ? t.textSecondary
                                    : (val.isZero ? t.textPrimary : t.accent);
                                return Tooltip(
                                  message: val == null
                                      ? strings.noDataLabel
                                      : formatAmount(val),
                                  child: Container(
                                    constraints: const BoxConstraints(
                                      minHeight: 30,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: TallySpacing.xxs,
                                    ),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: bg,
                                      borderRadius: BorderRadius.circular(8),
                                      border: isToday
                                          ? Border.all(
                                              color: t.accent,
                                              width: 1.8,
                                            )
                                          : Border.all(
                                              color: val == null
                                                  ? t.border
                                                  : t.borderGlass,
                                            ),
                                    ),
                                    child: Text(
                                      '$dayNum',
                                      style: TallyTypography.label(t, color: fg)
                                          .copyWith(
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          if (col < 6)
                            const SizedBox(width: TallySpacing.xxs + 1),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _statTile({
    required TallyTokens t,
    required Color bg,
    required Color fg,
    required IconData icon,
    required String label,
  }) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: TallySpacing.sm - 2,
      vertical: TallySpacing.sm - 2,
    ),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: TallyRadii.innerRadius,
      border: Border.all(color: t.border),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: fg),
        const SizedBox(width: TallySpacing.xxs + 2),
        Expanded(
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TallyTypography.label(
              t,
              color: fg,
            ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ),
      ],
    ),
  );

  String _weekdayShort(String full) =>
      full.length <= 2 ? full : full.substring(0, 2);

  String _weekdayLabel(AppLocalizations strings, int weekday) =>
      switch (weekday) {
        DateTime.monday => strings.weekdayMon,
        DateTime.tuesday => strings.weekdayTue,
        DateTime.wednesday => strings.weekdayWed,
        DateTime.thursday => strings.weekdayThu,
        DateTime.friday => strings.weekdayFri,
        DateTime.saturday => strings.weekdaySat,
        DateTime.sunday => strings.weekdaySun,
        _ => '',
      };
}
