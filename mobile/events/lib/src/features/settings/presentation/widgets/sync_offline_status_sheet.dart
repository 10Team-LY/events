import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:events/l10n/app_localizations.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/live_update/live_update_service.dart';
import '../../../../core/network/connectivity/connectivity_monitor.dart';
import '../../../../core/network/connectivity/connectivity_state.dart';
import '../../../../core/notifications/notification_service.dart';
import '../../../../core/sync/sync_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../notifications/presentation/providers/notifications_provider.dart';

/// Modal bottom sheet displaying detailed Sync and Offline SQLite status.
class SyncOfflineStatusSheet extends StatefulWidget {
  const SyncOfflineStatusSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const SyncOfflineStatusSheet(),
    );
  }

  @override
  State<SyncOfflineStatusSheet> createState() => _SyncOfflineStatusSheetState();
}

class _SyncOfflineStatusSheetState extends State<SyncOfflineStatusSheet> {
  int _pendingOutbox = 0;
  int _cachedRecords = 0;
  DateTime? _lastSyncedAt;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final db = context.read<AppDatabase>();
    try {
      final outbox = await db.getPendingOutboxCount();
      final records = await db.getTotalCachedCount();
      final meta = await db.getSyncMetadata();

      if (mounted) {
        setState(() {
          _pendingOutbox = outbox;
          _cachedRecords = records;
          _lastSyncedAt = meta?.lastSyncAt ?? meta?.lastBootstrapAt;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _formatRelativeTime(DateTime? time, AppLocalizations l10n) {
    if (time == null) return 'Never';
    final diff = DateTime.now().difference(time);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context)!;
    final monitor = context.watch<ConnectivityMonitor?>();
    final syncService = context.watch<SyncService?>();

    final isOnline = monitor?.isOnline ?? false;
    final isSyncing =
        syncService != null && syncService.status == SyncStateStatus.syncing;
    final state = monitor?.state ?? const ConnectivityState.initial();

    Color statusColor;
    String statusTitle;
    IconData statusIcon;

    if (state.isOnline) {
      statusColor = colors.success;
      statusTitle = l10n.connectivityOnline;
      statusIcon = Icons.check_circle_rounded;
    } else if (state.isReconnecting) {
      statusColor = colors.info;
      statusTitle = l10n.connectivityReconnecting;
      statusIcon = Icons.sync_rounded;
    } else {
      statusColor = colors.warning;
      statusTitle = l10n.connectivityOffline;
      statusIcon = Icons.wifi_off_rounded;
    }

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        top: 12,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).padding.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: colors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: colors.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.cloud_sync_rounded,
                  color: colors.accent,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.syncAndOfflineTitle,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: colors.textPrimary,
                      ),
                    ),
                    Text(
                      l10n.syncStatusTitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Status Banner Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: statusColor.withValues(alpha: 0.25)),
            ),
            child: Row(
              children: [
                Icon(statusIcon, color: statusColor, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    statusTitle,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Details Card
          Container(
            decoration: BoxDecoration(
              color: colors.surfaceSunken,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              children: [
                // Last Synced Row
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.history_rounded,
                        size: 20,
                        color: colors.textSecondary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l10n.lastSyncedAt(
                            _formatRelativeTime(_lastSyncedAt, l10n),
                          ),
                          style: TextStyle(
                            fontSize: 14,
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: colors.border),

                // Pending Outbox Row
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _pendingOutbox > 0
                            ? Icons.outbox_rounded
                            : Icons.check_rounded,
                        size: 20,
                        color: _pendingOutbox > 0
                            ? colors.warning
                            : colors.success,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _pendingOutbox > 0
                              ? '$_pendingOutbox ${l10n.pendingOutboxChanges}'
                              : l10n.allChangesSynced,
                          style: TextStyle(
                            fontSize: 14,
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: colors.border),

                // Local Database Storage Row
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.storage_rounded,
                        size: 20,
                        color: colors.textSecondary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l10n.cachedRecords(_cachedRecords),
                          style: TextStyle(
                            fontSize: 14,
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (!kReleaseMode) _buildNotificationDiagnosticsCard(context),
          const SizedBox(height: 20),

          // Action Button: Sync Now
          AppButton(
            label: isSyncing ? l10n.connectivitySyncing : l10n.syncNow,
            icon: Icons.sync_rounded,
            isLoading: isSyncing || _isLoading,
            variant: AppButtonVariant.primary,
            onPressed: (!isOnline || isSyncing)
                ? null
                : () async {
                    if (syncService != null) {
                      await syncService.syncDelta();
                      await _loadStats();
                    }
                  },
          ),
          const SizedBox(height: 10),

          // Close Button
          AppButton(
            label: l10n.cancelBtn,
            variant: AppButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationDiagnosticsCard(BuildContext context) {
    if (kReleaseMode) return const SizedBox.shrink();

    final colors = context.colors;
    final notifService = NotificationService.instance;
    final liveUpdate = LiveUpdateService.instance;
    final notifProvider = context.watch<NotificationsProvider?>();

    final rawToken = notifService.lastRegisteredToken;
    final tokenPreview = (rawToken != null && rawToken.length > 14)
        ? '${rawToken.substring(0, 8)}...${rawToken.substring(rawToken.length - 6)}'
        : (rawToken ?? 'Not registered');

    final regStatus = notifService.lastRegistrationStatusCode != null
        ? 'HTTP ${notifService.lastRegistrationStatusCode} (${_formatRelativeTime(notifService.lastRegistrationTime, AppLocalizations.of(context)!)})'
        : 'Never';

    final lastMsg = notifService.lastMessageReceivedType != null
        ? '${notifService.lastMessageReceivedType} (${_formatRelativeTime(notifService.lastMessageReceivedTime, AppLocalizations.of(context)!)})'
        : 'None received';

    final lastEvent = liveUpdate.lastDispatchedEvent;
    final lastLiveStr = lastEvent != null
        ? '[${lastEvent.scopes.join(', ')}] via ${lastEvent.source}'
        : 'None';

    final unreadCount = notifProvider?.unreadCount ?? 0;

    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceRaised,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.accent.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.bug_report_rounded, size: 16, color: colors.accent),
              const SizedBox(width: 8),
              Text(
                'Notification Diagnostics (Debug)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: colors.accent,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: colors.success.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '1 Device (Active)',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: colors.success,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _buildDiagRow('FCM Token', tokenPreview, colors),
          const SizedBox(height: 4),
          _buildDiagRow('Registration', regStatus, colors),
          const SizedBox(height: 4),
          _buildDiagRow('Last Push Msg', lastMsg, colors),
          const SizedBox(height: 4),
          _buildDiagRow('Last LiveUpdate', lastLiveStr, colors),
          const SizedBox(height: 4),
          _buildDiagRow('Drift Inbox Unread', '$unreadCount unread', colors),
        ],
      ),
    );
  }

  Widget _buildDiagRow(String label, String value, AppColors colors) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: TextStyle(fontSize: 11, color: colors.textSecondary),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: colors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
