import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../../l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_filter_chip.dart';
import '../../../../core/widgets/app_pull_to_refresh.dart';
import '../../data/models/notification_item_model.dart';
import '../providers/notifications_provider.dart';
import '../widgets/notification_tile.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<NotificationsProvider>().refresh();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final provider = context.watch<NotificationsProvider>();
    final items = provider.notifications;
    final unreadCount = provider.unreadCount;

    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // 1. App Bar Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  const AppBackButton(),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n?.notificationsTitle ?? 'Notifications',
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (unreadCount > 0)
                          Text(
                            l10n?.unreadNotificationsCount(unreadCount) ??
                                '$unreadCount unread',
                            style: TextStyle(
                              color: colors.accent,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (unreadCount > 0)
                    TextButton.icon(
                      onPressed: () => provider.markAllAsRead(),
                      icon: Icon(
                        Icons.done_all_rounded,
                        size: 18,
                        color: colors.accent,
                      ),
                      label: Text(
                        l10n?.markAllReadAction ?? 'Mark all read',
                        style: TextStyle(
                          color: colors.accent,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // 2. Filter Bar (YouTube-Style)
            AppFilterBar(
              children: [
                AppFilterChip(
                  label: l10n?.filterAll ?? 'All',
                  isSelected: !provider.unreadOnly,
                  onTap: () => provider.setFilter(unreadOnly: false),
                ),
                AppFilterChip(
                  label: l10n?.filterUnread ?? 'Unread',
                  count: unreadCount > 0 ? unreadCount : null,
                  isSelected: provider.unreadOnly,
                  onTap: () => provider.setFilter(unreadOnly: true),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // 3. Body: Grouped List or Empty State
            Expanded(
              child: AppPullToRefresh(
                onRefresh: () => provider.refresh(),
                child: items.isEmpty
                    ? AppEmptyState(
                        icon: Icons.notifications_none_rounded,
                        title: provider.unreadOnly
                            ? (l10n?.noUnreadNotificationsTitle ?? 'All caught up!')
                            : (l10n?.noNotificationsTitle ?? 'No notifications yet'),
                        description: provider.unreadOnly
                            ? (l10n?.noUnreadNotificationsDesc ??
                                'You have read all your notifications.')
                            : (l10n?.noNotificationsDesc ??
                                'When events, staff assignments, or RSVPs occur, you will see them here.'),
                      )
                    : _buildGroupedList(context, items, provider, l10n, colors),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGroupedList(
    BuildContext context,
    List<NotificationItemModel> items,
    NotificationsProvider provider,
    AppLocalizations? l10n,
    AppColors colors,
  ) {
    // Partition items by day: Today, Yesterday, Older
    final now = DateTime.now();
    final todayItems = <NotificationItemModel>[];
    final yesterdayItems = <NotificationItemModel>[];
    final olderItems = <NotificationItemModel>[];

    for (final item in items) {
      final diff = now.difference(item.createdAt);
      if (diff.inDays == 0 && item.createdAt.day == now.day) {
        todayItems.add(item);
      } else if (diff.inDays <= 1 || (diff.inHours < 48 && item.createdAt.day == now.day - 1)) {
        yesterdayItems.add(item);
      } else {
        olderItems.add(item);
      }
    }

    return ListView(
      padding: const EdgeInsets.only(top: 4, bottom: 32),
      children: [
        if (todayItems.isNotEmpty) ...[
          _buildGroupHeader(l10n?.dayToday ?? 'Today', colors),
          ...todayItems.map(
            (item) => NotificationTile(
              notification: item,
              onMarkRead: () => provider.markAsRead(item.id),
            ),
          ),
        ],
        if (yesterdayItems.isNotEmpty) ...[
          _buildGroupHeader(l10n?.dayYesterday ?? 'Yesterday', colors),
          ...yesterdayItems.map(
            (item) => NotificationTile(
              notification: item,
              onMarkRead: () => provider.markAsRead(item.id),
            ),
          ),
        ],
        if (olderItems.isNotEmpty) ...[
          _buildGroupHeader(l10n?.dayOlder ?? 'Older', colors),
          ...olderItems.map(
            (item) => NotificationTile(
              notification: item,
              onMarkRead: () => provider.markAsRead(item.id),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildGroupHeader(String label, AppColors colors) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
      child: Text(
        label,
        style: TextStyle(
          color: colors.textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}
