enum NotificationCategory {
  groupActivity,
  gentleNudge,
  challenge,
  goalMilestone,
  system,
}

class AppNotificationItem {
  AppNotificationItem({
    required this.id,
    required this.category,
    required this.title,
    required this.body,
    required DateTime createdAtUtc,
    this.read = false,
    this.groupId,
    this.isSensitive = false,
  }) : createdAtUtc = createdAtUtc.toUtc();

  final String id;
  final NotificationCategory category;
  final String title;
  final String body;
  final DateTime createdAtUtc;
  final bool read;
  final String? groupId;
  final bool isSensitive;

  AppNotificationItem copyWith({bool? read}) => AppNotificationItem(
    id: id,
    category: category,
    title: title,
    body: body,
    createdAtUtc: createdAtUtc,
    read: read ?? this.read,
    groupId: groupId,
    isSensitive: isSensitive,
  );
}

final _unsafeNotificationTerms = RegExp(
  r'\b(kcal|kg|lb|kilo|weight|uyku|sleep)\b|@',
  caseSensitive: false,
);

/// Rejects sensitive contexts or strings containing raw health/PII tokens.
bool isSafeInboxItem(AppNotificationItem item) {
  if (item.isSensitive) return false;
  final combined = '${item.title} ${item.body}'.trim();
  if (combined.isEmpty) return false;
  return !_unsafeNotificationTerms.hasMatch(combined);
}

List<AppNotificationItem> filterInboxItems(
  List<AppNotificationItem> items,
  NotificationCategory? category,
) {
  if (category == null) return List.unmodifiable(items);
  return List.unmodifiable([
    for (final item in items)
      if (item.category == category) item,
  ]);
}

int unreadInboxCount(List<AppNotificationItem> items) =>
    items.where((item) => !item.read).length;
