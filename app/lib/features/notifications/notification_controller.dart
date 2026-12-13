import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/remote/supabase_account_gateway.dart';
import 'domain/notification_inbox.dart';
import 'domain/notification_models.dart';

export 'domain/notification_inbox.dart';
export 'domain/notification_models.dart';

final notificationPreferencesProvider =
    NotifierProvider<
      NotificationPreferencesController,
      NotificationPreferences
    >(NotificationPreferencesController.new);

class NotificationPreferencesController
    extends Notifier<NotificationPreferences> {
  @override
  NotificationPreferences build() => const NotificationPreferences();

  void setWeeklyDigest(bool enabled) {
    state = state.copyWith(weeklyDigest: enabled);
    _syncPrefs();
  }

  void setGentleNudges(bool enabled) {
    state = state.copyWith(gentleNudges: enabled);
    _syncPrefs();
  }

  void setChallengeUpdates(bool enabled) {
    state = state.copyWith(challengeUpdates: enabled);
    _syncPrefs();
  }

  void _syncPrefs() {
    final gateway = ref.read(accountGatewayProvider);
    if (gateway == null) return;
    unawaited(
      gateway
          .upsertNotificationPreferences(
            weeklyDigest: state.weeklyDigest,
            gentleNudges: state.gentleNudges,
            challengeUpdates: state.challengeUpdates,
            quietStartHour: state.quietStartHour,
            quietEndHour: state.quietEndHour,
          )
          .catchError((Object _) {}),
    );
  }
}

final notificationInboxProvider =
    NotifierProvider<NotificationInboxController, List<AppNotificationItem>>(
      NotificationInboxController.new,
    );

class NotificationInboxController extends Notifier<List<AppNotificationItem>> {
  @override
  List<AppNotificationItem> build() => const [];

  /// Appends only sanitized, non-sensitive notifications to the local inbox.
  bool addItem(AppNotificationItem item) {
    if (!isSafeInboxItem(item)) return false;
    if (state.any((existing) => existing.id == item.id)) return true;
    state = List.unmodifiable([item, ...state]);
    return true;
  }

  void markRead(String id) {
    state = List.unmodifiable([
      for (final item in state)
        if (item.id == id) item.copyWith(read: true) else item,
    ]);
  }

  void markAllRead() {
    state = List.unmodifiable([
      for (final item in state) item.copyWith(read: true),
    ]);
  }

  void clearAll() => state = const [];
}
