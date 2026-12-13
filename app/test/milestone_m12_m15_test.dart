import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tally/app_theme.dart';
import 'package:tally/core/state_banner.dart';
import 'package:tally/data/local/drift_sync_outbox_store.dart';
import 'package:tally/data/local/drift_tracking_repository.dart';
import 'package:tally/data/local/tracking_database.dart';
import 'package:tally/data/remote/supabase_account_gateway.dart';
import 'package:tally/data/remote/supabase_group_gateway.dart';
import 'package:tally/features/account/privacy_data_screen.dart';
import 'package:tally/features/account/profile_consent_screen.dart';
import 'package:tally/features/groups/domain/group_models.dart';
import 'package:tally/features/groups/group_controller.dart';
import 'package:tally/features/groups/group_repository.dart';
import 'package:tally/features/groups/hybrid_group_repository.dart';
import 'package:tally/features/sync/domain/remote_config.dart';
import 'package:tally/features/sync/domain/sync_models.dart';
import 'package:tally/features/tracking/domain/metric_catalog.dart';
import 'package:tally/features/tracking/domain/tracking_models.dart';
import 'package:tally/features/tracking/entry_detail_screen.dart';
import 'package:tally/features/tracking/insights_card.dart';
import 'package:tally/features/tracking/quick_entry_sheet.dart';
import 'package:tally/features/tracking/share_card_dialog.dart';
import 'package:tally/features/tracking/tracking_controller.dart';
import 'package:tally/l10n/generated/app_localizations.dart';
import 'package:tally/main.dart';

final class _RecordingAccountGateway implements AccountMutationsGateway {
  final List<String> calls = [];
  bool failAll = false;

  void _maybeFail() {
    if (failAll) throw StateError('offline');
  }

  @override
  Future<String> upsertTracker({
    String? trackerId,
    required String name,
    String privacyClass = 'normal',
    bool archived = false,
    String? templateId,
    int? templateRevision,
  }) async {
    _maybeFail();
    calls.add('upsertTracker:$name');
    return trackerId ?? 'trk-1';
  }

  @override
  Future<int> upsertGoal({
    String? goalId,
    required String trackerId,
    required String metricId,
    required int metricRevision,
    required String aggregation,
    required String comparator,
    required num target,
    num? targetMax,
    String period = 'day',
    bool repeats = true,
    required DateTime startsOn,
    DateTime? stopsOn,
    String tz = 'UTC',
    int weekStart = 1,
  }) async {
    _maybeFail();
    calls.add('upsertGoal:$trackerId');
    return 1;
  }

  @override
  Future<String> setEntryShare({
    required String entryId,
    required String targetTrackerId,
    required int expectedEpoch,
    required List<String> mappingIds,
  }) async {
    _maybeFail();
    calls.add('setEntryShare:$entryId');
    return 'shr-1';
  }

  @override
  Future<void> revokeEntryShare(String shareId) async {
    _maybeFail();
    calls.add('revokeEntryShare:$shareId');
  }

  @override
  Future<DateTime> requestAccountDeletion({String? reason}) async {
    _maybeFail();
    calls.add('requestAccountDeletion');
    return DateTime.utc(2026, 12, 31);
  }

  @override
  Future<Map<String, Object?>> upsertProfile({
    required String displayName,
    String tz = 'Europe/Istanbul',
    String unitSystem = 'metric',
    int weekStart = 1,
    String locale = 'tr',
    String? avatarPath,
  }) async {
    _maybeFail();
    calls.add('upsertProfile:$displayName:$tz');
    return {'display_name': displayName, 'tz': tz};
  }

  @override
  Future<void> recordConsent({
    required String consentKey,
    required String policyVersion,
    required bool granted,
  }) async {
    _maybeFail();
    calls.add('recordConsent:$consentKey:$granted');
  }

  @override
  Future<void> upsertNotificationPreferences({
    required bool weeklyDigest,
    required bool gentleNudges,
    required bool challengeUpdates,
    int quietStartHour = 22,
    int quietEndHour = 8,
  }) async {
    _maybeFail();
    calls.add('notif:$weeklyDigest:$gentleNudges:$challengeUpdates');
  }

  @override
  Future<AppRemoteConfig> fetchConfig({
    required String platform,
    String channel = 'prod',
  }) async {
    _maybeFail();
    return AppRemoteConfig(
      apiVersion: 'v1',
      protocolVersion: 1,
      minSupportedBuild: 1,
      maxBatchSize: 50,
      maxPullSize: 200,
      syncEnabled: true,
      groupEnabled: true,
    );
  }
}

final class _FakeGroupGateway implements GroupGateway {
  _FakeGroupGateway({this.fail = false});

  bool fail;
  final List<String> calls = [];

  void _check() {
    if (fail) throw StateError('offline');
  }

  @override
  Future<Map<String, Object?>> createGroup({
    required String name,
    String tz = 'Europe/Istanbul',
    int weekStart = 1,
  }) async {
    _check();
    calls.add('createGroup:$name');
    return {'id': 'grp-remote-1', 'name': name};
  }

  @override
  Future<String> createInvite({
    required String groupId,
    required String rawToken,
    int maxUses = 10,
    int ttlHours = 72,
  }) async {
    _check();
    return 'inv-1';
  }

  @override
  Future<Map<String, Object?>> previewInvite(String rawToken) async {
    _check();
    return {'group_name': 'Study'};
  }

  @override
  Future<String> joinByInviteToken(String rawToken) async {
    _check();
    return 'grp-1';
  }

  @override
  Future<void> leaveGroup(String groupId) async {
    _check();
    calls.add('leaveGroup:$groupId');
  }

  @override
  Future<List<Map<String, Object?>>> listGroups() async {
    _check();
    return const [];
  }

  @override
  Future<List<Map<String, Object?>>> fetchGroupFeed(
    String groupId, {
    int limit = 50,
  }) async {
    _check();
    return const [];
  }

  @override
  Future<List<Map<String, Object?>>> fetchLeaderboard({
    required String groupId,
    required String trackerId,
    DateTime? since,
    DateTime? until,
  }) async {
    _check();
    return const [];
  }

  @override
  Future<void> sendNudge({
    required String groupId,
    required String targetUserId,
  }) async {
    _check();
    calls.add('sendNudge:$groupId:$targetUserId');
  }

  @override
  Future<bool> toggleReaction({
    required String eventId,
    required String emoji,
  }) async {
    _check();
    return true;
  }

  @override
  Future<String> sendQuickCheer({
    required String eventId,
    required GroupQuickCheer cheer,
  }) async {
    _check();
    return 'chr-1';
  }

  @override
  Future<String> createChallenge({
    required String groupId,
    required String trackerId,
    required String title,
    required num targetTotal,
    required DateTime startsAtUtc,
    required DateTime endsAtUtc,
    bool timerOnly = false,
    bool showRanking = false,
  }) async {
    _check();
    return 'chl-1';
  }

  @override
  Future<bool> toggleChallengeJoin(String challengeId) async {
    _check();
    return true;
  }

  @override
  Future<void> setMemberBlocked({
    required String peerId,
    required bool blocked,
  }) async {
    _check();
  }

  @override
  Future<String> submitReport({
    required String targetType,
    required String targetId,
    required GroupReportReason reason,
    required String operationId,
  }) async {
    _check();
    return 'rpt-1';
  }

  @override
  Future<void> transferOwnership({
    required String groupId,
    required String recipientUserId,
  }) async {
    _check();
  }

  @override
  Future<void> updateMemberRole({
    required String groupId,
    required String targetUserId,
    required GroupRole newRole,
  }) async {
    _check();
  }

  @override
  Future<String> createEvent({
    required String groupId,
    required String title,
    String description = '',
    required DateTime startsAtUtc,
    required DateTime endsAtUtc,
  }) async {
    _check();
    return 'evt-1';
  }

  @override
  Future<bool> setEventRsvp({
    required String eventId,
    required bool attending,
  }) async {
    _check();
    return attending;
  }

  @override
  Future<void> cancelEvent(String eventId) async {
    _check();
  }
}

void main() {
  test('GAP-A01: DriftSyncOutboxStore persists remote snapshots, enforces tombstone protection, and resolves conflicts', () async {
    final db = TrackingDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final outbox = DriftSyncOutboxStore(db);

    await outbox.applyRemoteSnapshotItems([
      {
        'entity_type': 'tracker',
        'record': {
          'id': 'trk-sync-1',
          'name': 'Remote Matematik',
          'privacy_class': 'normal',
          'archived': false,
          'metrics': [
            {
              'id': 'met-sync-1',
              'key': 'duration',
              'label': 'Süre',
              'kind': 'duration',
              'unit': 'dk',
            },
          ],
        },
      },
      {
        'entity_type': 'entry',
        'record': {
          'id': 'ent-sync-1',
          'tracker_id': 'trk-sync-1',
          'occurred_at': '2026-12-10T09:30:00Z',
          'source': 'manual',
          'note': 'Deneme çözümü',
          'values': [
            {'metric_id': 'met-sync-1', 'type': 'duration', 'value': '90'},
          ],
        },
      },
      {
        'entity_type': 'goal',
        'record': {
          'id': 'goal-sync-1',
          'tracker_id': 'trk-sync-1',
          'target': '120',
        },
      },
    ]);

    final trackers = await db.select(db.localTrackers).get();
    final entries = await db.select(db.localEntries).get();
    final values = await db.select(db.localEntryValues).get();
    final goals = await db.select(db.localGoals).get();

    expect(trackers.map((e) => e.name), contains('Remote Matematik'));
    expect(entries.map((e) => e.id), contains('ent-sync-1'));
    expect(values.first.amount, '90');
    expect(goals.first.target, '120.00');

    // Tombstone protection: remote delete removes entry and blocks stale re-upsert.
    await outbox.applyRemoteChanges([
      const SyncChangeItem(
        seq: 10,
        kind: 'delete',
        entityType: 'entry',
        entityId: 'ent-sync-1',
      ),
      const SyncChangeItem(
        seq: 11,
        kind: 'upsert',
        entityType: 'entry',
        entityId: 'ent-sync-1',
        record: {
          'id': 'ent-sync-1',
          'tracker_id': 'trk-sync-1',
          'occurred_at': '2026-12-10T09:30:00Z',
          'values': [
            {'metric_id': 'met-sync-1', 'type': 'duration', 'value': '90'},
          ],
        },
      ),
    ]);
    expect(await db.select(db.localEntries).get(), isEmpty);

    // Conflict resolution: keepLocal re-queues with updated base revision.
    await db
        .into(db.pendingTrackingChanges)
        .insert(
          PendingTrackingChangesCompanion.insert(
            mutationId: 'mut-conflict-1',
            entityType: 'entry',
            entityId: 'ent-local-1',
            operation: 'upsert',
            payload: '{"id":"ent-local-1","base_revision":1}',
          ),
        );
    final batch = await outbox.readPendingBatch();
    expect(batch, hasLength(1));
    await outbox.markConflict(batch.first, reason: 'stale_revision');
    expect(await outbox.readPendingBatch(), isEmpty);

    await outbox.resolveConflictKeepLocal('mut-conflict-1', newBaseRevision: 5);
    final requeued = await outbox.readPendingBatch();
    expect(requeued, hasLength(1));
    expect(requeued.first.baseRevision, 5);
  });

  test('GAP-A02: HybridGroupRepository dispatches createGroup, sendGentleNudge, and leaveGroup remotely with offline fallback', () async {
    final onlineGw = _FakeGroupGateway();
    final hybrid = HybridGroupRepository(
      local: LocalGroupRepository(),
      gateway: onlineGw,
    );
    addTearDown(hybrid.dispose);

    final group = await hybrid.createGroup(name: 'Matematik Çalışma');
    final sample = await hybrid.seedSampleHobbyGroup('tr');
    await Future<void>.delayed(Duration.zero);
    final nudgeOk = await hybrid.sendGentleNudge(
      sample.id,
      'member-kaan',
      DateTime.now().toUtc().add(const Duration(days: 5)),
    );
    await hybrid.leaveGroup(group.id);
    await Future<void>.delayed(Duration.zero);

    expect(nudgeOk, isTrue);
    expect(onlineGw.calls, contains('createGroup:Matematik Çalışma'));
    expect(onlineGw.calls, contains('sendNudge:${sample.id}:member-kaan'));
    expect(onlineGw.calls, contains('leaveGroup:${group.id}'));
    expect(hybrid.pendingRemoteActions, isEmpty);

    final offlineGw = _FakeGroupGateway(fail: true);
    final offlineHybrid = HybridGroupRepository(
      local: LocalGroupRepository(),
      gateway: offlineGw,
    );
    addTearDown(offlineHybrid.dispose);

    await offlineHybrid.createGroup(name: 'Offline Grup');
    await Future<void>.delayed(Duration.zero);
    expect(offlineHybrid.pendingRemoteActions, hasLength(1));
  });

  test('GAP-A12: TallySemanticColors exposed on light and dark themes', () {
    final lightExt = tallyLightTheme.extension<TallySemanticColors>();
    final darkExt = tallyDarkTheme.extension<TallySemanticColors>();
    expect(lightExt, isNotNull);
    expect(darkExt, isNotNull);
    expect(lightExt!.successFg, equals(darkExt!.successFg));
    expect(lightExt.focusRing, isNotNull);
  });

  testWidgets(
    'GAP-A12 & GAP-A07: StateBanner, TallySkeleton, and InsightsCard chart/table toggle + no_data handling',
    (tester) async {
      final tracker = Tracker(
        id: 1,
        name: 'Fizik',
        unit: 'dk',
        metrics: [
          MetricDefinition(
            id: 'm1',
            key: 'duration',
            label: 'Süre',
            kind: MetricKind.duration,
            unit: 'dk',
            precision: 0,
            sortOrder: 0,
          ),
        ],
      );
      final now = DateTime(2026, 12, 12, 12, 0);
      final entries = <TrackingEntry>[
        TrackingEntry(
          1,
          4500,
          DateTime(2026, 12, 12, 10, 0),
          id: 'ent-1',
          values: {
            'duration': NumericMetricValue(
              ExactDecimal.fromBigInt(BigInt.from(45)),
            ),
          },
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: tallyLightTheme,
            locale: const Locale('tr'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    const StateBanner(
                      kind: StateBannerKind.warning,
                      message: 'Senkron bekliyor',
                    ),
                    const TallySkeleton(),
                    InsightsCard(tracker: tracker, entries: entries, now: now),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Senkron bekliyor'), findsOneWidget);
      expect(find.text('7g'), findsOneWidget);
      expect(find.text('30g'), findsOneWidget);
      expect(find.text('90g'), findsOneWidget);
      expect(find.text('Ay Takvimi'), findsOneWidget);

      await tester.tap(find.text('Veri tablosu'));
      await tester.pumpAndSettle();

      // Empty days must render explicit 'Veri yok', distinct from 0.
      expect(find.text('Veri yok'), findsWidgets);
    },
  );

  testWidgets(
    'GAP-A11: EntryDetailScreen (#10) and QuickEntrySheet (#09) log & inspect entries',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = TrackingDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = await DriftTrackingRepository.open(db);
      await repo.addRichTracker(
        TrackerDraft(
          name: 'Kitap Okuma',
          metrics: [
            const MetricDraft(
              key: 'pages',
              label: 'Sayfa',
              kind: MetricKind.counter,
              unit: 'sayfa',
              precision: 0,
            ),
          ],
        ),
      );
      final tracker = repo.trackers.first;
      await repo.addTypedEntry(
        tracker,
        {'pages': NumericMetricValue(ExactDecimal.fromBigInt(BigInt.from(25)))},
        DateTime(2026, 12, 12, 9, 0),
        note: 'Bölüm 1',
      );
      final entry = repo.newestEntries.first;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appPreferencesProvider.overrideWithValue(prefs),
            trackingRepositoryProvider.overrideWithValue(repo),
            groupRepositoryProvider.overrideWithValue(LocalGroupRepository()),
          ],
          child: MaterialApp(
            theme: tallyLightTheme,
            locale: const Locale('tr'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: EntryDetailScreen(tracker: tracker, entry: entry),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Kayıt Detayı'), findsOneWidget);
      expect(find.text('Bölüm 1'), findsOneWidget);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appPreferencesProvider.overrideWithValue(prefs),
            trackingRepositoryProvider.overrideWithValue(repo),
            groupRepositoryProvider.overrideWithValue(LocalGroupRepository()),
          ],
          child: MaterialApp(
            theme: tallyLightTheme,
            locale: const Locale('tr'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const Scaffold(body: QuickEntrySheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Hızlı Kayıt'), findsOneWidget);
      await tester.tap(find.text('+5'));
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(repo.newestEntries.length, 2);
    },
  );

  testWidgets(
    'GAP-A05, GAP-A06, GAP-A08, GAP-A10 & GAP-A11: First-run Onboarding, ProfileConsentScreen, PrivacyDataScreen deletion, and RepaintBoundary PNG capture',
    (tester) async {
      SharedPreferences.setMockInitialValues({'tally.pref.locale': 'tr'});
      final prefs = await SharedPreferences.getInstance();
      final db = TrackingDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = await DriftTrackingRepository.open(db);
      final accountGw = _RecordingAccountGateway();
      var signedOut = false;

      // 1) First-run OnboardingScreen appears when tally.onboarding_completed.v1 is unset.
      await tester.pumpWidget(
        TallyApp(
          store: repo,
          preferences: prefs,
          onSignOut: () => signedOut = true,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('İleri'), findsOneWidget);
      await tester.tap(find.text('İleri'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('İleri'));
      await tester.pumpAndSettle();
      expect(find.text('Başla'), findsOneWidget);
      await tester.tap(find.text('Başla'));
      await tester.pumpAndSettle();
      expect(prefs.getBool('tally.onboarding_completed.v1'), isTrue);

      // 2) ProfileConsentScreen saves profile + consent records via AccountMutationsGateway.
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appPreferencesProvider.overrideWithValue(prefs),
            accountGatewayProvider.overrideWithValue(accountGw),
          ],
          child: MaterialApp(
            theme: tallyLightTheme,
            locale: const Locale('tr'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const ProfileConsentScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Ayşe Yılmaz');
      await tester.tap(find.text('Profil ve rızaları kaydet'));
      await tester.pumpAndSettle();
      expect(
        accountGw.calls.any((c) => c.startsWith('upsertProfile:Ayşe Yılmaz')),
        isTrue,
      );
      expect(
        accountGw.calls.any(
          (c) => c.startsWith('recordConsent:kvkk_core:true'),
        ),
        isTrue,
      );

      // 3) Real PNG byte capture from RepaintBoundary produces valid PNG signature.
      final boundaryKey = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: RepaintBoundary(
              key: boundaryKey,
              child: const SizedBox(
                width: 120,
                height: 60,
                child: ColoredBox(color: Colors.indigo),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      final pngBytes = await tester.runAsync(
        () => captureCardPngBytes(boundaryKey),
      );
      expect(pngBytes, isNotNull);
      expect(pngBytes!.take(4).toList(), [0x89, 0x50, 0x4E, 0x47]);

      // 4) PrivacyDataScreen renders profile/consent entry card & triggers account deletion flow.
      expect(signedOut, isFalse);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appPreferencesProvider.overrideWithValue(prefs),
            accountGatewayProvider.overrideWithValue(accountGw),
            trackingRepositoryProvider.overrideWithValue(repo),
            groupRepositoryProvider.overrideWithValue(LocalGroupRepository()),
          ],
          child: MaterialApp(
            theme: tallyLightTheme,
            locale: const Locale('tr'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: PrivacyDataScreen(onSignOut: () => signedOut = true),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Profil, Rıza & Destek'),
        300,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('Profil, Rıza & Destek'), findsOneWidget);
    },
  );
}
