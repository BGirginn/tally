import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tally/app_theme.dart';
import 'package:tally/core/components/tally_components.dart';
import 'package:tally/core/design/tally_tokens.dart';
import 'package:tally/features/groups/group_repository.dart';
import 'package:tally/features/tracking/domain/timer_engine.dart';
import 'package:tally/features/tracking/domain/tracker_templates.dart';
import 'package:tally/features/tracking/native_actions.dart';
import 'package:tally/features/tracking/tracking_repository.dart';
import 'package:tally/l10n/generated/app_localizations_en.dart';
import 'package:tally/main.dart';
import 'package:tally/tracking.dart';

double _contrast(Color fg, Color bg) {
  final l1 = fg.computeLuminance();
  final l2 = bg.computeLuminance();
  final hi = math.max(l1, l2);
  final lo = math.min(l1, l2);
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  test('WCAG AA contrast (>= 4.5:1) holds for all dark-first Tally tokens', () {
    const t = TallyTokens.dark;
    expect(t.accent, const Color(0xFFC8F53C));
    expect(tallyDarkTheme.scaffoldBackgroundColor, t.bg);
    expect(_contrast(t.textPrimary, t.bg), greaterThanOrEqualTo(4.5));
    expect(_contrast(t.textPrimary, t.surface), greaterThanOrEqualTo(4.5));
    expect(_contrast(t.textPrimary, t.surface2), greaterThanOrEqualTo(4.5));
    expect(_contrast(t.textSecondary, t.bg), greaterThanOrEqualTo(4.5));
    expect(_contrast(t.textSecondary, t.surface), greaterThanOrEqualTo(4.5));
    expect(_contrast(t.onAccent, t.accent), greaterThanOrEqualTo(4.5));
    expect(_contrast(t.accent, t.bg), greaterThanOrEqualTo(4.5));
    expect(_contrast(t.accent, t.surface), greaterThanOrEqualTo(4.5));
    expect(_contrast(t.danger, t.dangerSurface), greaterThanOrEqualTo(4.5));
    expect(_contrast(t.success, t.successSurface), greaterThanOrEqualTo(4.5));
    expect(_contrast(t.warning, t.warningSurface), greaterThanOrEqualTo(4.5));
    expect(_contrast(t.info, t.infoSurface), greaterThanOrEqualTo(4.5));

    final cs = tallyDarkTheme.colorScheme;
    final sem = TallySemanticColors.dark;
    expect(_contrast(cs.onSurface, cs.surface), greaterThanOrEqualTo(4.5));
    expect(_contrast(cs.onPrimary, cs.primary), greaterThanOrEqualTo(4.5));
    expect(_contrast(sem.successFg, sem.successBg), greaterThanOrEqualTo(4.5));
    expect(_contrast(sem.warningFg, sem.warningBg), greaterThanOrEqualTo(4.5));
    expect(_contrast(sem.dangerFg, sem.dangerBg), greaterThanOrEqualTo(4.5));
    expect(_contrast(sem.infoFg, sem.infoBg), greaterThanOrEqualTo(4.5));
    expect(_contrast(sem.neutralFg, sem.neutralBg), greaterThanOrEqualTo(4.5));
    expect(
      _contrast(sem.disabledFg, sem.disabledBg),
      greaterThanOrEqualTo(4.5),
    );
  });

  test(
    'English plural strings and Dynamic Island payload formatting are accurate',
    () async {
      final en = AppLocalizationsEn();
      expect(en.currentStreakLabel(1), 'Current streak: 1 day');
      expect(en.currentStreakLabel(3), 'Current streak: 3 days');
      expect(en.longestStreakLabel(1), 'Longest streak: 1 day');
      expect(en.activeDaysCount(1), '1 day');
      expect(en.homeSummaryCounts(1, 1), '1 tracker · 1 today');
      expect(en.homeSummaryCounts(2, 4), '2 trackers · 4 today');

      SharedPreferences.setMockInitialValues({});
      final store = TrackingStore(await SharedPreferences.getInstance());
      final studyDraft = instantiateTemplate(
        templateByKey('study')!,
        localeCode: 'en',
      );
      await store.addRichTracker(studyDraft);
      final sensitiveTemplate = mvpTrackerTemplates.lastWhere(
        (t) => t.isSensitive,
      );
      await store.addRichTracker(
        instantiateTemplate(sensitiveTemplate, localeCode: 'en'),
      );
      final tracker = store.trackers.first;
      final sensitiveTracker = store.trackers.last;

      final started = DateTime.utc(2026, 12, 12, 12, 0);
      final TrackingView viewWithTimer = (
        trackers: [tracker],
        entries: const [],
        goals: const {},
        timerDrafts: {
          tracker.id: TimerDraft(
            id: 'd1',
            trackerId: tracker.id,
            metricKey: tracker.primaryMetric.key,
            activeStartedAtUtc: started,
            updatedAtUtc: started,
          ),
        },
      );
      expect(runningTimerPayload(viewWithTimer), {
        'startMs': started.millisecondsSinceEpoch,
        'trackerName': tracker.name,
        'accentHex': 'C8F53C',
      });

      final TrackingView viewSensitive = (
        trackers: [sensitiveTracker],
        entries: const [],
        goals: const {},
        timerDrafts: {
          sensitiveTracker.id: TimerDraft(
            id: 'd2',
            trackerId: sensitiveTracker.id,
            metricKey: sensitiveTracker.primaryMetric.key,
            activeStartedAtUtc: started,
            updatedAtUtc: started,
          ),
        },
      );
      expect(runningTimerPayload(viewSensitive), isNull);
    },
  );

  testWidgets(
    'GlassTabBar floating pill, EmptyState single CTA, conditional bell dot, and zero 200% overflow',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final platform = tester.binding.platformDispatcher;
      platform.localesTestValue = const [Locale('tr')];
      platform.textScaleFactorTestValue = 2.0;
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(360, 640);
      addTearDown(platform.clearLocalesTestValue);
      addTearDown(platform.clearTextScaleFactorTestValue);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      SharedPreferences.setMockInitialValues({});
      final store = TrackingStore(await SharedPreferences.getInstance());
      addTearDown(store.dispose);

      await tester.pumpWidget(TallyApp(store: store));
      await tester.pumpAndSettle();

      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.debugShowCheckedModeBanner, isFalse);

      // 5-slot floating GlassTabBar replaces Material NavigationBar and FAB.
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.byType(GlassTabBar), findsOneWidget);
      expect(find.byTooltip('Akış'), findsOneWidget);
      expect(find.byTooltip('Gruplar'), findsOneWidget);
      expect(find.byTooltip('İstatistik'), findsOneWidget);
      expect(find.byTooltip('Profil'), findsOneWidget);
      expect(find.byTooltip('Hızlı kayıt'), findsOneWidget);

      // EmptyState has compact 2x2 starter card, non-lime invite action, and quiet privacy footnote.
      expect(find.byType(EmptyStateCard), findsOneWidget);
      expect(find.byType(PrimaryButton), findsNothing);
      expect(find.text('İlk sayacını başlat'), findsOneWidget);
      expect(find.text('Arkadaş davet et'), findsOneWidget);
      expect(find.text('Ham kayıtlar gizli kalır'), findsOneWidget);
      expect(
        find.text('Ortak hobiler ve hedefler için grup kur veya kodla katıl.'),
        findsNothing,
      );

      // Unread bell dot is hidden when unread count is 0.
      expect(find.byKey(const Key('bell_unread_dot')), findsNothing);

      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'GlassTabBar omits BackdropFilter and uses opaque #1B1D25 surface in fallback and highContrast modes',
    (tester) async {
      final items = const [
        GlassTabItem(icon: LucideIcons.house, label: 'Feed'),
        GlassTabItem(icon: LucideIcons.users, label: 'Groups'),
        GlassTabItem(icon: LucideIcons.barChart2, label: 'Stats'),
        GlassTabItem(icon: LucideIcons.user, label: 'Profile', isAvatar: true),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: tallyDarkTheme,
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: GlassTabBar(
                selectedIndex: 0,
                onSelect: (_) {},
                onAdd: () {},
                addLabel: 'New log',
                items: items,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(BackdropFilter), findsNothing);
      expect(find.byType(Opacity), findsNothing);
      expect(
        find.descendant(
          of: find.byType(GlassTabBar),
          matching: find.byType(RepaintBoundary),
        ),
        findsOneWidget,
      );

      // High-contrast mode still omits BackdropFilter and uses glassFallbackSurface.
      tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(highContrast: true);
      addTearDown(
        tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: tallyDarkTheme,
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: GlassTabBar(
                selectedIndex: 0,
                onSelect: (_) {},
                onAdd: () {},
                addLabel: 'New log',
                items: items,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(BackdropFilter), findsNothing);
      final opaqueContainers = tester
          .widgetList<Container>(
            find.descendant(
              of: find.byType(GlassTabBar),
              matching: find.byType(Container),
            ),
          )
          .where((c) {
            final d = c.decoration;
            return d is BoxDecoration &&
                d.color == TallyTokens.dark.glassFallbackSurface;
          });
      expect(opaqueContainers, isNotEmpty);
      expect(
        find.descendant(
          of: find.byType(GlassTabBar),
          matching: find.byType(RepaintBoundary),
        ),
        findsOneWidget,
      );
      final activePills = tester.widgetList<AnimatedContainer>(
        find.descendant(
          of: find.byType(GlassTabBar),
          matching: find.byType(AnimatedContainer),
        ),
      );
      expect(activePills.length, 4);
      final firstPillSize = tester.getSize(
        find
            .descendant(
              of: find.byType(GlassTabBar),
              matching: find.byType(AnimatedContainer),
            )
            .first,
      );
      expect(firstPillSize, const Size(52, 36));
      final firstDecor = activePills.first.decoration! as BoxDecoration;
      expect(firstDecor.color, TallyTokens.dark.activeIndicator);
      final plusSize = tester.getSize(
        find.descendant(
          of: find.byTooltip('New log'),
          matching: find.byType(Container),
        ),
      );
      expect(plusSize, const Size(60, 60));
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('TallyApp clamps system font scaling to 1.0–1.3', (tester) async {
    final platform = tester.binding.platformDispatcher;
    platform.localesTestValue = const [Locale('en')];
    platform.textScaleFactorTestValue = 2.0;
    addTearDown(() {
      platform.clearLocalesTestValue();
      platform.clearTextScaleFactorTestValue();
    });

    SharedPreferences.setMockInitialValues({
      'tally.onboarding_completed.v1': true,
    });
    final prefs = await SharedPreferences.getInstance();
    final store = TrackingStore(prefs);
    final groups = LocalGroupRepository();
    addTearDown(groups.dispose);

    await tester.pumpWidget(
      TallyApp(store: store, groupStore: groups, preferences: prefs),
    );
    await tester.pumpAndSettle();

    final scaffoldContext = tester.element(find.byType(Scaffold).first);
    expect(MediaQuery.textScalerOf(scaffoldContext).scale(10.0), 13.0);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'GlassTabBar slides hidden when keyboard opens and returns on dismiss',
    (tester) async {
      final platform = tester.binding.platformDispatcher;
      platform.localesTestValue = const [Locale('en')];
      addTearDown(platform.clearLocalesTestValue);

      tester.view.viewInsets = FakeViewPadding.zero;
      addTearDown(tester.view.resetViewInsets);

      SharedPreferences.setMockInitialValues({
        'tally.onboarding_completed.v1': true,
      });
      final prefs = await SharedPreferences.getInstance();
      final store = TrackingStore(prefs);
      final groups = LocalGroupRepository();
      addTearDown(groups.dispose);

      await tester.pumpWidget(
        TallyApp(store: store, groupStore: groups, preferences: prefs),
      );
      await tester.pumpAndSettle();

      AnimatedSlide slideWidget() => tester.widget<AnimatedSlide>(
        find.descendant(
          of: find.byType(GlassTabBar),
          matching: find.byType(AnimatedSlide),
        ),
      );
      expect(slideWidget().offset, Offset.zero);
      expect(slideWidget().duration, const Duration(milliseconds: 200));

      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(slideWidget().offset, const Offset(0, 1.8));
      final ignorePointer = tester.widget<IgnorePointer>(
        find
            .descendant(
              of: find.byType(GlassTabBar),
              matching: find.byType(IgnorePointer),
            )
            .first,
      );
      expect(ignorePointer.ignoring, isTrue);

      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      expect(slideWidget().offset, Offset.zero);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Reduce Motion disables press scale & tab animations without Opacity',
    (tester) async {
      final platform = tester.binding.platformDispatcher;
      platform.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(platform.clearAccessibilityFeaturesTestValue);

      await tester.pumpWidget(
        MaterialApp(
          theme: tallyDarkTheme,
          home: Scaffold(
            body: PrimaryButton(label: 'Tap', onPressed: () {}),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(AnimatedScale), findsNothing);
      expect(find.byType(AnimatedOpacity), findsNothing);
      expect(find.byType(Opacity), findsNothing);

      platform.clearAccessibilityFeaturesTestValue();
      await tester.pumpWidget(
        MaterialApp(
          theme: tallyDarkTheme,
          home: Scaffold(
            body: PrimaryButton(label: 'Tap', onPressed: () {}),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(AnimatedScale), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('Tablet viewport constrains feed cards to maxWidth 560', (
    tester,
  ) async {
    final platform = tester.binding.platformDispatcher;
    platform.localesTestValue = const [Locale('en')];
    addTearDown(platform.clearLocalesTestValue);

    tester.view.physicalSize = const Size(1024, 1366);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({
      'tally.onboarding_completed.v1': true,
    });
    final prefs = await SharedPreferences.getInstance();
    final store = TrackingStore(prefs);
    await store.addTracker('Running', 'km');
    await store.addEntry(store.trackers.first, 520, DateTime(2026, 12, 12, 12));
    final groups = LocalGroupRepository();
    addTearDown(groups.dispose);

    await tester.pumpWidget(
      TallyApp(
        store: store,
        groupStore: groups,
        preferences: prefs,
        clock: () => DateTime(2026, 12, 12, 12),
      ),
    );
    await tester.pumpAndSettle();

    final feedWidth = tester.getSize(find.byType(FeedCard).first).width;
    expect(feedWidth, lessThanOrEqualTo(TallySpacing.contentMaxWidth));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('GlassTabBar uses platform-aware snug bottom spacing', (
    tester,
  ) async {
    const items = [
      GlassTabItem(icon: LucideIcons.house, label: 'Feed'),
      GlassTabItem(icon: LucideIcons.users, label: 'Groups'),
      GlassTabItem(icon: LucideIcons.barChart2, label: 'Stats'),
      GlassTabItem(icon: LucideIcons.user, label: 'Profile', isAvatar: true),
    ];

    Future<double> measureBottomGap({
      required TargetPlatform platform,
      required FakeViewPadding padding,
    }) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(400, 800);
      tester.view.padding = padding;
      tester.view.viewPadding = padding;
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey('${platform.name}-${padding.bottom}'),
          theme: tallyDarkTheme.copyWith(platform: platform),
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: GlassTabBar(
                selectedIndex: 0,
                onSelect: (_) {},
                onAdd: () {},
                items: items,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final pillRect = tester.getRect(
        find
            .descendant(
              of: find.byType(GlassTabBar),
              matching: find.byType(RepaintBoundary),
            )
            .first,
      );
      return 800.0 - pillRect.bottom;
    }

    addTearDown(() {
      tester.view.resetViewPadding();
      tester.view.resetPadding();
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    // Face ID iPhone (bottom 34): 34 - 12 = 22.0
    expect(
      await measureBottomGap(
        platform: TargetPlatform.iOS,
        padding: const FakeViewPadding(bottom: 34),
      ),
      22.0,
    );

    // Android gesture nav (bottom 24): 24 - 12 = 12.0
    expect(
      await measureBottomGap(
        platform: TargetPlatform.android,
        padding: const FakeViewPadding(bottom: 24),
      ),
      12.0,
    );

    // Android 3-button nav (bottom 48): 48 - 12 = 36.0
    expect(
      await measureBottomGap(
        platform: TargetPlatform.android,
        padding: const FakeViewPadding(bottom: 48),
      ),
      36.0,
    );

    // Zero bottom inset: 16.0
    expect(
      await measureBottomGap(
        platform: TargetPlatform.iOS,
        padding: FakeViewPadding.zero,
      ),
      16.0,
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'GlassTabBar renders icon-only slots without visible text labels',
    (tester) async {
      const items = [
        GlassTabItem(icon: LucideIcons.house, label: 'Feed'),
        GlassTabItem(icon: LucideIcons.users, label: 'Groups'),
        GlassTabItem(icon: LucideIcons.barChart2, label: 'Stats'),
        GlassTabItem(icon: LucideIcons.user, label: 'Profile', isAvatar: true),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: tallyDarkTheme,
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: GlassTabBar(
                selectedIndex: 0,
                onSelect: (_) {},
                onAdd: () {},
                addLabel: 'New log',
                profileName: 'Tally',
                items: items,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      for (final label in ['Feed', 'Groups', 'Stats', 'Profile']) {
        expect(find.byTooltip(label), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(GlassTabBar),
            matching: find.text(label),
          ),
          findsNothing,
        );
      }
      expect(find.byTooltip('New log'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Groups root tab omits back arrow and stacks full-width Create over 2-up actions',
    (tester) async {
      final platform = tester.binding.platformDispatcher;
      platform.localesTestValue = const [Locale('en')];
      addTearDown(platform.clearLocalesTestValue);

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({
        'tally.onboarding_completed.v1': true,
      });
      final prefs = await SharedPreferences.getInstance();
      final store = TrackingStore(prefs);
      final groups = LocalGroupRepository();
      addTearDown(groups.dispose);

      await tester.pumpWidget(
        TallyApp(store: store, groupStore: groups, preferences: prefs),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Groups'));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);

      final createRect = tester.getRect(
        find.widgetWithText(PrimaryButton, 'Create group'),
      );
      final joinRect = tester.getRect(
        find.widgetWithText(SecondaryButton, 'Join with code'),
      );
      final importRect = tester.getRect(
        find.widgetWithText(SecondaryButton, 'Import template'),
      );

      expect(createRect.width, greaterThan(joinRect.width));
      expect(joinRect.top, closeTo(importRect.top, 0.5));
      expect(joinRect.top, greaterThanOrEqualTo(createRect.bottom));
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
