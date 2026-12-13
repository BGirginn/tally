import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/components/tally_components.dart';
import '../../core/design/tally_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import 'domain/goal_engine.dart';
import 'insights_card.dart';
import 'tracking_controller.dart';
import 'tracking_extras_controller.dart';
import 'unit_preferences_controller.dart';

class InsightsOverviewScreen extends ConsumerWidget {
  const InsightsOverviewScreen({
    super.key,
    this.accountPage,
    this.bottomNavigationBar,
  });

  final WidgetBuilder? accountPage;
  final Widget? bottomNavigationBar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(trackingProvider);
    final extras = ref.watch(trackingExtrasProvider);
    final unitSystem = ref.watch(unitSystemProvider);
    final now = ref.read(trackingClockProvider)();
    final strings = AppLocalizations.of(context);
    final account = accountPage;
    final t = context.tallyTokens;
    final activeTrackers = [
      for (final tracker in view.trackers)
        if (!tracker.isArchived) tracker,
    ];

    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(
        title: Text(strings.insightsTab, style: TallyTypography.display(t)),
        actions: [
          if (account != null)
            IconButton(
              onPressed: () =>
                  Navigator.of(context)
                      .push<void>(MaterialPageRoute(builder: account)),
              tooltip: strings.account,
              icon: const Icon(Icons.person_outline_rounded),
            ),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: TallySpacing.contentMaxWidth,
          ),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              TallySpacing.screenH,
              TallySpacing.sm,
              TallySpacing.screenH,
              TallySpacing.scrollBottomClearance,
            ),
            children: [
              if (activeTrackers.isEmpty)
                AppCard(
                  child: Text(
                    strings.noTrackers,
                    style: TallyTypography.body(t, color: t.textSecondary),
                  ),
                )
              else
                for (final tracker in activeTrackers) ...[
                  Padding(
                    padding: const EdgeInsets.only(
                      bottom: TallySpacing.xs,
                      top: TallySpacing.sm,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: t.accentPillBg,
                            borderRadius: TallyRadii.innerRadius,
                            border: Border.all(color: t.borderGlass),
                          ),
                          child: Icon(
                            trackerIconFor(
                              keyOrName: tracker.name,
                              kind: tracker.primaryMetric.kind,
                              isSensitive: tracker.isSensitive,
                            ),
                            size: 16,
                            color: t.accent,
                          ),
                        ),
                        const SizedBox(width: TallySpacing.xs),
                        Expanded(
                          child: Text(
                            tracker.name,
                            style: TallyTypography.sectionTitle(t),
                          ),
                        ),
                        if (tracker.isSensitive)
                          TallyChip(
                            label: strings.privateBadge,
                            icon: Icons.lock_outline_rounded,
                            compact: true,
                          ),
                      ],
                    ),
                  ),
                  InsightsCard(
                    tracker: tracker,
                    entries: view.entries,
                    now: now,
                    restDays: extras.restDaysByTracker[tracker.id] ?? const {},
                    unitSystem: unitSystem,
                    monthlyTarget:
                        extras.advancedGoals[tracker.id]?.period ==
                            GoalPeriod.month
                        ? extras.advancedGoals[tracker.id]?.target
                        : null,
                  ),
                  const SizedBox(height: TallySpacing.cardGap),
                ],
            ],
          ),
        ),
      ),
      bottomNavigationBar: bottomNavigationBar,
    );
  }
}
