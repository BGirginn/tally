import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/components/tally_components.dart';
import '../../core/design/tally_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import 'notification_controller.dart';

/// Recipient-scoped, sanitized notifications inbox (Screen #17).
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  NotificationCategory? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final t = context.tallyTokens;
    final items = ref.watch(notificationInboxProvider);
    final controller = ref.read(notificationInboxProvider.notifier);
    final filtered = filterInboxItems(items, _selectedCategory);
    final unread = unreadInboxCount(items);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(
        title: Text(
          strings.notificationsInboxTitle,
          style: TallyTypography.sectionTitle(t),
        ),
        actions: [
          if (unread > 0)
            Padding(
              padding: const EdgeInsets.only(right: TallySpacing.xs),
              child: TallyChip(
                compact: true,
                selected: true,
                label: strings.notificationsMarkAllRead,
                onTap: controller.markAllRead,
              ),
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: TallySpacing.contentMaxWidth,
          ),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              TallySpacing.screenH,
              TallySpacing.sm,
              TallySpacing.screenH,
              TallySpacing.xl,
            ),
            children: [
              Wrap(
                spacing: TallySpacing.xs,
                runSpacing: TallySpacing.xs,
                children: [
                  TallyChip(
                    selected: _selectedCategory == null,
                    label: strings.notifCategoryAll,
                    onTap: () => setState(() => _selectedCategory = null),
                  ),
                  TallyChip(
                    selected:
                        _selectedCategory == NotificationCategory.groupActivity,
                    label: strings.notifCategoryGroup,
                    onTap: () => setState(
                      () => _selectedCategory =
                          NotificationCategory.groupActivity,
                    ),
                  ),
                  TallyChip(
                    selected:
                        _selectedCategory == NotificationCategory.challenge,
                    label: strings.notifCategoryChallenge,
                    onTap: () => setState(
                      () => _selectedCategory = NotificationCategory.challenge,
                    ),
                  ),
                  TallyChip(
                    selected: _selectedCategory == NotificationCategory.system,
                    label: strings.notifCategorySystem,
                    onTap: () => setState(
                      () => _selectedCategory = NotificationCategory.system,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: TallySpacing.cardGap),
              if (filtered.isEmpty)
                AppCard(
                  child: Text(
                    strings.notificationsInboxEmpty,
                    style: TallyTypography.body(t, color: t.textSecondary),
                  ),
                )
              else
                for (final item in filtered) ...[
                  AppCard(
                    highlighted: !item.read,
                    onTap: () => controller.markRead(item.id),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          item.read
                              ? Icons.notifications_none_rounded
                              : Icons.notifications_active_outlined,
                          color: item.read ? t.textSecondary : t.accent,
                        ),
                        const SizedBox(width: TallySpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TallyTypography.cardTitle(t),
                              ),
                              const SizedBox(height: TallySpacing.xxs),
                              Text(
                                item.body,
                                maxLines: 4,
                                overflow: TextOverflow.ellipsis,
                                style: TallyTypography.body(
                                  t,
                                  color: t.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!item.read) ...[
                          const SizedBox(width: TallySpacing.xs),
                          TallyChip(
                            compact: true,
                            selected: true,
                            label: strings.notifUnreadLabel,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: TallySpacing.cardGap),
                ],
            ],
          ),
        ),
      ),
    );
  }
}
