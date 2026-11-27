import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:provider/provider.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/sync/sync_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/external_launcher.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_filter_chip.dart';
import '../../../../core/widgets/app_pull_to_refresh.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/elevated_card.dart';
import '../../../../routing/app_router.dart';
import '../../../home/data/services/check_in_sync_service.dart';
import '../../../notifications/presentation/providers/notifications_provider.dart';
import '../providers/staff_capabilities_provider.dart';

class StaffGuestsView extends StatefulWidget {
  final int? eventId;

  const StaffGuestsView({super.key, this.eventId});

  @override
  State<StaffGuestsView> createState() => _StaffGuestsViewState();
}

enum _GuestFilter { all, checkedIn, remaining }

class _StaffGuestsViewState extends State<StaffGuestsView> {
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';
  _GuestFilter _currentFilter = _GuestFilter.all;
  int? _selectedEventId;

  @override
  void initState() {
    super.initState();
    if (widget.eventId != null && widget.eventId! > 0) {
      _selectedEventId = widget.eventId;
    }
  }

  @override
  void didUpdateWidget(StaffGuestsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.eventId != null &&
        widget.eventId! > 0 &&
        widget.eventId != oldWidget.eventId) {
      _selectedEventId = widget.eventId;
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _maskPhone(String phone) {
    if (phone.length <= 4) return phone;
    final last4 = phone.substring(phone.length - 4);
    return '•••••••$last4';
  }

  Future<void> _checkInGuest(int eventId, LocalEventGuest guest) async {
    final syncService = context.read<CheckInSyncService>();
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    final outcome = await syncService.recordTicketScan(
      eventId: eventId,
      qrToken: guest.qrToken,
      companionsCount: guest.allowedCompanions,
      deviceInfo: 'Staff Guest List',
    );

    if (!mounted) return;
    if (outcome.isValid) {
      AppToast.success(
        context,
        isRtl ? 'تم تسجيل حضور ${guest.name}' : 'Checked in ${guest.name}',
      );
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
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final db = context.watch<AppDatabase>();
    final capProvider = context.watch<StaffCapabilitiesProvider>();

    return StreamBuilder<List<LocalEvent>>(
      stream: db.watchEvents(),
      builder: (context, eventSnapshot) {
        final events = eventSnapshot.data ?? [];

        // Determine effective active event
        final activeEventId =
            _selectedEventId ??
            (widget.eventId != null && widget.eventId! > 0
                ? widget.eventId!
                : null) ??
            capProvider.activeEventId ??
            events.firstOrNull?.id ??
            0;

        final isAllEvents = activeEventId == -1;
        final currentEvent = isAllEvents
            ? null
            : (events.where((e) => e.id == activeEventId).firstOrNull ??
                  events.firstOrNull);
        final effectiveEventId = isAllEvents ? -1 : (currentEvent?.id ?? 0);

        final canViewPhone = isAllEvents
            ? capProvider.can('view_phone_numbers')
            : capProvider.can('view_phone_numbers', effectiveEventId);
        final canCheckIn = isAllEvents
            ? capProvider.can('manual_checkin')
            : capProvider.can('manual_checkin', effectiveEventId);

        return Scaffold(
          backgroundColor: colors.background,
          appBar: AppBar(
            title: Text(
              isRtl ? 'قائمة الحضور للفعالية' : 'Event Guests',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: colors.textPrimary,
              ),
            ),
            backgroundColor: colors.surface,
            elevation: 0,
            centerTitle: false,
            actions: [
              // Notification Bell
              Consumer<NotificationsProvider>(
                builder: (context, notifProvider, _) {
                  final unread = notifProvider.unreadCount;
                  return IconButton(
                    icon: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Icon(
                          Icons.notifications_outlined,
                          size: 22,
                          color: colors.textPrimary,
                        ),
                        if (unread > 0)
                          Positioned(
                            top: -3,
                            right: -3,
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: const BoxDecoration(
                                color: Color(0xFFE74C3C),
                                shape: BoxShape.circle,
                              ),
                              constraints: const BoxConstraints(
                                minWidth: 15,
                                minHeight: 15,
                              ),
                              child: Text(
                                unread > 99 ? '99+' : '$unread',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.bold,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                      ],
                    ),
                    tooltip: isRtl ? 'الإشعارات' : 'Notifications',
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      context.pushNotifications();
                    },
                  );
                },
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: events.isEmpty
              ? AppEmptyState(
                  icon: Icons.event_busy_rounded,
                  title: isRtl ? 'لا توجد فعاليات مسندة' : 'No Assigned Events',
                  description: isRtl
                      ? 'لم يتم إسنادك إلى أي فعاليات حتى الآن لعرض قائمة ضيوفها.'
                      : 'You are not assigned to any events yet to view guests.',
                )
              : StreamBuilder<List<LocalEventGuest>>(
                  stream: isAllEvents
                      ? (db.select(db.eventGuestsTable)
                              ..where(
                                (t) => t.eventId.isIn(events.map((e) => e.id)),
                              )
                              ..orderBy([(t) => OrderingTerm.asc(t.name)]))
                            .watch()
                      : (db.select(db.eventGuestsTable)
                              ..where((t) => t.eventId.equals(effectiveEventId))
                              ..orderBy([(t) => OrderingTerm.asc(t.name)]))
                            .watch(),
                  builder: (context, snapshot) {
                    final allGuests = snapshot.data ?? [];
                    final checkedInCount = allGuests
                        .where((g) => g.isCheckedIn)
                        .length;
                    final remainingCount = allGuests.length - checkedInCount;

                    // Filter by status
                    var filtered = allGuests.where((g) {
                      switch (_currentFilter) {
                        case _GuestFilter.all:
                          return true;
                        case _GuestFilter.checkedIn:
                          return g.isCheckedIn;
                        case _GuestFilter.remaining:
                          return !g.isCheckedIn;
                      }
                    }).toList();

                    // Filter by search
                    if (_searchQuery.trim().isNotEmpty) {
                      final query = _searchQuery.trim().toLowerCase();
                      filtered = filtered.where((g) {
                        return g.name.toLowerCase().contains(query) ||
                            g.phone.contains(query) ||
                            (g.tableNumber?.toLowerCase().contains(query) ??
                                false);
                      }).toList();
                    }

                    return Column(
                      children: [
                        // Header: Event Selector (if > 1 event) or Event Title Banner
                        Container(
                          color: colors.surface,
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Event Switcher dropdown / info chip
                              if (events.length > 1)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colors.surfaceRaised,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: colors.border),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<int>(
                                      value: effectiveEventId,
                                      isExpanded: true,
                                      icon: Icon(
                                        Icons.arrow_drop_down_rounded,
                                        color: colors.accent,
                                      ),
                                      dropdownColor: colors.surfaceRaised,
                                      items: [
                                        DropdownMenuItem<int>(
                                          value: -1,
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.layers_rounded,
                                                size: 16,
                                                color: colors.accent,
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  isRtl
                                                      ? 'جميع فعالياتي المسندة'
                                                      : 'All My Assigned Events',
                                                  style: TextStyle(
                                                    color: colors.textPrimary,
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        ...events.map((e) {
                                          return DropdownMenuItem<int>(
                                            value: e.id,
                                            child: Row(
                                              children: [
                                                Icon(
                                                  Icons.event_note_rounded,
                                                  size: 16,
                                                  color: colors.accent,
                                                ),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Text(
                                                    e.title,
                                                    style: TextStyle(
                                                      color: colors.textPrimary,
                                                      fontSize: 13.5,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                if (e.id ==
                                                    capProvider.activeEventId)
                                                  Container(
                                                    margin:
                                                        const EdgeInsets.only(
                                                          right: 6,
                                                          left: 6,
                                                        ),
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 6,
                                                          vertical: 2,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: colors.accent
                                                          .withValues(
                                                            alpha: 0.15,
                                                          ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            4,
                                                          ),
                                                    ),
                                                    child: Text(
                                                      isRtl
                                                          ? 'النشطة'
                                                          : 'Active',
                                                      style: TextStyle(
                                                        color: colors.accent,
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          );
                                        }),
                                      ],
                                      onChanged: (newId) {
                                        if (newId != null) {
                                          HapticFeedback.lightImpact();
                                          setState(
                                            () => _selectedEventId = newId,
                                          );
                                          if (newId > 0) {
                                            capProvider.setActiveEventId(newId);
                                          }
                                        }
                                      },
                                    ),
                                  ),
                                )
                              else if (currentEvent != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colors.surfaceRaised,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: colors.border),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.event_available_rounded,
                                        size: 16,
                                        color: colors.accent,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          currentEvent.title,
                                          style: TextStyle(
                                            color: colors.textPrimary,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                              const SizedBox(height: 8),

                              // Search Field
                              AppTextField(
                                name: 'staff_guest_search',
                                controller: _searchCtrl,
                                hintText: isRtl
                                    ? 'ابحث بالاسم أو الطاولة أو الهاتف...'
                                    : 'Search by name, table, or phone...',
                                prefixIcon: Icons.search_rounded,
                                onChanged: (val) =>
                                    setState(() => _searchQuery = val ?? ''),
                              ),
                              const SizedBox(height: 8),

                              // Filter Chips
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    AppFilterChip(
                                      label:
                                          '${isRtl ? "الكل" : "All"} (${allGuests.length})',
                                      isSelected:
                                          _currentFilter == _GuestFilter.all,
                                      onTap: () => setState(
                                        () => _currentFilter = _GuestFilter.all,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    AppFilterChip(
                                      label:
                                          '${isRtl ? "الحاضرون" : "Checked In"} ($checkedInCount)',
                                      isSelected:
                                          _currentFilter ==
                                          _GuestFilter.checkedIn,
                                      onTap: () => setState(
                                        () => _currentFilter =
                                            _GuestFilter.checkedIn,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    AppFilterChip(
                                      label:
                                          '${isRtl ? "المتبقون" : "Remaining"} ($remainingCount)',
                                      isSelected:
                                          _currentFilter ==
                                          _GuestFilter.remaining,
                                      onTap: () => setState(
                                        () => _currentFilter =
                                            _GuestFilter.remaining,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Guests list
                        Expanded(
                          child: AppPullToRefresh(
                            onRefresh: () async {
                              final sync = context.read<SyncService>();
                              await sync.syncDelta(source: 'staff_guests_view');
                            },
                            child: filtered.isEmpty
                                ? (allGuests.isEmpty
                                      ? AppEmptyState(
                                          icon: Icons.people_outline_rounded,
                                          title: isRtl
                                              ? 'لا يوجد ضيوف مسجلين'
                                              : 'No guests registered',
                                          description: isRtl
                                              ? 'لم يتم إضافة أي ضيوف لهذه الفعالية بعد.'
                                              : 'No guests have been added to this event yet.',
                                        )
                                      : AppEmptyState(
                                          icon: Icons.person_off_rounded,
                                          title: isRtl
                                              ? 'لا توجد نتائج مطابقة'
                                              : 'No matching guests',
                                          description: isRtl
                                              ? 'جرّب تغيير عبارة البحث أو الفلتر المختار.'
                                              : 'Try adjusting your search query or filter chip.',
                                        ))
                                : ListView.separated(
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      12,
                                      16,
                                      80,
                                    ),
                                    itemCount: filtered.length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(height: 10),
                                    itemBuilder: (context, index) {
                                      final guest = filtered[index];
                                      final displayPhone = canViewPhone
                                          ? (guest.phone.isNotEmpty
                                                ? guest.phone
                                                : (isRtl
                                                      ? 'بدون هاتف'
                                                      : 'No phone'))
                                          : (guest.phone.isNotEmpty
                                                ? _maskPhone(guest.phone)
                                                : '•••••••');

                                      return ElevatedFieldCard(
                                        child: Padding(
                                          padding: const EdgeInsets.all(14),
                                          child: Row(
                                            children: [
                                              // Avatar
                                              CircleAvatar(
                                                radius: 20,
                                                backgroundColor:
                                                    guest.isCheckedIn
                                                    ? colors.success.withValues(
                                                        alpha: 0.15,
                                                      )
                                                    : colors.accent.withValues(
                                                        alpha: 0.12,
                                                      ),
                                                child: Icon(
                                                  guest.isCheckedIn
                                                      ? Icons
                                                            .check_circle_rounded
                                                      : Icons.person_rounded,
                                                  size: 20,
                                                  color: guest.isCheckedIn
                                                      ? colors.success
                                                      : colors.accent,
                                                ),
                                              ),
                                              const SizedBox(width: 12),

                                              // Guest Details
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Row(
                                                      children: [
                                                        Expanded(
                                                          child: Text(
                                                            guest.name,
                                                            style: TextStyle(
                                                              fontSize: 15,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                              color: colors
                                                                  .textPrimary,
                                                            ),
                                                            maxLines: 1,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                          ),
                                                        ),
                                                        if (isAllEvents) ...[
                                                          const SizedBox(
                                                            width: 6,
                                                          ),
                                                          Container(
                                                            padding:
                                                                const EdgeInsets.symmetric(
                                                                  horizontal: 6,
                                                                  vertical: 2,
                                                                ),
                                                            decoration: BoxDecoration(
                                                              color: colors
                                                                  .accent
                                                                  .withValues(
                                                                    alpha: 0.12,
                                                                  ),
                                                              borderRadius:
                                                                  BorderRadius.circular(
                                                                    4,
                                                                  ),
                                                            ),
                                                            child: Text(
                                                              events
                                                                      .where(
                                                                        (e) =>
                                                                            e.id ==
                                                                            guest.eventId,
                                                                      )
                                                                      .firstOrNull
                                                                      ?.title ??
                                                                  '',
                                                              style: TextStyle(
                                                                fontSize: 9.5,
                                                                color: colors
                                                                    .accent,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                              ),
                                                              maxLines: 1,
                                                              overflow:
                                                                  TextOverflow
                                                                      .ellipsis,
                                                            ),
                                                          ),
                                                        ],
                                                      ],
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Row(
                                                      children: [
                                                        if (canViewPhone &&
                                                            guest
                                                                .phone
                                                                .isNotEmpty) ...[
                                                          GestureDetector(
                                                            onTap: () {
                                                              ExternalLauncher.openPhone(
                                                                guest.phone,
                                                                context:
                                                                    context,
                                                              );
                                                            },
                                                            child: Row(
                                                              mainAxisSize:
                                                                  MainAxisSize
                                                                      .min,
                                                              children: [
                                                                Icon(
                                                                  Icons
                                                                      .phone_outlined,
                                                                  size: 12,
                                                                  color: colors
                                                                      .accent,
                                                                ),
                                                                const SizedBox(
                                                                  width: 4,
                                                                ),
                                                                Text(
                                                                  displayPhone,
                                                                  style: TextStyle(
                                                                    fontSize:
                                                                        12,
                                                                    color: colors
                                                                        .accent,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w600,
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                        ] else ...[
                                                          Text(
                                                            displayPhone,
                                                            style: TextStyle(
                                                              fontSize: 12,
                                                              color: colors
                                                                  .textSecondary,
                                                            ),
                                                          ),
                                                        ],
                                                        if (guest.tableNumber !=
                                                                null &&
                                                            guest
                                                                .tableNumber!
                                                                .isNotEmpty) ...[
                                                          const SizedBox(
                                                            width: 8,
                                                          ),
                                                          Container(
                                                            padding:
                                                                const EdgeInsets.symmetric(
                                                                  horizontal: 6,
                                                                  vertical: 1.5,
                                                                ),
                                                            decoration: BoxDecoration(
                                                              color: colors
                                                                  .surfaceSunken,
                                                              borderRadius:
                                                                  BorderRadius.circular(
                                                                    4,
                                                                  ),
                                                            ),
                                                            child: Text(
                                                              '${isRtl ? "طاولة" : "Table"} ${guest.tableNumber}',
                                                              style: TextStyle(
                                                                fontSize: 10,
                                                                color: colors
                                                                    .textSecondary,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                              ),
                                                            ),
                                                          ),
                                                        ],
                                                        if (guest
                                                                .allowedCompanions >
                                                            0) ...[
                                                          const SizedBox(
                                                            width: 6,
                                                          ),
                                                          Text(
                                                            '+${guest.allowedCompanions}',
                                                            style: TextStyle(
                                                              fontSize: 11,
                                                              color: colors
                                                                  .textSecondary,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                            ),
                                                          ),
                                                        ],
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ),

                                              const SizedBox(width: 8),

                                              // Check-in / Undo Action Button
                                              if (guest.isCheckedIn) ...[
                                                Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Container(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 8,
                                                            vertical: 4,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        color: colors.success
                                                            .withValues(
                                                              alpha: 0.12,
                                                            ),
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              6,
                                                            ),
                                                      ),
                                                      child: Text(
                                                        isRtl
                                                            ? 'حاضر'
                                                            : 'Checked In',
                                                        style: TextStyle(
                                                          color: colors.success,
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 4),
                                                    IconButton(
                                                      icon: Icon(
                                                        Icons.undo_rounded,
                                                        size: 18,
                                                        color: colors
                                                            .textSecondary,
                                                      ),
                                                      tooltip: isRtl
                                                          ? 'تراجع عن الحضور'
                                                          : 'Undo Check-in',
                                                      visualDensity:
                                                          VisualDensity.compact,
                                                      onPressed: () {
                                                        HapticFeedback.lightImpact();
                                                        _undoCheckIn(guest);
                                                      },
                                                    ),
                                                  ],
                                                ),
                                              ] else if (canCheckIn) ...[
                                                AppButton(
                                                  label: isRtl
                                                      ? 'تسجيل'
                                                      : 'Check In',
                                                  variant:
                                                      AppButtonVariant.primary,
                                                  isFullWidth: false,
                                                  height: 36.0,
                                                  icon: Icons.check_rounded,
                                                  onPressed: () {
                                                    HapticFeedback.lightImpact();
                                                    _checkInGuest(
                                                      guest.eventId,
                                                      guest,
                                                    );
                                                  },
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
        );
      },
    );
  }
}
