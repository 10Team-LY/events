import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:events/src/core/network/api_error_parser.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/core/theme/app_typography.dart';
import 'package:events/src/core/widgets/app_button.dart';
import 'package:events/src/core/widgets/app_toast.dart';
import 'package:events/src/features/events/data/repositories/events_repository.dart';
import 'package:events/src/features/guests/data/models/guest_model.dart';
import 'package:events/src/features/guests/data/models/table_model.dart';
import 'package:events/src/features/seating/presentation/seating_board_view.dart';
import 'package:events/src/features/seating/presentation/seating_overview_view.dart';
import 'package:events/src/features/seating/presentation/widgets/auto_seat_dialog.dart';
import 'package:events/src/features/seating/presentation/widgets/table_generator_sheet.dart';

/// Live seating management tab for an existing event in [EventDetailsScreen].
class EventSeatingTab extends StatefulWidget {
  final int eventId;
  final VoidCallback? onGoBackToGuests;

  const EventSeatingTab({
    super.key,
    required this.eventId,
    this.onGoBackToGuests,
  });

  @override
  State<EventSeatingTab> createState() => _EventSeatingTabState();
}

class _EventSeatingTabState extends State<EventSeatingTab> {
  bool _isLoading = true;
  List<TableModel> _tables = [];
  List<GuestItemModel> _guests = [];
  bool _isOverviewMode = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final repo = context.read<EventsRepository>();
      final tables = await repo.fetchTables(widget.eventId);
      final guestsResult = await repo.fetchGuests(
        eventId: widget.eventId,
        pageSize: 200,
      );

      if (!mounted) return;

      setState(() {
        _tables = tables;
        _guests = guestsResult.guests;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        AppToast.error(context, ApiErrorParser.parse(e));
      }
    }
  }

  Future<void> _handleGenerateTables({
    required int count,
    required int capacity,
    required int startNumber,
    required String shape,
    required String zone,
  }) async {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final repo = context.read<EventsRepository>();
    await repo.generateTables(
      widget.eventId,
      count: count,
      capacity: capacity,
      startNumber: startNumber,
      shape: shape,
      zone: zone,
    );
    if (mounted) {
      AppToast.success(
        context,
        isRtl ? 'تم إنشاء $count طاولة بنجاح' : 'Created $count tables',
      );
    }
    await _loadData();
  }

  Future<Map<String, dynamic>> _handleAutoSeat({
    required String mode,
    required bool keepGroups,
    required int spareSeats,
    required bool dryRun,
  }) async {
    final repo = context.read<EventsRepository>();
    final result = await repo.autoSeatGuests(
      widget.eventId,
      mode: mode,
      keepGroups: keepGroups,
      spareSeats: spareSeats,
      dryRun: dryRun,
    );
    if (!dryRun) {
      await _loadData();
    }
    return result;
  }

  Future<void> _handleClearSeating() async {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isRtl ? 'إلغاء توزيع الجلوس؟' : 'Clear Seating?'),
        content: Text(
          isRtl
              ? 'سيتم إلغاء توزيع جميع الضيوف غير المثبتين. ستبقى الطاولات كما هي.'
              : 'All guests will be unseated except for locked seats. Tables will be preserved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(isRtl ? 'إلغاء' : 'Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(isRtl ? 'إلغاء الكل' : 'Clear All'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final repo = context.read<EventsRepository>();
      await repo.clearSeating(widget.eventId);
      if (mounted) {
        AppToast.success(
          context,
          isRtl ? 'تم إلغاء التوزيع' : 'Seating cleared',
        );
      }
      await _loadData();
    }
  }

  Future<void> _handleMoveGuest(int guestId, int? tableId) async {
    try {
      final repo = context.read<EventsRepository>();
      await repo.moveGuests([guestId], tableId);
      await _loadData();
    } catch (e) {
      if (mounted) {
        AppToast.error(context, ApiErrorParser.parse(e));
      }
    }
  }

  Future<void> _handleToggleLock(int guestId) async {
    try {
      final repo = context.read<EventsRepository>();
      final isLocked = await repo.toggleGuestLock(guestId);
      if (!mounted) return;
      setState(() {
        final idx = _guests.indexWhere((g) => g.id == guestId);
        if (idx != -1) {
          _guests[idx] = _guests[idx].copyWith(seatLocked: isLocked);
        }
      });
    } catch (e) {
      if (mounted) {
        AppToast.error(context, ApiErrorParser.parse(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_guests.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
        decoration: BoxDecoration(
          color: colors.surfaceRaised,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.border),
        ),
        child: Column(
          children: [
            Icon(Icons.people_outline, size: 48, color: colors.textSecondary),
            const SizedBox(height: 12),
            Text(
              isRtl ? 'لم تتم إضافة ضيوف بعد' : 'No guests added yet',
              style: AppTypography.headlineSm.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isRtl
                  ? 'أضف ضيوفاً أولاً لتوليد الطاولات وتنظيم مخطط الجلوس.'
                  : 'Add guests first to generate tables and organize seating arrangements.',
              style: TextStyle(color: colors.textSecondary, fontSize: 13),
              textAlign: TextAlign.center,
            ),
            if (widget.onGoBackToGuests != null) ...[
              const SizedBox(height: 20),
              AppButton(
                label: isRtl ? 'الذهاب إلى قائمة الضيوف' : 'Go to Guests',
                onPressed: widget.onGoBackToGuests,
              ),
            ],
          ],
        ),
      );
    }

    final totalGuests = _guests.fold<int>(
      0,
      (sum, g) => sum + g.totalPartySize,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => TableGeneratorSheet.show(
                  context,
                  totalGuests: totalGuests,
                  existingTablesCount: _tables.length,
                  onGenerate: _handleGenerateTables,
                ),
                icon: const Icon(Icons.add, size: 16),
                label: Text(isRtl ? 'الطاولات' : 'Tables'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: colors.textPrimary,
                  side: BorderSide(color: colors.border),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _tables.isEmpty
                    ? null
                    : () => AutoSeatDialog.show(
                        context,
                        onRunAutoSeat: _handleAutoSeat,
                      ),
                icon: const Icon(Icons.auto_awesome, size: 16),
                label: Text(isRtl ? 'توزيع تلقائي' : 'Auto-Seat'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: colors.accent,
                  side: BorderSide(color: colors.accent.withValues(alpha: 0.5)),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: _tables.isEmpty ? null : _handleClearSeating,
              icon: const Icon(Icons.cleaning_services_outlined, size: 18),
              tooltip: isRtl ? 'إلغاء التوزيع' : 'Clear Seating',
              color: colors.textSecondary,
            ),
            IconButton(
              onPressed: () =>
                  setState(() => _isOverviewMode = !_isOverviewMode),
              icon: Icon(
                _isOverviewMode
                    ? Icons.view_column_outlined
                    : Icons.grid_view_outlined,
                size: 20,
              ),
              tooltip: _isOverviewMode
                  ? (isRtl ? 'عرض المخطط' : 'Board View')
                  : (isRtl ? 'عرض الشبكة' : 'Overview Grid'),
              color: colors.accent,
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (_isOverviewMode)
          SeatingOverviewView(
            tables: _tables,
            guests: _guests,
            onSelectTable: (_) {
              setState(() => _isOverviewMode = false);
            },
          )
        else
          SeatingBoardView(
            tables: _tables,
            guests: _guests,
            onMoveGuest: _handleMoveGuest,
            onToggleLock: _handleToggleLock,
          ),
      ],
    );
  }
}
