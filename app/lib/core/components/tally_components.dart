import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

export 'glass_tab_bar.dart';

/// Platform haptic hooks that degrade silently on unsupported Android hardware.
abstract final class TallyHaptics {
  static void tabSwitch() {
    unawaited(HapticFeedback.selectionClick().catchError((Object _) {}));
  }

  static void logEntry() {
    unawaited(HapticFeedback.lightImpact().catchError((Object _) {}));
  }

  static void reaction() {
    unawaited(HapticFeedback.selectionClick().catchError((Object _) {}));
  }
}

/// Press feedback without any Opacity/saveLayer cost. Respects Reduce Motion.
class _TallyPressScale extends StatefulWidget {
  const _TallyPressScale({
    required this.child,
    this.onTap,
    this.borderRadius = TallyRadii.pillRadius,
  });

  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius borderRadius;

  @override
  State<_TallyPressScale> createState() => _TallyPressScaleState();
}

class _TallyPressScaleState extends State<_TallyPressScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    if (widget.onTap == null) return widget.child;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final inner = Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: widget.borderRadius,
        onTap: widget.onTap,
        onHighlightChanged: (v) {
          if (_pressed != v) setState(() => _pressed = v);
        },
        child: widget.child,
      ),
    );
    if (reduceMotion) return inner;
    return AnimatedScale(
      scale: _pressed ? TallyEffects.pressScale : 1.0,
      duration: TallyEffects.motionFast,
      curve: Curves.easeOutCubic,
      child: inner,
    );
  }
}

/// 1. AppCard: radius 24, padding 16, surface/surface2 fill, 1px border.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(TallySpacing.cardPadding),
    this.elevated = false,
    this.highlighted = false,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool elevated;
  final bool highlighted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tallyTokens;
    final box = Ink(
      padding: padding,
      decoration: BoxDecoration(
        color: highlighted
            ? t.activeIndicator
            : (elevated ? t.surface2 : t.surface),
        borderRadius: TallyRadii.cardRadius,
        border: Border.all(color: highlighted ? t.accent : t.border, width: 1),
      ),
      child: child,
    );
    return _TallyPressScale(
      borderRadius: TallyRadii.cardRadius,
      onTap: onTap,
      child: box,
    );
  }
}

/// 2. PrimaryButton: full pill CTA (`#C8F53C` lime fill, `#0B0C10` text).
class PrimaryButton extends StatefulWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand;

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tallyTokens;
    final disabled = widget.onPressed == null;
    final fg = disabled ? t.textSecondary : t.onAccent;
    final bg = disabled ? t.surface2 : (_pressed ? t.accentPressed : t.accent);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final content = ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: TallySpacing.touchMin,
        minHeight: TallySpacing.controlHeight,
      ),
      child: Container(
        width: widget.expand ? double.infinity : null,
        padding: const EdgeInsets.symmetric(
          horizontal: TallySpacing.screenH,
          vertical: TallySpacing.sm,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: TallyRadii.pillRadius,
          border: disabled ? Border.all(color: t.border) : null,
        ),
        child: Row(
          mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.icon != null) ...[
              Icon(widget.icon, size: 18, color: fg),
              const SizedBox(width: TallySpacing.xs),
            ],
            Flexible(
              child: Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TallyTypography.buttonLabel(t, color: fg),
              ),
            ),
          ],
        ),
      ),
    );

    final wrapped = disabled
        ? content
        : GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onPressed,
            onTapDown: (_) => setState(() => _pressed = true),
            onTapUp: (_) => setState(() => _pressed = false),
            onTapCancel: () => setState(() => _pressed = false),
            child: reduceMotion
                ? content
                : AnimatedScale(
                    scale: _pressed ? TallyEffects.pressScale : 1.0,
                    duration: TallyEffects.motionFast,
                    curve: Curves.easeOutCubic,
                    child: content,
                  ),
          );

    return Semantics(
      button: true,
      enabled: !disabled,
      label: widget.label,
      child: wrapped,
    );
  }
}

/// 3. GhostButton: non-lime full-pill surface2 button with 1px hairline border.
class GhostButton extends StatelessWidget {
  const GhostButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.destructive = false,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool destructive;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final t = context.tallyTokens;
    final fg = onPressed == null
        ? t.textSecondary
        : (destructive ? t.danger : t.textPrimary);
    final bg = destructive ? t.dangerSurface : t.surface2;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      child: _TallyPressScale(
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: expand ? double.infinity : TallySpacing.touchMin,
            minHeight: TallySpacing.controlHeight,
          ),
          child: Ink(
            padding: EdgeInsets.symmetric(
              horizontal: expand ? TallySpacing.sm : TallySpacing.md,
              vertical: TallySpacing.sm,
            ),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: TallyRadii.pillRadius,
              border: Border.all(color: t.border),
            ),
            child: Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 18, color: fg),
                  const SizedBox(width: TallySpacing.xs),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TallyTypography.label(t, color: fg),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Compatibility alias delegating to [GhostButton].
class SecondaryButton extends GhostButton {
  const SecondaryButton({
    super.key,
    required super.label,
    required super.onPressed,
    super.icon,
    super.destructive = false,
    super.expand = false,
  });
}

/// 4. AppChip: selection & filter pill (`activeIndicator` white 10% selected fill).
class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    this.icon,
    this.badge,
    this.selected = false,
    this.onTap,
    this.compact = false,
  });

  final String label;
  final IconData? icon;
  final String? badge;
  final bool selected;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final t = context.tallyTokens;
    final fg = selected ? t.textPrimary : t.icon;
    final bg = selected ? t.activeIndicator : t.surface2;
    final minH = compact ? 34.0 : TallySpacing.touchMin;
    final child = ConstrainedBox(
      constraints: BoxConstraints(minHeight: minH),
      child: Ink(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? TallySpacing.sm : TallySpacing.md,
          vertical: compact ? TallySpacing.xxs + 2 : TallySpacing.xs + 2,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: TallyRadii.pillRadius,
          border: Border.all(color: selected ? t.tabBarBorder : t.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: compact ? 14 : 17,
                color: selected ? t.accent : fg,
              ),
              const SizedBox(width: TallySpacing.xs),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TallyTypography.label(t, color: fg),
              ),
            ),
            if (badge != null) ...[
              const SizedBox(width: TallySpacing.xs),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: TallySpacing.xs,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: t.surface,
                  borderRadius: TallyRadii.pillRadius,
                  border: Border.all(color: t.border),
                ),
                child: Text(badge!, style: TallyTypography.micro(t)),
              ),
            ],
          ],
        ),
      ),
    );

    if (onTap == null) return child;
    return Semantics(
      button: true,
      selected: selected,
      label: badge == null ? label : '$label ($badge)',
      child: _TallyPressScale(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: kMinInteractiveDimension,
            minHeight: kMinInteractiveDimension,
          ),
          child: Center(widthFactor: 1, child: child),
        ),
      ),
    );
  }
}

/// Compatibility alias delegating to [AppChip].
class TallyChip extends AppChip {
  const TallyChip({
    super.key,
    required super.label,
    super.icon,
    super.badge,
    super.selected = false,
    super.onTap,
    super.compact = false,
  });
}

/// 5. TemplateTile: single-tap starter template card/pill with category icon.
class TemplateTile extends StatelessWidget {
  const TemplateTile({
    super.key,
    required this.title,
    required this.icon,
    this.subtitle,
    this.badge,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final String? subtitle;
  final String? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tallyTokens;
    return Semantics(
      button: true,
      label: badge == null ? title : '$title ($badge)',
      child: _TallyPressScale(
        onTap: onTap,
        borderRadius: TallyRadii.innerRadius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: TallySpacing.controlHeight,
          ),
          child: Ink(
            padding: const EdgeInsets.symmetric(
              horizontal: TallySpacing.md,
              vertical: TallySpacing.sm,
            ),
            decoration: BoxDecoration(
              color: t.surface2,
              borderRadius: TallyRadii.innerRadius,
              border: Border.all(color: t.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: t.icon),
                const SizedBox(width: TallySpacing.xs),
                Flexible(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TallyTypography.label(t),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TallyTypography.micro(t),
                        ),
                    ],
                  ),
                ),
                if (badge != null) ...[
                  const SizedBox(width: TallySpacing.xs),
                  Text(badge!, style: TallyTypography.micro(t)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 6a. GroupedList: rounded surface card grouping rows with hairline 1px dividers.
class GroupedList extends StatelessWidget {
  const GroupedList({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = context.tallyTokens;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1)
              Divider(height: 1, thickness: 1, color: t.border),
          ],
        ],
      ),
    );
  }
}

/// 6b. ListRow: single-row navigation or action row with optional trailing chevron.
class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leadingIcon,
    this.trailingText,
    this.trailing,
    this.showChevron = true,
    this.destructive = false,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final IconData? leadingIcon;
  final String? trailingText;
  final Widget? trailing;
  final bool showChevron;
  final bool destructive;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tallyTokens;
    final fg = destructive ? t.danger : t.textPrimary;
    return _TallyPressScale(
      onTap: onTap,
      borderRadius: TallyRadii.innerRadius,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: TallySpacing.controlHeight,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: TallySpacing.cardPadding,
            vertical: TallySpacing.sm,
          ),
          child: Row(
            children: [
              if (leadingIcon != null) ...[
                Icon(
                  leadingIcon,
                  size: 20,
                  color: destructive ? t.danger : t.icon,
                ),
                const SizedBox(width: TallySpacing.sm),
              ],
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TallyTypography.bodyMedium(t, color: fg),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TallyTypography.caption(t),
                      ),
                  ],
                ),
              ),
              ?trailing,
              if (trailing == null && trailingText != null)
                Padding(
                  padding: const EdgeInsets.only(right: TallySpacing.xs),
                  child: Text(
                    trailingText!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TallyTypography.caption(t),
                  ),
                ),
              if (showChevron && onTap != null && trailing == null)
                Icon(
                  LucideIcons.chevronRight,
                  size: 18,
                  color: t.textSecondary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 7. StreakAvatar (alias [TallyAvatar]): neutral `surface2` fill + initials;
/// color appears ONLY on the optional `#C8F53C -> #2DE2C5` streak ring, or
/// a subtle dashed ring with `+` badge for the current user's quick story slot.
class StreakAvatar extends StatelessWidget {
  const StreakAvatar({
    super.key,
    required this.name,
    this.size = 40,
    this.hasStreakRing = false,
    this.dashed = false,
    this.showAddBadge = false,
  });

  final String name;
  final double size;
  final bool hasStreakRing;
  final bool dashed;
  final bool showAddBadge;

  static String initialsFor(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'T';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tallyTokens;
    final inner = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: t.surface2,
        border: (hasStreakRing || dashed) ? null : Border.all(color: t.border),
      ),
      child: Text(
        initialsFor(name),
        style: TallyTypography.avatarInitial(t, size),
      ),
    );

    final Widget ringed;
    if (dashed) {
      final pad = size >= 44 ? 4.0 : 3.0;
      ringed = CustomPaint(
        painter: _DashedCirclePainter(color: t.tabBarBorder),
        child: Padding(padding: EdgeInsets.all(pad), child: inner),
      );
    } else if (hasStreakRing) {
      final pad = size >= 44 ? 2.5 : 2.0;
      ringed = Container(
        padding: EdgeInsets.all(pad),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: t.streakGradient,
        ),
        child: Container(
          padding: EdgeInsets.all(pad),
          decoration: BoxDecoration(shape: BoxShape.circle, color: t.bg),
          child: inner,
        ),
      );
    } else {
      ringed = inner;
    }

    if (!showAddBadge) return ringed;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ringed,
        Positioned(
          right: -2,
          bottom: -2,
          child: Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: t.surface2,
              shape: BoxShape.circle,
              border: Border.all(color: t.bg, width: 2),
            ),
            child: Icon(LucideIcons.plus, size: 11, color: t.textPrimary),
          ),
        ),
      ],
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  const _DashedCirclePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final rect = Offset.zero & size;
    final insetRect = rect.deflate(1);
    const dashes = 14;
    const step = (2 * math.pi) / dashes;
    const sweep = step * 0.52;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(insetRect, i * step, sweep, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DashedCirclePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Compatibility alias delegating to [StreakAvatar].
class TallyAvatar extends StreakAvatar {
  const TallyAvatar({
    super.key,
    required super.name,
    super.size = 40,
    super.hasStreakRing = false,
    super.dashed = false,
    super.showAddBadge = false,
  });
}

/// Readout: 40px/800 (-1.5 tracking) lime metric value with optional unit.
class MetricText extends StatelessWidget {
  const MetricText({
    super.key,
    required this.value,
    this.unit,
    this.compact = false,
    this.color,
  });

  final String value;
  final String? unit;
  final bool compact;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = context.tallyTokens;
    final valueStyle = compact
        ? TallyTypography.metricCompact(t, color: color)
        : TallyTypography.metricHero(t, color: color);
    if (unit == null || unit!.isEmpty) {
      return Text(value, style: valueStyle);
    }
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: TallySpacing.xs,
      children: [
        Text(value, style: valueStyle),
        Padding(
          padding: EdgeInsets.only(bottom: compact ? 2 : 5),
          child: Text(
            unit!,
            style: TallyTypography.cardTitle(t)
                .copyWith(color: t.textSecondary),
          ),
        ),
      ],
    );
  }
}

/// 8. SectionTitle (alias [SectionHeader]): section heading + optional text action.
class SectionTitle extends StatelessWidget {
  const SectionTitle({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final t = context.tallyTokens;
    return Semantics(
      header: true,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: TallySpacing.xs,
        runSpacing: TallySpacing.xs,
        children: [
          Text(title, style: TallyTypography.sectionTitle(t)),
          if (actionLabel != null && onAction != null)
            GhostButton(label: actionLabel!, onPressed: onAction),
        ],
      ),
    );
  }
}

/// Compatibility alias delegating to [SectionTitle].
class SectionHeader extends SectionTitle {
  const SectionHeader({
    super.key,
    required super.title,
    super.actionLabel,
    super.onAction,
  });
}

/// Social feed card (`StreakAvatar + headline + time · group + lime metric/unit + right streak + reaction/comment/cheer`).
class FeedCard extends StatelessWidget {
  const FeedCard({
    super.key,
    required this.actorName,
    required this.headline,
    required this.subtitle,
    required this.metricValue,
    this.metricUnit,
    this.streakLabel,
    this.badgeLabel,
    this.hasStreakRing = false,
    this.reactionCount = 0,
    this.reactionLabel,
    this.reacted = false,
    this.onReact,
    this.commentCount = 0,
    this.onComment,
    this.cheerLabel,
    this.cheered = false,
    this.onCheer,
    this.actionIcon,
    this.actionTooltip,
    this.onAction,
    this.secondaryActionIcon,
    this.secondaryActionTooltip,
    this.onSecondaryAction,
    this.footerExtra,
    this.onTap,
  });

  final String actorName;
  final String headline;
  final String subtitle;
  final String metricValue;
  final String? metricUnit;
  final String? streakLabel;
  final String? badgeLabel;
  final bool hasStreakRing;
  final int reactionCount;
  final String? reactionLabel;
  final bool reacted;
  final VoidCallback? onReact;
  final int commentCount;
  final VoidCallback? onComment;
  final String? cheerLabel;
  final bool cheered;
  final VoidCallback? onCheer;
  final IconData? actionIcon;
  final String? actionTooltip;
  final VoidCallback? onAction;
  final IconData? secondaryActionIcon;
  final String? secondaryActionTooltip;
  final VoidCallback? onSecondaryAction;
  final Widget? footerExtra;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tallyTokens;
    final hasFooter =
        onReact != null ||
        onComment != null ||
        (cheerLabel != null && onCheer != null) ||
        footerExtra != null ||
        (actionIcon != null && onAction != null) ||
        (secondaryActionIcon != null && onSecondaryAction != null);

    return RepaintBoundary(
      child: AppCard(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StreakAvatar(
                  name: actorName,
                  size: 40,
                  hasStreakRing: hasStreakRing,
                ),
                const SizedBox(width: TallySpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        headline,
                        style: TallyTypography.cardTitle(t),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TallyTypography.caption(t),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (badgeLabel != null) ...[
                  const SizedBox(width: TallySpacing.xs),
                  AppChip(
                    label: badgeLabel!,
                    icon: LucideIcons.lock,
                    compact: true,
                  ),
                ],
              ],
            ),
            const SizedBox(height: TallySpacing.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: MetricText(value: metricValue, unit: metricUnit),
                ),
                if (streakLabel != null) ...[
                  const SizedBox(width: TallySpacing.xs),
                  AppChip(
                    label: streakLabel!,
                    icon: LucideIcons.flame,
                    selected: false,
                    compact: true,
                  ),
                ],
              ],
            ),
            if (hasFooter) ...[
              const SizedBox(height: TallySpacing.sm),
              Wrap(
                spacing: TallySpacing.xs,
                runSpacing: TallySpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (onReact != null)
                    AppChip(
                      label: '$reactionCount',
                      icon: LucideIcons.heart,
                      selected: reacted,
                      compact: true,
                      onTap: onReact,
                    ),
                  if (onComment != null)
                    AppChip(
                      label: '$commentCount',
                      icon: LucideIcons.messageCircle,
                      compact: true,
                      onTap: onComment,
                    ),
                  if (cheerLabel != null && onCheer != null)
                    AppChip(
                      label: cheerLabel!,
                      icon: LucideIcons.sparkles,
                      selected: cheered,
                      compact: true,
                      onTap: onCheer,
                    ),
                  ?footerExtra,
                  if (actionIcon != null && onAction != null)
                    IconButton(
                      tooltip: actionTooltip,
                      onPressed: onAction,
                      style: IconButton.styleFrom(
                        backgroundColor: t.surface2,
                        side: BorderSide(color: t.border),
                      ),
                      icon: Icon(actionIcon, size: 20, color: t.icon),
                    ),
                  if (secondaryActionIcon != null && onSecondaryAction != null)
                    IconButton(
                      tooltip: secondaryActionTooltip,
                      onPressed: onSecondaryAction,
                      style: IconButton.styleFrom(
                        backgroundColor: t.surface2,
                        side: BorderSide(color: t.border),
                      ),
                      icon: Icon(
                        secondaryActionIcon,
                        size: 20,
                        color: t.textPrimary,
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 9. EmptyStateCard (alias [EmptyState]): compact starter card with 2x2 templates,
/// "See all", non-lime invite action, and quiet privacy footnote.
class EmptyStateCard extends StatelessWidget {
  const EmptyStateCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.templates,
    this.seeAllLabel,
    this.onSeeAll,
    this.secondaryActionLabel,
    this.secondaryActionIcon,
    this.onSecondaryAction,
    this.privacyFootnote,
  });

  final String title;
  final String subtitle;
  final List<Widget> templates;
  final String? seeAllLabel;
  final VoidCallback? onSeeAll;
  final String? secondaryActionLabel;
  final IconData? secondaryActionIcon;
  final VoidCallback? onSecondaryAction;
  final String? privacyFootnote;

  @override
  Widget build(BuildContext context) {
    final t = context.tallyTokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RepaintBoundary(
          child: AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    title,
                    style: TallyTypography.emptyTitle(t),
                    maxLines: 1,
                  ),
                ),
                const SizedBox(height: TallySpacing.xs),
                Text(
                  subtitle,
                  style: TallyTypography.body(t, color: t.textSecondary),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: TallySpacing.md),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final tileWidth =
                        (constraints.maxWidth - TallySpacing.cardGap) / 2;
                    return Wrap(
                      spacing: TallySpacing.cardGap,
                      runSpacing: TallySpacing.cardGap,
                      children: [
                        for (final tile in templates)
                          SizedBox(width: tileWidth, child: tile),
                      ],
                    );
                  },
                ),
                if (seeAllLabel != null && onSeeAll != null) ...[
                  const SizedBox(height: TallySpacing.xs),
                  Center(
                    child: TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(
                          TallySpacing.touchMin,
                          TallySpacing.touchMin,
                        ),
                      ),
                      onPressed: onSeeAll,
                      child: Text(
                        seeAllLabel!,
                        style: TallyTypography.label(t, color: t.textSecondary),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (secondaryActionLabel != null && onSecondaryAction != null) ...[
          const SizedBox(height: TallySpacing.md),
          Center(
            child: TextButton.icon(
              style: TextButton.styleFrom(
                minimumSize: const Size(
                  TallySpacing.touchMin,
                  TallySpacing.touchMin,
                ),
              ),
              onPressed: onSecondaryAction,
              icon: Icon(
                secondaryActionIcon ?? LucideIcons.userPlus,
                size: 18,
                color: t.icon,
              ),
              label: Text(
                secondaryActionLabel!,
                style: TallyTypography.bodyMedium(t, color: t.textPrimary),
              ),
            ),
          ),
        ],
        if (privacyFootnote != null) ...[
          const SizedBox(height: TallySpacing.lg),
          Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.lock, size: 12, color: t.textSecondary),
                const SizedBox(width: TallySpacing.xs),
                Flexible(
                  child: Text(
                    privacyFootnote!,
                    style: TallyTypography.micro(t),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Compatibility alias delegating to [EmptyStateCard].
class EmptyState extends EmptyStateCard {
  const EmptyState({
    super.key,
    required super.title,
    required super.subtitle,
    required super.templates,
    super.seeAllLabel,
    super.onSeeAll,
    super.secondaryActionLabel,
    super.secondaryActionIcon,
    super.onSecondaryAction,
    super.privacyFootnote,
  });
}

/// Quick log prompt row with compact lime "Log it" pill CTA.
class QuickLogBar extends StatelessWidget {
  const QuickLogBar({
    super.key,
    required this.prompt,
    required this.actionLabel,
    required this.onTap,
  });

  final String prompt;
  final String actionLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tallyTokens;
    return RepaintBoundary(
      child: AppCard(
        elevated: true,
        padding: const EdgeInsets.symmetric(
          horizontal: TallySpacing.md,
          vertical: TallySpacing.xs,
        ),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: TallySpacing.controlHeight,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  prompt,
                  style: TallyTypography.bodyMedium(t, color: t.textSecondary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: TallySpacing.xs),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: TallySpacing.md,
                  vertical: TallySpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: t.accent,
                  borderRadius: TallyRadii.pillRadius,
                ),
                child: Text(
                  actionLabel,
                  style: TallyTypography.label(t, color: t.onAccent),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact horizontal tile for the "Today" personal tracker strip on Home.
class TodayTrackerTile extends StatelessWidget {
  const TodayTrackerTile({
    super.key,
    required this.icon,
    required this.valueText,
    required this.semanticsLabel,
    required this.onTap,
  });

  final IconData icon;
  final String valueText;
  final String semanticsLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tallyTokens;
    return RepaintBoundary(
      child: Semantics(
        button: true,
        label: semanticsLabel,
        child: Tooltip(
          message: semanticsLabel,
          child: AppCard(
            padding: const EdgeInsets.symmetric(
              horizontal: TallySpacing.md,
              vertical: TallySpacing.sm,
            ),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: 88,
                minHeight: TallySpacing.touchMin,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 18, color: t.icon),
                  const SizedBox(width: TallySpacing.xs),
                  Flexible(
                    child: Text(
                      valueText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TallyTypography.cardTitle(t).copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 10. TallySheet + [showTallySheet]: rounded bottom sheet (`radius 28`),
/// drag handle, and keyboard-safe inset padding.
class TallySheet extends StatelessWidget {
  const TallySheet({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tallyTokens;
    return Container(
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: TallyRadii.sheetTopRadius,
        border: Border.all(color: t.border),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            TallySpacing.screenH,
            TallySpacing.sm,
            TallySpacing.screenH,
            MediaQuery.viewInsetsOf(context).bottom + TallySpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: TallySpacing.md),
                  decoration: BoxDecoration(
                    color: t.border,
                    borderRadius: TallyRadii.pillRadius,
                  ),
                ),
              ),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

Future<T?> showTallySheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => TallySheet(child: builder(sheetContext)),
  );
}

/// Compatibility helper delegating to [showTallySheet].
Future<T?> showTallyBottomSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) => showTallySheet<T>(context, builder: builder);

/// Responsive grid adapting column count automatically (`minTileWidth: 150`).
class TallyResponsiveGrid extends StatelessWidget {
  const TallyResponsiveGrid({
    super.key,
    required this.children,
    this.minTileWidth = TallySpacing.minTileWidth,
    this.spacing = TallySpacing.xs,
    this.runSpacing = TallySpacing.xs,
  });

  final List<Widget> children;
  final double minTileWidth;
  final double spacing;
  final double runSpacing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final cols = (maxW / minTileWidth).floor().clamp(1, 4);
        final tileW = (maxW - spacing * (cols - 1)) / cols;
        return Wrap(
          spacing: spacing,
          runSpacing: runSpacing,
          children: [
            for (final child in children) SizedBox(width: tileW, child: child),
          ],
        );
      },
    );
  }
}
