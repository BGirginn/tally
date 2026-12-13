import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/tracking/domain/metric_catalog.dart';

/// Semantic design tokens (dark-first).
/// Named semantically (`bg`, `surface`, `surface2`, `activeIndicator`, ...)
/// so a future light palette can be derived cleanly via [ThemeExtension].
@immutable
class TallyTokens extends ThemeExtension<TallyTokens> {
  const TallyTokens({
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.icon,
    required this.accent,
    required this.accentPressed,
    required this.onAccent,
    required this.activeIndicator,
    required this.ringGradientStart,
    required this.ringGradientEnd,
    required this.tabBarGradTop,
    required this.tabBarGradBottom,
    required this.tabBarBorder,
    required this.tabBarShadow,
    required this.fabShadow,
    required this.glassFallbackSurface,
    required this.success,
    required this.successSurface,
    required this.warning,
    required this.warningSurface,
    required this.danger,
    required this.dangerSurface,
    required this.info,
    required this.infoSurface,
    required this.scrim,
  });

  final Color bg;
  final Color surface;
  final Color surface2;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color icon;
  final Color accent;
  final Color accentPressed;
  final Color onAccent;
  final Color activeIndicator;
  final Color ringGradientStart;
  final Color ringGradientEnd;
  final Color tabBarGradTop;
  final Color tabBarGradBottom;
  final Color tabBarBorder;
  final Color tabBarShadow;
  final Color fabShadow;
  final Color glassFallbackSurface;
  final Color success;
  final Color successSurface;
  final Color warning;
  final Color warningSurface;
  final Color danger;
  final Color dangerSurface;
  final Color info;
  final Color infoSurface;
  final Color scrim;

  // Semantic compatibility aliases pointing directly to canonical tokens.
  Color get passiveIcon => icon;
  Color get borderGlass => tabBarBorder;
  Color get accentPillBg => activeIndicator;
  Color get tabActivePillBg => activeIndicator;
  Color get avatarNeutralBg => surface2;
  Color get accentGradientStart => ringGradientStart;
  Color get accentGradientEnd => ringGradientEnd;

  /// Canonical dark-first palette (AA >= 4.5:1 text pairs).
  static const dark = TallyTokens(
    bg: Color(0xFF0B0C10),
    surface: Color(0xFF14161B),
    surface2: Color(0xFF1E2128),
    border: Color(0x14FFFFFF),
    textPrimary: Color(0xFFF5F6F8),
    textSecondary: Color(0xFF9AA0AE),
    icon: Color(0xFFC9CCD6),
    accent: Color(0xFFC8F53C),
    accentPressed: Color(0xFFA9D62E),
    onAccent: Color(0xFF0B0C10),
    activeIndicator: Color(0x1AFFFFFF),
    ringGradientStart: Color(0xFFC8F53C),
    ringGradientEnd: Color(0xFF2DE2C5),
    tabBarGradTop: Color(0xF2232630),
    tabBarGradBottom: Color(0xF21A1D24),
    tabBarBorder: Color(0x1FFFFFFF),
    tabBarShadow: Color(0x59000000),
    fabShadow: Color(0x4DC8F53C),
    glassFallbackSurface: Color(0xFF1A1D24),
    success: Color(0xFF2DE2C5),
    successSurface: Color(0xFF132A27),
    warning: Color(0xFFF5C451),
    warningSurface: Color(0xFF2B2412),
    danger: Color(0xFFFF7A7A),
    dangerSurface: Color(0xFF2D181B),
    info: Color(0xFF7CC4FF),
    infoSurface: Color(0xFF152536),
    scrim: Color(0xB80B0C10),
  );

  static LinearGradient? _cachedDefaultRingGradient;

  Gradient get streakGradient {
    if (ringGradientStart == dark.ringGradientStart &&
        ringGradientEnd == dark.ringGradientEnd) {
      return _cachedDefaultRingGradient ??= LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [ringGradientStart, ringGradientEnd],
      );
    }
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [ringGradientStart, ringGradientEnd],
    );
  }

  @override
  TallyTokens copyWith({
    Color? bg,
    Color? surface,
    Color? surface2,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? icon,
    Color? accent,
    Color? accentPressed,
    Color? onAccent,
    Color? activeIndicator,
    Color? ringGradientStart,
    Color? ringGradientEnd,
    Color? tabBarGradTop,
    Color? tabBarGradBottom,
    Color? tabBarBorder,
    Color? tabBarShadow,
    Color? fabShadow,
    Color? glassFallbackSurface,
    Color? success,
    Color? successSurface,
    Color? warning,
    Color? warningSurface,
    Color? danger,
    Color? dangerSurface,
    Color? info,
    Color? infoSurface,
    Color? scrim,
  }) => TallyTokens(
    bg: bg ?? this.bg,
    surface: surface ?? this.surface,
    surface2: surface2 ?? this.surface2,
    border: border ?? this.border,
    textPrimary: textPrimary ?? this.textPrimary,
    textSecondary: textSecondary ?? this.textSecondary,
    icon: icon ?? this.icon,
    accent: accent ?? this.accent,
    accentPressed: accentPressed ?? this.accentPressed,
    onAccent: onAccent ?? this.onAccent,
    activeIndicator: activeIndicator ?? this.activeIndicator,
    ringGradientStart: ringGradientStart ?? this.ringGradientStart,
    ringGradientEnd: ringGradientEnd ?? this.ringGradientEnd,
    tabBarGradTop: tabBarGradTop ?? this.tabBarGradTop,
    tabBarGradBottom: tabBarGradBottom ?? this.tabBarGradBottom,
    tabBarBorder: tabBarBorder ?? this.tabBarBorder,
    tabBarShadow: tabBarShadow ?? this.tabBarShadow,
    fabShadow: fabShadow ?? this.fabShadow,
    glassFallbackSurface: glassFallbackSurface ?? this.glassFallbackSurface,
    success: success ?? this.success,
    successSurface: successSurface ?? this.successSurface,
    warning: warning ?? this.warning,
    warningSurface: warningSurface ?? this.warningSurface,
    danger: danger ?? this.danger,
    dangerSurface: dangerSurface ?? this.dangerSurface,
    info: info ?? this.info,
    infoSurface: infoSurface ?? this.infoSurface,
    scrim: scrim ?? this.scrim,
  );

  @override
  TallyTokens lerp(covariant ThemeExtension<TallyTokens>? other, double t) {
    if (other is! TallyTokens) return this;
    return TallyTokens(
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surface2: Color.lerp(surface2, other.surface2, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      icon: Color.lerp(icon, other.icon, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentPressed: Color.lerp(accentPressed, other.accentPressed, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      activeIndicator: Color.lerp(activeIndicator, other.activeIndicator, t)!,
      ringGradientStart: Color.lerp(
        ringGradientStart,
        other.ringGradientStart,
        t,
      )!,
      ringGradientEnd: Color.lerp(ringGradientEnd, other.ringGradientEnd, t)!,
      tabBarGradTop: Color.lerp(tabBarGradTop, other.tabBarGradTop, t)!,
      tabBarGradBottom: Color.lerp(
        tabBarGradBottom,
        other.tabBarGradBottom,
        t,
      )!,
      tabBarBorder: Color.lerp(tabBarBorder, other.tabBarBorder, t)!,
      tabBarShadow: Color.lerp(tabBarShadow, other.tabBarShadow, t)!,
      fabShadow: Color.lerp(fabShadow, other.fabShadow, t)!,
      glassFallbackSurface: Color.lerp(
        glassFallbackSurface,
        other.glassFallbackSurface,
        t,
      )!,
      success: Color.lerp(success, other.success, t)!,
      successSurface: Color.lerp(successSurface, other.successSurface, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSurface: Color.lerp(warningSurface, other.warningSurface, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSurface: Color.lerp(dangerSurface, other.dangerSurface, t)!,
      info: Color.lerp(info, other.info, t)!,
      infoSurface: Color.lerp(infoSurface, other.infoSurface, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
    );
  }
}

/// Spacing & sizing constants for layout, touch targets, and the floating bar.
abstract final class TallySpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double cardGap = 12;
  static const double md = 16;
  static const double cardPadding = 16;
  static const double screenH = 20;
  static const double lg = 24;
  static const double xl = 32;
  static const double touchMin = 44;
  static const double controlHeight = 48;
  static const double tabBarHeight = 60;
  static const double tabBarSide = 20;
  static const double tabBarBottom = 16;
  static const double tabBarBottomOffset = 12;
  static const double tabPlusSize = 60;
  static const double tabBarFabGap = 12;
  static const double tabActivePillWidth = 52;
  static const double tabActivePillHeight = 36;
  static const double tabActivePillRadius = 18;
  static const double scrollBottomClearance = 100;
  static const double contentMaxWidth = 560;
  static const double minTileWidth = 150;
}

/// Radius constants for cards, sheets, and pills.
abstract final class TallyRadii {
  static const double card = 24;
  static const double inner = 16;
  static const double sheet = 28;
  static const double pill = 999;

  static const BorderRadius cardRadius = BorderRadius.all(
    Radius.circular(card),
  );
  static const BorderRadius innerRadius = BorderRadius.all(
    Radius.circular(inner),
  );
  static const BorderRadius pillRadius = BorderRadius.all(
    Radius.circular(pill),
  );
  static const BorderRadius sheetTopRadius = BorderRadius.vertical(
    top: Radius.circular(sheet),
  );
}

/// Typography system built around Inter (`w400`–`w800`, body letter-spacing 0,
/// large metric numbers -1.5). System text scale is clamped to `1.0–1.3`.
abstract final class TallyTypography {
  static const String fontFamily = 'Inter';
  static const List<String> fontFallback = ['SF Pro Text', 'Roboto'];
  static const double textScaleMin = 1.0;
  static const double textScaleMax = 1.3;

  static TextStyle base({
    required double size,
    required double height,
    required FontWeight weight,
    double letterSpacing = 0,
    Color? color,
    bool tabular = false,
  }) => TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFallback,
    fontSize: size,
    height: height / size,
    fontWeight: weight,
    fontVariations: [FontVariation.weight(weight.value.toDouble())],
    letterSpacing: letterSpacing,
    color: color,
    fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
  );

  static TextStyle wordmark(TallyTokens t) => base(
    size: 28,
    height: 34,
    weight: FontWeight.w800,
    letterSpacing: -0.6,
    color: t.textPrimary,
  );

  static TextStyle emptyTitle(TallyTokens t) => base(
    size: 20,
    height: 26,
    weight: FontWeight.w700,
    letterSpacing: -0.3,
    color: t.textPrimary,
  );

  static TextStyle display(TallyTokens t) => base(
    size: 28,
    height: 34,
    weight: FontWeight.w800,
    letterSpacing: -0.6,
    color: t.textPrimary,
  );

  static TextStyle sectionTitle(TallyTokens t) =>
      base(size: 18, height: 24, weight: FontWeight.w700, color: t.textPrimary);

  static TextStyle cardTitle(TallyTokens t) =>
      base(size: 16, height: 22, weight: FontWeight.w600, color: t.textPrimary);

  static TextStyle body(TallyTokens t, {Color? color}) => base(
    size: 15,
    height: 21,
    weight: FontWeight.w400,
    color: color ?? t.textPrimary,
  );

  static TextStyle bodyMedium(TallyTokens t, {Color? color}) => base(
    size: 15,
    height: 21,
    weight: FontWeight.w500,
    color: color ?? t.textPrimary,
  );

  static TextStyle caption(TallyTokens t, {Color? color}) => base(
    size: 13,
    height: 18,
    weight: FontWeight.w500,
    color: color ?? t.textSecondary,
  );

  static TextStyle label(TallyTokens t, {Color? color}) => base(
    size: 12,
    height: 16,
    weight: FontWeight.w600,
    color: color ?? t.textPrimary,
  );

  static TextStyle buttonLabel(TallyTokens t, {Color? color}) => base(
    size: 14,
    height: 18,
    weight: FontWeight.w700,
    color: color ?? t.textPrimary,
  );

  static TextStyle micro(TallyTokens t, {Color? color}) => base(
    size: 11,
    height: 14,
    weight: FontWeight.w600,
    color: color ?? t.textSecondary,
  );

  static TextStyle avatarInitial(TallyTokens t, double size) {
    final fontSize = (size * 0.36).clamp(11.0, 18.0);
    return base(
      size: fontSize,
      height: fontSize + 4,
      weight: FontWeight.w700,
      color: t.textPrimary,
    );
  }

  static TextStyle metricHero(TallyTokens t, {Color? color}) => base(
    size: 40,
    height: 44,
    weight: FontWeight.w800,
    letterSpacing: -1.5,
    color: color ?? t.accent,
    tabular: true,
  );

  static TextStyle metricCompact(TallyTokens t, {Color? color}) => base(
    size: 24,
    height: 28,
    weight: FontWeight.w800,
    letterSpacing: -1.0,
    color: color ?? t.accent,
    tabular: true,
  );

  static TextStyle metricInput(TallyTokens t, {Color? color}) => base(
    size: 48,
    height: 54,
    weight: FontWeight.w800,
    letterSpacing: -1.5,
    color: color ?? t.accent,
    tabular: true,
  );
}

/// Performance-safe shadows & motion presets (zero saveLayer blur / blurRadius <= 24).
abstract final class TallyEffects {
  static const double pressScale = 0.97;
  static const Duration motionFast = Duration(milliseconds: 140);
  static const Duration motionNormal = Duration(milliseconds: 200);
  static const Duration feedInsertDuration = Duration(milliseconds: 180);

  static List<BoxShadow> glassShadows(TallyTokens t) => [
    BoxShadow(
      color: t.tabBarShadow,
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
  ];

  static List<BoxShadow> fabShadows(TallyTokens t) => [
    BoxShadow(color: t.fabShadow, blurRadius: 14, offset: const Offset(0, 6)),
  ];

  /// Edge-to-edge transparent system bars with light icons for dark-first canvas.
  static const SystemUiOverlayStyle systemUiOverlayStyle = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarContrastEnforced: false,
  );

  /// 6-character accent hex projected to native Dynamic Island widgets.
  static String dynamicIslandAccentHex(TallyTokens t) =>
      (t.accent.toARGB32() & 0xFFFFFF)
          .toRadixString(16)
          .padLeft(6, '0')
          .toUpperCase();
}

extension TallyTokensContext on BuildContext {
  TallyTokens get tallyTokens =>
      Theme.of(this).extension<TallyTokens>() ?? TallyTokens.dark;
}

/// Single-family Lucide icons per tracker category/template (zero emoji).
IconData trackerIconFor({
  String? keyOrName,
  required MetricKind kind,
  bool isSensitive = false,
}) {
  final raw = (keyOrName ?? '').toLowerCase();
  if (raw == 'custom' || raw.contains('özel')) {
    return LucideIcons.plus;
  }
  if (raw.contains('study') || raw.contains('ders')) {
    return LucideIcons.bookOpen;
  }
  if (raw.contains('run') || raw.contains('koşu') || raw.contains('kosu')) {
    return LucideIcons.footprints;
  }
  if (raw.contains('workout') || raw.contains('spor')) {
    return LucideIcons.dumbbell;
  }
  if (raw.contains('read') || raw.contains('okuma') || raw.contains('kitap')) {
    return LucideIcons.book;
  }
  if (raw.contains('lang') || raw.contains('dil')) {
    return LucideIcons.languages;
  }
  if (raw.contains('water') || raw.contains('su')) {
    return LucideIcons.droplet;
  }
  if (raw.contains('nutri') || raw.contains('beslen')) {
    return LucideIcons.apple;
  }
  if (raw.contains('weight') ||
      raw.contains('kilo') ||
      raw.contains('ağırlık')) {
    return LucideIcons.scale;
  }
  if (isSensitive) return LucideIcons.lock;
  return switch (kind) {
    MetricKind.duration => LucideIcons.clock,
    MetricKind.counter => LucideIcons.zap,
    MetricKind.distance => LucideIcons.footprints,
    MetricKind.mass => LucideIcons.scale,
    MetricKind.energy => LucideIcons.flame,
    MetricKind.boolean => LucideIcons.circleCheck,
    MetricKind.category => LucideIcons.layoutGrid,
    MetricKind.text => LucideIcons.fileText,
    MetricKind.datetime => LucideIcons.calendar,
    MetricKind.number => LucideIcons.barChart2,
  };
}
