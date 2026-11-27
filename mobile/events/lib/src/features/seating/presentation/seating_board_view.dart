import 'package:material_ui/material_ui.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/core/theme/app_typography.dart';
import 'package:events/src/features/guests/data/models/guest_model.dart';
import 'package:events/src/features/guests/data/models/table_model.dart';
import 'package:events/src/features/guests/presentation/widgets/table_picker_sheet.dart';
import 'widgets/guest_drag_chip.dart';
import 'widgets/table_card.dart';

class SeatingBoardView extends StatefulWidget {
  final List<TableModel> tables;
  final List<GuestItemModel> guests;
  final void Function(int guestId, int? tableId) onMoveGuest;
  final ValueChanged<int> onToggleLock;

  const SeatingBoardView({
    super.key,
    required this.tables,
    required this.guests,
    required this.onMoveGuest,
    required this.onToggleLock,
  });

  @override
  State<SeatingBoardView> createState() => _SeatingBoardViewState();
}

class _SeatingBoardViewState extends State<SeatingBoardView> {
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openMovePicker(GuestItemModel guest) async {
    final targetTableId = await TablePickerSheet.show(
      context,
      tables: widget.tables,
      currentTableId: guest.tableId,
      partySize: guest.totalPartySize,
    );
    if (targetTableId != null || targetTableId == 0) {
      widget.onMoveGuest(guest.id, targetTableId == 0 ? null : targetTableId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final unseated = widget.guests.where((g) => g.tableId == null).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Unseated Guests Drawer / Tray
        DragTarget<int>(
          onWillAcceptWithDetails: (details) => true,
          onAcceptWithDetails: (details) =>
              widget.onMoveGuest(details.data, null),
          builder: (context, candidateData, rejectedData) {
            final isHovered = candidateData.isNotEmpty;

            return Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isHovered
                    ? colors.accent.withValues(alpha: 0.1)
                    : colors.surfaceSunken,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isHovered ? colors.accent : colors.border,
                  width: isHovered ? 1.5 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.person_pin_outlined,
                            size: 16,
                            color: colors.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            isRtl
                                ? 'ضيوف غير مسكنين (${unseated.length})'
                                : 'Unseated Guests (${unseated.length})',
                            style: AppTypography.labelMd.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        isRtl
                            ? 'اسحب هنا لإلغاء التسكين'
                            : 'Drag here to unseat',
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  if (unseated.isEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            color: colors.success,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            isRtl
                                ? 'جميع الضيوف تم توزيعهم على الطاولات'
                                : 'All guests are currently assigned to tables',
                            style: TextStyle(
                              color: colors.success,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    SizedBox(
                      height: 38,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: unseated.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, idx) {
                          final guest = unseated[idx];
                          return GuestDragChip(
                            key: ValueKey(guest.id),
                            guest: guest,
                            onToggleLock: widget.onToggleLock,
                            onMoveToTable: _openMovePicker,
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),

        const SizedBox(height: 12),

        // Search Bar
        TextField(
          controller: _searchCtrl,
          style: TextStyle(color: colors.textPrimary, fontSize: 13),
          decoration: InputDecoration(
            hintText: isRtl
                ? 'البحث عن ضيوف أو طاولات...'
                : 'Search guests or tables...',
            hintStyle: TextStyle(color: colors.textSecondary, fontSize: 13),
            prefixIcon: Icon(
              Icons.search,
              size: 18,
              color: colors.textSecondary,
            ),
            filled: true,
            fillColor: colors.surfaceRaised,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            isDense: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: colors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: colors.border),
            ),
          ),
          onChanged: (val) =>
              setState(() => _searchQuery = val.trim().toLowerCase()),
        ),

        const SizedBox(height: 14),

        // Horizontal Tables Board
        if (widget.tables.isEmpty) ...[
          Container(
            padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
            decoration: BoxDecoration(
              color: colors.surfaceRaised,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.table_restaurant_outlined,
                  size: 40,
                  color: colors.textSecondary,
                ),
                const SizedBox(height: 10),
                Text(
                  isRtl
                      ? 'لم يتم إنشاء أي طاولات بعد'
                      : 'No tables generated yet',
                  style: AppTypography.bodyMd.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isRtl
                      ? 'استخدم "توليد الطاولات" لإنشاء الطاولات دفعة واحدة.'
                      : 'Use "Generate Tables" to create seating tables in batch.',
                  style: TextStyle(color: colors.textSecondary, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ] else ...[
          SizedBox(
            height: 260,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: widget.tables.length,
              itemBuilder: (context, idx) {
                final table = widget.tables[idx];
                final seated = widget.guests
                    .where((g) => g.tableId == table.id)
                    .where((g) {
                      if (_searchQuery.isEmpty) return true;
                      return g.name.toLowerCase().contains(_searchQuery) ||
                          table.displayName.toLowerCase().contains(
                            _searchQuery,
                          );
                    })
                    .toList();

                return TableCard(
                  key: ValueKey(table.id),
                  table: table,
                  seatedGuests: seated,
                  onGuestDropped: (guestId, tableId) =>
                      widget.onMoveGuest(guestId, tableId),
                  onToggleLock: widget.onToggleLock,
                  onMoveToTable: _openMovePicker,
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}
