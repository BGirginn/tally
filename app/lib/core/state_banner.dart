import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import 'design/tally_tokens.dart';

enum StateBannerKind { info, warning, danger, success, offline }

class StateBanner extends StatelessWidget {
  const StateBanner({
    super.key,
    required this.kind,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final StateBannerKind kind;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final sem =
        Theme.of(context).extension<TallySemanticColors>() ??
        (Theme.of(context).brightness == Brightness.dark
            ? TallySemanticColors.dark
            : TallySemanticColors.light);

    final (bg, fg, icon) = switch (kind) {
      StateBannerKind.success => (
        sem.successBg,
        sem.successFg,
        Icons.check_circle_outline,
      ),
      StateBannerKind.warning => (
        sem.warningBg,
        sem.warningFg,
        Icons.warning_amber_outlined,
      ),
      StateBannerKind.danger => (
        sem.dangerBg,
        sem.dangerFg,
        Icons.error_outline,
      ),
      StateBannerKind.info => (sem.infoBg, sem.infoFg, Icons.info_outline),
      StateBannerKind.offline => (
        sem.neutralBg,
        sem.neutralFg,
        Icons.cloud_queue_outlined,
      ),
    };

    final t = context.tallyTokens;
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.only(bottom: TallySpacing.sm),
        padding: const EdgeInsets.symmetric(
          horizontal: TallySpacing.md,
          vertical: TallySpacing.sm,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: TallyRadii.cardRadius,
          border: Border.all(color: t.border),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: fg),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: fg),
              ),
            ),
            if (actionLabel != null && onAction != null)
              TextButton(
                onPressed: onAction,
                child: Text(actionLabel!, style: TextStyle(color: fg)),
              ),
          ],
        ),
      ),
    );
  }
}

/// Static placeholder block using the design-system skeleton color (no shimmer animation).
class TallySkeleton extends StatelessWidget {
  const TallySkeleton({
    super.key,
    this.height = 18,
    this.width = double.infinity,
    this.borderRadius = 6,
  });

  final double height;
  final double width;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final sem =
        Theme.of(context).extension<TallySemanticColors>() ??
        (Theme.of(context).brightness == Brightness.dark
            ? TallySemanticColors.dark
            : TallySemanticColors.light);
    return ExcludeSemantics(
      child: Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: sem.skeleton,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
    );
  }
}
