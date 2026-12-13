import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/services.dart';

import 'features/notifications/local_reminders.dart';
import 'features/tracking/native_actions.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_theme.dart';
import 'core/components/tally_components.dart';
import 'core/design/tally_tokens.dart';
import 'core/state_banner.dart';
import 'features/account/account_runtime.dart';
import 'features/account/account_screen.dart';
import 'features/account/privacy_data_screen.dart';
import 'features/account/tracking_session_scope.dart';
import 'features/analytics/analytics_registry.dart';
import 'features/groups/domain/group_models.dart';
import 'features/groups/group_controller.dart';
import 'features/groups/group_repository.dart';
import 'features/groups/groups_screen.dart';
import 'features/groups/hybrid_group_repository.dart';
import 'features/notifications/notification_controller.dart';
import 'features/notifications/notifications_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/sync/domain/remote_config.dart';
import 'features/sync/sync_controller.dart';
import 'features/sync/sync_coordinator.dart';
import 'features/tracking/add_tracker_sheet.dart';
import 'features/tracking/domain/goal_engine.dart';
import 'features/tracking/domain/insights_engine.dart';
import 'features/tracking/domain/metric_catalog.dart';
import 'features/tracking/domain/tracker_templates.dart';
import 'features/tracking/domain/tracking_models.dart';
import 'features/tracking/entry_detail_screen.dart';
import 'features/tracking/insights_card.dart';
import 'features/tracking/insights_overview_screen.dart';
import 'features/tracking/log_sheet.dart';
import 'features/tracking/share_card_dialog.dart';
import 'features/tracking/timer_card.dart';
import 'features/tracking/tracker_extras_section.dart';
import 'features/tracking/tracking_repository.dart';
import 'features/tracking/tracking_controller.dart';
import 'features/tracking/tracking_extras_controller.dart';
import 'features/tracking/typed_entry_dialog.dart';
import 'features/tracking/unit_preferences_controller.dart';
import 'l10n/generated/app_localizations.dart';
import 'data/local/tracking_bootstrap.dart'
    if (dart.library.io) 'data/local/tracking_bootstrap_native.dart';

final remoteConfigProvider = Provider<AppRemoteConfig?>((_) => null);
final isLowRamDeviceProvider = Provider<bool>((_) => false);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  SystemChrome.setSystemUIOverlayStyle(TallyEffects.systemUiOverlayStyle);
  runApp(
    ProviderScope(
      overrides: [
        if (!kIsWeb &&
            const {
              TargetPlatform.iOS,
              TargetPlatform.android,
            }.contains(defaultTargetPlatform))
          nativeLinksProvider.overrideWithValue(AppLinks().uriLinkStream),
      ],
      child: const _TallyLaunch(),
    ),
  );
}

class _TallyLaunch extends StatefulWidget {
  const _TallyLaunch();

  @override
  State<_TallyLaunch> createState() => _TallyLaunchState();
}

typedef _LaunchBundle = ({
  AccountRuntime? runtime,
  SharedPreferences? preferences,
  bool isLowRam,
});

Future<bool> _probeLowRamDevice() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
  try {
    const channel = MethodChannel('dev.tallyapp.tally/device_capabilities');
    final result = await channel.invokeMethod<bool>('isLowRamDevice');
    return result ?? false;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}

Future<_LaunchBundle> _loadLaunchBundle() async {
  await loadDeviceLocation();
  final runtime = await openAccountRuntime();
  SharedPreferences? prefs;
  try {
    prefs = await SharedPreferences.getInstance();
  } catch (_) {}
  final isLowRam = await _probeLowRamDevice();
  return (runtime: runtime, preferences: prefs, isLowRam: isLowRam);
}

class _TallyLaunchState extends State<_TallyLaunch> {
  late Future<_LaunchBundle> _launch = _loadLaunchBundle();

  @override
  Widget build(BuildContext context) => FutureBuilder<_LaunchBundle>(
    future: _launch,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return _loadingApp();
      }
      if (snapshot.hasError) {
        return _openFailedApp(
          () => setState(() => _launch = _loadLaunchBundle()),
        );
      }
      final launch = snapshot.data!;
      final runtime = launch.runtime;
      final child = runtime == null
          ? TallyBootstrap(
              openRepository: openTrackingRepository,
              preferences: launch.preferences,
            )
          : TallySessionApp(runtime: runtime, preferences: launch.preferences);
      if (!launch.isLowRam) return child;
      return ProviderScope(
        overrides: [isLowRamDeviceProvider.overrideWithValue(true)],
        child: child,
      );
    },
  );
}

class TallySessionApp extends StatefulWidget {
  const TallySessionApp({super.key, required this.runtime, this.preferences});

  final AccountRuntime runtime;
  final SharedPreferences? preferences;

  @override
  State<TallySessionApp> createState() => _TallySessionAppState();
}

class _TallySessionAppState extends State<TallySessionApp> {
  late final _scope = TrackingSessionScope(widget.runtime.openTracking);
  late final StreamSubscription<String?> _subscription;
  bool _localRecovery = false;

  @override
  void initState() {
    super.initState();
    final auth = widget.runtime.auth;
    _subscription = auth.accountChanges.listen((accountId) {
      if (_scope.accountId != accountId) _localRecovery = false;
      unawaited(_scope.select(accountId));
    }, onError: (Object _, StackTrace _) {});
    unawaited(_scope.select(auth.accountId));
  }

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    unawaited(_scope.shutdown().catchError((Object _) {}));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _scope,
    builder: (context, _) {
      if (_scope.failed) return _openFailedApp(() => unawaited(_scope.retry()));
      final repository = _scope.current;
      if (repository == null) return _loadingApp();

      final accountId = _scope.accountId;
      if (accountId == null && !_localRecovery) {
        return _tallyMaterialApp(
          AccountScreen(
            auth: widget.runtime.auth,
            openLocalData: repository.trackers.isEmpty
                ? null
                : () => setState(() => _localRecovery = true),
          ),
        );
      }

      return TallyApp(
        key: ValueKey(accountId),
        store: repository,
        groupStore: _scope.currentGroupRepository,
        syncCoordinator: _scope.currentSyncCoordinator,
        preferences: widget.preferences,
        onSignOut: () => unawaited(widget.runtime.auth.signOut()),
        accountPage: (_) => AccountScreen(auth: widget.runtime.auth),
      );
    },
  );
}

final _openRepositoryProvider = Provider<Future<TrackingRepository> Function()>(
  (_) => openTrackingRepository,
);

final _bootstrapProvider = FutureProvider<TrackingRepository>(
  (ref) => ref.watch(_openRepositoryProvider)(),
  dependencies: [_openRepositoryProvider],
  retry: (_, _) => null,
);

class TallyBootstrap extends StatelessWidget {
  const TallyBootstrap({
    super.key,
    required this.openRepository,
    this.preferences,
  });

  final Future<TrackingRepository> Function() openRepository;
  final SharedPreferences? preferences;

  @override
  Widget build(BuildContext context) => ProviderScope(
    overrides: [_openRepositoryProvider.overrideWithValue(openRepository)],
    child: Consumer(
      builder: (context, ref, _) => ref
          .watch(_bootstrapProvider)
          .when(
            skipLoadingOnRefresh: false,
            loading: _loadingApp,
            error: (_, _) =>
                _openFailedApp(() => ref.invalidate(_bootstrapProvider)),
            data: (repository) =>
                TallyApp(store: repository, preferences: preferences),
          ),
    ),
  );
}

Widget _loadingApp() => _tallyMaterialApp(
  const Scaffold(body: Center(child: CircularProgressIndicator())),
);

Widget _openFailedApp(VoidCallback retry) => _tallyMaterialApp(
  Builder(
    builder: (context) {
      final strings = AppLocalizations.of(context);
      final t = context.tallyTokens;
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(TallySpacing.lg),
            child: AppCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    strings.localOpenFailed,
                    style: TallyTypography.body(t),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: TallySpacing.md),
                  PrimaryButton(label: strings.retry, onPressed: retry),
                ],
              ),
            ),
          ),
        ),
      );
    },
  ),
);

Widget _tallyMaterialApp(
  Widget home, {
  ThemeMode themeMode = ThemeMode.dark,
  Locale? locale,
}) => MaterialApp(
  title: 'Tally',
  debugShowCheckedModeBanner: false,
  locale: locale,
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  theme: tallyDarkTheme.copyWith(platform: defaultTargetPlatform),
  darkTheme: tallyDarkTheme.copyWith(platform: defaultTargetPlatform),
  themeMode: themeMode,
  builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: TallyEffects.systemUiOverlayStyle,
    child: MediaQuery.withClampedTextScaling(
      minScaleFactor: 1.0,
      maxScaleFactor: 1.3,
      child: child ?? const SizedBox.shrink(),
    ),
  ),
  home: home,
);

class TallyApp extends StatefulWidget {
  const TallyApp({
    super.key,
    required this.store,
    this.groupStore,
    this.syncCoordinator,
    this.preferences,
    this.onSignOut,
    this.buildNumber = 1,
    this.clock = DateTime.now,
    this.accountPage,
  });

  final TrackingRepository store;
  final GroupRepository? groupStore;
  final TrackingSyncCoordinator? syncCoordinator;
  final SharedPreferences? preferences;
  final VoidCallback? onSignOut;
  final int buildNumber;
  final DateTime Function() clock;
  final WidgetBuilder? accountPage;

  @override
  State<TallyApp> createState() => _TallyAppState();
}

class _TallyAppState extends State<TallyApp> {
  LocalGroupRepository? _ownedGroupStore;

  GroupRepository get _resolvedGroupStore =>
      widget.groupStore ?? (_ownedGroupStore ??= LocalGroupRepository());

  @override
  void dispose() {
    _ownedGroupStore?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ProviderScope(
    overrides: [
      trackingRepositoryProvider.overrideWithValue(widget.store),
      if (widget.store case final ExtrasStorage storage)
        extrasStorageProvider.overrideWithValue(storage),
      trackingClockProvider.overrideWithValue(widget.clock),
      groupRepositoryProvider.overrideWithValue(_resolvedGroupStore),
      syncCoordinatorProvider.overrideWithValue(widget.syncCoordinator),
      if (widget.preferences != null) ...[
        appPreferencesProvider.overrideWithValue(widget.preferences),
        trackingExtrasPreferencesProvider.overrideWithValue(widget.preferences),
      ],
    ],
    child: _TallyShell(
      accountPage: widget.accountPage,
      preferences: widget.preferences,
      onSignOut: widget.onSignOut,
      buildNumber: widget.buildNumber,
    ),
  );
}

class _TallyShell extends ConsumerStatefulWidget {
  const _TallyShell({
    this.accountPage,
    this.preferences,
    this.onSignOut,
    this.buildNumber = 1,
  });

  final WidgetBuilder? accountPage;
  final SharedPreferences? preferences;
  final VoidCallback? onSignOut;
  final int buildNumber;

  @override
  ConsumerState<_TallyShell> createState() => _TallyShellState();
}

class _TallyShellState extends ConsumerState<_TallyShell> {
  static const _onboardingKey = 'tally.onboarding_completed.v1';

  late final _today = ValueNotifier(
    ref.read(trackingClockProvider)().toLocal(),
  );
  late final AppLifecycleListener _lifecycle;
  late bool _onboardingDone =
      widget.preferences == null ||
      (widget.preferences!.getBool(_onboardingKey) ?? false);
  Timer? _midnight;
  var _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        _refreshDay();
        _triggerAutoSync();
      },
    );
    _refreshDay();
    WidgetsBinding.instance.addPostFrameCallback((_) => _triggerAutoSync());
  }

  void _triggerAutoSync() {
    if (!mounted) return;
    final coordinator = ref.read(syncCoordinatorProvider);
    if (coordinator == null) return;
    final remoteConfig = ref.read(remoteConfigProvider);
    if (remoteConfig != null &&
        shouldPauseSyncForConfig(widget.buildNumber, remoteConfig)) {
      return;
    }
    final groups = ref.read(groupRepositoryProvider);
    if (groups is HybridGroupRepository) unawaited(groups.refresh());
    unawaited(
      ref
          .read(syncControllerProvider.notifier)
          .syncNow(clock: ref.read(trackingClockProvider)),
    );
  }

  void _refreshDay() {
    _midnight?.cancel();
    final now = ref.read(trackingClockProvider)().toLocal();
    _today.value = now;
    final midnight = DateTime(now.year, now.month, now.day + 1);
    _midnight = Timer(midnight.difference(now), _refreshDay);
  }

  @override
  void dispose() {
    _midnight?.cancel();
    _lifecycle.dispose();
    _today.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(appThemeModeProvider);
    final locale = ref.watch(appLocaleProvider);
    if (!_onboardingDone) {
      return _tallyMaterialApp(
        OnboardingScreen(
          onComplete: () async {
            await widget.preferences?.setBool(_onboardingKey, true);
            if (mounted) setState(() => _onboardingDone = true);
          },
        ),
        themeMode: themeMode,
        locale: locale,
      );
    }
    return _tallyMaterialApp(
      NativeActions(
        child: _TrackingPage(
          today: _today,
          accountPage: widget.accountPage,
          onSignOut: widget.onSignOut,
          buildNumber: widget.buildNumber,
          tabIndex: _tabIndex,
          onSelectTab: (index) => setState(() => _tabIndex = index),
        ),
      ),
      themeMode: themeMode,
      locale: locale,
    );
  }
}

enum _EntryAction { edit, delete }

class _TrackingPage extends ConsumerWidget {
  const _TrackingPage({
    required this.today,
    this.tracker,
    this.accountPage,
    this.onSignOut,
    this.buildNumber = 1,
    this.tabIndex = 0,
    this.onSelectTab,
  });

  final ValueNotifier<DateTime> today;
  final Tracker? tracker;
  final WidgetBuilder? accountPage;
  final VoidCallback? onSignOut;
  final int buildNumber;
  final int tabIndex;
  final ValueChanged<int>? onSelectTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(trackingProvider);
    final commands = ref.read(trackingProvider.notifier);
    final groups = ref.watch(groupsProvider);
    final groupCommands = ref.read(groupsProvider.notifier);
    final unitSystem = ref.watch(unitSystemProvider);
    final extras = ref.watch(trackingExtrasProvider);
    final extrasCommands = ref.read(trackingExtrasProvider.notifier);
    final weekStart = ref.watch(weekStartDayProvider);
    final unreadNotifications = unreadInboxCount(
      ref.watch(notificationInboxProvider),
    );
    final analytics = ref.read(analyticsRecorderProvider);
    final syncCoordinator = ref.watch(syncCoordinatorProvider);
    final syncState = ref.watch(syncControllerProvider);
    final remoteConfig = ref.watch(remoteConfigProvider);
    final latestLog = ref.watch(latestFeedLogProvider);
    final profileName = groups.isNotEmpty
        ? groups.first.members.firstOrNull?.displayName ?? 'Tally'
        : 'Tally';

    Widget buildFeedView() {
      final strings = AppLocalizations.of(context);
      StateBanner? banner;
      if (remoteConfig != null) {
        final compat = evaluateBuildCompatibility(buildNumber, remoteConfig);
        if (compat == BuildCompatibilityStatus.maintenance) {
          banner = StateBanner(
            kind: StateBannerKind.warning,
            message: strings.maintenanceBanner,
          );
        } else if (compat == BuildCompatibilityStatus.updateRequired) {
          banner = StateBanner(
            kind: StateBannerKind.danger,
            message: strings.updateRequiredBanner,
          );
        }
      }
      if (banner == null &&
          syncCoordinator != null &&
          syncState.runState == SyncRunState.error) {
        banner = StateBanner(
          kind: StateBannerKind.offline,
          message: strings.pendingSyncBanner,
          actionLabel: strings.retry,
          onAction: () => unawaited(
            ref
                .read(syncControllerProvider.notifier)
                .syncNow(clock: ref.read(trackingClockProvider)),
          ),
        );
      }

      return ValueListenableBuilder(
        valueListenable: today,
        builder: (context, day, _) => _TrackingContent(
          view: view,
          commands: commands,
          groups: groups,
          groupCommands: groupCommands,
          unitSystem: unitSystem,
          extras: extras,
          extrasCommands: extrasCommands,
          weekStart: weekStart,
          unreadNotifications: unreadNotifications,
          analytics: analytics,
          statusBanner: banner,
          showSyncBadge: syncCoordinator != null,
          today: today,
          day: day,
          tracker: tracker,
          accountPage: accountPage,
          latestLog: latestLog,
          onOpenGroups: onSelectTab == null ? null : () => onSelectTab!(1),
        ),
      );
    }

    if (tracker != null || onSelectTab == null) {
      return buildFeedView();
    }

    final rootScreen = switch (tabIndex) {
      1 => GroupsScreen(accountPage: accountPage),
      2 => InsightsOverviewScreen(accountPage: accountPage),
      3 => PrivacyDataScreen(accountPage: accountPage, onSignOut: onSignOut),
      _ => buildFeedView(),
    };

    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Stack(
      children: [
        Positioned.fill(child: rootScreen),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: _buildGlassTabBar(
            context,
            tabIndex,
            onSelectTab!,
            () {
              if (view.trackers.any((t) => !t.isArchived)) {
                unawaited(showLogSheet(context));
              } else {
                unawaited(showAddTrackerSheet(context, commands: commands));
              }
            },
            profileName: profileName,
            hidden: keyboardOpen,
          ),
        ),
      ],
    );
  }

  Widget _buildGlassTabBar(
    BuildContext context,
    int selectedIndex,
    ValueChanged<int> onSelect,
    VoidCallback onAdd, {
    required String profileName,
    bool hidden = false,
  }) {
    final strings = AppLocalizations.of(context);
    return GlassTabBar(
      selectedIndex: selectedIndex,
      onSelect: onSelect,
      onAdd: onAdd,
      addLabel: strings.quickEntryTooltip,
      profileName: profileName,
      hidden: hidden,
      items: [
        GlassTabItem(icon: LucideIcons.house, label: strings.navPersonal),
        GlassTabItem(icon: LucideIcons.users, label: strings.groups),
        GlassTabItem(icon: LucideIcons.barChart2, label: strings.insightsTab),
        GlassTabItem(
          icon: LucideIcons.user,
          label: strings.settingsDataTab,
          isAvatar: true,
        ),
      ],
    );
  }
}

class _TallyWordmark extends StatelessWidget {
  const _TallyWordmark();

  @override
  Widget build(BuildContext context) {
    final t = context.tallyTokens;
    final base = TallyTypography.wordmark(t);
    return RepaintBoundary(
      child: Semantics(
        header: true,
        label: 'Tally',
        child: Text.rich(
          TextSpan(
            text: 'Tally',
            style: base,
            children: [
              TextSpan(
                text: '.',
                style: base.copyWith(color: t.accent),
              ),
            ],
          ),
          maxLines: 1,
        ),
      ),
    );
  }
}

class _TrackingContent extends StatefulWidget {
  const _TrackingContent({
    required this.view,
    required this.commands,
    required this.groups,
    required this.groupCommands,
    required this.unitSystem,
    required this.extras,
    required this.extrasCommands,
    required this.weekStart,
    required this.unreadNotifications,
    required this.today,
    required this.day,
    this.analytics,
    this.statusBanner,
    this.showSyncBadge = false,
    this.tracker,
    this.accountPage,
    this.latestLog,
    this.onOpenGroups,
  });

  final TrackingView view;
  final TrackingController commands;
  final List<Group> groups;
  final GroupController groupCommands;
  final UnitSystem unitSystem;
  final TrackingExtrasState extras;
  final TrackingExtrasController extrasCommands;
  final int weekStart;
  final int unreadNotifications;
  final AnalyticsRecorder? analytics;
  final Widget? statusBanner;
  final bool showSyncBadge;
  final ValueNotifier<DateTime> today;
  final DateTime day;
  final Tracker? tracker;
  final WidgetBuilder? accountPage;
  final ({int trackerId, int revision})? latestLog;
  final VoidCallback? onOpenGroups;

  @override
  State<_TrackingContent> createState() => _TrackingContentState();
}

class _TrackingContentState extends State<_TrackingContent> {
  final Set<int> _personalLikes = <int>{};
  final Set<int> _personalCheered = <int>{};
  bool _archivedExpanded = false;

  TrackingView get view => widget.view;
  TrackingController get commands => widget.commands;
  List<Group> get groups => widget.groups;
  GroupController get groupCommands => widget.groupCommands;
  UnitSystem get unitSystem => widget.unitSystem;
  TrackingExtrasState get extras => widget.extras;
  TrackingExtrasController get extrasCommands => widget.extrasCommands;
  int get weekStart => widget.weekStart;
  int get unreadNotifications => widget.unreadNotifications;
  AnalyticsRecorder? get analytics => widget.analytics;
  Widget? get statusBanner => widget.statusBanner;
  bool get showSyncBadge => widget.showSyncBadge;
  ValueNotifier<DateTime> get today => widget.today;
  DateTime get day => widget.day;
  Tracker? get tracker => widget.tracker;
  WidgetBuilder? get accountPage => widget.accountPage;
  ({int trackerId, int revision})? get latestLog => widget.latestLog;
  VoidCallback? get onOpenGroups => widget.onOpenGroups;

  @override
  Widget build(BuildContext context) {
    final activeTracker = tracker == null
        ? null
        : view.trackers.where((item) => item.id == tracker!.id).firstOrNull ??
              tracker;
    final strings = AppLocalizations.of(context);
    final t = context.tallyTokens;
    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(
        automaticallyImplyLeading: activeTracker != null,
        centerTitle: false,
        titleSpacing: activeTracker == null ? TallySpacing.screenH : null,
        title: activeTracker == null
            ? const _TallyWordmark()
            : Text(activeTracker.name, style: TallyTypography.sectionTitle(t)),
        actions: [
          if (activeTracker == null)
            Padding(
              padding: const EdgeInsets.only(right: TallySpacing.xs),
              child: IconButton(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => const NotificationsScreen(),
                  ),
                ),
                tooltip: strings.notificationsInboxTitle,
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(LucideIcons.bell, size: 22, color: t.textPrimary),
                    if (unreadNotifications > 0)
                      Positioned(
                        right: -1,
                        top: -1,
                        child: Container(
                          key: const Key('bell_unread_dot'),
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: t.accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          if (activeTracker != null)
            IconButton(
              onPressed: () => _toggleArchive(context, activeTracker),
              tooltip: activeTracker.isArchived
                  ? strings.unarchiveTracker
                  : strings.archiveTracker,
              icon: Icon(
                activeTracker.isArchived
                    ? LucideIcons.archiveRestore
                    : LucideIcons.archive,
              ),
            ),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: TallySpacing.contentMaxWidth,
          ),
          child: activeTracker == null
              ? _buildHomeBody(context)
              : SingleChildScrollView(
                  key: PageStorageKey<String>(
                    'tracker_${activeTracker.id}_scroll',
                  ),
                  padding: const EdgeInsets.fromLTRB(
                    TallySpacing.screenH,
                    TallySpacing.sm,
                    TallySpacing.screenH,
                    TallySpacing.scrollBottomClearance,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: _trackerDetail(context, activeTracker),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildHomeBody(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final localeCode = Localizations.localeOf(context).languageCode;
    final t = context.tallyTokens;
    final trackers = view.trackers;
    final baseTrackers = extras.applyTrackerOrder(
      trackers.where((item) => !item.isArchived).toList(),
    );
    final activeTrackers = [
      if (latestLog != null)
        ...baseTrackers.where((item) => item.id == latestLog!.trackerId),
      ...baseTrackers.where(
        (item) => latestLog == null || item.id != latestLog!.trackerId,
      ),
    ];
    final archivedTrackers = trackers.where((item) => item.isArchived).toList();

    if (activeTrackers.isEmpty) {
      return ListView(
        key: const PageStorageKey<String>('home_scroll'),
        padding: const EdgeInsets.fromLTRB(
          TallySpacing.screenH,
          TallySpacing.sm,
          TallySpacing.screenH,
          TallySpacing.scrollBottomClearance,
        ),
        children: [
          if (statusBanner != null) ...[
            statusBanner!,
            const SizedBox(height: TallySpacing.cardGap),
          ],
          EmptyStateCard(
            title: strings.emptyHeroTitle,
            subtitle: strings.emptyHeroSubtitle,
            templates: [
              for (final template in mvpTrackerTemplates.take(4))
                TemplateTile(
                  title: template.titleForLocale(localeCode),
                  icon: trackerIconFor(
                    keyOrName: template.key,
                    kind: template.metrics.first.kind,
                    isSensitive: template.isSensitive,
                  ),
                  onTap: () => showAddTrackerSheet(
                    context,
                    commands: commands,
                    initialTemplate: template,
                  ),
                ),
            ],
            seeAllLabel: strings.seeAllAction,
            onSeeAll: () => showAddTrackerSheet(context, commands: commands),
            secondaryActionLabel: strings.inviteFriendsCta,
            secondaryActionIcon: LucideIcons.userPlus,
            onSecondaryAction: onOpenGroups,
            privacyFootnote: archivedTrackers.isEmpty
                ? strings.rawEntriesStayPrivate
                : null,
          ),
          if (archivedTrackers.isNotEmpty) ...[
            const SizedBox(height: TallySpacing.md),
            _buildArchivedSection(context, archivedTrackers, strings),
            const SizedBox(height: TallySpacing.lg),
            Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.lock, size: 12, color: t.textSecondary),
                  const SizedBox(width: TallySpacing.xs),
                  Flexible(
                    child: Text(
                      strings.rawEntriesStayPrivate,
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

    final entriesByTracker = <int, List<TrackingEntry>>{};
    for (final entry in view.entries) {
      entriesByTracker.putIfAbsent(entry.trackerId, () => []).add(entry);
    }

    final crewStoryWidgets = _buildCrewStoryWidgets(context, strings, t);
    final todayStrip = _buildTodayStrip(
      context,
      activeTrackers,
      entriesByTracker,
      strings,
      t,
    );

    final topBlocks = <Widget>[
      ?statusBanner,
      crewStoryWidgets,
      QuickLogBar(
        prompt: strings.quickLogPrompt,
        actionLabel: strings.logItAction,
        onTap: () => unawaited(showLogSheet(context)),
      ),
      todayStrip,
    ];

    final feedBuilders = <Widget Function(BuildContext)>[
      for (var i = 0; i < activeTrackers.length; i++)
        (ctx) {
          final item = activeTrackers[i];
          final card = _buildPersonalFeedCard(
            ctx,
            item,
            entriesByTracker[item.id] ?? const [],
            strings,
          );
          if (i == 0 && latestLog != null) {
            final reduceMotion = MediaQuery.disableAnimationsOf(ctx);
            return TweenAnimationBuilder<double>(
              key: ValueKey('feed-top-${item.id}-${latestLog!.revision}'),
              duration: reduceMotion
                  ? Duration.zero
                  : TallyEffects.feedInsertDuration,
              curve: Curves.easeOutCubic,
              tween: Tween<double>(begin: 0, end: 1),
              builder: (context, value, child) => Transform.translate(
                offset: Offset(0, (1 - value) * -14),
                child: Transform.scale(
                  scale: 0.96 + 0.04 * value,
                  child: child,
                ),
              ),
              child: card,
            );
          }
          return card;
        },
      for (final groupItem in _collectGroupFeedEntries())
        (ctx) => _buildGroupFeedCard(
          ctx,
          groupItem.group,
          groupItem.contribution,
          strings,
        ),
    ];

    final totalCount =
        topBlocks.length +
        feedBuilders.length +
        (archivedTrackers.isNotEmpty ? 1 : 0);

    return ListView.builder(
      key: const PageStorageKey<String>('home_scroll'),
      padding: const EdgeInsets.fromLTRB(
        TallySpacing.screenH,
        TallySpacing.sm,
        TallySpacing.screenH,
        TallySpacing.scrollBottomClearance,
      ),
      itemCount: totalCount,
      itemBuilder: (context, index) {
        if (index < topBlocks.length) {
          return Padding(
            padding: const EdgeInsets.only(bottom: TallySpacing.cardGap),
            child: topBlocks[index],
          );
        }
        final feedIndex = index - topBlocks.length;
        if (feedIndex < feedBuilders.length) {
          return Padding(
            padding: const EdgeInsets.only(bottom: TallySpacing.cardGap),
            child: feedBuilders[feedIndex](context),
          );
        }
        return _buildArchivedSection(context, archivedTrackers, strings);
      },
    );
  }

  Widget _buildCrewStoryWidgets(
    BuildContext context,
    AppLocalizations strings,
    TallyTokens t,
  ) {
    final seenNames = <String>{};
    final crewEntries = <({String name, bool hasStreak})>[];
    for (final g in groups) {
      final contributedIds = {
        for (final c in g.contributions)
          if (!g.blockedMemberIds.contains(c.memberId)) c.memberId,
      };
      for (final m in g.members) {
        if (m.isCurrentUser) continue;
        if (!seenNames.add(m.displayName)) continue;
        crewEntries.add((
          name: m.displayName,
          hasStreak: contributedIds.contains(m.id),
        ));
      }
    }

    return RepaintBoundary(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.only(right: TallySpacing.sm),
              child: Semantics(
                button: true,
                label: strings.youLabel,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => unawaited(showLogSheet(context)),
                  child: SizedBox(
                    width: 62,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        StreakAvatar(
                          name: strings.youLabel,
                          size: 46,
                          dashed: true,
                          showAddBadge: true,
                        ),
                        const SizedBox(height: TallySpacing.xxs),
                        Text(
                          strings.youLabel,
                          style: TallyTypography.caption(t),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            for (final member in crewEntries)
              Padding(
                padding: const EdgeInsets.only(right: TallySpacing.sm),
                child: Semantics(
                  button: true,
                  label: member.name,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onOpenGroups,
                    child: SizedBox(
                      width: 62,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          StreakAvatar(
                            name: member.name,
                            size: 46,
                            hasStreakRing: member.hasStreak,
                          ),
                          const SizedBox(height: TallySpacing.xxs),
                          Text(
                            member.name,
                            style: TallyTypography.caption(t),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTodayStrip(
    BuildContext context,
    List<Tracker> activeTrackers,
    Map<int, List<TrackingEntry>> entriesByTracker,
    AppLocalizations strings,
    TallyTokens t,
  ) {
    return RepaintBoundary(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.todayStripTitle,
            style: TallyTypography.label(t, color: t.textSecondary),
          ),
          const SizedBox(height: TallySpacing.xs),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final item in activeTrackers) ...[
                  TodayTrackerTile(
                    icon: trackerIconFor(
                      keyOrName: item.name,
                      kind: item.primaryMetric.kind,
                      isSensitive: item.isSensitive,
                    ),
                    valueText: _todayChipValue(
                      context,
                      item,
                      entriesByTracker[item.id] ?? const [],
                      strings,
                    ),
                    semanticsLabel: strings.addEntryFor(item.name),
                    onTap: () => unawaited(
                      showLogSheet(context, initialTrackerId: item.id),
                    ),
                  ),
                  const SizedBox(width: TallySpacing.xs),
                ],
                Semantics(
                  button: true,
                  label: strings.addTracker,
                  child: Tooltip(
                    message: strings.addTracker,
                    child: AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: TallySpacing.md,
                        vertical: TallySpacing.sm,
                      ),
                      onTap: () =>
                          showAddTrackerSheet(context, commands: commands),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: TallySpacing.touchMin,
                        ),
                        child: Center(
                          child: Icon(
                            LucideIcons.plus,
                            size: 18,
                            color: t.icon,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _todayChipValue(
    BuildContext context,
    Tracker tracker,
    List<TrackingEntry> entries,
    AppLocalizations strings,
  ) {
    if (tracker.primaryMetric.kind.isNumeric) {
      return _formatTrackerDecimal(
        tracker,
        dailyNumericTotalForEntries(entries, tracker, day),
        strings.decimalSeparator,
      );
    }
    final latest = entries.firstOrNull;
    if (latest == null) return '0';
    return latest.formatSummary(
      tracker,
      decimalSeparator: strings.decimalSeparator,
      booleanFormatter: (v) => v ? strings.booleanYes : strings.booleanNo,
      dateTimeFormatter: (dt) => _formatDateTime(context, dt),
    );
  }

  ({String value, String? unit}) _splitValueAndUnit(String formatted) {
    final idx = formatted.indexOf(' ');
    if (idx <= 0 || idx >= formatted.length - 1) {
      return (value: formatted, unit: null);
    }
    return (
      value: formatted.substring(0, idx),
      unit: formatted.substring(idx + 1),
    );
  }

  String _formatTrackerFeedTime(
    BuildContext context,
    Tracker tracker,
    TrackingEntry? latestEntry,
    AppLocalizations strings,
  ) {
    if (latestEntry == null) return strings.todayStripTitle;
    final local = latestEntry.recordedAt.toLocal();
    final sameDay =
        local.year == day.year &&
        local.month == day.month &&
        local.day == day.day;
    if (sameDay) {
      final hh = MaterialLocalizations.of(context).formatTimeOfDay(
        TimeOfDay.fromDateTime(local),
        alwaysUse24HourFormat: true,
      );
      return '${strings.todayStripTitle} · $hh';
    }
    return _formatDateTime(context, latestEntry.recordedAt);
  }

  List<({Group group, SharedContribution contribution})>
  _collectGroupFeedEntries() {
    final items = <({Group group, SharedContribution contribution})>[];
    for (final group in groups) {
      for (final contribution in group.contributions) {
        if (group.blockedMemberIds.contains(contribution.memberId)) continue;
        items.add((group: group, contribution: contribution));
      }
    }
    items.sort(
      (a, b) =>
          b.contribution.occurredAtUtc.compareTo(a.contribution.occurredAtUtc),
    );
    return items;
  }

  void _openTrackerDetail(BuildContext context, Tracker tracker) {
    unawaited(
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => _TrackingPage(today: today, tracker: tracker),
        ),
      ),
    );
  }

  Widget _buildPersonalFeedCard(
    BuildContext context,
    Tracker tracker,
    List<TrackingEntry> entries,
    AppLocalizations strings,
  ) {
    final timerDraft = view.timerDrafts[tracker.id];
    final restDays = extras.restDaysByTracker[tracker.id] ?? const <DateTime>{};
    final insights = computeTrackerInsights(
      tracker,
      entries,
      day,
      restDays: restDays,
    );
    final latestEntry = entries.firstOrNull;
    final formattedMetric = _todayChipValue(context, tracker, entries, strings);
    final split = _splitValueAndUnit(formattedMetric);
    final liked = _personalLikes.contains(tracker.id);
    final cheered = _personalCheered.contains(tracker.id);
    final noteCount = (latestEntry?.note ?? '').isNotEmpty ? 1 : 0;

    return FeedCard(
      actorName: strings.youLabel,
      headline: strings.loggedActivity(strings.youLabel, tracker.name),
      subtitle:
          '${_formatTrackerFeedTime(context, tracker, latestEntry, strings)} · ${strings.personalFeedGroup}',
      metricValue: split.value,
      metricUnit: split.unit,
      hasStreakRing: false,
      streakLabel: timerDraft != null
          ? (timerDraft.isRunning ? strings.timerRunning : strings.timerPaused)
          : '${insights.currentStreakDays}',
      badgeLabel: tracker.isSensitive ? strings.privateBadge : null,
      reactionCount: liked ? 1 : 0,
      reacted: liked,
      onReact: () {
        TallyHaptics.reaction();
        setState(() {
          if (liked) {
            _personalLikes.remove(tracker.id);
          } else {
            _personalLikes.add(tracker.id);
          }
        });
      },
      commentCount: noteCount,
      onComment: () => _openTrackerDetail(context, tracker),
      cheerLabel: strings.cheerBackAction,
      cheered: cheered,
      onCheer: () {
        TallyHaptics.reaction();
        setState(() {
          if (cheered) {
            _personalCheered.remove(tracker.id);
          } else {
            _personalCheered.add(tracker.id);
          }
        });
      },
      onTap: () => _openTrackerDetail(context, tracker),
    );
  }

  Widget _buildGroupFeedCard(
    BuildContext context,
    Group group,
    SharedContribution contribution,
    AppLocalizations strings,
  ) {
    final groupTracker = group.trackers
        .where((item) => item.id == contribution.groupTrackerId)
        .firstOrNull;
    final currentUserId = group.currentUser?.id;
    final totalReactions = contribution.reactions.values.fold<int>(
      0,
      (sum, set) => sum + set.length,
    );
    final hasReacted =
        currentUserId != null &&
        contribution.reactions.values.any((set) => set.contains(currentUserId));
    final hasCheered =
        currentUserId != null &&
        contribution.cheers.any((cheer) => cheer.senderId == currentUserId);
    final activeDays = {
      for (final c in group.contributions)
        if (c.memberId == contribution.memberId)
          DateTime.utc(
            c.occurredAtUtc.year,
            c.occurredAtUtc.month,
            c.occurredAtUtc.day,
          ),
    }.length;

    return FeedCard(
      actorName: contribution.memberName,
      headline: strings.loggedActivity(
        contribution.memberName,
        groupTracker?.name ?? group.name,
      ),
      subtitle:
          '${_formatDateTime(context, contribution.occurredAtUtc)} · ${group.name}',
      metricValue: contribution.amount.format(
        decimalSeparator: strings.decimalSeparator,
      ),
      metricUnit: (groupTracker == null || groupTracker.unit.isEmpty)
          ? null
          : groupTracker.unit,
      hasStreakRing: false,
      streakLabel: '$activeDays',
      reactionCount: totalReactions,
      reacted: hasReacted,
      onReact: () {
        TallyHaptics.reaction();
        unawaited(
          groupCommands.toggleReaction(
            group.id,
            contribution.id,
            allowedGroupReactions.first,
          ),
        );
      },
      commentCount: contribution.cheers.length,
      onComment: onOpenGroups,
      cheerLabel: strings.cheerBackAction,
      cheered: hasCheered,
      onCheer: () {
        TallyHaptics.reaction();
        unawaited(
          groupCommands.sendQuickCheer(
            group.id,
            contribution.id,
            GroupQuickCheer.greatGoing,
            commands.currentTime().toUtc(),
          ),
        );
      },
      onTap: onOpenGroups,
    );
  }

  Widget _buildArchivedSection(
    BuildContext context,
    List<Tracker> archivedTrackers,
    AppLocalizations strings,
  ) {
    final t = context.tallyTokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          onTap: () => setState(() => _archivedExpanded = !_archivedExpanded),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  strings.archivedTrackers(archivedTrackers.length),
                  style: TallyTypography.cardTitle(t),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(
                _archivedExpanded
                    ? LucideIcons.chevronUp
                    : LucideIcons.chevronDown,
                size: 18,
                color: t.textSecondary,
              ),
            ],
          ),
        ),
        if (_archivedExpanded) ...[
          const SizedBox(height: TallySpacing.sm),
          for (final archived in archivedTrackers) ...[
            _buildPersonalFeedCard(
              context,
              archived,
              view.entries
                  .where((entry) => entry.trackerId == archived.id)
                  .toList(),
              strings,
            ),
            const SizedBox(height: TallySpacing.sm),
          ],
        ],
      ],
    );
  }

  String _formatTrackerDecimal(
    Tracker tracker,
    ExactDecimal value,
    String decimalSeparator,
  ) {
    final primary = tracker.primaryMetric;
    if (primary.kind == MetricKind.distance ||
        primary.kind == MetricKind.mass) {
      return formatDisplayMeasurement(
        canonicalValue: value,
        kind: primary.kind,
        canonicalUnit: primary.unit,
        system: unitSystem,
        decimalSeparator: decimalSeparator,
      );
    }
    return tracker.formatDecimalTotal(
      value,
      decimalSeparator: decimalSeparator,
    );
  }

  List<Widget> _trackerDetail(BuildContext context, Tracker tracker) {
    final strings = AppLocalizations.of(context);
    final primary = tracker.primaryMetric;
    final entries = view.entries
        .where((entry) => entry.trackerId == tracker.id)
        .toList();

    final isNumericSummary = primary.kind.isNumeric;
    final dailyDecimal = dailyNumericTotalForEntries(
      view.entries,
      tracker,
      day,
    );
    final dailyTotal = dailyTotalForEntries(view.entries, tracker.id, day);
    final goal = view.goals[tracker.id];
    final advGoal = extras.advancedGoals[tracker.id];
    final restDays = extras.restDaysByTracker[tracker.id] ?? const <DateTime>{};
    final totalText = isNumericSummary
        ? _formatTrackerDecimal(tracker, dailyDecimal, strings.decimalSeparator)
        : (entries.isEmpty
              ? strings.noEntries
              : entries.first.formatSummary(
                  tracker,
                  decimalSeparator: strings.decimalSeparator,
                  booleanFormatter: (v) =>
                      v ? strings.booleanYes : strings.booleanNo,
                  dateTimeFormatter: (dt) => _formatDateTime(context, dt),
                ));
    final supportsDailyGoal =
        primary.kind.isNumeric &&
        primary.defaultAggregation == MetricAggregation.sum;
    final durationMetric = tracker.metrics
        .where((m) => m.kind == MetricKind.duration)
        .firstOrNull;
    final timerDraft = view.timerDrafts[tracker.id];

    final t = context.tallyTokens;
    final goalProgress = goal?.progressFor(dailyTotal);

    return [
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                TallyAvatar(
                  name: tracker.name,
                  size: 44,
                  hasStreakRing: goalProgress != null || entries.isNotEmpty,
                ),
                const SizedBox(width: TallySpacing.sm),
                Expanded(
                  child: Text(
                    isNumericSummary
                        ? strings.currentTotal
                        : strings.latestEntry,
                    style: TallyTypography.cardTitle(t),
                  ),
                ),
                if (tracker.isSensitive)
                  TallyChip(
                    label: strings.privateBadge,
                    icon: Icons.lock_outline_rounded,
                    compact: true,
                  ),
              ],
            ),
            const SizedBox(height: TallySpacing.md),
            MetricText(value: totalText),
            const SizedBox(height: TallySpacing.md),
            Wrap(
              spacing: TallySpacing.xs,
              runSpacing: TallySpacing.xs,
              children: [
                Tooltip(
                  message: strings.addEntryFor(tracker.name),
                  child: PrimaryButton(
                    label: strings.addEntry,
                    icon: Icons.add_rounded,
                    onPressed: () => _addEntry(context, tracker),
                  ),
                ),
                if (primary.kind == MetricKind.counter)
                  SecondaryButton(
                    label: strings.quickIncrement,
                    icon: Icons.exposure_plus_1_rounded,
                    onPressed: () => _quickIncrement(context, tracker),
                  ),
              ],
            ),
          ],
        ),
      ),
      if (durationMetric != null) ...[
        const SizedBox(height: TallySpacing.sm),
        TimerCard(
          tracker: tracker,
          durationMetric: durationMetric,
          draft: timerDraft,
          commands: commands,
        ),
      ],
      if (supportsDailyGoal) ...[
        const SizedBox(height: TallySpacing.md),
        SectionHeader(title: strings.dailyGoal),
        const SizedBox(height: TallySpacing.xs),
        if (goal == null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: SecondaryButton(
              label: strings.addGoal,
              icon: Icons.flag_outlined,
              onPressed: () => _editGoal(context, tracker),
            ),
          )
        else
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$totalText / ${tracker.formatValue(goal.targetHundredths, decimalSeparator: strings.decimalSeparator)}',
                  style: TallyTypography.cardTitle(t).copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: TallySpacing.xs),
                LinearProgressIndicator(
                  value: goal.progressFor(dailyTotal),
                  color: t.accent,
                  backgroundColor: t.surface2,
                  semanticsLabel: strings.goalProgress,
                ),
                if (goal.isReached(dailyTotal))
                  Padding(
                    padding: const EdgeInsets.only(top: TallySpacing.xs),
                    child: TallyChip(
                      label: strings.goalReached,
                      icon: Icons.check_circle_outline_rounded,
                      selected: true,
                      compact: true,
                    ),
                  ),
                const SizedBox(height: TallySpacing.sm),
                Wrap(
                  spacing: TallySpacing.xs,
                  runSpacing: TallySpacing.xs,
                  children: [
                    SecondaryButton(
                      label: strings.editGoal,
                      onPressed: () => _editGoal(context, tracker),
                    ),
                    SecondaryButton(
                      label: strings.removeGoal,
                      destructive: true,
                      onPressed: () => _removeGoal(context, tracker),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
      const SizedBox(height: TallySpacing.md),
      SectionHeader(title: strings.history),
      const SizedBox(height: TallySpacing.xs),
      if (entries.isEmpty)
        AppCard(child: Text(strings.noEntries, style: TallyTypography.body(t)))
      else
        AppCard(
          padding: const EdgeInsets.symmetric(
            horizontal: TallySpacing.sm,
            vertical: TallySpacing.xs,
          ),
          child: Column(
            children: [
              for (var i = 0; i < entries.length; i++) ...[
                _entryTile(context, tracker, entries[i]),
                if (i < entries.length - 1) const Divider(height: 1),
              ],
            ],
          ),
        ),
      const SizedBox(height: TallySpacing.sm),
      InsightsCard(
        tracker: tracker,
        entries: entries,
        now: day,
        restDays: restDays,
        unitSystem: unitSystem,
        monthlyTarget: advGoal != null && advGoal.period == GoalPeriod.month
            ? advGoal.target
            : null,
      ),
      if (!tracker.isSensitive) ...[
        const SizedBox(height: 12),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton.icon(
            onPressed: () {
              analytics?.record(
                TallyAnalyticsEvent.shareCardPreviewed,
                properties: {'metric_kind': tracker.primaryMetric.kind.name},
                isSensitiveContext: tracker.isSensitive,
              );
              unawaited(
                showShareCardDialog(
                  context,
                  tracker: tracker,
                  entries: entries,
                  now: day,
                ),
              );
            },
            icon: const Icon(Icons.share_outlined),
            label: Text(strings.shareCardButton),
          ),
        ),
      ],
      const SizedBox(height: 12),
      TrackerExtrasSection(
        tracker: tracker,
        entries: entries,
        day: day,
        unitSystem: unitSystem,
        weekStart: weekStart,
      ),
    ];
  }

  String _formatDateTime(BuildContext context, DateTime dt) {
    final localization = MaterialLocalizations.of(context);
    final time = dt.toLocal();
    final dayText = localization.formatCompactDate(time);
    final hourText = localization.formatTimeOfDay(
      TimeOfDay.fromDateTime(time),
      alwaysUse24HourFormat: true,
    );
    return '$dayText $hourText';
  }

  Widget _entryTile(
    BuildContext context,
    Tracker tracker,
    TrackingEntry entry, {
    bool showTracker = false,
  }) {
    final strings = AppLocalizations.of(context);
    final timestamp = _formatDateTime(context, entry.recordedAt);
    final noteSuffix = (entry.note ?? '').isEmpty ? '' : ' · ${entry.note}';
    final subtitleText = showTracker
        ? '${tracker.name} · $timestamp$noteSuffix'
        : '$timestamp$noteSuffix';

    final primaryMetric = tracker.primaryMetric;
    final primaryValue = entry.values[primaryMetric.key];
    final titleText =
        (tracker.metrics.length <= 1 &&
            (primaryMetric.kind == MetricKind.distance ||
                primaryMetric.kind == MetricKind.mass) &&
            primaryValue is NumericMetricValue)
        ? _formatTrackerDecimal(
            tracker,
            primaryValue.value,
            strings.decimalSeparator,
          )
        : entry.formatSummary(
            tracker,
            decimalSeparator: strings.decimalSeparator,
            booleanFormatter: (v) => v ? strings.booleanYes : strings.booleanNo,
            dateTimeFormatter: (dt) => _formatDateTime(context, dt),
          );

    final t = context.tallyTokens;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: TallySpacing.xs,
        vertical: TallySpacing.xs / 2,
      ),
      title: Text(
        titleText,
        style: TallyTypography.cardTitle(t),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        subtitleText,
        style: TallyTypography.caption(t),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      onTap: () => Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => EntryDetailScreen(tracker: tracker, entry: entry),
        ),
      ),
      trailing: showTracker
          ? (showSyncBadge
                ? Icon(
                    Icons.cloud_done_outlined,
                    size: 18,
                    color: t.textSecondary,
                  )
                : null)
          : PopupMenuButton<_EntryAction>(
              tooltip: strings.entryActions,
              onSelected: (action) => switch (action) {
                _EntryAction.edit => _editEntry(context, tracker, entry),
                _EntryAction.delete => _deleteEntry(context, entry),
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: _EntryAction.edit,
                  child: Text(strings.edit),
                ),
                PopupMenuItem(
                  value: _EntryAction.delete,
                  child: Text(strings.delete),
                ),
              ],
            ),
    );
  }

  Future<void> _quickIncrement(BuildContext context, Tracker tracker) async {
    try {
      await commands.addTypedEntry(tracker, {
        tracker.primaryMetric.key: NumericMetricValue(
          ExactDecimal.fromBigInt(BigInt.one),
        ),
      });
      TallyHaptics.logEntry();
      analytics?.record(
        TallyAnalyticsEvent.entryLogged,
        properties: {
          'metric_kind': tracker.primaryMetric.kind.name,
          'quick_increment': true,
        },
        isSensitiveContext: tracker.isSensitive,
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).saveFailed)),
        );
      }
    }
  }

  Future<void> _toggleArchive(BuildContext context, Tracker tracker) async {
    try {
      await commands.setTrackerArchived(tracker, !tracker.isArchived);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).saveFailed)),
        );
      }
    }
  }

  Future<void> _addEntry(BuildContext context, Tracker tracker) =>
      showLogSheet(context, initialTrackerId: tracker.id);

  Future<void> _editEntry(
    BuildContext context,
    Tracker tracker,
    TrackingEntry entry,
  ) => showTypedEntryDialog(
    context,
    title: AppLocalizations.of(context).editEntry,
    tracker: tracker,
    defaultOccurredAt: entry.recordedAt,
    existing: entry,
    onSave: (values, occurredAt, note, _) {
      if (isLegacySingleNumericTracker(tracker) &&
          occurredAt.toUtc() == entry.recordedAt.toUtc() &&
          note == entry.note) {
        final primaryValue = values[tracker.primaryMetric.key];
        if (primaryValue is NumericMetricValue) {
          final hundredths = primaryValue.value.toHundredthsOrNull();
          if (hundredths != null) {
            return commands.updateEntry(entry, hundredths);
          }
        }
      }
      return commands.updateTypedEntry(
        entry,
        values,
        occurredAt: occurredAt,
        note: note,
      );
    },
  );

  Future<void> _deleteEntry(BuildContext context, TrackingEntry entry) =>
      _showEditor(
        context,
        title: AppLocalizations.of(context).confirmDelete,
        action: AppLocalizations.of(context).deleteEntry,
        destructive: true,
        fields: [Text(AppLocalizations.of(context).deleteEffect)],
        save: () => commands.deleteEntry(entry),
      );

  Future<void> _editGoal(BuildContext context, Tracker tracker) => _editAmount(
    context,
    title: AppLocalizations.of(context).dailyGoal,
    label: AppLocalizations.of(context).dailyMinimum,
    tracker: tracker,
    initial: view.goals[tracker.id]?.targetHundredths,
    save: (amount) => commands.setDailyGoal(tracker, amount),
  );

  Future<void> _editAmount(
    BuildContext context, {
    required String title,
    required String label,
    required Tracker tracker,
    int? initial,
    required Future<void> Function(int) save,
  }) {
    final strings = AppLocalizations.of(context);
    var input = initial == null
        ? ''
        : formatHundredths(
            BigInt.from(initial),
            decimalSeparator: strings.decimalSeparator,
          );
    return _showEditor(
      context,
      title: title,
      action: strings.save,
      fields: [
        TextFormField(
          autofocus: true,
          initialValue: input,
          decoration: InputDecoration(
            labelText: label,
            suffixText: tracker.unit,
          ),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (value) => input = value,
          validator: (value) => parseHundredths(value ?? '') == null
              ? strings.invalidAmount
              : null,
        ),
      ],
      save: () => save(parseHundredths(input)!),
    );
  }

  Future<void> _removeGoal(BuildContext context, Tracker tracker) async {
    try {
      await commands.setDailyGoal(tracker, null);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).removeGoalFailed),
          ),
        );
      }
    }
  }

  Future<void> _showEditor(
    BuildContext context, {
    required String title,
    required String action,
    required List<Widget> fields,
    required Future<void> Function() save,
    bool destructive = false,
  }) => showDialog<void>(
    context: context,
    barrierDismissible: false,
    animationStyle: MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: Duration(milliseconds: 180),
            reverseDuration: Duration(milliseconds: 180),
          ),
    builder: (context) => _EditorDialog(
      title: title,
      action: action,
      fields: fields,
      save: save,
      destructive: destructive,
    ),
  );
}

class _EditorDialog extends StatefulWidget {
  const _EditorDialog({
    required this.title,
    required this.action,
    required this.fields,
    required this.save,
    required this.destructive,
  });

  final String title;
  final String action;
  final List<Widget> fields;
  final Future<void> Function() save;
  final bool destructive;

  @override
  State<_EditorDialog> createState() => _EditorDialogState();
}

class _EditorDialogState extends State<_EditorDialog> {
  final _form = GlobalKey<FormState>();
  var _saving = false;
  var _failed = false;

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await widget.save();
    } on EntryNotFound {
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).entryMissing)),
      );
      return;
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _failed = true;
      });
      return;
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final t = context.tallyTokens;
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        scrollable: true,
        title: Text(widget.title, style: TallyTypography.sectionTitle(t)),
        content: Form(
          key: _form,
          child: FocusScope(
            canRequestFocus: !_saving,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...widget.fields,
                if (_failed)
                  Padding(
                    padding: const EdgeInsets.only(top: TallySpacing.sm),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        strings.saveFailed,
                        style: TallyTypography.body(t, color: t.danger),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          SecondaryButton(
            label: strings.cancel,
            onPressed: _saving ? null : () => Navigator.of(context).pop(),
          ),
          if (widget.destructive)
            SecondaryButton(
              label: _saving ? strings.saving : widget.action,
              destructive: true,
              onPressed: _saving ? null : _save,
            )
          else
            PrimaryButton(
              label: _saving ? strings.saving : widget.action,
              onPressed: _saving ? null : _save,
            ),
        ],
      ),
    );
  }
}
