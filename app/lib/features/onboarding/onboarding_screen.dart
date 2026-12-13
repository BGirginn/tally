import 'package:material_ui/material_ui.dart';

import '../../core/components/tally_components.dart';
import '../../core/design/tally_tokens.dart';
import '../../l10n/generated/app_localizations.dart';

/// 3-page offline welcome tour (Screen #01) navigable without swipe gestures.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, this.onComplete});

  final VoidCallback? onComplete;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  var _pageIndex = 0;

  void _finish() {
    if (widget.onComplete != null) {
      widget.onComplete!();
      return;
    }
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final t = context.tallyTokens;
    final pages = [
      (
        icon: Icons.track_changes_outlined,
        title: strings.onboardingTitle1,
        body: strings.onboardingBody1,
      ),
      (
        icon: Icons.timer_outlined,
        title: strings.onboardingTitle2,
        body: strings.onboardingBody2,
      ),
      (
        icon: Icons.groups_outlined,
        title: strings.onboardingTitle3,
        body: strings.onboardingBody3,
      ),
    ];
    final current = pages[_pageIndex];
    final isLast = _pageIndex == pages.length - 1;

    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(
        title: Text('Tally', style: TallyTypography.wordmark(t)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: TallySpacing.xs),
            child: SecondaryButton(
              label: strings.onboardingSkip,
              onPressed: _finish,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(TallySpacing.lg),
              child: AppCard(
                elevated: true,
                padding: const EdgeInsets.all(TallySpacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: _pageIndex == 0
                          ? const TallyAvatar(
                              name: 'Tally',
                              size: 72,
                              hasStreakRing: true,
                            )
                          : Container(
                              width: 76,
                              height: 76,
                              decoration: BoxDecoration(
                                color: t.accentPillBg,
                                borderRadius: TallyRadii.cardRadius,
                                border: Border.all(color: t.borderGlass),
                              ),
                              child: Icon(
                                current.icon,
                                size: 36,
                                color: t.accent,
                              ),
                            ),
                    ),
                    const SizedBox(height: TallySpacing.md),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < pages.length; i++)
                          Container(
                            margin: const EdgeInsets.symmetric(
                              horizontal: TallySpacing.xxs,
                            ),
                            width: i == _pageIndex ? 22 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: i == _pageIndex ? t.accent : t.surface2,
                              borderRadius: TallyRadii.pillRadius,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: TallySpacing.md),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        strings.onboardingPageIndicator(
                          _pageIndex + 1,
                          pages.length,
                        ),
                        textAlign: TextAlign.center,
                        style: TallyTypography.label(t, color: t.accent),
                      ),
                    ),
                    const SizedBox(height: TallySpacing.sm),
                    Text(
                      current.title,
                      textAlign: TextAlign.center,
                      style: TallyTypography.display(t),
                    ),
                    const SizedBox(height: TallySpacing.sm),
                    Text(
                      current.body,
                      textAlign: TextAlign.center,
                      style: TallyTypography.body(t, color: t.textSecondary),
                    ),
                    const SizedBox(height: TallySpacing.lg),
                    PrimaryButton(
                      label: isLast
                          ? strings.onboardingStart
                          : strings.onboardingNext,
                      expand: true,
                      onPressed: isLast
                          ? _finish
                          : () => setState(() => _pageIndex += 1),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
