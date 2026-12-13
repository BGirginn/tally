import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/components/tally_components.dart';
import '../../core/design/tally_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import 'domain/insights_engine.dart';
import 'domain/tracking_models.dart';

/// Captures a real PNG byte buffer from a [RepaintBoundary] wrapped widget.
Future<Uint8List?> captureCardPngBytes(GlobalKey repaintKey) async {
  final renderObject = repaintKey.currentContext?.findRenderObject();
  if (renderObject is! RenderRepaintBoundary) return null;
  final image = await renderObject.toImage(pixelRatio: 2.0);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data?.buffer.asUint8List();
}

/// Shows a privacy-first shareable achievement card preview (hidden for sensitive trackers).
Future<void> showShareCardDialog(
  BuildContext context, {
  required Tracker tracker,
  required Iterable<TrackingEntry> entries,
  required DateTime now,
}) async {
  if (tracker.isSensitive) return;
  await showDialog<void>(
    context: context,
    builder: (_) =>
        _ShareCardDialog(tracker: tracker, entries: entries, now: now),
  );
}

class _ShareCardDialog extends StatefulWidget {
  const _ShareCardDialog({
    required this.tracker,
    required this.entries,
    required this.now,
  });

  final Tracker tracker;
  final Iterable<TrackingEntry> entries;
  final DateTime now;

  @override
  State<_ShareCardDialog> createState() => _ShareCardDialogState();
}

class _ShareCardDialogState extends State<_ShareCardDialog> {
  final _cardKey = GlobalKey();
  var _includeStreak = true;
  var _includeActiveDays = true;
  var _includeRecord = true;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final t = context.tallyTokens;
    final insights = computeTrackerInsights(
      widget.tracker,
      widget.entries,
      widget.now,
    );
    final activeDays28 = insights.last28Days
        .where((cell) => cell.total != null)
        .length;
    final sep = strings.decimalSeparator;
    final unit = widget.tracker.primaryMetric.unit;
    final recordText = insights.personalRecord == null
        ? null
        : (unit.isEmpty
              ? insights.personalRecord!.format(decimalSeparator: sep)
              : '${insights.personalRecord!.format(decimalSeparator: sep)} $unit');

    final lines = <String>[
      widget.tracker.name,
      if (_includeStreak)
        strings.currentStreakLabel(insights.currentStreakDays),
      if (_includeActiveDays) strings.activeDaysCount(activeDays28),
      if (_includeRecord && recordText != null)
        strings.personalRecordLabel(recordText),
      'Tally · tally.app',
    ];

    return AlertDialog(
      scrollable: true,
      title: Text(
        strings.shareCardTitle,
        style: TallyTypography.sectionTitle(t),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RepaintBoundary(
            key: _cardKey,
            child: AppCard(
              elevated: true,
              highlighted: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tally', style: TallyTypography.wordmark(t)),
                  const SizedBox(height: TallySpacing.xs),
                  Text(
                    widget.tracker.name,
                    style: TallyTypography.sectionTitle(t),
                  ),
                  const SizedBox(height: TallySpacing.sm),
                  if (_includeStreak) ...[
                    MetricText(
                      value: '${insights.currentStreakDays}',
                      unit: 'g',
                      compact: true,
                    ),
                    const SizedBox(height: TallySpacing.xxs),
                    Text(
                      strings.currentStreakLabel(insights.currentStreakDays),
                      style: TallyTypography.bodyMedium(t),
                    ),
                  ],
                  if (_includeActiveDays) ...[
                    const SizedBox(height: TallySpacing.xxs),
                    Text(
                      strings.activeDaysCount(activeDays28),
                      style: TallyTypography.body(t, color: t.textSecondary),
                    ),
                  ],
                  if (_includeRecord && recordText != null) ...[
                    const SizedBox(height: TallySpacing.xxs),
                    Text(
                      strings.personalRecordLabel(recordText),
                      style: TallyTypography.body(t, color: t.accent),
                    ),
                  ],
                  const SizedBox(height: TallySpacing.sm),
                  Text('Tally · tally.app', style: TallyTypography.caption(t)),
                ],
              ),
            ),
          ),
          const SizedBox(height: TallySpacing.xs),
          Container(
            padding: const EdgeInsets.all(TallySpacing.sm),
            decoration: BoxDecoration(
              color: t.dangerSurface,
              borderRadius: TallyRadii.innerRadius,
              border: Border.all(color: t.danger),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline_rounded, size: 18, color: t.danger),
                const SizedBox(width: TallySpacing.xs),
                Expanded(
                  child: Text(
                    strings.shareCardIrreversibleWarning,
                    style: TallyTypography.caption(t, color: t.textPrimary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: TallySpacing.xs),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              strings.shareCardIncludeStreak,
              style: TallyTypography.body(t),
            ),
            value: _includeStreak,
            onChanged: (v) => setState(() => _includeStreak = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              strings.shareCardIncludeActiveDays,
              style: TallyTypography.body(t),
            ),
            value: _includeActiveDays,
            onChanged: (v) => setState(() => _includeActiveDays = v),
          ),
          if (recordText != null)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                strings.shareCardIncludeRecord,
                style: TallyTypography.body(t),
              ),
              value: _includeRecord,
              onChanged: (v) => setState(() => _includeRecord = v),
            ),
        ],
      ),
      actions: [
        SecondaryButton(
          label: strings.cancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        SecondaryButton(
          label: strings.savePngAction,
          icon: Icons.image_outlined,
          onPressed: () async {
            final navigator = Navigator.of(context);
            final messenger = ScaffoldMessenger.of(context);
            final bytes = await captureCardPngBytes(_cardKey);
            if (bytes != null) {
              var savedPath = 'tally_share_card.png (${bytes.length} B)';
              try {
                final dir = await getTemporaryDirectory();
                final file = File(
                  '${dir.path}/tally_card_${DateTime.now().millisecondsSinceEpoch}.png',
                );
                await file.writeAsBytes(bytes, flush: true);
                savedPath = file.path;
              } catch (_) {}
              if (context.mounted) {
                navigator.pop();
                messenger.showSnackBar(
                  SnackBar(content: Text(strings.pngSavedMessage(savedPath))),
                );
              }
            }
          },
        ),
        PrimaryButton(
          label: strings.shareCardCopyAction,
          icon: Icons.copy_outlined,
          onPressed: () async {
            final navigator = Navigator.of(context);
            final messenger = ScaffoldMessenger.of(context);
            await Clipboard.setData(ClipboardData(text: lines.join('\n')));
            if (!context.mounted) return;
            navigator.pop();
            messenger.showSnackBar(
              SnackBar(content: Text(strings.copiedToClipboard)),
            );
          },
        ),
      ],
    );
  }
}
