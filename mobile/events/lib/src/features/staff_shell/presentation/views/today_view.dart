import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:provider/provider.dart';

import 'package:events/l10n/app_localizations.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/network/connectivity/connectivity_monitor.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/sync/sync_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/event_countdown_formatter.dart';
import '../../../../core/utils/external_launcher.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_pull_to_refresh.dart';
import '../../../../core/widgets/elevated_card.dart';
import '../../../../core/widgets/sync_freshness_subtitle.dart';
import '../../../../routing/app_router.dart';
import '../../../home/data/services/check_in_sync_service.dart';
import '../../../notifications/presentation/providers/notifications_provider.dart';
import '../providers/staff_capabilities_provider.dart';
import '../widgets/manual_lookup_sheet.dart';

class TodayView extends StatefulWidget {
  final void Function(int index)? onNavigateTab;

  const TodayView({super.key, this.onNavigateTab});

  @override
  State<TodayView> createState() => _TodayViewState();
}

class _TodayViewState extends State<TodayView> {
  int? _selectedEventId;

  LocalEvent? _pickActiveEvent(List<LocalEvent> events, StaffCapabilitiesProvider capProvider) {
    if (events.isEmpty) return null;
    final activeId = capProvider.activeEventId ?? _selectedEventId;
    if (activeId != null) {
      final found = events.where((e) => e.id == activeId).firstOrNull;
      if (found != null) return found;
    }

    // 1. Live event
    final live = events.where((e) => e.status == 'live').firstOrNull;
    if (live != null) return live;

    // 2. Nearest upcoming today
    final now = DateTime.now();
    final todayUpcoming = events.where((e) {
      return e.date.year == now.year &&
          e.date.month == now.month &&
          e.date.day == now.day &&
          e.date.isAfter(now);
    }).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    if (todayUpcoming.isNotEmpty) return todayUpcoming.first;

    // 3. Nearest upcoming overall
    final upcoming = events.where((e) => e.date.isAfter(now)).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    if (upcoming.isNotEmpty) return upcoming.first;

    return events.first;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final authProvider = context.watch<AuthProvider>();
    final capProvider = context.watch<StaffCapabilitiesProvider>();
    final db = context.watch<AppDatabase>();
    final syncService = context.watch<SyncService>();
    final checkInSync = context.watch<CheckInSyncService>();
    final connMonitor = context.watch<ConnectivityMonitor>();

    final isSupervisor = capProvider.isSupervisor();

    return StreamBuilder<List<LocalEvent>>(
      stream: db.watchEvents(),
      builder: (context, eventSnapshot) {
        final allEvents = eventSnapshot.data ?? [];
        final activeEvent = _pickActiveEvent(allEvents, capProvider);

        return Scaffold(
          backgroundColor: colors.background,
          appBar: AppBar(
            backgroundColor: colors.surface,
            elevation: 0,
            titleSpacing: 16,
            toolbarHeight: 60,
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppLocalizations.of(context)?.appTitle ?? 'MARASEM',
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                  decoration: BoxDecoration(
                    color: isSupervisor
                        ? colors.success.withValues(alpha: 0.15)
                        : colors.accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    authProvider.getLocalizedRole(context),
                    style: TextStyle(
                      color: isSupervisor ? colors.success : colors.accent,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              // Connectivity Pill
              _buildConnectivityPill(connMonitor, isRtl, colors),
              // Notification bell with live unread badge
              Consumer<NotificationsProvider>(
                builder: (context, notifProvider, _) {
                  final unread = notifProvider.unreadCount;
                  return IconButton(
                    icon: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Icon(Icons.notifications_outlined, size: 22, color: colors.textPrimary),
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
          body: AppPullToRefresh(
            onRefresh: () async {
              if (connMonitor.isOnline) {
                await syncService.syncDelta();
              }
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
              children: [
                // Workspace & Sync status banner
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: colors.surfaceRaised,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: colors.border),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.business_rounded, size: 14, color: colors.accent),
                      const SizedBox(width: 6),
                      Text(
                        authProvider.getLocalizedWorkspace(context),
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text('•', style: TextStyle(color: colors.textSecondary.withValues(alpha: 0.5), fontSize: 11)),
                      const SizedBox(width: 8),
                      const Expanded(child: SyncFreshnessSubtitle()),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (allEvents.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 40),
                    child: AppEmptyState(
                      icon: Icons.event_busy_rounded,
                      title: isRtl
                          ? 'لا توجد فعاليات مسندة إليك حالياً'
                          : 'No events assigned yet',
                      description: isRtl
                          ? 'سيقوم المنظم بإسنادك إلى الفعاليات القادمة عند بدء الورديات.'
                          : 'Your organizer will assign you to upcoming events once shifts are created.',
                    ),
                  )
                else if (activeEvent != null) ...[
                  // Event Switcher dropdown (if more than 1 assigned event)
                  if (allEvents.length > 1) ...[
                    _buildEventSwitcher(allEvents, activeEvent),
                    const SizedBox(height: 14),
                  ],

                  // 1. Active Event Card
                  _buildActiveEventCard(context, activeEvent),
                  const SizedBox(height: 14),

                  // 2. My Shift Card
                  _buildShiftCard(context, db, activeEvent.id),
                  const SizedBox(height: 14),

                  // 3. Attendance KPIs
                  _buildAttendanceKpis(context, db, activeEvent),
                  const SizedBox(height: 14),

                  // 4. Quick Actions Chips (44dp, haptics)
                  _buildQuickActions(context, capProvider, activeEvent),

                  // 5. Supervisor Gates Overview (if supervisor)
                  if (isSupervisor) ...[
                    const SizedBox(height: 16),
                    _buildSupervisorGatesOverview(context, db, activeEvent.id),
                  ],

                  // 6. Sync status indicator
                  const SizedBox(height: 16),
                  _buildSyncStatusChip(context, checkInSync),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildConnectivityPill(
    ConnectivityMonitor conn,
    bool isRtl,
    AppColors colors,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: conn.isOnline
            ? colors.success.withValues(alpha: 0.10)
            : colors.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: conn.isOnline
              ? colors.success.withValues(alpha: 0.3)
              : colors.warning.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: conn.isOnline ? colors.success : colors.warning,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            conn.isOnline
                ? (isRtl ? 'متصل' : 'Online')
                : (isRtl ? 'أوفلاين' : 'Offline'),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: conn.isOnline ? colors.success : colors.warning,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEventSwitcher(List<LocalEvent> allEvents, LocalEvent current) {
    final colors = context.colors;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: allEvents.map((ev) {
          final isSelected = ev.id == current.id;
          return Padding(
            padding: const EdgeInsets.only(left: 8),
            child: ChoiceChip(
              label: Text(ev.title),
              selected: isSelected,
              onSelected: (val) {
                if (val) {
                  HapticFeedback.selectionClick();
                  setState(() => _selectedEventId = ev.id);
                  context.read<StaffCapabilitiesProvider>().setActiveEventId(ev.id);
                }
              },
              selectedColor: colors.accent.withValues(alpha: 0.18),
              backgroundColor: colors.surface,
              labelStyle: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? colors.accent : colors.textSecondary,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildActiveEventCard(BuildContext context, LocalEvent event) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final countdownStr = EventCountdownFormatter.format(
      event.date,
      isArabic: isRtl,
    );
    final timeStr = DateFormat('h:mm a').format(event.date);

    return ElevatedFieldCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    event.title,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: event.status == 'live'
                        ? colors.success.withValues(alpha: 0.12)
                        : colors.accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    event.status == 'live'
                        ? (isRtl ? 'مباشر الآن' : 'LIVE')
                        : (isRtl ? 'قادمة' : 'UPCOMING'),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: event.status == 'live'
                          ? colors.success
                          : colors.accent,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.access_time_rounded,
                  size: 15,
                  color: colors.accent,
                ),
                const SizedBox(width: 6),
                Text(
                  countdownStr,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: colors.accent,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '• $timeStr',
                  style: TextStyle(fontSize: 13, color: colors.textSecondary),
                ),
              ],
            ),
            if (event.venueName.isNotEmpty) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 15,
                    color: colors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      event.venueName,
                      style: TextStyle(
                        fontSize: 13,
                        color: colors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  InkWell(
                    onTap: () async {
                      HapticFeedback.lightImpact();
                      final vId = event.venueId;
                      if (vId != null) {
                        final db = context.read<AppDatabase>();
                        final v = await db.getVenue(vId);
                        if (v != null && context.mounted) {
                          await ExternalLauncher.openDirections(
                            v.latitude,
                            v.longitude,
                            label: v.name,
                            fallbackUrl: v.mapsUrl,
                            context: context,
                          );
                          return;
                        }
                      }
                      if (context.mounted) {
                        await ExternalLauncher.openDirections(
                          null,
                          null,
                          label: event.venueName,
                          context: context,
                        );
                      }
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.directions_outlined,
                            size: 16,
                            color: colors.accent,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isRtl ? 'الاتجاهات' : 'Directions',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: colors.accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildShiftCard(
    BuildContext context,
    AppDatabase db,
    int eventId,
  ) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return StreamBuilder<LocalEventAssignment?>(
      stream: db.watchAssignmentForEvent(eventId),
      builder: (context, snapshot) {
        final assignment = snapshot.data;
        final gateName = (assignment?.gateName.isNotEmpty == true)
            ? assignment!.gateName
            : (isRtl ? 'البوابة الرئيسية' : 'Main Gate');
        final shiftStatus = EventCountdownFormatter.formatShift(
          assignment?.shiftStart,
          assignment?.shiftEnd,
          isArabic: isRtl,
        );

        return ElevatedFieldCard(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.door_sliding_rounded,
                      size: 18,
                      color: colors.accent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${isRtl ? "ورديتي" : "My Shift"} — $gateName',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    if (shiftStatus.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: colors.accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          shiftStatus,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: colors.accent,
                          ),
                        ),
                      ),
                  ],
                ),
                if (assignment?.instructions.isNotEmpty == true) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: colors.border),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 15,
                          color: colors.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            assignment!.instructions,
                            style: TextStyle(
                              fontSize: 12,
                              color: colors.textSecondary,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAttendanceKpis(
    BuildContext context,
    AppDatabase db,
    LocalEvent event,
  ) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return StreamBuilder<List<LocalEventGuest>>(
      stream: (db.select(db.eventGuestsTable)
            ..where((t) => t.eventId.equals(event.id)))
          .watch(),
      builder: (context, snapshot) {
        final guests = snapshot.data ?? [];
        final checkedInPeople = guests
            .where((g) => g.isCheckedIn)
            .fold<int>(0, (sum, g) => sum + 1 + g.allowedCompanions);
        final totalConfirmedPeople = guests
            .where((g) => g.rsvpStatus == 'confirmed')
            .fold<int>(0, (sum, g) => sum + 1 + g.allowedCompanions);
        final remainingPeople = totalConfirmedPeople > checkedInPeople
            ? totalConfirmedPeople - checkedInPeople
            : 0;

        return Row(
          children: [
            Expanded(
              child: _buildKpiBox(
                label: isRtl ? 'تم الحضور' : 'Checked In',
                value: '$checkedInPeople',
                color: colors.success,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildKpiBox(
                label: isRtl ? 'المتبقي' : 'Remaining',
                value: '$remainingPeople',
                color: colors.accent,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildKpiBox(
                label: isRtl ? 'إجمالي التأكيد' : 'Confirmed',
                value: '$totalConfirmedPeople',
                color: colors.textPrimary,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildKpiBox({
    required String label,
    required String value,
    required Color color,
  }) {
    final colors = context.colors;

    return ElevatedFieldCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(fontSize: 11, color: colors.textSecondary),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions(
    BuildContext context,
    StaffCapabilitiesProvider capProvider,
    LocalEvent event,
  ) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    final canScan = capProvider.can('scan_tickets', event.id);
    final canManual = capProvider.can('manual_checkin', event.id);
    final canViewGuests = capProvider.can('view_guests', event.id);

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        if (canScan)
          _buildActionChip(
            icon: Icons.qr_code_scanner_rounded,
            label: isRtl ? 'مسح QR' : 'Scan QR',
            isPrimary: true,
            onTap: () {
              HapticFeedback.mediumImpact();
              widget.onNavigateTab?.call(2);
            },
          ),
        _buildActionChip(
          icon: Icons.event_note_rounded,
          label: isRtl ? 'كل الفعاليات' : 'All Events',
          onTap: () {
            HapticFeedback.lightImpact();
            widget.onNavigateTab?.call(1);
          },
        ),
        if (canViewGuests)
          _buildActionChip(
            icon: Icons.people_outline_rounded,
            label: isRtl ? 'قائمة الضيوف' : 'Guest List',
            onTap: () {
              HapticFeedback.lightImpact();
              widget.onNavigateTab?.call(3);
            },
          ),
        if (canManual)
          _buildActionChip(
            icon: Icons.search_rounded,
            label: isRtl ? 'بحث يدوي' : 'Manual Lookup',
            onTap: () {
              HapticFeedback.lightImpact();
              ManualLookupSheet.show(context, eventId: event.id);
            },
          ),
      ],
    );
  }

  Widget _buildActionChip({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isPrimary = false,
  }) {
    final colors = context.colors;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: isPrimary ? colors.accent : colors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isPrimary ? colors.accent : colors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: isPrimary ? Colors.white : colors.accent,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isPrimary ? Colors.white : colors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSupervisorGatesOverview(
    BuildContext context,
    AppDatabase db,
    int eventId,
  ) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return FutureBuilder<Map<String, int>>(
      future: db.getGateCheckInCounts(eventId),
      builder: (context, snapshot) {
        final gateCounts = snapshot.data ?? {};
        if (gateCounts.isEmpty) return const SizedBox.shrink();

        return ElevatedFieldCard(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      size: 18,
                      color: colors.success,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isRtl ? 'نظرة عامة على البوابات' : 'Gates Overview',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: colors.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Column(
                  children: gateCounts.entries.map((e) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Icon(
                            Icons.meeting_room_outlined,
                            size: 16,
                            color: colors.textSecondary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              e.key,
                              style: TextStyle(
                                fontSize: 13,
                                color: colors.textPrimary,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colors.accent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${e.value} ${isRtl ? "ضيف" : "guests"}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: colors.accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSyncStatusChip(
    BuildContext context,
    CheckInSyncService checkInSync,
  ) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return StreamBuilder<int>(
      stream: checkInSync.watchPendingScansCount(),
      builder: (context, snapshot) {
        final count = snapshot.data ?? 0;
        if (count == 0) return const SizedBox.shrink();

        return InkWell(
          onTap: () {
            HapticFeedback.lightImpact();
            checkInSync.syncPendingScans();
          },
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: colors.warning.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: colors.warning.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.cloud_upload_outlined,
                  size: 18,
                  color: colors.warning,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isRtl
                        ? 'يوجد $count عمليات مسح بانتظار الرفع'
                        : '$count scans waiting to upload',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: colors.warning,
                    ),
                  ),
                ),
                Text(
                  isRtl ? 'اضغط للمزامنة' : 'Tap to sync',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: colors.warning,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
