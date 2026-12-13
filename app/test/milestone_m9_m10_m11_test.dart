import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tally/features/groups/domain/group_models.dart';
import 'package:tally/features/groups/domain/group_serialization.dart';
import 'package:tally/features/groups/group_repository.dart';
import 'package:tally/features/notifications/notification_controller.dart';
import 'package:tally/features/sync/domain/remote_config.dart';
import 'package:tally/features/tracking/domain/metric_catalog.dart';
import 'package:tally/features/tracking/tracking_controller.dart';
import 'package:tally/features/tracking/tracking_extras_controller.dart';
import 'package:tally/main.dart';
import 'package:tally/tracking.dart';

void main() {
  test('M9/M10 domain: notification inbox sanitizer, remote config, highlights & events', () async {
    // 1. Sensitive / PII notification payloads rejected.
    final safe = AppNotificationItem(
      id: 'n1',
      category: NotificationCategory.groupActivity,
      title: 'Grup hedefi tamamlandı',
      body: 'Kitap Kulübü bu hafta hedefe ulaştı.',
      createdAtUtc: DateTime.utc(2026, 12, 12, 10),
    );
    final unsafeHealth = AppNotificationItem(
      id: 'n2',
      category: NotificationCategory.system,
      title: 'Kilo kaydı',
      body: '72 kg girildi',
      createdAtUtc: DateTime.utc(2026, 12, 12, 10),
      isSensitive: true,
    );
    final unsafePiiText = AppNotificationItem(
      id: 'n3',
      category: NotificationCategory.system,
      title: 'Alert',
      body: 'user@example.com shared 500 kcal',
      createdAtUtc: DateTime.utc(2026, 12, 12, 10),
    );
    expect(isSafeInboxItem(safe), isTrue);
    expect(isSafeInboxItem(unsafeHealth), isFalse);
    expect(isSafeInboxItem(unsafePiiText), isFalse);

    // 2. Remote config min-build and maintenance compatibility gate.
    final cfg = AppRemoteConfig.fromJson({
      'api_version': 'v1',
      'protocol_version': 1,
      'min_supported_build': 10,
      'max_batch_size': 50,
      'max_pull_size': 200,
      'sync_enabled': true,
      'group_enabled': true,
      'maintenance_mode': false,
    });
    expect(
      evaluateBuildCompatibility(10, cfg),
      BuildCompatibilityStatus.supported,
    );
    expect(shouldPauseSyncForConfig(10, cfg), isFalse);
    expect(
      evaluateBuildCompatibility(9, cfg),
      BuildCompatibilityStatus.updateRequired,
    );
    expect(shouldPauseSyncForConfig(9, cfg), isTrue);

    // 3. Weekly Highlights equal tie celebration & timer-only filter.
    final now = DateTime.utc(2026, 12, 12, 12);
    final group = Group(
      id: 'g-hi',
      name: 'Study',
      inviteCode: 'STDY01',
      members: const [
        GroupMember(id: 'm1', displayName: 'Ayşe', role: GroupRole.owner),
        GroupMember(id: 'm2', displayName: 'Bora', role: GroupRole.member),
      ],
      trackers: const [
        GroupTracker(
          id: 'gt-read',
          groupId: 'g-hi',
          name: 'Okuma',
          metricKey: 'pages',
          metricKind: MetricKind.number,
          dimensionKey: 'pages',
          unit: 'sayfa',
          competitionEnabled: true,
        ),
      ],
      contributions: [
        SharedContribution(
          id: 'c1',
          groupId: 'g-hi',
          groupTrackerId: 'gt-read',
          memberId: 'm1',
          memberName: 'Ayşe',
          entryId: 'e1',
          amount: ExactDecimal.tryParse('50', maxScale: 0)!,
          occurredAtUtc: now.subtract(const Duration(hours: 2)),
          source: EntrySource.timer,
        ),
        SharedContribution(
          id: 'c2',
          groupId: 'g-hi',
          groupTrackerId: 'gt-read',
          memberId: 'm2',
          memberName: 'Bora',
          entryId: 'e2',
          amount: ExactDecimal.tryParse('50', maxScale: 0)!,
          occurredAtUtc: now.subtract(const Duration(hours: 1)),
          source: EntrySource.manual,
        ),
      ],
    );
    final tiedHighlights = computeGroupHighlights(group, now);
    expect(tiedHighlights.single.isTie, isTrue);
    expect(tiedHighlights.single.winnerNames, ['Ayşe', 'Bora']);

    final timerHighlights = computeGroupHighlights(group, now, timerOnly: true);
    expect(timerHighlights.single.isTie, isFalse);
    expect(timerHighlights.single.winnerNames, ['Ayşe']);

    // 4. GroupEvent serialization round-trip.
    final withEvent = group.copyWith(
      events: [
        GroupEvent(
          id: 'ev-1',
          groupId: 'g-hi',
          title: 'Evening Reading',
          startsAtUtc: now.add(const Duration(days: 1)),
          endsAtUtc: now.add(const Duration(days: 1, hours: 1)),
          rsvpMemberIds: const {'m1'},
        ),
      ],
    );
    final decoded = decodeGroupsState(encodeGroupsState([withEvent]));
    expect(decoded.single.events, hasLength(1));
    expect(decoded.single.events.single.title, 'Evening Reading');
    expect(decoded.single.events.single.rsvpMemberIds, {'m1'});
  });

  testWidgets('M9/M10 UI: Onboarding 3-page tour & Notifications inbox', (
    tester,
  ) async {
    final platform = tester.binding.platformDispatcher;
    platform.localesTestValue = const [Locale('tr')];
    addTearDown(platform.clearLocalesTestValue);

    SharedPreferences.setMockInitialValues({});
    final store = TrackingStore(await SharedPreferences.getInstance());
    await store.addTracker('Okuma', 'sayfa');
    await store.addTracker('Koşu', 'm');

    await tester.pumpWidget(
      TallyApp(store: store, clock: () => DateTime(2026, 12, 12, 12)),
    );
    await tester.pumpAndSettle();

    // Reorder trackers via TrackingExtrasController -> Koşu moves above Okuma.
    final container = ProviderScope.containerOf(
      tester.element(find.byTooltip('Bildirim Kutusu')),
    );
    final ordered = container
        .read(trackingExtrasProvider)
        .applyTrackerOrder(container.read(trackingProvider).trackers);
    container
        .read(trackingExtrasProvider.notifier)
        .moveTracker(ordered, ordered.last.id, -1);
    await tester.pumpAndSettle();

    final okumaY = tester.getTopLeft(find.textContaining('Okuma').first).dy;
    final kosuY = tester.getTopLeft(find.textContaining('Koşu').first).dy;
    expect(kosuY < okumaY, isTrue);

    // Open Notifications Inbox via top bar icon.
    await tester.tap(find.byTooltip('Bildirim Kutusu'));
    await tester.pumpAndSettle();
    expect(find.text('Henüz bildirim yok.'), findsOneWidget);
    Navigator.of(tester.element(find.text('Henüz bildirim yok.'))).pop();
    await tester.pumpAndSettle();

    // Go to Profile & Settings -> switch locale to English -> launch 3-page Welcome Tour.
    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Uygulama Dili'), 300);
    await tester.ensureVisible(find.text('English'));
    await tester.pumpAndSettle();

    expect(find.text('Uygulama Dili'), findsOneWidget);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Language'), findsOneWidget);

    await tester.ensureVisible(find.text('Open welcome tour'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open welcome tour'));
    await tester.pumpAndSettle();
    expect(find.text('Page 1 / 3'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Page 2 / 3'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'M10 UI: group events RSVP, timerOnly highlights & blocked unblock flow',
    (tester) async {
      final platform = tester.binding.platformDispatcher;
      platform.localesTestValue = const [Locale('tr')];
      addTearDown(platform.clearLocalesTestValue);

      SharedPreferences.setMockInitialValues({});
      final store = TrackingStore(await SharedPreferences.getInstance());
      final groupStore = LocalGroupRepository();
      addTearDown(groupStore.dispose);
      final group = await groupStore.seedSampleHobbyGroup('tr');

      await tester.pumpWidget(
        TallyApp(
          store: store,
          groupStore: groupStore,
          clock: () => DateTime(2026, 12, 12, 12),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Gruplar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(group.name));
      await tester.pumpAndSettle();

      // 1. Challenges tab -> Create Group Event & toggle RSVP.
      await tester.tap(find.text('Challenge'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Etkinlik oluştur'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Etkinlik oluştur'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Akşam Etüdü');
      await tester.tap(find.text('Oluştur'));
      await tester.pumpAndSettle();
      expect(find.text('Akşam Etüdü'), findsOneWidget);
      expect(find.text('Katılıyorum'), findsOneWidget);

      // Toggle RSVP off -> back to Katıl.
      await tester.tap(find.text('Katılıyorum'));
      await tester.pumpAndSettle();
      expect(find.text('Katıl'), findsWidgets);

      // 2. Leaderboard tab -> timerOnly filter keeps only Kaan's timer entry.
      await tester.tap(find.text('Sıralama'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Okunan Sayfa'));
      await tester.pumpAndSettle();
      expect(find.text('Haftanın Enleri'), findsOneWidget);
      await tester.tap(find.text('Yalnız doğrulanmış zamanlayıcı'));
      await tester.pumpAndSettle();
      expect(find.text('Ayşe · 42 sayfa'), findsNothing);
      expect(find.textContaining('Kaan · 35 sayfa'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  test(
    'M11 contract: events & config SQL migration, pgTAP, and gateways match',
    () {
      final migFile = File(
        '../supabase/migrations/20261212103000_events_highlights_and_config_rpc.sql',
      );
      final resolvedMig = migFile.existsSync()
          ? migFile
          : File(
              'supabase/migrations/20261212103000_events_highlights_and_config_rpc.sql',
            );
      expect(resolvedMig.existsSync(), isTrue);
      final migSql = resolvedMig.readAsStringSync();

      final pgTapFile = File('../supabase/tests/events_and_config_rpc.sql');
      final resolvedPgTap = pgTapFile.existsSync()
          ? pgTapFile
          : File('supabase/tests/events_and_config_rpc.sql');
      expect(resolvedPgTap.existsSync(), isTrue);
      final pgTapSql = resolvedPgTap.readAsStringSync();

      final groupGateway =
          File('lib/data/remote/supabase_group_gateway.dart').existsSync()
          ? File('lib/data/remote/supabase_group_gateway.dart')
                .readAsStringSync()
          : File('app/lib/data/remote/supabase_group_gateway.dart')
                .readAsStringSync();
      final acctGateway =
          File('lib/data/remote/supabase_account_gateway.dart').existsSync()
          ? File('lib/data/remote/supabase_account_gateway.dart')
                .readAsStringSync()
          : File('app/lib/data/remote/supabase_account_gateway.dart')
                .readAsStringSync();

      for (final rpc in [
        'group_create_event_v1',
        'group_set_rsvp_v1',
        'group_cancel_event_v1',
      ]) {
        expect(migSql.contains('tally_api.$rpc'), isTrue);
        expect(pgTapSql.contains('tally_api.$rpc'), isTrue);
        expect(groupGateway.contains("'$rpc'"), isTrue);
      }
      expect(migSql.contains('tally_api.app_config_get_v1'), isTrue);
      expect(pgTapSql.contains('tally_api.app_config_get_v1'), isTrue);
      expect(acctGateway.contains("'app_config_get_v1'"), isTrue);
      expect(migSql.contains('SECURITY DEFINER SET search_path'), isTrue);
    },
  );
}
