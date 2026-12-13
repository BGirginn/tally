import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Descriptor for one slot in [GlassTabBar].
class GlassTabItem {
  const GlassTabItem({
    required this.icon,
    required this.label,
    this.isAvatar = false,
  });

  final IconData icon;
  final String label;
  final bool isAvatar;
}

/// Floating bottom bar with two detached pieces:
/// left: 4-tab gradient capsule (zero blur/saveLayer);
/// right: detached 60x60 lime `+` circle.
class GlassTabBar extends StatelessWidget {
  const GlassTabBar({
    super.key,
    required this.selectedIndex,
    required this.onSelect,
    required this.onAdd,
    required this.items,
    this.addLabel = 'New log',
    this.profileName = 'You',
    this.hidden = false,
  }) : assert(items.length == 4);

  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;
  final List<GlassTabItem> items;
  final String addLabel;
  final String profileName;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final t = context.tallyTokens;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final bottom = safeBottom > 0 ? safeBottom - 12 : TallySpacing.tabBarBottom;
    final active = selectedIndex.clamp(0, 3);
    final highContrast =
        MediaQuery.highContrastOf(context) ||
        WidgetsBinding
            .instance
            .platformDispatcher
            .accessibilityFeatures
            .highContrast;

    return AnimatedSlide(
      offset: hidden ? const Offset(0, 1.8) : Offset.zero,
      duration: reduceMotion ? Duration.zero : TallyEffects.motionNormal,
      curve: Curves.easeOutCubic,
      child: IgnorePointer(
        ignoring: hidden,
        child: ExcludeSemantics(
          excluding: hidden,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              TallySpacing.tabBarSide,
              0,
              TallySpacing.tabBarSide,
              bottom.clamp(0.0, double.infinity).toDouble(),
            ),
            child: RepaintBoundary(
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      constraints: const BoxConstraints(
                        minHeight: TallySpacing.tabBarHeight,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: TallyRadii.pillRadius,
                        color: highContrast ? t.glassFallbackSurface : null,
                        gradient: highContrast
                            ? null
                            : LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [t.tabBarGradTop, t.tabBarGradBottom],
                              ),
                        border: Border.all(color: t.tabBarBorder),
                        boxShadow: TallyEffects.glassShadows(t),
                      ),
                      child: Material(
                        type: MaterialType.transparency,
                        child: Row(
                          children: [
                            for (var i = 0; i < 4; i++)
                              _GlassTabSlot(
                                item: items[i],
                                selected: active == i,
                                profileName: profileName,
                                reduceMotion: reduceMotion,
                                onTap: () {
                                  if (active != i) {
                                    HapticFeedback.selectionClick().catchError(
                                      (Object _) {},
                                    );
                                  }
                                  onSelect(i);
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: TallySpacing.tabBarFabGap),
                  _DetachedAddButton(
                    label: addLabel,
                    onTap: () {
                      HapticFeedback.lightImpact().catchError((Object _) {});
                      onAdd();
                    },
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

class _GlassTabSlot extends StatelessWidget {
  const _GlassTabSlot({
    required this.item,
    required this.selected,
    required this.profileName,
    required this.reduceMotion,
    required this.onTap,
  });

  final GlassTabItem item;
  final bool selected;
  final String profileName;
  final bool reduceMotion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tallyTokens;
    final iconColor = selected ? t.accent : t.icon;
    final leading = item.isAvatar
        ? Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: t.surface2,
              border: Border.all(
                color: selected ? t.accent : t.tabBarBorder,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: profileName.trim().isEmpty || profileName == 'Tally'
                ? Icon(item.icon, size: 16, color: iconColor)
                : Text(
                    _avatarInitials(profileName),
                    style: TallyTypography.micro(
                      t,
                      color: selected ? t.accent : t.textPrimary,
                    ),
                  ),
          )
        : Icon(item.icon, size: 22, color: iconColor);

    return Expanded(
      child: Tooltip(
        message: item.label,
        child: Semantics(
          label: item.label,
          button: true,
          selected: selected,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: TallySpacing.tabBarHeight,
              ),
              child: Center(
                child: AnimatedContainer(
                  duration: reduceMotion
                      ? Duration.zero
                      : TallyEffects.motionNormal,
                  curve: Curves.easeOutCubic,
                  width: TallySpacing.tabActivePillWidth,
                  height: TallySpacing.tabActivePillHeight,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? t.activeIndicator : Colors.transparent,
                    borderRadius: BorderRadius.circular(
                      TallySpacing.tabActivePillRadius,
                    ),
                  ),
                  child: leading,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DetachedAddButton extends StatefulWidget {
  const _DetachedAddButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  State<_DetachedAddButton> createState() => _DetachedAddButtonState();
}

class _DetachedAddButtonState extends State<_DetachedAddButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tallyTokens;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final circle = Container(
      width: TallySpacing.tabPlusSize,
      height: TallySpacing.tabPlusSize,
      decoration: BoxDecoration(
        color: _pressed ? t.accentPressed : t.accent,
        shape: BoxShape.circle,
        boxShadow: TallyEffects.fabShadows(t),
      ),
      child: Icon(LucideIcons.plus, size: 26, color: t.onAccent),
    );

    return Tooltip(
      message: widget.label,
      child: Semantics(
        label: widget.label,
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          child: reduceMotion
              ? circle
              : AnimatedScale(
                  scale: _pressed ? TallyEffects.pressScale : 1.0,
                  duration: TallyEffects.motionFast,
                  curve: Curves.easeOutCubic,
                  child: circle,
                ),
        ),
      ),
    );
  }
}

String _avatarInitials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'T';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}
