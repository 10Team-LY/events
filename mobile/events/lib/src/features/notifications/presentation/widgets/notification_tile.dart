import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../../../l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/notification_item_model.dart';

class NotificationTile extends StatelessWidget {
  final NotificationItemModel notification;
  final VoidCallback? onMarkRead;

  const NotificationTile({
    super.key,
    required this.notification,
    this.onMarkRead,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;

    final typeInfo = _resolveTypeInfo(notification.type, colors);
    final title = _renderTitle(notification, l10n);
    final body = _renderBody(notification, l10n);
    final timeStr = _formatRelativeTime(notification.createdAt, l10n);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: notification.isRead ? colors.surface : colors.surfaceRaised,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: notification.isRead
              ? colors.border
              : colors.accent.withValues(alpha: 0.35),
          width: notification.isRead ? 1.0 : 1.5,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            if (!notification.isRead) {
              onMarkRead?.call();
            }
            if (notification.eventId != null) {
              context.push('/events/${notification.eventId}');
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Icon Container
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: typeInfo.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    typeInfo.icon,
                    size: 22,
                    color: typeInfo.color,
                  ),
                ),
                const SizedBox(width: 12),

                // 2. Title & Body
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              style: TextStyle(
                                color: colors.textPrimary,
                                fontSize: 14,
                                fontWeight: notification.isRead
                                    ? FontWeight.w500
                                    : FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            timeStr,
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        body,
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 12,
                          height: 1.35,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),

                // 3. Unread Indicator Dot
                if (!notification.isRead) ...[
                  const SizedBox(width: 8),
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(top: 4),
                    decoration: BoxDecoration(
                      color: colors.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  _TypeInfo _resolveTypeInfo(String type, AppColors colors) {
    switch (type) {
      case 'staff_assigned':
        return _TypeInfo(
          icon: Icons.assignment_ind_rounded,
          color: colors.accent,
        );
      case 'event_updated':
        return _TypeInfo(
          icon: Icons.edit_calendar_rounded,
          color: const Color(0xFF3B82F6),
        );
      case 'event_cancelled':
        return _TypeInfo(
          icon: Icons.event_busy_rounded,
          color: colors.danger,
        );
      case 'rsvp_digest':
        return _TypeInfo(
          icon: Icons.how_to_reg_rounded,
          color: colors.success,
        );
      case 'system_alert':
        return _TypeInfo(
          icon: Icons.campaign_rounded,
          color: const Color(0xFF10B981),
        );
      default:
        return _TypeInfo(
          icon: Icons.notifications_rounded,
          color: colors.accent,
        );
    }
  }

  String _renderTitle(NotificationItemModel item, AppLocalizations? l10n) {
    final customTitle = item.params['custom_title']?.toString() ??
        item.params['title']?.toString();
    if (customTitle != null && customTitle.trim().isNotEmpty) {
      return customTitle.trim();
    }
    switch (item.type) {
      case 'staff_assigned':
        return l10n?.notificationStaffAssignedTitle ?? 'New Event Assignment';
      case 'event_updated':
        return l10n?.notificationEventUpdatedTitle ?? 'Event Details Updated';
      case 'event_cancelled':
        return l10n?.notificationEventCancelledTitle ?? 'Event Cancelled';
      case 'rsvp_digest':
        return l10n?.notificationRsvpDigestTitle ?? 'RSVP Activity Digest';
      case 'system_alert':
        return l10n?.prefSystemTitle ?? 'Platform System Alert';
      default:
        return l10n?.notificationsTitle ?? 'Notification';
    }
  }

  String _renderBody(NotificationItemModel item, AppLocalizations? l10n) {
    final customBody = item.params['custom_body']?.toString() ??
        item.params['body']?.toString() ??
        item.params['message']?.toString();
    final eventTitle = item.params['event_title']?.toString() ?? '';

    switch (item.type) {
      case 'staff_assigned':
        return customBody ??
            (l10n?.notificationStaffAssignedBody(eventTitle) ??
                'You have been assigned to event: $eventTitle');
      case 'event_updated':
        return customBody ??
            (l10n?.notificationEventUpdatedBody(eventTitle) ??
                'Date, time, or venue updated for: $eventTitle');
      case 'event_cancelled':
        final reason = item.params['reason']?.toString();
        if (reason != null && reason.isNotEmpty) {
          return l10n?.notificationEventCancelledWithReason(eventTitle, reason) ??
              'Event $eventTitle was cancelled: $reason';
        }
        return customBody ??
            (l10n?.notificationEventCancelledBody(eventTitle) ??
                'Event $eventTitle has been cancelled');
      case 'rsvp_digest':
        final conf = item.params['confirmed_count'] ?? 0;
        final dec = item.params['declined_count'] ?? 0;
        return l10n?.notificationRsvpDigestBody(eventTitle, conf, dec) ??
            '$conf confirmed, $dec declined for $eventTitle';
      case 'system_alert':
        return customBody ?? (eventTitle.isNotEmpty ? eventTitle : 'Platform announcement');
      default:
        return customBody ?? eventTitle;
    }
  }

  String _formatRelativeTime(DateTime dt, AppLocalizations? l10n) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) {
      return l10n?.timeJustNow ?? 'Just now';
    }
    if (diff.inMinutes < 60) {
      return l10n?.timeMinutesAgo(diff.inMinutes) ?? '${diff.inMinutes}m ago';
    }
    if (diff.inHours < 24) {
      return l10n?.timeHoursAgo(diff.inHours) ?? '${diff.inHours}h ago';
    }
    if (diff.inDays == 1) {
      return l10n?.timeYesterday ?? 'Yesterday';
    }
    return '${dt.day}/${dt.month}';
  }
}

class _TypeInfo {
  final IconData icon;
  final Color color;

  const _TypeInfo({required this.icon, required this.color});
}
