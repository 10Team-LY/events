import 'package:material_ui/material_ui.dart';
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
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        // Facebook-style: 0 HTTP on open. Optimistic local badge clear to 0
        context.read<NotificationsProvider>().markSeen();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.hasClients &&
        _scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 250) {
      context.read<NotificationsProvider>().loadMore();
    }
    if (_scrollController.hasClients &&
        _scrollController.position.pixels <= 40) {
      context.read<NotificationsProvider>().resetNewIncoming();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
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
                  if (items.any((n) => !n.isRead))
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

            // 3. Body: Grouped List or Empty State with New Items Pill
            Expanded(
              child: Stack(
                children: [
                  AppPullToRefresh(
                    onRefresh: () => provider.refresh(),
                    child: items.isEmpty
                        ? AppEmptyState(
                            icon: Icons.notifications_none_rounded,
                            title: provider.unreadOnly
                                ? (l10n?.noUnreadNotificationsTitle ??
                                      'All caught up!')
                                : (l10n?.noNotificationsTitle ??
                                      'No notifications yet'),
                            description: provider.unreadOnly
                                ? (l10n?.noUnreadNotificationsDesc ??
                                      'You have read all your notifications.')
                                : (l10n?.noNotificationsDesc ??
                                      'When events, staff assignments, or RSVPs occur, you will see them here.'),
                          )
                        : _buildGroupedList(
                            context,
                            items,
                            provider,
                            l10n,
                            colors,
                            isRtl,
                          ),
                  ),

                  // Floating "New Notifications" Pill
                  if (provider.newIncomingCount > 0)
                    Positioned(
                      top: 10,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () {
                              _scrollController.animateTo(
                                0,
                                duration: const Duration(milliseconds: 350),
                                curve: Curves.easeOutCubic,
                              );
                              provider.resetNewIncoming();
                            },
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: colors.accent,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: colors.accent.withValues(
                                      alpha: 0.35,
                                    ),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.arrow_upward_rounded,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    isRtl
                                        ? 'إشعارات جديدة (${provider.newIncomingCount})'
                                        : 'New notifications (${provider.newIncomingCount})',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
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
      ),
    );
  }

  Widget _buildGroupedList(
    BuildContext context,
    List<NotificationItemModel> items,
    NotificationsProvider provider,
    AppLocalizations? l10n,
    AppColors colors,
    bool isRtl,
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
      } else if (diff.inDays <= 1 ||
          (diff.inHours < 48 && item.createdAt.day == now.day - 1)) {
        yesterdayItems.add(item);
      } else {
        olderItems.add(item);
      }
    }

    return ListView(
      controller: _scrollController,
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

        // Keyset Infinite Scroll Bottom Indicator
        if (provider.isLoadingMore) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: colors.accent,
                ),
              ),
            ),
          ),
        ] else if (provider.isOfflinePaging) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Center(
              child: Text(
                isRtl
                    ? 'اتصل بالإنترنت لتحميل الإشعارات الأقدم'
                    : 'Connect to internet to load older notifications',
                style: TextStyle(color: colors.textSecondary, fontSize: 12),
              ),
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
