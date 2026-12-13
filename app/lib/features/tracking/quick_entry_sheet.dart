import 'package:material_ui/material_ui.dart';

import 'log_sheet.dart';

/// Screen #09: Quick Entry bottom sheet delegating to [LogSheet].
Future<void> showQuickEntrySheet(
  BuildContext context, {
  int? initialTrackerId,
}) => showLogSheet(context, initialTrackerId: initialTrackerId);

class QuickEntrySheet extends LogSheet {
  const QuickEntrySheet({super.key, super.initialTrackerId});
}
