import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/design/tally_tokens.dart';
import 'features/tracking/domain/metric_catalog.dart';

final appPreferencesProvider = Provider<SharedPreferences?>((_) => null);

final appThemeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
  dependencies: [appPreferencesProvider],
);

class ThemeModeController extends Notifier<ThemeMode> {
  static const _prefKey = 'tally.pref.theme_mode';

  @override
  ThemeMode build() {
    final saved = ref.watch(appPreferencesProvider)?.getString(_prefKey);
    return switch (saved) {
      'light' => ThemeMode.light,
      'system' => ThemeMode.system,
      _ => ThemeMode.dark,
    };
  }

  void setThemeMode(ThemeMode mode) {
    state = mode;
    final prefs = ref.read(appPreferencesProvider);
    if (prefs != null) {
      unawaited(prefs.setString(_prefKey, mode.name));
    }
  }
}

final appLocaleProvider = NotifierProvider<AppLocaleController, Locale?>(
  AppLocaleController.new,
  dependencies: [appPreferencesProvider],
);

class AppLocaleController extends Notifier<Locale?> {
  static const _prefKey = 'tally.pref.locale';

  @override
  Locale? build() {
    final code = ref.watch(appPreferencesProvider)?.getString(_prefKey);
    if (code == 'tr' || code == 'en') return Locale(code!);
    return null;
  }

  void setLocale(Locale? locale) {
    state = locale;
    final prefs = ref.read(appPreferencesProvider);
    if (prefs == null) return;
    if (locale == null) {
      unawaited(prefs.remove(_prefKey));
    } else {
      unawaited(prefs.setString(_prefKey, locale.languageCode));
    }
  }
}

final weekStartDayProvider = NotifierProvider<WeekStartDayController, int>(
  WeekStartDayController.new,
  dependencies: [appPreferencesProvider],
);

class WeekStartDayController extends Notifier<int> {
  static const _prefKey = 'tally.pref.week_start';

  @override
  int build() {
    final saved = ref.watch(appPreferencesProvider)?.getInt(_prefKey);
    if (saved != null && saved >= 1 && saved <= 7) return saved;
    return DateTime.monday;
  }

  void setWeekStart(int weekday) {
    final clamped = weekday.clamp(1, 7);
    state = clamped;
    final prefs = ref.read(appPreferencesProvider);
    if (prefs != null) {
      unawaited(prefs.setInt(_prefKey, clamped));
    }
  }
}

/// Light mode is deferred per v2 scope; derived from semantic dark tokens.
final tallyLightTheme = _themeFromTokens(TallyTokens.dark);

final tallyDarkTheme = _themeFromTokens(TallyTokens.dark);

ThemeData _themeFromTokens(TallyTokens t) {
  final colors = ColorScheme.dark(
    surface: t.surface,
    surfaceContainerHighest: t.surface2,
    onSurface: t.textPrimary,
    onSurfaceVariant: t.textSecondary,
    outline: t.borderGlass,
    outlineVariant: t.border,
    primary: t.accent,
    onPrimary: t.onAccent,
    secondary: t.accentGradientEnd,
    onSecondary: t.onAccent,
    secondaryContainer: t.accentPillBg,
    onSecondaryContainer: t.accent,
    error: t.danger,
    onError: t.onAccent,
    errorContainer: t.dangerSurface,
    onErrorContainer: t.danger,
  );
  final base = ThemeData(
    colorScheme: colors,
    fontFamily: TallyTypography.fontFamily,
  );
  final inputBorder = OutlineInputBorder(
    borderRadius: TallyRadii.pillRadius,
    borderSide: BorderSide(color: t.border),
  );
  final cardShape = RoundedRectangleBorder(
    borderRadius: TallyRadii.cardRadius,
    side: BorderSide(color: t.border),
  );
  const controlSize = Size(TallySpacing.touchMin, TallySpacing.controlHeight);
  const pillShape = RoundedRectangleBorder(borderRadius: TallyRadii.pillRadius);

  return base.copyWith(
    scaffoldBackgroundColor: t.bg,
    dividerColor: t.border,
    dividerTheme: DividerThemeData(color: t.border, thickness: 1, space: 1),
    extensions: [t, TallySemanticColors.fromTokens(t)],
    appBarTheme: AppBarThemeData(
      backgroundColor: t.bg,
      foregroundColor: t.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: TallyEffects.systemUiOverlayStyle,
      titleTextStyle: TallyTypography.wordmark(t),
    ),
    iconTheme: IconThemeData(color: t.textPrimary, size: 22),
    textTheme: base.textTheme.copyWith(
      headlineSmall: TallyTypography.sectionTitle(t),
      headlineMedium: TallyTypography.metricCompact(t),
      titleLarge: TallyTypography.sectionTitle(t),
      titleMedium: TallyTypography.cardTitle(t),
      titleSmall: TallyTypography.label(t),
      bodyLarge: TallyTypography.body(t),
      bodyMedium: TallyTypography.body(t),
      bodySmall: TallyTypography.caption(t),
      labelLarge: TallyTypography.label(t),
      labelMedium: TallyTypography.caption(t),
      labelSmall: TallyTypography.label(t, color: t.textSecondary),
    ),
    cardTheme: CardThemeData(
      color: t.surface,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      margin: EdgeInsets.zero,
      shape: cardShape,
    ),
    listTileTheme: ListTileThemeData(
      textColor: t.textPrimary,
      iconColor: t.passiveIcon,
      titleTextStyle: TallyTypography.cardTitle(t),
      subtitleTextStyle: TallyTypography.caption(t),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: t.surface2,
      selectedColor: t.accentPillBg,
      labelStyle: TallyTypography.label(t),
      side: BorderSide(color: t.border),
      shape: pillShape,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: t.surface,
      barrierColor: t.scrim,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: TallyRadii.cardRadius,
        side: BorderSide(color: t.border),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: t.surface,
      modalBackgroundColor: t.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: TallyRadii.sheetTopRadius,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: t.surface2,
      contentTextStyle: TallyTypography.body(t),
      actionTextColor: t.accent,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: TallyRadii.innerRadius,
        side: BorderSide(color: t.border),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: t.surface2,
      labelStyle: TallyTypography.caption(t),
      hintStyle: TallyTypography.caption(t),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: TallySpacing.screenH,
        vertical: TallySpacing.sm + 2,
      ),
      border: inputBorder,
      enabledBorder: inputBorder,
      focusedBorder: inputBorder.copyWith(
        borderSide: BorderSide(color: t.accent, width: 1.5),
      ),
      errorBorder: inputBorder.copyWith(
        borderSide: BorderSide(color: t.danger),
      ),
      focusedErrorBorder: inputBorder.copyWith(
        borderSide: BorderSide(color: t.danger, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: t.accent,
        foregroundColor: t.onAccent,
        minimumSize: controlSize,
        textStyle: TallyTypography.label(t, color: t.onAccent),
        shape: pillShape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: t.textPrimary,
        backgroundColor: t.surface2,
        minimumSize: controlSize,
        textStyle: TallyTypography.label(t),
        shape: pillShape,
        side: BorderSide(color: t.border),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: t.accent,
        minimumSize: controlSize,
        textStyle: TallyTypography.label(t, color: t.accent),
        shape: pillShape,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(TallySpacing.touchMin, TallySpacing.touchMin),
        foregroundColor: t.textPrimary,
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? t.onAccent : t.textSecondary,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? t.accent : t.surface2,
      ),
      trackOutlineColor: WidgetStatePropertyAll(t.border),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: t.accent,
      linearTrackColor: t.surface2,
      borderRadius: TallyRadii.pillRadius,
    ),
  );
}

@immutable
class TallySemanticColors extends ThemeExtension<TallySemanticColors> {
  const TallySemanticColors({
    required this.successBg,
    required this.successFg,
    required this.warningBg,
    required this.warningFg,
    required this.dangerBg,
    required this.dangerFg,
    required this.infoBg,
    required this.infoFg,
    required this.neutralBg,
    required this.neutralFg,
    required this.disabledBg,
    required this.disabledFg,
    required this.skeleton,
    required this.focusRing,
  });

  factory TallySemanticColors.fromTokens(TallyTokens t) => TallySemanticColors(
    successBg: t.successSurface,
    successFg: t.success,
    warningBg: t.warningSurface,
    warningFg: t.warning,
    dangerBg: t.dangerSurface,
    dangerFg: t.danger,
    infoBg: t.infoSurface,
    infoFg: t.info,
    neutralBg: t.surface2,
    neutralFg: t.passiveIcon,
    disabledBg: t.surface,
    disabledFg: t.textSecondary,
    skeleton: t.surface2,
    focusRing: t.accent,
  );

  final Color successBg;
  final Color successFg;
  final Color warningBg;
  final Color warningFg;
  final Color dangerBg;
  final Color dangerFg;
  final Color infoBg;
  final Color infoFg;
  final Color neutralBg;
  final Color neutralFg;
  final Color disabledBg;
  final Color disabledFg;
  final Color skeleton;
  final Color focusRing;

  static final dark = TallySemanticColors.fromTokens(TallyTokens.dark);
  static final light = dark;

  @override
  TallySemanticColors copyWith({
    Color? successBg,
    Color? successFg,
    Color? warningBg,
    Color? warningFg,
    Color? dangerBg,
    Color? dangerFg,
    Color? infoBg,
    Color? infoFg,
    Color? neutralBg,
    Color? neutralFg,
    Color? disabledBg,
    Color? disabledFg,
    Color? skeleton,
    Color? focusRing,
  }) => TallySemanticColors(
    successBg: successBg ?? this.successBg,
    successFg: successFg ?? this.successFg,
    warningBg: warningBg ?? this.warningBg,
    warningFg: warningFg ?? this.warningFg,
    dangerBg: dangerBg ?? this.dangerBg,
    dangerFg: dangerFg ?? this.dangerFg,
    infoBg: infoBg ?? this.infoBg,
    infoFg: infoFg ?? this.infoFg,
    neutralBg: neutralBg ?? this.neutralBg,
    neutralFg: neutralFg ?? this.neutralFg,
    disabledBg: disabledBg ?? this.disabledBg,
    disabledFg: disabledFg ?? this.disabledFg,
    skeleton: skeleton ?? this.skeleton,
    focusRing: focusRing ?? this.focusRing,
  );

  @override
  TallySemanticColors lerp(
    covariant ThemeExtension<TallySemanticColors>? other,
    double t,
  ) {
    if (other is! TallySemanticColors) return this;
    return TallySemanticColors(
      successBg: Color.lerp(successBg, other.successBg, t)!,
      successFg: Color.lerp(successFg, other.successFg, t)!,
      warningBg: Color.lerp(warningBg, other.warningBg, t)!,
      warningFg: Color.lerp(warningFg, other.warningFg, t)!,
      dangerBg: Color.lerp(dangerBg, other.dangerBg, t)!,
      dangerFg: Color.lerp(dangerFg, other.dangerFg, t)!,
      infoBg: Color.lerp(infoBg, other.infoBg, t)!,
      infoFg: Color.lerp(infoFg, other.infoFg, t)!,
      neutralBg: Color.lerp(neutralBg, other.neutralBg, t)!,
      neutralFg: Color.lerp(neutralFg, other.neutralFg, t)!,
      disabledBg: Color.lerp(disabledBg, other.disabledBg, t)!,
      disabledFg: Color.lerp(disabledFg, other.disabledFg, t)!,
      skeleton: Color.lerp(skeleton, other.skeleton, t)!,
      focusRing: Color.lerp(focusRing, other.focusRing, t)!,
    );
  }
}

/// Consistent icon helper delegating to [trackerIconFor].
IconData metricKindIcon(MetricKind kind, {bool isSensitive = false}) =>
    trackerIconFor(kind: kind, isSensitive: isSensitive);
