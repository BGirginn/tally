import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tally/data/local/drift_sync_outbox_store.dart';
import 'package:tally/data/local/tracking_database.dart';
import 'package:tally/features/account/domain/csv_import.dart';
import 'package:tally/features/groups/domain/group_models.dart';
import 'package:tally/features/groups/domain/group_serialization.dart';
import 'package:tally/features/groups/group_repository.dart';
import 'package:tally/features/groups/hybrid_group_repository.dart';
import 'package:tally/features/sync/domain/sync_models.dart';
import 'package:tally/features/tracking/domain/metric_catalog.dart';
import 'package:tally/features/tracking/tracking_extras_controller.dart';
import 'package:tally/main.dart';
import 'package:tally/tracking.dart';

void main() {
  test(
    'M7 csv_import: parses RFC-4180 CSV with warnings and zero auto-sharing',
    () {
      const csv = '''
tracker_name,recorded_at_utc,value,unit,note
Kitap,2026-12-10T10:00:00Z,25,sayfa,"Roman, Bölüm 1"
Kitap,invalid-date,15,sayfa,Bad row
Koşu,2026-12-11T08:30:00Z,5.5,km,""
,2026-12-11T09:00:00Z,10,adet,Empty name
''';

      final preview = parseCsvImportPreview(csv);
      expect(preview.validRows, hasLength(2));
      expect(preview.skippedRowCount, 2);
      expect(preview.warnings, hasLength(2));
      expect(preview.trackerNames, {'Kitap', 'Koşu'});
      expect(preview.autoShareCount, 0);

      expect(preview.validRows.first.note, 'Roman, Bölüm 1');
      expect(preview.validRows[1].value.format(decimalSeparator: '.'), '5.5');
    },
  );

  test('M8 group serialization: round-trips full group state and LocalGroupRepository persistence', () async {
    String? persistedJson;
    final repo1 = LocalGroupRepository(
      onPersist: (json) => persistedJson = json,
    );
    addTearDown(repo1.dispose);

    final created = await repo1.createGroupFromTemplate(
      v1GroupTemplates.first,
      'tr',
      currentUserName: 'Deniz',
    );
    await repo1.shareContribution(
      groupId: created.id,
      groupTrackerId: created.trackers.first.id,
      entryId: 'e-100',
      amount: ExactDecimal.fromBigInt(BigInt.from(40)),
      occurredAtUtc: DateTime.utc(2026, 12, 12, 10),
      source: EntrySource.timer,
    );
    final cid = repo1.groups.single.contributions.single.id;
    await repo1.toggleReaction(created.id, cid, '🔥');
    await repo1.sendQuickCheer(
      created.id,
      cid,
      GroupQuickCheer.greatGoing,
      DateTime.utc(2026, 12, 12, 10, 5),
    );
    await repo1.createChallenge(
      created.id,
      groupTrackerId: created.trackers.first.id,
      title: '100 Soru',
      targetTotal: ExactDecimal.fromBigInt(BigInt.from(100)),
      startsAtUtc: DateTime.utc(2026, 12, 1),
      endsAtUtc: DateTime.utc(2026, 12, 31),
      timerOnly: true,
    );

    expect(persistedJson, isNotNull);
    final encoded = encodeGroupsState(repo1.groups);
    expect(decodeGroupsState(encoded), hasLength(1));

    final repo2 = LocalGroupRepository();
    addTearDown(repo2.dispose);
    repo2.loadFromJson(persistedJson!);

    expect(repo2.groups, hasLength(1));
    final restored = repo2.groups.single;
    expect(restored.name, created.name);
    expect(restored.inviteCode, created.inviteCode);
    expect(restored.contributions.single.source, EntrySource.timer);
    expect(restored.contributions.single.reactions['🔥'], {'me'});
    expect(
      restored.contributions.single.cheers.single.cheer,
      GroupQuickCheer.greatGoing,
    );
    expect(restored.challenges.single.title, '100 Soru');
    expect(await repo2.previewInviteCode(created.inviteCode), isNotNull);
  });

  test('M7 tracking extras controller: enforces max 2 rest days per month and checklists', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [trackingExtrasPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    final controller = container.read(trackingExtrasProvider.notifier);
    expect(controller.toggleRestDay(1, DateTime(2026, 12, 1)), isTrue);
    expect(controller.toggleRestDay(1, DateTime(2026, 12, 2)), isTrue);
    // 3rd rest day in same month is rejected.
    expect(controller.toggleRestDay(1, DateTime(2026, 12, 3)), isFalse);
    expect(controller.restDaysUsedInMonth(1, DateTime(2026, 12, 10)), 2);

    // Different month is allowed.
    expect(controller.toggleRestDay(1, DateTime(2027, 1, 1)), isTrue);

    controller.addChecklistItem(1, 'Warmup');
    final item = container.read(trackingExtrasProvider).checklists[1]!.single;
    controller.toggleChecklistItem(1, item.id);
    expect(
      container.read(trackingExtrasProvider).checklists[1]!.single.completed,
      isTrue,
    );
    controller.removeChecklistItem(1, item.id);
    expect(container.read(trackingExtrasProvider).checklists[1], isEmpty);
  });

  test('M8 revocation guard: sync scope_change revokes and purges local group immediately', () async {
    final db = TrackingDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final localGroups = LocalGroupRepository();
    await localGroups.seedSampleHobbyGroup('tr');
    final hybrid = HybridGroupRepository(local: localGroups);
    addTearDown(hybrid.dispose);

    final targetGroupId = hybrid.groups.single.id;
    hybrid.projectionCacheGuard.markVerified(
      targetGroupId,
      DateTime.utc(2026, 12, 12, 9),
    );

    final outbox = DriftSyncOutboxStore(
      db,
      onGroupScopeRevoked: hybrid.handleGroupScopeRevoked,
    );

    await outbox.applyRemoteChanges([
      SyncChangeItem(
        seq: 1,
        kind: 'scope_change',
        groupId: targetGroupId,
        revoked: true,
      ),
    ]);

    expect(hybrid.projectionCacheGuard.isRevoked(targetGroupId), isTrue);
    expect(hybrid.groups, isEmpty);
  });

  testWidgets(
    'M7 UI: unit switch updates distance display without mutating canonical meters',
    (tester) async {
      final platform = tester.binding.platformDispatcher;
      platform.localesTestValue = const [Locale('tr')];
      addTearDown(platform.clearLocalesTestValue);

      SharedPreferences.setMockInitialValues({});
      final store = TrackingStore(await SharedPreferences.getInstance());
      await store.addRichTracker(
        TrackerDraft(
          name: 'Koşu',
          metrics: [
            MetricDraft(
              key: 'distance',
              kind: MetricKind.distance,
              dimensionKey: 'distance',
              label: 'Mesafe',
              unit: 'm',
            ),
          ],
        ),
      );
      await store.addTypedEntry(store.trackers.single, {
        'distance': NumericMetricValue(
          ExactDecimal.fromBigInt(BigInt.from(5000)),
        ),
      }, DateTime(2026, 12, 12, 10));
      final groupStore = LocalGroupRepository();
      addTearDown(groupStore.dispose);

      await tester.pumpWidget(
        TallyApp(
          store: store,
          groupStore: groupStore,
          clock: () => DateTime(2026, 12, 12, 12),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('5 km'), findsOneWidget);

      await tester.tap(find.byTooltip('Profil'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
      await tester.tap(find.text('İmperyal (mi / lb)'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Akış'));
      await tester.pumpAndSettle();

      expect(find.text('3,11 mi'), findsOneWidget);
      // Stored canonical value remains unchanged in meters.
      final storedVal =
          store.newestEntries.single.values['distance'] as NumericMetricValue;
      expect(storedVal.value.format(decimalSeparator: '.'), '5000');

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'M7 UI: tracker detail rest-day toggle, checklist, CSV import & legacy claim',
    (tester) async {
      final platform = tester.binding.platformDispatcher;
      platform.localesTestValue = const [Locale('tr')];
      addTearDown(platform.clearLocalesTestValue);

      SharedPreferences.setMockInitialValues({});
      final store = TrackingStore(await SharedPreferences.getInstance());
      await store.addTracker('Okuma', 'sayfa');
      await store.addEntry(
        store.trackers.single,
        1000,
        DateTime(2026, 12, 1, 9),
      );
      await store.addEntry(
        store.trackers.single,
        1000,
        DateTime(2026, 12, 5, 9),
      );
      await store.addEntry(
        store.trackers.single,
        1000,
        DateTime(2026, 12, 10, 9),
      );
      final groupStore = LocalGroupRepository();
      addTearDown(groupStore.dispose);

      await tester.pumpWidget(
        TallyApp(
          store: store,
          groupStore: groupStore,
          clock: () => DateTime(2026, 12, 12, 12),
        ),
      );
      await tester.pumpAndSettle();

      // Open tracker detail -> scroll to TrackerExtrasSection
      await tester.tap(find.textContaining('Okuma').first);
      await tester.pumpAndSettle();
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();

      expect(find.text('Dönem Hedefi ve Dinlenme Jokeri'), findsOneWidget);
      expect(find.text('Bu ay kalan dinlenme jokeri: 2/2'), findsOneWidget);

      await tester.ensureVisible(find.text('Bugünü dinlenme günü say'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bugünü dinlenme günü say'));
      await tester.pumpAndSettle();
      expect(find.text('Bu ay kalan dinlenme jokeri: 1/2'), findsOneWidget);

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -400),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Adım ekle...'),
        'Bölüm 3 oku',
      );
      await tester.tap(find.byTooltip('Adım ekle'));
      await tester.pumpAndSettle();
      expect(find.text('Bölüm 3 oku'), findsOneWidget);
      expect(find.text('0/1 tamamlandı'), findsOneWidget);

      Navigator.of(tester.element(find.text('Okuma'))).pop();
      await tester.pumpAndSettle();

      // Verify CSV import two-stage dialog & legacy claim card in PrivacyDataScreen
      await tester.tap(find.byTooltip('Profil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('CSV İçe Aktar'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField),
        'tracker_name,recorded_at_utc,value,unit,note\nOkuma,2026-12-12T08:00:00Z,12,sayfa,Sabah',
      );
      await tester.tap(find.text('Önizle'));
      await tester.pumpAndSettle();
      expect(
        find.text('1 geçerli satır · 0 atlanan · 0 otomatik paylaşım'),
        findsOneWidget,
      );
      await tester.tap(find.text('İçe aktarımı onayla'));
      await tester.pumpAndSettle();
      expect(store.newestEntries, hasLength(4));
      expect(store.newestEntries.first.source, EntrySource.importCsv);

      // Scroll down to Legacy Claim card and open preview dialog
      await tester.drag(find.byType(ListView), const Offset(0, -800));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Taşıma önizlemesini aç'));
      await tester.pumpAndSettle();
      expect(find.text('Yerel Kayıtları Hesaba Bağla'), findsOneWidget);
      await tester.tap(find.text('Taşıma önizlemesini aç'));
      await tester.pumpAndSettle();
      expect(find.text('Kayıtları sahiplen'), findsOneWidget);
      await tester.tap(find.text('Sonra'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  test(
    'M8 contract: account RPC migration, pgTAP & SupabaseAccountGateway match',
    () {
      final migFile = File(
        '../supabase/migrations/20261212102000_tracker_goal_share_rpc.sql',
      );
      final resolvedMig = migFile.existsSync()
          ? migFile
          : File(
              'supabase/migrations/20261212102000_tracker_goal_share_rpc.sql',
            );
      expect(resolvedMig.existsSync(), isTrue);
      final migSql = resolvedMig.readAsStringSync();

      final pgTapFile = File('../supabase/tests/tracker_goal_share_rpc.sql');
      final resolvedPgTap = pgTapFile.existsSync()
          ? pgTapFile
          : File('supabase/tests/tracker_goal_share_rpc.sql');
      expect(resolvedPgTap.existsSync(), isTrue);
      final pgTapSql = resolvedPgTap.readAsStringSync();

      final gatewayFile = File('lib/data/remote/supabase_account_gateway.dart');
      final resolvedGateway = gatewayFile.existsSync()
          ? gatewayFile
          : File('app/lib/data/remote/supabase_account_gateway.dart');
      expect(resolvedGateway.existsSync(), isTrue);
      final gatewayDart = resolvedGateway.readAsStringSync();

      for (final rpc in [
        'tracker_upsert_v1',
        'goal_upsert_v1',
        'entry_share_set_v1',
        'entry_share_revoke_v1',
        'account_request_deletion_v1',
      ]) {
        expect(
          migSql.contains('tally_api.$rpc'),
          isTrue,
          reason: 'SQL missing $rpc',
        );
        expect(
          pgTapSql.contains('tally_api.$rpc'),
          isTrue,
          reason: 'pgTAP missing $rpc',
        );
        expect(
          gatewayDart.contains("'$rpc'"),
          isTrue,
          reason: 'Gateway missing $rpc',
        );
      }
      expect(migSql.contains('SECURITY DEFINER SET search_path'), isTrue);
      expect(migSql.contains('app_private.deletion_ledger'), isTrue);
    },
  );
}
