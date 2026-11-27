import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/core/theme/app_typography.dart';
import 'package:events/src/core/widgets/app_button.dart';
import 'package:events/src/core/widgets/app_toast.dart';
import 'package:events/src/features/events/presentation/wizard/providers/event_wizard_provider.dart';
import 'package:events/src/features/guests/data/models/guest_model.dart';
import 'package:events/src/features/guests/data/models/table_model.dart';
import 'package:events/src/features/seating/presentation/seating_board_view.dart';
import 'package:events/src/features/seating/presentation/seating_overview_view.dart';
import 'package:events/src/features/seating/presentation/widgets/auto_seat_dialog.dart';
import 'package:events/src/features/seating/presentation/widgets/table_generator_sheet.dart';

class Step4SeatingView extends StatefulWidget {
  final VoidCallback onSaveDraftAndExit;

  const Step4SeatingView({super.key, required this.onSaveDraftAndExit});

  @override
  State<Step4SeatingView> createState() => _Step4SeatingViewState();
}

class _Step4SeatingViewState extends State<Step4SeatingView> {
  bool _isOverviewMode = false;

  void _handleGenerateTables({
    required int count,
    required int capacity,
    required int startNumber,
    required String shape,
    required String zone,
  }) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final prov = context.read<EventWizardProvider>();
    prov.generateTablesLocal(
      count: count,
      capacity: capacity,
      startNumber: startNumber,
      shape: shape,
      zone: zone,
    );
    AppToast.success(
      context,
      isRtl ? 'تم إنشاء $count طاولة بنجاح' : 'Created $count tables',
    );
  }

  Future<Map<String, dynamic>> _handleAutoSeat({
    required String mode,
    required bool keepGroups,
    required int spareSeats,
    required bool dryRun,
  }) async {
    final prov = context.read<EventWizardProvider>();
    final result = prov.autoSeatGuestsLocal(
      mode: mode,
      keepGroups: keepGroups,
      spareSeats: spareSeats,
    );

    return {
      'assigned_count': result.newlyAssignedCount,
      'unseated_count': result.unseatedCount,
      'unseated_names': result.unseatedGuestNames,
    };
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
      final prov = context.read<EventWizardProvider>();
      for (final g in prov.payload.guests) {
        if (!g.seatLocked) {
          prov.assignGuestToTable(g.clientKey, null);
        }
      }
      AppToast.success(context, isRtl ? 'تم إلغاء التوزيع' : 'Seating cleared');
    }
  }

  void _handleMoveGuest(int guestId, int? tableId) {
    final prov = context.read<EventWizardProvider>();
    final guest = prov.payload.guests
        .where((g) => g.clientKey.hashCode == guestId)
        .firstOrNull;
    if (guest == null) return;

    String? targetTableNumber;
    if (tableId != null) {
      final targetTable = prov.payload.tables
          .where((t) => t.tableNumber.hashCode == tableId)
          .firstOrNull;
      targetTableNumber = targetTable?.tableNumber;
    }

    prov.assignGuestToTable(guest.clientKey, targetTableNumber);
  }

  void _handleToggleLock(int guestId) {
    final prov = context.read<EventWizardProvider>();
    final guest = prov.payload.guests
        .where((g) => g.clientKey.hashCode == guestId)
        .firstOrNull;
    if (guest != null) {
      prov.updateGuest(guest.copyWith(seatLocked: !guest.seatLocked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final prov = context.watch<EventWizardProvider>();

    final draftTables = prov.payload.tables;
    final draftGuests = prov.payload.guests;

    // Convert draft models to UI view models
    final uiTables = draftTables.map((dt) {
      final seatedGuests = draftGuests
          .where((g) => g.tableNumber == dt.tableNumber)
          .toList();
      final totalHeads = seatedGuests.fold<int>(
        0,
        (sum, g) => sum + (1 + g.allowedCompanions),
      );

      return TableModel(
        id: dt.tableNumber.hashCode,
        eventId: 0,
        tableNumber: dt.tableNumber,
        name: dt.name,
        shape: dt.shape,
        zone: dt.zone,
        capacity: dt.capacity,
        seatedCount: totalHeads,
        isFull: totalHeads >= dt.capacity,
        posX: dt.posX,
        posY: dt.posY,
      );
    }).toList();

    final uiGuests = draftGuests.map((dg) {
      final tableObj = dg.tableNumber != null
          ? draftTables
                .where((t) => t.tableNumber == dg.tableNumber)
                .firstOrNull
          : null;

      return GuestItemModel(
        id: dg.clientKey.hashCode,
        eventId: 0,
        tableId: tableObj?.tableNumber.hashCode,
        tableNumber: dg.tableNumber,
        name: dg.snapshotName,
        phone: dg.snapshotPhone,
        allowedCompanions: dg.allowedCompanions,
        confirmedCompanions: dg.confirmedCompanions,
        rsvpStatus: dg.rsvpStatus,
        qrToken: '',
        seatLocked: dg.seatLocked,
        createdAt: DateTime.now(),
      );
    }).toList();

    if (draftGuests.isEmpty) {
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
            const SizedBox(height: 20),
            AppButton(
              label: isRtl
                  ? 'الرجوع للخطوة 3: إضافة ضيوف'
                  : 'Go to Step 3: Add Guests',
              onPressed: () => prov.setStep(2),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => prov.nextStep(),
              child: Text(
                isRtl ? 'تخطي خطوة الجلوس' : 'Skip Seating Step',
                style: TextStyle(
                  color: colors.textSecondary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Action Bar (Generate, Auto-Seat, Clear, Grid/Board view)
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => TableGeneratorSheet.show(
                  context,
                  totalGuests: uiGuests.fold<int>(
                    0,
                    (sum, g) => sum + g.totalPartySize,
                  ),
                  existingTablesCount: uiTables.length,
                  onGenerate:
                      ({
                        required int count,
                        required int capacity,
                        required int startNumber,
                        required String shape,
                        required String zone,
                      }) async {
                        _handleGenerateTables(
                          count: count,
                          capacity: capacity,
                          startNumber: startNumber,
                          shape: shape,
                          zone: zone,
                        );
                      },
                ),
                icon: const Icon(Icons.table_restaurant_outlined, size: 16),
                label: Text(isRtl ? 'توليد طاولات' : 'Generate'),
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
                onPressed: uiTables.isEmpty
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
              onPressed: uiTables.isEmpty ? null : _handleClearSeating,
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
            tables: uiTables,
            guests: uiGuests,
            onSelectTable: (table) {
              setState(() => _isOverviewMode = false);
            },
          )
        else
          SeatingBoardView(
            tables: uiTables,
            guests: uiGuests,
            onMoveGuest: _handleMoveGuest,
            onToggleLock: _handleToggleLock,
          ),

        const SizedBox(height: 24),

        AppButton(
          label: isRtl ? 'المتابعة إلى المراجعة' : 'Continue to Review',
          onPressed: () => prov.nextStep(),
        ),
        const SizedBox(height: 10),
        Center(
          child: TextButton(
            onPressed: () => prov.nextStep(),
            child: Text(
              isRtl ? 'تخطي الآن' : 'Skip for now',
              style: TextStyle(
                color: colors.textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Center(
          child: TextButton(
            onPressed: () async {
              await prov.saveDraftNow();
              widget.onSaveDraftAndExit();
            },
            child: Text(
              isRtl ? 'حفظ كمسودة وخروج' : 'Save draft & exit',
              style: TextStyle(
                color: colors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
