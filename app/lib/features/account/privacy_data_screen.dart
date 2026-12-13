import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../app_theme.dart';
import '../../core/components/tally_components.dart';
import '../../core/design/tally_tokens.dart';
import '../../data/remote/supabase_account_gateway.dart';
import '../../l10n/generated/app_localizations.dart';
import '../analytics/analytics_registry.dart';
import '../groups/group_controller.dart';
import '../notifications/notification_controller.dart';
import '../onboarding/onboarding_screen.dart';
import '../sync/sync_conflicts_dialog.dart';
import '../sync/sync_controller.dart';
import '../tracking/domain/metric_catalog.dart';
import '../tracking/domain/tracking_models.dart';
import '../tracking/tracking_controller.dart';
import '../tracking/unit_preferences_controller.dart';
import 'domain/csv_import.dart';
import 'domain/data_export.dart';
import 'domain/legacy_claim.dart';
import 'legacy_claim_dialog.dart';
import 'profile_consent_screen.dart';

class PrivacyDataScreen extends ConsumerStatefulWidget {
  const PrivacyDataScreen({
    super.key,
    this.accountPage,
    this.bottomNavigationBar,
    this.onSignOut,
  });

  final WidgetBuilder? accountPage;
  final Widget? bottomNavigationBar;
  final VoidCallback? onSignOut;

  @override
  ConsumerState<PrivacyDataScreen> createState() => _PrivacyDataScreenState();
}

class _PrivacyDataScreenState extends ConsumerState<PrivacyDataScreen> {
  String? _exportPreview;
  String _exportExt = 'json';
  bool _deleting = false;

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(trackingProvider);
    final groups = ref.watch(groupsProvider);
    final syncState = ref.watch(syncControllerProvider);
    final coordinator = ref.watch(syncCoordinatorProvider);
    final themeMode = ref.watch(appThemeModeProvider);
    final appLocale = ref.watch(appLocaleProvider);
    final weekStart = ref.watch(weekStartDayProvider);
    final unitSystem = ref.watch(unitSystemProvider);
    final notifPrefs = ref.watch(notificationPreferencesProvider);
    final notifController = ref.read(notificationPreferencesProvider.notifier);
    final strings = AppLocalizations.of(context);
    final account = widget.accountPage;

    final entriesByTracker = <int, List<TrackingEntry>>{};
    for (final entry in view.entries) {
      entriesByTracker.putIfAbsent(entry.trackerId, () => []).add(entry);
    }

    final safeToDelete = canDeleteAccountSafely(groups);
    final legacySummary = buildLegacyClaimSummary(view.trackers, view.entries);
    final analytics = ref.read(analyticsRecorderProvider);
    final t = context.tallyTokens;
    final prefs = ref.watch(appPreferencesProvider);
    final profileName =
        (prefs?.getString('tally.profile.display_name') ?? '').trim().isNotEmpty
        ? prefs!.getString('tally.profile.display_name')!.trim()
        : 'Tally';

    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(
        title: Text(strings.settingsDataTab, style: TallyTypography.display(t)),
        actions: [
          if (account != null)
            IconButton(
              onPressed: () =>
                  Navigator.of(context)
                      .push<void>(MaterialPageRoute(builder: account)),
              tooltip: strings.account,
              icon: const Icon(Icons.person_outline_rounded),
            ),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: TallySpacing.contentMaxWidth,
          ),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              TallySpacing.screenH,
              TallySpacing.sm,
              TallySpacing.screenH,
              TallySpacing.scrollBottomClearance,
            ),
            children: [
              // 0. Profile Hero Card
              AppCard(
                elevated: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        TallyAvatar(
                          name: profileName,
                          size: 56,
                          hasStreakRing: true,
                        ),
                        const SizedBox(width: TallySpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                profileName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TallyTypography.sectionTitle(t),
                              ),
                              const SizedBox(height: TallySpacing.xxs),
                              Text(
                                coordinator == null
                                    ? strings.syncOfflineLocal
                                    : strings.syncIdle,
                                style: TallyTypography.caption(t),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: TallySpacing.sm),
                    Wrap(
                      spacing: TallySpacing.xs,
                      runSpacing: TallySpacing.xs,
                      children: [
                        TallyChip(
                          compact: true,
                          icon: Icons.lock_outline_rounded,
                          label: strings.privateBadge,
                        ),
                        if (account != null)
                          SecondaryButton(
                            label: strings.account,
                            icon: Icons.person_outline_rounded,
                            onPressed: () => Navigator.of(
                              context,
                            ).push<void>(MaterialPageRoute(builder: account)),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: TallySpacing.md),
              SectionHeader(title: strings.profileSettingsTitle),
              const SizedBox(height: TallySpacing.xs),
              // 1. Personal Data Export (never gated by paywall)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.download_for_offline_outlined,
                          size: 18,
                          color: t.accent,
                        ),
                        const SizedBox(width: TallySpacing.xs),
                        Expanded(
                          child: Text(
                            strings.exportDataTitle,
                            style: TallyTypography.cardTitle(t),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: TallySpacing.xs),
                    Text(
                      strings.exportDataSubtitle,
                      style: TallyTypography.body(t, color: t.textSecondary),
                    ),
                    const SizedBox(height: TallySpacing.sm),
                    Wrap(
                      spacing: TallySpacing.xs,
                      runSpacing: TallySpacing.xs,
                      children: [
                        PrimaryButton(
                          label: strings.exportJson,
                          icon: Icons.data_object_rounded,
                          onPressed: () {
                            final now = ref.read(trackingClockProvider)();
                            analytics.record(
                              TallyAnalyticsEvent.exportTriggered,
                              properties: const {'format': 'json'},
                            );
                            setState(() {
                              _exportExt = 'json';
                              _exportPreview = exportTrackingDataToJson(
                                trackers: view.trackers,
                                entriesByTracker: entriesByTracker,
                                groups: groups,
                                exportedAtUtc: now,
                              );
                            });
                          },
                        ),
                        SecondaryButton(
                          label: strings.exportCsv,
                          icon: Icons.table_chart_outlined,
                          onPressed: () {
                            analytics.record(
                              TallyAnalyticsEvent.exportTriggered,
                              properties: const {'format': 'csv'},
                            );
                            setState(() {
                              _exportExt = 'csv';
                              _exportPreview = exportTrackingDataToCsv(
                                trackers: view.trackers,
                                entriesByTracker: entriesByTracker,
                              );
                            });
                          },
                        ),
                        SecondaryButton(
                          label: strings.importCsvAction,
                          icon: Icons.upload_file_outlined,
                          onPressed: () => _openCsvImportDialog(context),
                        ),
                        if (_exportPreview != null) ...[
                          SecondaryButton(
                            label: strings.copyLabel,
                            icon: Icons.copy_outlined,
                            onPressed: () async {
                              final messenger = ScaffoldMessenger.of(context);
                              await Clipboard.setData(
                                ClipboardData(text: _exportPreview!),
                              );
                              if (context.mounted) {
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(strings.copiedToClipboard),
                                  ),
                                );
                              }
                            },
                          ),
                          SecondaryButton(
                            label: strings.saveFileAction,
                            icon: Icons.save_alt_outlined,
                            onPressed: () =>
                                _saveExportToFile(context, _exportPreview!),
                          ),
                        ],
                      ],
                    ),
                    if (_exportPreview != null) ...[
                      const SizedBox(height: TallySpacing.sm),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(TallySpacing.sm),
                        decoration: BoxDecoration(
                          color: t.surface2,
                          borderRadius: TallyRadii.innerRadius,
                          border: Border.all(color: t.border),
                        ),
                        child: SelectableText(
                          _exportPreview!,
                          maxLines: 10,
                          style: TallyTypography.caption(
                            t,
                            color: t.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: TallySpacing.cardGap),
              // 2. Sync Status & Conflicts
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.syncStatusTitle,
                      style: TallyTypography.cardTitle(t),
                    ),
                    const SizedBox(height: TallySpacing.xs),
                    Text(
                      coordinator == null
                          ? strings.syncOfflineLocal
                          : (syncState.runState == SyncRunState.syncing
                                ? strings.syncSyncing
                                : (syncState.lastError ?? strings.syncIdle)),
                      style: TallyTypography.body(t, color: t.textSecondary),
                    ),
                    const SizedBox(height: TallySpacing.sm),
                    Wrap(
                      spacing: TallySpacing.xs,
                      runSpacing: TallySpacing.xs,
                      children: [
                        PrimaryButton(
                          label: strings.syncNow,
                          icon: Icons.sync_rounded,
                          onPressed:
                              coordinator == null ||
                                  syncState.runState == SyncRunState.syncing
                              ? null
                              : () => ref
                                    .read(syncControllerProvider.notifier)
                                    .syncNow(
                                      clock: ref.read(trackingClockProvider),
                                    ),
                        ),
                        if (syncState.conflicts.isNotEmpty)
                          SecondaryButton(
                            label: strings.syncConflictsCount(
                              syncState.conflicts.length,
                            ),
                            icon: Icons.warning_amber_outlined,
                            onPressed: () => showDialog<void>(
                              context: context,
                              builder: (_) => const SyncConflictsDialog(),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: TallySpacing.cardGap),
              // 3. Theme Preference (Dark-first)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.themeModeLabel,
                      style: TallyTypography.cardTitle(t),
                    ),
                    const SizedBox(height: TallySpacing.sm),
                    Wrap(
                      spacing: TallySpacing.xs,
                      runSpacing: TallySpacing.xs,
                      children: [
                        for (final option in [
                          (ThemeMode.system, strings.themeSystem),
                          (ThemeMode.light, strings.themeLight),
                          (ThemeMode.dark, strings.themeDark),
                        ])
                          TallyChip(
                            selected: themeMode == option.$1,
                            label: option.$2,
                            onTap: () => ref
                                .read(appThemeModeProvider.notifier)
                                .setThemeMode(option.$1),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: TallySpacing.cardGap),
              // 3b. Unit System Preference
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.unitSystemLabel,
                      style: TallyTypography.cardTitle(t),
                    ),
                    const SizedBox(height: TallySpacing.sm),
                    Wrap(
                      spacing: TallySpacing.xs,
                      runSpacing: TallySpacing.xs,
                      children: [
                        for (final option in [
                          (UnitSystem.metric, strings.unitMetric),
                          (UnitSystem.imperial, strings.unitImperial),
                        ])
                          TallyChip(
                            selected: unitSystem == option.$1,
                            label: option.$2,
                            onTap: () => ref
                                .read(unitSystemProvider.notifier)
                                .setUnitSystem(option.$1),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: TallySpacing.cardGap),
              // 3c. Notification Preferences
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.notificationsTitle,
                      style: TallyTypography.cardTitle(t),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        strings.notifWeeklyDigest,
                        style: TallyTypography.body(t),
                      ),
                      value: notifPrefs.weeklyDigest,
                      onChanged: notifController.setWeeklyDigest,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        strings.notifGentleNudges,
                        style: TallyTypography.body(t),
                      ),
                      value: notifPrefs.gentleNudges,
                      onChanged: notifController.setGentleNudges,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        strings.notifChallengeUpdates,
                        style: TallyTypography.body(t),
                      ),
                      value: notifPrefs.challengeUpdates,
                      onChanged: notifController.setChallengeUpdates,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: TallySpacing.cardGap),
              // 4. Account / Local Data Erasure (never gated by paywall)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.deleteAccountTitle,
                      style: TallyTypography.cardTitle(t)
                          .copyWith(color: t.danger),
                    ),
                    const SizedBox(height: TallySpacing.xs),
                    Text(
                      safeToDelete
                          ? strings.deleteAccountConfirmMessage
                          : strings.deleteAccountOwnerBlocked,
                      style: TallyTypography.body(t, color: t.textSecondary),
                    ),
                    const SizedBox(height: TallySpacing.sm),
                    SecondaryButton(
                      label: strings.deleteAccountConfirm,
                      icon: Icons.delete_forever_outlined,
                      destructive: true,
                      onPressed: (!safeToDelete || _deleting)
                          ? null
                          : () => _confirmErase(context, view.entries),
                    ),
                  ],
                ),
              ),
              if (legacySummary.hasClaimableData) ...[
                const SizedBox(height: TallySpacing.cardGap),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strings.legacyClaimCardTitle,
                        style: TallyTypography.cardTitle(t),
                      ),
                      const SizedBox(height: TallySpacing.xs),
                      Text(
                        strings.legacyClaimBody(
                          legacySummary.trackerCount,
                          legacySummary.entryCount,
                        ),
                        style: TallyTypography.body(t, color: t.textSecondary),
                      ),
                      const SizedBox(height: TallySpacing.sm),
                      SecondaryButton(
                        label: strings.legacyClaimAction,
                        icon: Icons.drive_file_move_outlined,
                        onPressed: () async {
                          final messenger = ScaffoldMessenger.of(context);
                          final accepted = await showLegacyClaimDialog(
                            context,
                            summary: legacySummary,
                          );
                          if (accepted && mounted) {
                            messenger.showSnackBar(
                              SnackBar(content: Text(strings.legacyClaimDone)),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: TallySpacing.cardGap),
              // 5. Language & Week Start Preferences
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.languageLabel,
                      style: TallyTypography.cardTitle(t),
                    ),
                    const SizedBox(height: TallySpacing.xs),
                    Wrap(
                      spacing: TallySpacing.xs,
                      runSpacing: TallySpacing.xs,
                      children: [
                        for (final option in [
                          (null, strings.languageSystem),
                          (const Locale('tr'), strings.languageTr),
                          (const Locale('en'), strings.languageEn),
                        ])
                          TallyChip(
                            selected:
                                appLocale?.languageCode ==
                                option.$1?.languageCode,
                            label: option.$2,
                            onTap: () => ref
                                .read(appLocaleProvider.notifier)
                                .setLocale(option.$1),
                          ),
                      ],
                    ),
                    const SizedBox(height: TallySpacing.md),
                    Text(
                      strings.weekStartLabel,
                      style: TallyTypography.cardTitle(t),
                    ),
                    const SizedBox(height: TallySpacing.xs),
                    Wrap(
                      spacing: TallySpacing.xs,
                      runSpacing: TallySpacing.xs,
                      children: [
                        for (final option in [
                          (DateTime.monday, strings.weekStartMonday),
                          (DateTime.sunday, strings.weekStartSunday),
                        ])
                          TallyChip(
                            selected: weekStart == option.$1,
                            label: option.$2,
                            onTap: () => ref
                                .read(weekStartDayProvider.notifier)
                                .setWeekStart(option.$1),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: TallySpacing.cardGap),
              // 6. Blocked Members Management & Welcome Tour
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.blockedUsersTitle,
                      style: TallyTypography.cardTitle(t),
                    ),
                    const SizedBox(height: TallySpacing.xs),
                    if (groups.every((g) => g.blockedMemberIds.isEmpty))
                      Text(
                        strings.noBlockedUsers,
                        style: TallyTypography.body(t, color: t.textSecondary),
                      )
                    else
                      for (final g in groups)
                        for (final blockedId in g.blockedMemberIds)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              g.members
                                      .where((m) => m.id == blockedId)
                                      .firstOrNull
                                      ?.displayName ??
                                  blockedId,
                              style: TallyTypography.bodyMedium(t),
                            ),
                            subtitle: Text(
                              g.name,
                              style: TallyTypography.caption(t),
                            ),
                            trailing: SecondaryButton(
                              label: strings.unblockMember,
                              onPressed: () => ref
                                  .read(groupsProvider.notifier)
                                  .toggleBlockMember(g.id, blockedId),
                            ),
                          ),
                    const SizedBox(height: TallySpacing.sm),
                    SecondaryButton(
                      label: strings.replayOnboarding,
                      icon: Icons.explore_outlined,
                      onPressed: () => Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) => const OnboardingScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: TallySpacing.cardGap),
              // 7. Profile, KVKK Consents & In-App Support
              AppCard(
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => const ProfileConsentScreen(),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.badge_outlined, color: t.accent),
                    const SizedBox(width: TallySpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            strings.profileConsentTitle,
                            style: TallyTypography.cardTitle(t),
                          ),
                          Text(
                            strings.profileConsentSubtitle,
                            style: TallyTypography.caption(t),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: t.textSecondary),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: widget.bottomNavigationBar,
    );
  }

  Future<void> _saveExportToFile(BuildContext context, String payload) async {
    final messenger = ScaffoldMessenger.of(context);
    final strings = AppLocalizations.of(context);
    var savedLocation = 'tally_export.$_exportExt';
    try {
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/tally_export_${DateTime.now().millisecondsSinceEpoch}.$_exportExt',
      );
      await file.writeAsString(payload, flush: true);
      savedLocation = file.path;
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: payload));
    }
    if (context.mounted) {
      messenger.showSnackBar(
        SnackBar(content: Text(strings.exportSavedMessage(savedLocation))),
      );
    }
  }

  Future<void> _confirmErase(
    BuildContext context,
    List<TrackingEntry> entries,
  ) async {
    final strings = AppLocalizations.of(context);
    final t = context.tallyTokens;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          strings.deleteAccountTitle,
          style: TallyTypography.sectionTitle(t),
        ),
        content: Text(
          strings.deleteAccountConfirmMessage,
          style: TallyTypography.body(t),
        ),
        actions: [
          SecondaryButton(
            label: strings.cancel,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          SecondaryButton(
            label: strings.deleteAccountConfirm,
            destructive: true,
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deleting = true);
    try {
      final gateway = ref.read(accountGatewayProvider);
      if (gateway != null) {
        await gateway.requestAccountDeletion(reason: 'user_requested');
      }
      final commands = ref.read(trackingProvider.notifier);
      for (final entry in List.of(entries)) {
        await commands.deleteEntry(entry);
      }
      widget.onSignOut?.call();
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  Future<void> _openCsvImportDialog(BuildContext context) async {
    final strings = AppLocalizations.of(context);
    final imported = await showDialog<int>(
      context: context,
      builder: (_) => const _CsvImportDialog(),
    );
    if (imported != null && imported > 0 && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.importCsvCompleted(imported))),
      );
    }
  }
}

class _CsvImportDialog extends ConsumerStatefulWidget {
  const _CsvImportDialog();

  @override
  ConsumerState<_CsvImportDialog> createState() => _CsvImportDialogState();
}

class _CsvImportDialogState extends ConsumerState<_CsvImportDialog> {
  final _csvCtrl = TextEditingController();
  CsvImportPreview? _preview;
  var _importing = false;

  @override
  void dispose() {
    _csvCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final t = context.tallyTokens;
    return AlertDialog(
      scrollable: true,
      title: Text(
        strings.importCsvTitle,
        style: TallyTypography.sectionTitle(t),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _csvCtrl,
            maxLines: 5,
            decoration: InputDecoration(hintText: strings.importCsvHint),
          ),
          if (_preview != null) ...[
            const SizedBox(height: TallySpacing.sm),
            Text(
              strings.importCsvSummary(
                _preview!.validRows.length,
                _preview!.skippedRowCount,
              ),
              style: TallyTypography.body(t),
            ),
            for (final warn in _preview!.warnings.take(3))
              Text(warn, style: TallyTypography.label(t, color: t.danger)),
          ],
        ],
      ),
      actions: [
        SecondaryButton(
          label: strings.cancel,
          onPressed: _importing ? null : () => Navigator.of(context).pop(),
        ),
        SecondaryButton(
          label: strings.importCsvPreviewAction,
          onPressed: _importing
              ? null
              : () => setState(() {
                  _preview = parseCsvImportPreview(_csvCtrl.text);
                }),
        ),
        if (_preview != null && _preview!.validRows.isNotEmpty)
          PrimaryButton(
            label: strings.importCsvConfirmAction,
            onPressed: _importing ? null : _confirmImport,
          ),
      ],
    );
  }

  Future<void> _confirmImport() async {
    setState(() => _importing = true);
    final commands = ref.read(trackingProvider.notifier);
    final rows = _preview!.validRows;
    var imported = 0;
    for (final row in rows) {
      var currentTrackers = ref.read(trackingProvider).trackers;
      var target = currentTrackers
          .where((t) => t.name.toLowerCase() == row.trackerName.toLowerCase())
          .firstOrNull;
      if (target == null) {
        await commands.addTracker(
          row.trackerName,
          row.unit.isEmpty ? 'adet' : row.unit,
        );
        currentTrackers = ref.read(trackingProvider).trackers;
        target = currentTrackers
            .where((t) => t.name.toLowerCase() == row.trackerName.toLowerCase())
            .firstOrNull;
      }
      if (target != null) {
        await commands.addTypedEntry(
          target,
          {target.primaryMetric.key: NumericMetricValue(row.value)},
          occurredAt: row.recordedAtUtc,
          note: row.note,
          source: EntrySource.importCsv,
        );
        imported += 1;
      }
    }
    if (mounted) {
      Navigator.of(context).pop(imported);
    }
  }
}
