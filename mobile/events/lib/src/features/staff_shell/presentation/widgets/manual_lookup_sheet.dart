import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_keyboard_aware_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/elevated_card.dart';
import '../../../home/data/services/check_in_sync_service.dart';
import '../providers/staff_capabilities_provider.dart';

class ManualLookupSheet extends StatefulWidget {
  final int eventId;

  const ManualLookupSheet({super.key, required this.eventId});

  static Future<void> show(BuildContext context, {required int eventId}) {
    return AppKeyboardAwareSheet.show<void>(
      context: context,
      builder: (_) => ManualLookupSheet(eventId: eventId),
    );
  }

  @override
  State<ManualLookupSheet> createState() => _ManualLookupSheetState();
}

class _ManualLookupSheetState extends State<ManualLookupSheet> {
  final _searchCtrl = TextEditingController();
  List<LocalEventGuest> _results = [];
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _loadInitialGuests();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInitialGuests() async {
    final db = context.read<AppDatabase>();
    final guests =
        await (db.select(db.eventGuestsTable)
              ..where((t) => t.eventId.equals(widget.eventId))
              ..limit(30))
            .get();
    if (mounted) {
      setState(() => _results = guests);
    }
  }

  Future<void> _performSearch(String query) async {
    final clean = query.trim().toLowerCase();
    final db = context.read<AppDatabase>();

    setState(() => _isSearching = true);
    if (clean.isEmpty) {
      await _loadInitialGuests();
      if (mounted) setState(() => _isSearching = false);
      return;
    }

    final queryObj = db.select(db.eventGuestsTable)
      ..where((t) => t.eventId.equals(widget.eventId));

    final all = await queryObj.get();
    final filtered = all.where((g) {
      final matchName = g.name.toLowerCase().contains(clean);
      final matchPhone = g.phone.contains(clean);
      final matchTable = g.tableNumber?.toLowerCase().contains(clean) ?? false;
      return matchName || matchPhone || matchTable;
    }).toList();

    if (mounted) {
      setState(() {
        _results = filtered;
        _isSearching = false;
      });
    }
  }

  String _maskPhone(String phone) {
    if (phone.length <= 4) return phone;
    final last4 = phone.substring(phone.length - 4);
    return '•••••••$last4';
  }

  Future<void> _checkInGuest(LocalEventGuest guest) async {
    final syncService = context.read<CheckInSyncService>();
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    final outcome = await syncService.recordTicketScan(
      eventId: widget.eventId,
      qrToken: guest.qrToken,
      companionsCount: guest.allowedCompanions,
      deviceInfo: 'Manual Lookup',
    );

    if (!mounted) return;
    if (outcome.isValid) {
      AppToast.success(
        context,
        isRtl ? 'تم تسجيل حضور ${guest.name}' : 'Checked in ${guest.name}',
      );
      _performSearch(_searchCtrl.text);
    } else {
      AppToast.error(context, outcome.message ?? 'Check-in failed');
    }
  }

  Future<void> _undoCheckIn(LocalEventGuest guest) async {
    final syncService = context.read<CheckInSyncService>();
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    await syncService.undoCheckIn(guestId: guest.id, qrToken: guest.qrToken);
    if (!mounted) return;
    AppToast.info(
      context,
      isRtl
          ? 'تم التراجع عن حضور ${guest.name}'
          : 'Undone check-in for ${guest.name}',
    );
    _performSearch(_searchCtrl.text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final capProvider = context.watch<StaffCapabilitiesProvider>();
    final canViewPhone = capProvider.can('view_phone_numbers', widget.eventId);
    final canCheckIn = capProvider.can('manual_checkin', widget.eventId);

    return AppKeyboardAwareSheet(
      title: isRtl ? 'البحث اليدوي وتسجيل الحضور' : 'Manual Guest Lookup',
      content: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: AppTextField(
              name: 'manual_search',
              controller: _searchCtrl,
              hintText: isRtl
                  ? 'ابحث بالاسم، رقم الهاتف، أو رقم الطاولة...'
                  : 'Search by name, phone, or table...',
              prefixIcon: Icons.search_rounded,
              onChanged: (val) => _performSearch(val ?? ''),
            ),
          ),
          if (_isSearching)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (_results.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Center(
                child: Text(
                  isRtl ? 'لا توجد نتائج مطابقة' : 'No matching guests found',
                  style: TextStyle(color: colors.textSecondary, fontSize: 14),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              itemCount: _results.length,
              separatorBuilder: (context, index) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final guest = _results[index];
                final displayPhone = canViewPhone
                    ? (guest.phone.isNotEmpty
                          ? guest.phone
                          : (isRtl ? 'بدون هاتف' : 'No phone'))
                    : (guest.phone.isNotEmpty
                          ? _maskPhone(guest.phone)
                          : '•••••••');

                return ElevatedFieldCard(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: guest.isCheckedIn
                              ? colors.success.withValues(alpha: 0.15)
                              : colors.accent.withValues(alpha: 0.12),
                          child: Icon(
                            guest.isCheckedIn
                                ? Icons.check_circle_rounded
                                : Icons.person_rounded,
                            size: 20,
                            color: guest.isCheckedIn
                                ? colors.success
                                : colors.accent,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                guest.name,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: colors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Text(
                                    displayPhone,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                  if (guest.tableNumber != null &&
                                      guest.tableNumber!.isNotEmpty) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colors.accent.withValues(
                                          alpha: 0.1,
                                        ),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        '${isRtl ? "طاولة" : "Table"} ${guest.tableNumber}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: colors.accent,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (canCheckIn)
                          guest.isCheckedIn
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colors.success.withValues(
                                          alpha: 0.12,
                                        ),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        isRtl ? 'حاضر' : 'Checked In',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: colors.success,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.undo_rounded,
                                        size: 18,
                                      ),
                                      color: colors.warning,
                                      tooltip: isRtl ? 'تراجع' : 'Undo',
                                      onPressed: () => _undoCheckIn(guest),
                                    ),
                                  ],
                                )
                              : AppButton(
                                  label: isRtl ? 'حضور' : 'Check In',
                                  icon: Icons.how_to_reg_rounded,
                                  onPressed: () => _checkInGuest(guest),
                                ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
