import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../data/models/attention_item_model.dart';

class NeedsAttentionDialog extends StatelessWidget {
  final List<AttentionItemModel> items;

  const NeedsAttentionDialog({super.key, required this.items});

  static Future<void> show(
    BuildContext context,
    List<AttentionItemModel> items,
  ) {
    return showDialog(
      context: context,
      builder: (ctx) => NeedsAttentionDialog(items: items),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF242526) : Colors.white;
    final textPrimary = isDark
        ? const Color(0xFFE4E6EB)
        : const Color(0xFF050505);
    final textSecondary = isDark
        ? const Color(0xFFB0B3B8)
        : const Color(0xFF65676B);
    final borderCol = isDark
        ? const Color(0xFF3E4042)
        : const Color(0xFFE4E6EB);

    return Dialog(
      backgroundColor: cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: Color(0xFFE67E22),
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Needs Attention',
                      style: TextStyle(
                        color: textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: Icon(Icons.close_rounded, color: textSecondary),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Divider(color: borderCol, height: 1),
            const SizedBox(height: 12),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Column(
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        color: Color(0xFF2ECC71),
                        size: 48,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'All caught up!',
                        style: TextStyle(
                          color: textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'No critical issues or pending alerts for this event.',
                        style: TextStyle(color: textSecondary, fontSize: 12),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 340),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: items.length,
                  separatorBuilder: (_, _) =>
                      Divider(color: borderCol, height: 16),
                  itemBuilder: (ctx, index) {
                    final item = items[index];
                    return _buildAttentionRow(
                      context,
                      item,
                      isDark,
                      textPrimary,
                      textSecondary,
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAttentionRow(
    BuildContext context,
    AttentionItemModel item,
    bool isDark,
    Color textPrimary,
    Color textSecondary,
  ) {
    IconData icon;
    Color iconColor;
    String actionLabel;

    switch (item.type) {
      case 'staff_declined':
        icon = Icons.person_off_rounded;
        iconColor = const Color(0xFFE74C3C);
        actionLabel = 'Staff Tab';
        break;
      case 'gate_no_staff':
        icon = Icons.door_sliding_outlined;
        iconColor = const Color(0xFFF39C12);
        actionLabel = 'Assign Staff';
        break;
      case 'failed_whatsapp':
        icon = Icons.error_outline_rounded;
        iconColor = const Color(0xFFE74C3C);
        actionLabel = 'Retry Send';
        break;
      case 'unanswered_rsvp':
        icon = Icons.mark_email_unread_rounded;
        iconColor = const Color(0xFFF39C12);
        actionLabel = 'Send Reminder';
        break;
      case 'no_table':
        icon = Icons.table_bar_rounded;
        iconColor = const Color(0xFF8B6BF7);
        actionLabel = 'Assign Table';
        break;
      case 'overdue_task':
      default:
        icon = Icons.assignment_late_rounded;
        iconColor = const Color(0xFFE67E22);
        actionLabel = 'View Task';
        break;
    }

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: iconColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${item.count}',
                      style: TextStyle(
                        color: iconColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      item.description,
                      style: TextStyle(
                        color: textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        TextButton(
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            backgroundColor: isDark
                ? const Color(0xFF3A3B3C)
                : const Color(0xFFF0F2F5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          onPressed: () {
            Navigator.pop(context);
            if ((item.type == 'staff_declined' ||
                    item.type == 'gate_no_staff') &&
                item.eventId != null) {
              context.push('/events/${item.eventId}?tab=staff');
            } else {
              AppToast.info(context, 'Action "$actionLabel" dispatched');
            }
          },
          child: Text(
            actionLabel,
            style: TextStyle(
              color: textPrimary,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
