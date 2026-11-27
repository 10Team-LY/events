import 'package:material_ui/material_ui.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/features/guests/data/models/guest_model.dart';
import 'package:events/src/features/guests/data/models/table_model.dart';

class SeatingOverviewView extends StatelessWidget {
  final List<TableModel> tables;
  final List<GuestItemModel> guests;
  final ValueChanged<TableModel> onSelectTable;

  const SeatingOverviewView({
    super.key,
    required this.tables,
    required this.guests,
    required this.onSelectTable,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    final totalCapacity = tables.fold<int>(0, (sum, t) => sum + t.capacity);
    final seatedGuests = guests.where((g) => g.tableId != null).toList();
    final totalOccupied = seatedGuests.fold<int>(
      0,
      (sum, g) => sum + g.totalPartySize,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Summary Stats Row
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colors.surfaceSunken,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatCol(
                isRtl ? 'الطاولات' : 'Tables',
                '${tables.length}',
                colors.textPrimary,
              ),
              _buildStatCol(
                isRtl ? 'الموزعون' : 'Seated',
                '$totalOccupied / ${guests.length}',
                colors.accent,
              ),
              _buildStatCol(
                isRtl ? 'المقاعد المتاحة' : 'Available',
                '${(totalCapacity - totalOccupied).clamp(0, totalCapacity)}',
                colors.success,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Grid of Tables
        if (tables.isEmpty) ...[
          Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Text(
                isRtl ? 'لا توجد طاولات للعرض' : 'No tables to display',
                style: TextStyle(color: colors.textSecondary),
              ),
            ),
          ),
        ] else ...[
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: tables.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.1,
            ),
            itemBuilder: (context, idx) {
              final table = tables[idx];
              final seated = guests
                  .where((g) => g.tableId == table.id)
                  .toList();
              final occupied = seated.fold<int>(
                0,
                (sum, g) => sum + g.totalPartySize,
              );
              final isFull = occupied >= table.capacity;
              final isOver = occupied > table.capacity;

              Color statusColor = colors.textSecondary;
              if (isOver) {
                statusColor = colors.warning;
              } else if (isFull) {
                statusColor = colors.success;
              } else if (occupied > 0) {
                statusColor = colors.accent;
              }

              return InkWell(
                onTap: () => onSelectTable(table),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colors.surfaceRaised,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.6),
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        table.shape == 'rect'
                            ? Icons.crop_square_rounded
                            : Icons.circle_outlined,
                        size: 20,
                        color: statusColor,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        table.displayName,
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$occupied / ${table.capacity}',
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildStatCol(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 11)),
      ],
    );
  }
}
