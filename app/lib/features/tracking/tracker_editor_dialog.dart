import 'package:material_ui/material_ui.dart';

import 'add_tracker_sheet.dart';
import 'domain/tracker_templates.dart';
import 'tracking_controller.dart';

Future<void> showTrackerEditorDialog(
  BuildContext context, {
  required TrackingController commands,
  TrackerTemplate? initialTemplate,
}) => showAddTrackerSheet(
  context,
  commands: commands,
  initialTemplate: initialTemplate,
);
