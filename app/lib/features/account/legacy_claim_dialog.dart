import 'package:material_ui/material_ui.dart';

import '../../core/components/tally_components.dart';
import '../../core/design/tally_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import 'domain/legacy_claim.dart';

Future<bool> showLegacyClaimDialog(
  BuildContext context, {
  required LegacyClaimSummary summary,
}) async {
  if (!summary.hasClaimableData) return false;
  final accepted = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final strings = AppLocalizations.of(dialogContext);
      final t = dialogContext.tallyTokens;
      return AlertDialog(
        scrollable: true,
        title: Text(
          strings.legacyClaimTitle,
          style: TallyTypography.sectionTitle(t),
        ),
        content: Text(
          strings.legacyClaimBody(summary.trackerCount, summary.entryCount),
          style: TallyTypography.body(t),
        ),
        actions: [
          SecondaryButton(
            label: strings.legacyClaimLater,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          PrimaryButton(
            label: strings.legacyClaimConfirm,
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      );
    },
  );
  return accepted == true;
}
