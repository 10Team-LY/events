import 'package:material_ui/material_ui.dart';
import '../../../../core/widgets/elevated_card.dart';
import '../../../../core/theme/app_colors.dart';
import 'package:events/l10n/app_localizations.dart';
import '../../data/models/guest_model.dart';

class GuestListItem extends StatelessWidget {
  final GuestItemModel guest;
  final bool isSelected;
  final bool isSelectionMode;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onCall;
  final VoidCallback? onWhatsApp;
  final VoidCallback? onWhatsAppCall;

  const GuestListItem({
    super.key,
    required this.guest,
    this.isSelected = false,
    this.isSelectionMode = false,
    this.onTap,
    this.onLongPress,
    this.onCall,
    this.onWhatsApp,
    this.onWhatsAppCall,
  });

  Color _getStatusColor() {
    if (guest.isAccepted) return const Color(0xFF10B981);
    if (guest.isDeclined) return const Color(0xFFEF4444);
    return const Color(0xFF94A3B8);
  }

  Widget _buildInviteStatusIcon(Color secondaryColor) {
    switch (guest.whatsappStatus) {
      case 'read':
        return const Icon(
          Icons.done_all_rounded,
          size: 14,
          color: Color(0xFF3B82F6),
        );
      case 'delivered':
        return const Icon(
          Icons.done_all_rounded,
          size: 14,
          color: Color(0xFF10B981),
        );
      case 'sent':
        return Icon(Icons.done_rounded, size: 14, color: secondaryColor);
      case 'failed':
        return const Icon(
          Icons.error_outline_rounded,
          size: 14,
          color: Color(0xFFEF4444),
        );
      default:
        return Icon(Icons.schedule_rounded, size: 14, color: secondaryColor);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final cardBg = isDark ? const Color(0xFF242526) : Colors.white;
    final cardBorder = isDark
        ? const Color(0xFF3E4042)
        : const Color(0xFFE4E6EB);
    final textPrimary = isDark
        ? const Color(0xFFE4E6EB)
        : const Color(0xFF050505);
    final textSecondary = isDark
        ? const Color(0xFFB0B3B8)
        : const Color(0xFF65676B);
    final statusColor = _getStatusColor();

    return ElevatedFieldCard(
      backgroundColor: cardBg,
      borderRadius: 14,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? const Color(0xFF8B6BF7) : cardBorder,
              width: isSelected ? 2 : 1,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              // Selection Checkbox or Avatar
              if (isSelectionMode)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 12),
                  child: Checkbox(
                    value: isSelected,
                    onChanged: (_) => onTap?.call(),
                    activeColor: const Color(0xFF8B6BF7),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                )
              else ...[
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: statusColor.withValues(alpha: 0.12),
                        border: Border.all(color: statusColor, width: 2),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        guest.initials,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (guest.isCheckedIn)
                      Positioned(
                        bottom: -2,
                        right: -2,
                        child: Container(
                          width: 16,
                          height: 16,
                          decoration: const BoxDecoration(
                            color: Color(0xFF8B6BF7),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            size: 11,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 12),
              ],

              // Name, Companions, Phone & Status
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            guest.name,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (guest.allowedCompanions > 0) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFF8B6BF7,
                              ).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '+${guest.allowedCompanions}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF8B6BF7),
                              ),
                            ),
                          ),
                        ],
                        if (guest.doNotMessage) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: context.colors.danger.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              l10n.optedOutBadge,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: context.colors.danger,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        _buildInviteStatusIcon(textSecondary),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            guest.phone,
                            style: TextStyle(
                              fontSize: 12,
                              color: textSecondary,
                              letterSpacing: 0.3,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // Table Chip & Quick Actions
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Table pill
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: guest.tableId != null
                          ? (isDark
                                ? const Color(0xFF3A3B3C)
                                : const Color(0xFFF0F2F5))
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: guest.tableId != null
                            ? cardBorder
                            : cardBorder.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.table_restaurant_rounded,
                          size: 12,
                          color: guest.tableId != null
                              ? textPrimary
                              : textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          guest.tableNumber ?? l10n.unassignedTable,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: guest.tableId != null
                                ? FontWeight.w600
                                : FontWeight.normal,
                            color: guest.tableId != null
                                ? textPrimary
                                : textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (!isSelectionMode) ...[
                    const SizedBox(height: 6),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (onWhatsApp != null)
                          Tooltip(
                            message: l10n.whatsAppGuestTooltip,
                            child: InkWell(
                              onTap: onWhatsApp,
                              borderRadius: BorderRadius.circular(16),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(
                                  Icons.chat_bubble_outline_rounded,
                                  size: 18,
                                  color: Color(0xFF25D366),
                                ),
                              ),
                            ),
                          ),
                        if (onWhatsAppCall != null) ...[
                          const SizedBox(width: 4),
                          Tooltip(
                            message: l10n.whatsAppCallGuestTooltip,
                            child: InkWell(
                              onTap: onWhatsAppCall,
                              borderRadius: BorderRadius.circular(16),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(
                                  Icons.phone_in_talk_rounded,
                                  size: 18,
                                  color: Color(0xFF25D366),
                                ),
                              ),
                            ),
                          ),
                        ],
                        if (onCall != null) ...[
                          const SizedBox(width: 4),
                          Tooltip(
                            message: l10n.callGuestTooltip,
                            child: InkWell(
                              onTap: onCall,
                              borderRadius: BorderRadius.circular(16),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(
                                  Icons.call_outlined,
                                  size: 18,
                                  color: Color(0xFF8B6BF7),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
