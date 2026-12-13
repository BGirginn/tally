import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/components/tally_components.dart';
import '../../core/design/tally_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import 'domain/sync_models.dart';
import 'sync_controller.dart';

class SyncConflictsDialog extends ConsumerWidget {
  const SyncConflictsDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(syncControllerProvider);
    final controller = ref.read(syncControllerProvider.notifier);
    final strings = AppLocalizations.of(context);
    final t = context.tallyTokens;
    final conflicts = state.conflicts;

    return AlertDialog(
      scrollable: true,
      title: Text(
        strings.syncConflictsCount(conflicts.length),
        style: TallyTypography.sectionTitle(t),
      ),
      content: conflicts.isEmpty
          ? Text(strings.syncIdle, style: TallyTypography.body(t))
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final SyncConflictRecord conflict in conflicts) ...[
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          conflict.entryId,
                          style: TallyTypography.cardTitle(t),
                        ),
                        if (conflict.reason != null) ...[
                          const SizedBox(height: TallySpacing.xxs),
                          Text(
                            conflict.reason!,
                            style: TallyTypography.caption(t),
                          ),
                        ],
                        const SizedBox(height: TallySpacing.xs),
                        Wrap(
                          spacing: TallySpacing.xs,
                          runSpacing: TallySpacing.xs,
                          children: [
                            SecondaryButton(
                              label: strings.keepLocal,
                              onPressed: () => controller.resolveConflict(
                                conflict.mutationId,
                                keepLocal: true,
                              ),
                            ),
                            PrimaryButton(
                              label: strings.acceptServer,
                              onPressed: () => controller.resolveConflict(
                                conflict.mutationId,
                                keepLocal: false,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: TallySpacing.xs),
                ],
              ],
            ),
      actions: [
        SecondaryButton(
          label: strings.cancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
