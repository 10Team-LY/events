import 'package:material_ui/material_ui.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/features/guests/data/models/guest_model.dart';

class GuestDragChip extends StatelessWidget {
  final GuestItemModel guest;
  final ValueChanged<int> onToggleLock;
  final ValueChanged<GuestItemModel> onMoveToTable;

  const GuestDragChip({
    super.key,
    required this.guest,
    required this.onToggleLock,
    required this.onMoveToTable,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final isLocked = guest.seatLocked;

    final chipContent = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isLocked ? colors.surfaceSunken : colors.surfaceRaised,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isLocked
              ? colors.accent.withValues(alpha: 0.6)
              : colors.border,
          width: isLocked ? 1.5 : 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 10,
            backgroundColor: colors.accent.withValues(alpha: 0.2),
            child: Text(
              guest.initials,
              style: TextStyle(
                color: colors.accent,
                fontSize: 9,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 100),
            child: Text(
              guest.name,
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (guest.allowedCompanions > 0 || guest.confirmedCompanions > 0) ...[
            const SizedBox(width: 4),
            Text(
              '+${guest.isAccepted ? guest.confirmedCompanions : guest.allowedCompanions}',
              style: TextStyle(
                color: colors.textSecondary,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
          const SizedBox(width: 4),
          InkWell(
            onTap: () => onToggleLock(guest.id),
            child: Padding(
              padding: const EdgeInsets.all(2.0),
              child: Icon(
                isLocked ? Icons.lock_rounded : Icons.lock_open_rounded,
                size: 13,
                color: isLocked
                    ? colors.accent
                    : colors.textSecondary.withValues(alpha: 0.5),
              ),
            ),
          ),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, size: 14, color: colors.textSecondary),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            tooltip: 'Actions',
            color: colors.surfaceRaised,
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'move',
                child: Row(
                  children: [
                    Icon(
                      Icons.drive_file_move_outlined,
                      size: 16,
                      color: colors.textPrimary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isRtl ? 'نقل إلى طاولة...' : 'Move to table...',
                      style: TextStyle(color: colors.textPrimary, fontSize: 13),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'toggle_lock',
                child: Row(
                  children: [
                    Icon(
                      isLocked ? Icons.lock_open_rounded : Icons.lock_rounded,
                      size: 16,
                      color: colors.textPrimary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isLocked
                          ? (isRtl ? 'إلغاء تثبيت المقعد' : 'Unlock seat')
                          : (isRtl ? 'تثبيت المقعد' : 'Lock seat'),
                      style: TextStyle(color: colors.textPrimary, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
            onSelected: (val) {
              if (val == 'move') {
                onMoveToTable(guest);
              } else if (val == 'toggle_lock') {
                onToggleLock(guest.id);
              }
            },
          ),
        ],
      ),
    );

    return LongPressDraggable<int>(
      data: guest.id,
      feedback: Material(
        color: Colors.transparent,
        child: Opacity(
          opacity: 0.85,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: colors.accent,
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Text(
              guest.name,
              style: TextStyle(
                color: colors.textOnAccent,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.3, child: chipContent),
      child: chipContent,
    );
  }
}
