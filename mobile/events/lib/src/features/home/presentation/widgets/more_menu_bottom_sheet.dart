import 'package:events/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_navigation_constants.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_confirmation_dialog.dart';
import '../../../../routing/app_router.dart';
import '../views/tasks_view.dart';

class MoreMenuBottomSheet extends StatelessWidget {
  const MoreMenuBottomSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const MoreMenuBottomSheet(),
    );
  }

  Color _getItemColor(String id) {
    switch (id) {
      case 'tasks':
        return const Color(0xFF10B981); // Emerald
      case 'venues':
        return const Color(0xFF7C3AED); // Purple
      case 'staff':
        return const Color(0xFF0284C7); // Sky Blue
      case 'profile':
        return const Color(0xFF10B981); // Emerald
      case 'help':
        return const Color(0xFFF59E0B); // Amber
      case 'notifications':
        return const Color(0xFFEF4444); // Red / Coral
      case 'analytics':
        return const Color(0xFF06B6D4); // Cyan
      case 'settings':
      default:
        return const Color(0xFF64748B); // Slate
    }
  }

  String _getItemSubtitle(BuildContext context, String id) {
    final l10n = AppLocalizations.of(context)!;
    switch (id) {
      case 'tasks':
        return Directionality.of(context) == TextDirection.rtl
            ? 'سجل المهام والتكليفات المسندة'
            : 'Assigned tasks and action items';
      case 'venues':
        return l10n.moreMenuVenuesSubtitle;
      case 'staff':
        return l10n.moreMenuStaffSubtitle;
      case 'profile':
        return l10n.moreMenuProfileSubtitle;
      case 'notifications':
        return Directionality.of(context) == TextDirection.rtl
            ? 'سجل التنبيهات والإشعارات الواردة'
            : 'Alerts and incoming notifications';
      case 'help':
        return l10n.moreMenuHelpSubtitle;
      case 'analytics':
        return l10n.moreMenuAnalyticsSubtitle;
      case 'settings':
        return l10n.moreMenuSettingsSubtitle;
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final authProvider = context.watch<AuthProvider>();
    final items = AppNavigationConstants.getPermittedSecondaryItems(
      permissions: authProvider.permissions,
      isOwner: authProvider.isOwner,
      isStaff: authProvider.isStaff,
    );
    final colors = context.colors;

    final sheetBg = colors.surface;
    final cardBg = colors.surfaceRaised;
    final cardBorder = colors.border;
    final textPrimary = colors.textPrimary;
    final textSecondary = colors.textSecondary;
    final dragHandleColor = colors.borderStrong;
    final dividerColor = colors.divider;

    return Container(
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: cardBorder, width: 1.0),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).padding.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              width: 44,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: dragHandleColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // User header card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: cardBorder, width: 1),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: colors.accent,
                    child: Text(
                      authProvider.getLocalizedInitial(context),
                      style: TextStyle(
                        color: colors.textOnAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          authProvider.getLocalizedDisplayName(context),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colors.accentContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            authProvider.getLocalizedRole(context),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: colors.accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Secondary destinations list
            ...items.map((item) {
              final localizedLabel = item.getLocalizedLabel(context);
              final itemColor = _getItemColor(item.id);
              final subtitle = _getItemSubtitle(context, item.id);

              return Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      HapticFeedback.lightImpact();
                      Navigator.of(context).pop();
                      if (item.id == 'tasks') {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const TasksView()),
                        );
                      } else if (item.id == 'settings') {
                        AppRouter.pushSettings(context);
                      } else if (item.id == 'venues') {
                        context.push('/venues');
                      } else if (item.id == 'staff') {
                        context.push('/staff');
                      } else if (item.id == 'profile') {
                        context.push('/profile');
                      } else if (item.id == 'help') {
                        context.push('/help');
                      } else if (item.id == 'analytics') {
                        context.push('/analytics');
                      } else if (item.id == 'notifications') {
                        context.push('/notifications');
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(localizedLabel),
                            duration: const Duration(seconds: 1),
                          ),
                        );
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: cardBorder, width: 1),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: itemColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(item.icon, color: itemColor, size: 22),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  localizedLabel,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: textPrimary,
                                  ),
                                ),
                                if (subtitle.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    subtitle,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: textSecondary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Icon(
                            Directionality.of(context) == TextDirection.rtl
                                ? Icons.chevron_left_rounded
                                : Icons.chevron_right_rounded,
                            color: textSecondary,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),

            Divider(height: 20, color: dividerColor),

            // Logout option
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () async {
                  HapticFeedback.lightImpact();
                  final db = context.read<AppDatabase>();
                  final pendingScans = await db.getPendingScans();
                  if (context.mounted && pendingScans.isNotEmpty) {
                    final isRtl =
                        Directionality.of(context) == TextDirection.rtl;
                    final confirm = await AppConfirmationDialog.show(
                      context,
                      title: isRtl
                          ? 'تنبيه: عمليات مسح معلقة'
                          : 'Warning: Pending Scans',
                      message: isRtl
                          ? 'يوجد ${pendingScans.length} عمليات مسح لم تُرفع بعد. تسجيل الخروج الآن قد يؤدي لفقدان هذه البيانات.'
                          : 'You have ${pendingScans.length} scans waiting to upload. Logging out now may cause data loss.',
                      confirmLabel: isRtl
                          ? 'تسجيل الخروج على أي حال'
                          : 'Logout Anyway',
                      cancelLabel: isRtl ? 'إلغاء' : 'Cancel',
                      isDestructive: true,
                    );
                    if (confirm != true) return;
                  }
                  if (context.mounted) {
                    Navigator.of(context).pop();
                    authProvider.logout();
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: colors.dangerContainer,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: colors.danger.withValues(alpha: 0.25),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: colors.danger.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.logout_rounded,
                          color: colors.danger,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          l10n.logOut,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: colors.danger,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
