import 'package:material_ui/material_ui.dart';
import 'package:events/l10n/app_localizations.dart';
import '../../data/models/table_model.dart';

class TablePickerSheet extends StatelessWidget {
  final List<TableModel> tables;
  final int? currentTableId;
  final int partySize;

  const TablePickerSheet({
    super.key,
    required this.tables,
    this.currentTableId,
    this.partySize = 1,
  });

  static Future<int?> show(
    BuildContext context, {
    required List<TableModel> tables,
    int? currentTableId,
    int partySize = 1,
  }) {
    return showModalBottomSheet<int?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => TablePickerSheet(
        tables: tables,
        currentTableId: currentTableId,
        partySize: partySize,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final sheetBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final border = isDark ? const Color(0xFF3E4042) : const Color(0xFFE4E6EB);
    final textPrimary = isDark
        ? const Color(0xFFE4E6EB)
        : const Color(0xFF050505);
    final textSecondary = isDark
        ? const Color(0xFFB0B3B8)
        : const Color(0xFF65676B);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.75,
      ),
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 10, bottom: 6),
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Row(
              children: [
                Text(
                  l10n.assignTableAction,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textPrimary,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                  color: textSecondary,
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // List of tables
          Flexible(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shrinkWrap: true,
              children: [
                // Unassigned Option
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: currentTableId == null
                          ? const Color(0xFF8B6BF7)
                          : border,
                    ),
                  ),
                  tileColor: currentTableId == null
                      ? const Color(0xFF8B6BF7).withValues(alpha: 0.1)
                      : null,
                  leading: const Icon(
                    Icons.table_restaurant_outlined,
                    color: Color(0xFF94A3B8),
                  ),
                  title: Text(
                    l10n.unassignedTable,
                    style: TextStyle(
                      fontWeight: currentTableId == null
                          ? FontWeight.bold
                          : FontWeight.normal,
                      color: textPrimary,
                    ),
                  ),
                  trailing: currentTableId == null
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: Color(0xFF8B6BF7),
                        )
                      : null,
                  onTap: () =>
                      Navigator.of(context).pop(-1), // -1 means unassign
                ),
                const SizedBox(height: 8),

                // Existing Tables
                if (tables.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        l10n.tablesTitle,
                        style: TextStyle(color: textSecondary),
                      ),
                    ),
                  )
                else
                  ...tables.map((table) {
                    final isCurrent = currentTableId == table.id;
                    final canFit =
                        isCurrent || (table.availableSeats >= partySize);

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: isCurrent
                                ? const Color(0xFF8B6BF7)
                                : canFit
                                ? border
                                : border.withValues(alpha: 0.4),
                          ),
                        ),
                        tileColor: isCurrent
                            ? const Color(0xFF8B6BF7).withValues(alpha: 0.1)
                            : !canFit
                            ? (isDark
                                  ? Colors.black26
                                  : const Color(0xFFF9FAFB))
                            : null,
                        enabled: canFit,
                        leading: Icon(
                          Icons.table_restaurant_rounded,
                          color: isCurrent
                              ? const Color(0xFF8B6BF7)
                              : canFit
                              ? textPrimary
                              : textSecondary.withValues(alpha: 0.5),
                        ),
                        title: Row(
                          children: [
                            Text(
                              table.tableNumber,
                              style: TextStyle(
                                fontWeight: isCurrent
                                    ? FontWeight.bold
                                    : FontWeight.w600,
                                color: canFit ? textPrimary : textSecondary,
                              ),
                            ),
                            if (table.isFull) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFFEF4444,
                                  ).withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  l10n.tableFullBadge,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFEF4444),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text(
                              '${table.seatedCount} / ${table.capacity} ${l10n.capacityLabel.toLowerCase()}',
                              style: TextStyle(
                                fontSize: 12,
                                color: textSecondary,
                              ),
                            ),
                            if (!canFit && !isCurrent) ...[
                              const SizedBox(height: 2),
                              Text(
                                l10n.tableCapacityExceeded,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFFEF4444),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ],
                        ),
                        trailing: isCurrent
                            ? const Icon(
                                Icons.check_circle_rounded,
                                color: Color(0xFF8B6BF7),
                              )
                            : canFit
                            ? Text(
                                l10n.availableSeatsLabel(table.availableSeats),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: textSecondary,
                                ),
                              )
                            : const Icon(
                                Icons.block_rounded,
                                size: 18,
                                color: Color(0xFFEF4444),
                              ),
                        onTap: canFit
                            ? () => Navigator.of(context).pop(table.id)
                            : null,
                      ),
                    );
                  }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
