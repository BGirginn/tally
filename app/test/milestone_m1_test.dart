import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tally/core/components/tally_components.dart';
import 'package:tally/data/remote/sync_gateway.dart';
import 'package:tally/features/account/domain/data_export.dart';
import 'package:tally/features/groups/domain/group_models.dart';
import 'package:tally/features/groups/group_repository.dart';
import 'package:tally/features/sync/domain/sync_models.dart';
import 'package:tally/features/sync/sync_conflicts_dialog.dart';
import 'package:tally/features/sync/sync_controller.dart';
import 'package:tally/features/sync/sync_coordinator.dart';
import 'package:tally/features/tracking/domain/metric_catalog.dart';
import 'package:tally/l10n/generated/app_localizations.dart';
import 'package:tally/main.dart';
import 'package:tally/tracking.dart';

class _StubSyncOutbox implements SyncOutboxStore {
  String? _cursor = 'cur-1';

  @override
  Future<List<SyncEntryMutation>> readPendingBatch({int limit = 50}) async =>
      const [];

  @override
  Future<void> markApplied(String mutationId, {int? serverRevision}) async {}

  @override
  Future<void> markConflict(
    SyncEntryMutation mutation, {
    String? reason,
  }) async {}

  @override
  Future<void> markRejected(String mutationId, {String? reason}) async {}

  @override
  Future<String?> readCursor() async => _cursor;

  @override
  Future<void> writeCursor(String? cursor) async => _cursor = cursor;

  @override
  Future<void> applyRemoteSnapshotItems(
    List<Map<String, Object?>> items,
  ) async {}

  @override
  Future<Set<String>> applyRemoteChanges(List<SyncChangeItem> changes) async =>
      const {};
}

class _StubGateway implements SyncGateway {
  @override
  Future<void> registerDevice(String deviceId) async {}

  @override
  Future<void> revokeDevice(String deviceId) async {}

  @override
  Future<SyncPushResponse> pushEntryMutations({
    required String deviceId,
    required List<SyncEntryMutation> mutations,
  }) async => SyncPushResponse(results: const []);

  @override
  Future<SyncSnapshotHandle> beginSnapshot(String deviceId) async =>
      const SyncSnapshotHandle(snapshotId: 'snap-1');

  @override
  Future<SyncSnapshotPage> readSnapshotPage({
    required String deviceId,
    required String snapshotId,
    String? pageToken,
    int pageSize = 100,
  }) async => SyncSnapshotPage(items: const [], hasMore: false);

  @override
  Future<SyncPullPage> pullChanges({
    required String deviceId,
    required String cursor,
    int pageSize = 100,
  }) async =>
      SyncPullPage(changes: const [], hasMore: false, nextCursor: 'cur-2');
}

void main() {
  test(
    'exports own JSON & CSV safely and checks sole-owner deletion guard',
    () {
      final tracker = Tracker(id: 1, name: 'Study, "Morning"', unit: 'dk');
      final entry = TrackingEntry(
        1,
        4500,
        DateTime.utc(2026, 12, 12, 8, 30),
        id: 'e-1',
        note: 'Math, "Algebra"',
      );
      final multiOwnerGroup = Group(
        id: 'g-1',
        name: 'Study Club',
        inviteCode: 'STD123',
        members: const [
          GroupMember(
            id: 'me',
            displayName: 'You',
            role: GroupRole.owner,
            isCurrentUser: true,
          ),
          GroupMember(
            id: 'm2',
            displayName: 'SecretPeer',
            role: GroupRole.member,
          ),
        ],
        contributions: [
          SharedContribution(
            id: 'c1',
            groupId: 'g-1',
            groupTrackerId: 'gt-1',
            memberId: 'm2',
            memberName: 'SecretPeer',
            entryId: 'peer-raw-entry',
            amount: ExactDecimal.fromBigInt(BigInt.from(99)),
            occurredAtUtc: DateTime.utc(2026, 12, 12, 9),
          ),
        ],
      );

      final jsonText = exportTrackingDataToJson(
        trackers: [tracker],
        entriesByTracker: {
          1: [entry],
        },
        groups: [multiOwnerGroup],
        exportedAtUtc: DateTime.utc(2026, 12, 12, 10),
      );
      expect(jsonText.contains('SecretPeer'), isFalse);
      expect(jsonText.contains('peer-raw-entry'), isFalse);
      final decoded = jsonDecode(jsonText) as Map<String, dynamic>;
      expect((decoded['trackers'] as List).single['name'], 'Study, "Morning"');

      final csv = exportTrackingDataToCsv(
        trackers: [tracker],
        entriesByTracker: {
          1: [entry],
        },
      );
      expect(csv, contains('"Study, ""Morning"""'));
      expect(csv, contains('"Math, ""Algebra"""'));
      expect(canDeleteAccountSafely([multiOwnerGroup]), isFalse);

      final soloGroup = multiOwnerGroup.copyWith(
        members: const [
          GroupMember(
            id: 'me',
            displayName: 'You',
            role: GroupRole.owner,
            isCurrentUser: true,
          ),
        ],
      );
      expect(canDeleteAccountSafely([soloGroup]), isTrue);
    },
  );

  testWidgets(
    'SyncController syncs and SyncConflictsDialog resolves 409 conflicts',
    (tester) async {
      final coordinator = TrackingSyncCoordinator(
        gateway: _StubGateway(),
        outbox: _StubSyncOutbox(),
        deviceId: 'dev-m1',
        sleep: (_) async {},
      );
      final container = ProviderContainer(
        overrides: [syncCoordinatorProvider.overrideWithValue(coordinator)],
      );
      addTearDown(container.dispose);

      await container.read(syncControllerProvider.notifier).syncNow();
      final synced = container.read(syncControllerProvider);
      expect(synced.runState, SyncRunState.idle);
      expect(synced.lastSyncedAtUtc, isNotNull);

      container
          .read(syncControllerProvider.notifier)
          .recordConflict(
            SyncConflictRecord(
              mutationId: 'm-409',
              entryId: 'entry-conflict-1',
              detectedAtUtc: DateTime.utc(2026, 12, 12, 10),
              reason: '409_stale_revision',
            ),
          );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('tr'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const Scaffold(body: SyncConflictsDialog()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('entry-conflict-1'), findsOneWidget);
      expect(find.text('409_stale_revision'), findsOneWidget);
      await tester.tap(find.text('Yereli koru'));
      await tester.pumpAndSettle();
      expect(container.read(syncControllerProvider).conflicts, isEmpty);
    },
  );

  testWidgets('navigates 4 tabs, views aggregated insights and exports data', (
    tester,
  ) async {
    final platform = tester.binding.platformDispatcher;
    platform.localesTestValue = const [Locale('tr')];
    addTearDown(platform.clearLocalesTestValue);

    SharedPreferences.setMockInitialValues({});
    final store = TrackingStore(await SharedPreferences.getInstance());
    await store.addTracker('Okuma', 'sayfa');
    final groupStore = LocalGroupRepository();
    addTearDown(groupStore.dispose);
    await groupStore.seedSampleHobbyGroup('tr');

    await tester.pumpWidget(
      TallyApp(
        store: store,
        groupStore: groupStore,
        clock: () => DateTime(2026, 12, 12, 12),
      ),
    );
    await tester.pumpAndSettle();

    // 4-tab floating GlassTabBar is present at root.
    expect(find.byType(GlassTabBar), findsOneWidget);

    // Tab 2 -> Stats Overview.
    await tester.tap(find.byTooltip('İstatistik'));
    await tester.pumpAndSettle();
    expect(find.text('İstatistik ve Seri'), findsOneWidget);

    // Tab 3 -> Profile & Settings: export JSON, switch theme, see owner delete guard.
    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Kişisel Veri Dışa Aktarma'), findsOneWidget);
    await tester.tap(find.text('JSON hazırla'));
    await tester.pumpAndSettle();
    expect(find.textContaining('exported_at_utc'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -550));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Koyu'));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -550));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('sahipliği devretmeden hesabını silemezsin'),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
