import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_theme.dart';
import '../../core/components/tally_components.dart';
import '../../core/design/tally_tokens.dart';
import '../../data/remote/supabase_account_gateway.dart';
import '../../l10n/generated/app_localizations.dart';
import '../analytics/analytics_registry.dart';

/// Screens #02 & #19: Profile setup, purpose-separated KVKK/GDPR consents & in-app support.
class ProfileConsentScreen extends ConsumerStatefulWidget {
  const ProfileConsentScreen({super.key});

  @override
  ConsumerState<ProfileConsentScreen> createState() =>
      _ProfileConsentScreenState();
}

class _ProfileConsentScreenState extends ConsumerState<ProfileConsentScreen> {
  final _nameCtrl = TextEditingController();
  final _tzCtrl = TextEditingController(text: 'Europe/Istanbul');
  final _supportCtrl = TextEditingController();

  bool _kvkkCore = true;
  bool _analytics = false;
  bool _groupProjection = true;
  bool _externalShare = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(appPreferencesProvider);
    if (prefs != null) {
      _nameCtrl.text = prefs.getString('tally.profile.display_name') ?? '';
      _tzCtrl.text = prefs.getString('tally.profile.tz') ?? 'Europe/Istanbul';
      _kvkkCore = prefs.getBool('tally.consent.kvkk_core') ?? true;
      _analytics = prefs.getBool('tally.consent.analytics') ?? false;
      _groupProjection =
          prefs.getBool('tally.consent.group_projection') ?? true;
      _externalShare = prefs.getBool('tally.consent.external_share') ?? false;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _tzCtrl.dispose();
    _supportCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final t = context.tallyTokens;
    final locale = ref.watch(appLocaleProvider);
    final weekStart = ref.watch(weekStartDayProvider);
    final gateway = ref.read(accountGatewayProvider);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(
        title: Text(
          strings.profileConsentTitle,
          style: TallyTypography.sectionTitle(t),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: TallySpacing.contentMaxWidth,
          ),
          child: ListView(
            padding: const EdgeInsets.all(TallySpacing.screenH),
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _nameCtrl,
                      maxLength: 100,
                      decoration: InputDecoration(
                        labelText: strings.profileDisplayNameLabel,
                      ),
                    ),
                    const SizedBox(height: TallySpacing.xs),
                    TextField(
                      controller: _tzCtrl,
                      decoration: InputDecoration(
                        labelText: strings.profileTimezoneLabel,
                      ),
                    ),
                    const SizedBox(height: TallySpacing.xs),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        strings.consentKvkkCore,
                        style: TallyTypography.body(t),
                      ),
                      value: _kvkkCore,
                      onChanged: (v) => setState(() => _kvkkCore = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        strings.consentAnalytics,
                        style: TallyTypography.body(t),
                      ),
                      value: _analytics,
                      onChanged: (v) => setState(() => _analytics = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        strings.consentGroupProjection,
                        style: TallyTypography.body(t),
                      ),
                      value: _groupProjection,
                      onChanged: (v) => setState(() => _groupProjection = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        strings.consentExternalShare,
                        style: TallyTypography.body(t),
                      ),
                      value: _externalShare,
                      onChanged: (v) => setState(() => _externalShare = v),
                    ),
                    const SizedBox(height: TallySpacing.sm),
                    PrimaryButton(
                      label: strings.saveProfileAndConsent,
                      expand: true,
                      onPressed: _saving || !_kvkkCore
                          ? null
                          : () => _save(
                              gateway,
                              locale?.languageCode ?? 'tr',
                              weekStart,
                            ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: TallySpacing.cardGap),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      strings.supportSectionTitle,
                      style: TallyTypography.cardTitle(t),
                    ),
                    const SizedBox(height: TallySpacing.xs),
                    TextField(
                      controller: _supportCtrl,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: strings.supportMessageHint,
                      ),
                    ),
                    const SizedBox(height: TallySpacing.sm),
                    SecondaryButton(
                      label: strings.supportSendAction,
                      icon: Icons.support_agent_outlined,
                      onPressed: () {
                        final msg = _supportCtrl.text.trim();
                        if (msg.isEmpty) return;
                        ref
                            .read(analyticsRecorderProvider)
                            .record(
                              TallyAnalyticsEvent.supportSubmitted,
                              properties: const {'surface': 'in_app_support'},
                            );
                        _supportCtrl.clear();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(strings.supportSentMessage)),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save(
    AccountMutationsGateway? gateway,
    String localeCode,
    int weekStart,
  ) async {
    setState(() => _saving = true);
    final prefs = ref.read(appPreferencesProvider);
    final name = _nameCtrl.text.trim().isEmpty
        ? 'Tally'
        : _nameCtrl.text.trim();
    final tz = _tzCtrl.text.trim().isEmpty
        ? 'Europe/Istanbul'
        : _tzCtrl.text.trim();
    try {
      if (prefs != null) {
        await prefs.setString('tally.profile.display_name', name);
        await prefs.setString('tally.profile.tz', tz);
        await prefs.setBool('tally.consent.kvkk_core', _kvkkCore);
        await prefs.setBool('tally.consent.analytics', _analytics);
        await prefs.setBool('tally.consent.group_projection', _groupProjection);
        await prefs.setBool('tally.consent.external_share', _externalShare);
      }
      if (gateway != null) {
        await gateway.upsertProfile(
          displayName: name,
          tz: tz,
          weekStart: weekStart,
          locale: localeCode == 'en' ? 'en' : 'tr',
        );
        for (final entry in {
          'kvkk_core': _kvkkCore,
          'analytics': _analytics,
          'group_projection': _groupProjection,
          'external_share': _externalShare,
        }.entries) {
          await gateway.recordConsent(
            consentKey: entry.key,
            policyVersion: 'v1.0',
            granted: entry.value,
          );
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).profileConsentSaved),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
