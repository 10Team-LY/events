import 'package:material_ui/material_ui.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/core/theme/app_typography.dart';
import 'package:events/src/features/guests/data/models/guest_model.dart';
import 'package:events/src/features/guests/data/models/table_model.dart';
import 'package:events/src/features/seating/presentation/widgets/guest_drag_chip.dart';

class TableCard extends StatelessWidget {
  final TableModel table;
  final List<GuestItemModel> seatedGuests;
  final void Function(int guestId, int tableId) onGuestDropped;
  final ValueChanged<int> onToggleLock;
  final ValueChanged<GuestItemModel> onMoveToTable;

  const TableCard({
    super.key,
    required this.table,
    required this.seatedGuests,
    required this.onGuestDropped,
    required this.onToggleLock,
    required this.onMoveToTable,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final totalOccupied = seatedGuests.fold<int>(
      0,
      (sum, g) => sum + g.totalPartySize,
    );
    final isFull = totalOccupied >= table.capacity;
    final isOver = totalOccupied > table.capacity;

    Color occupancyColor = colors.textSecondary;
    if (isOver) {
      occupancyColor = colors.warning;
    } else if (isFull) {
      occupancyColor = colors.success;
    } else if (totalOccupied > 0) {
      occupancyColor = colors.accent;
    }

    return RepaintBoundary(
      child: DragTarget<int>(
        onWillAcceptWithDetails: (details) => true,
        onAcceptWithDetails: (details) =>
            onGuestDropped(details.data, table.id),
        builder: (context, candidateData, rejectedData) {
          final isHovered = candidateData.isNotEmpty;

          return Container(
            width: 260,
            margin: const EdgeInsets.only(right: 14),
            decoration: BoxDecoration(
              color: isHovered
                  ? colors.accent.withValues(alpha: 0.1)
                  : colors.surfaceRaised,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isHovered
                    ? colors.accent
                    : (isOver
                          ? colors.warning.withValues(alpha: 0.8)
                          : colors.border),
                width: isHovered || isOver ? 1.5 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(
                        table.shape == 'rect'
                            ? Icons.crop_square_rounded
                            : Icons.circle_outlined,
                        size: 18,
                        color: colors.textSecondary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              table.displayName,
                              style: AppTypography.bodyMd.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (table.zone.isNotEmpty)
                              Text(
                                table.zone,
                                style: TextStyle(
                                  color: colors.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                          ],
                        ),
                      ),
                      // Occupancy Badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: occupancyColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '$totalOccupied/${table.capacity}',
                          style: TextStyle(
                            color: occupancyColor,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Occupancy progress bar
                LinearProgressIndicator(
                  value: table.capacity > 0
                      ? (totalOccupied / table.capacity).clamp(0.0, 1.0)
                      : 0.0,
                  backgroundColor: colors.border.withValues(alpha: 0.4),
                  valueColor: AlwaysStoppedAnimation(occupancyColor),
                  minHeight: 3,
                ),

                // Seated Guests List
                Expanded(
                  child: seatedGuests.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              isRtl
                                  ? 'اسحب الضيوف هنا للتسكين'
                                  : 'Drop guests here to seat',
                              style: TextStyle(
                                color: colors.textSecondary.withValues(
                                  alpha: 0.6,
                                ),
                                fontSize: 12,
                                fontStyle: FontStyle.italic,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(10),
                          itemCount: seatedGuests.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 6),
                          itemBuilder: (context, idx) {
                            final guest = seatedGuests[idx];
                            return GuestDragChip(
                              key: ValueKey(guest.id),
                              guest: guest,
                              onToggleLock: onToggleLock,
                              onMoveToTable: onMoveToTable,
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
