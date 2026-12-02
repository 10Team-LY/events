import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:provider/provider.dart';

import 'package:events/l10n/app_localizations.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/live_update/live_update_listener.dart';
import '../../../../core/network/api_constants.dart';
import '../../../../core/network/connectivity/connectivity_monitor.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/sync/outbox_service.dart';
import '../../../../core/sync/sync_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/event_countdown_formatter.dart';
import '../../../../core/utils/external_launcher.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_filter_chip.dart';
import '../../../../core/widgets/app_pull_to_refresh.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/elevated_card.dart';
import '../../../../core/widgets/sync_freshness_subtitle.dart';
import '../../../../routing/app_router.dart';
import '../../../home/data/services/check_in_sync_service.dart';
import '../../../notifications/presentation/providers/notifications_provider.dart';
import '../providers/staff_capabilities_provider.dart';
import '../widgets/decline_assignment_sheet.dart';
import '../widgets/manual_lookup_sheet.dart';

enum CockpitStage { before, live, after }

enum CockpitSection { overview, guests, tasks, team }

class TodayView extends StatefulWidget {
  final void Function(int index)? onNavigateTab;

  const TodayView({super.key, this.onNavigateTab});

  @override
  State<TodayView> createState() => _TodayViewState();
}

class _TodayViewState extends State<TodayView> {
  int? _selectedEventId;
  CockpitSection _currentSection = CockpitSection.overview;
  bool _instructionsRead = false;
  final Set<int> _markedSeenEvents = {};

  final TextEditingController _guestSearchController = TextEditingController();
  String _guestFilter = 'all'; // all, arrived, not_arrived, confirmed
  String _taskFilter = 'all'; // all, mine, unassigned

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final conn = context.read<ConnectivityMonitor>();
      final sync = context.read<SyncService>();
      if (conn.isOnline) {
        sync.syncDelta(source: 'today_view_init');
      }
    });
  }

  @override
  void dispose() {
    _guestSearchController.dispose();
    super.dispose();
  }

  CockpitStage _getStage(LocalEvent event) {
    if (event.status == 'finished' || event.status == 'cancelled') {
      return CockpitStage.after;
    }
    final now = DateTime.now();
    if (event.endsAt != null && now.isAfter(event.endsAt!)) {
      return CockpitStage.after;
    }
    if (event.status == 'live' ||
        (now.isAfter(event.date) &&
            (event.endsAt == null || now.isBefore(event.endsAt!)))) {
      return CockpitStage.live;
    }
    return CockpitStage.before;
  }

  LocalEvent? _pickActiveEvent(
    List<LocalEvent> events,
    StaffCapabilitiesProvider capProvider,
  ) {
    if (events.isEmpty) return null;

    final activeAssignments = capProvider.assignments
        .where((a) => a.responseStatus != 'declined')
        .toList();
    final activeEventIds = activeAssignments.map((a) => a.eventId).toSet();

    final eligibleEvents = events.where((e) {
      if (e.status == 'cancelled') return false;
      if (activeEventIds.isNotEmpty && !activeEventIds.contains(e.id)) {
        return false;
      }
      return true;
    }).toList();

    if (eligibleEvents.isEmpty) return null;

    final activeId = capProvider.activeEventId ?? _selectedEventId;
    if (activeId != null) {
      final found = eligibleEvents.where((e) => e.id == activeId).firstOrNull;
      if (found != null) return found;
    }

    final now = DateTime.now();

    // 1. Live event
    final live = eligibleEvents.where((e) {
      if (e.status == 'live') return true;
      if (now.isAfter(e.date) &&
          (e.endsAt == null || now.isBefore(e.endsAt!))) {
        return true;
      }
      return false;
    }).firstOrNull;
    if (live != null) return live;

    // 2. Nearest upcoming today
    final todayUpcoming = eligibleEvents.where((e) {
      return e.date.year == now.year &&
          e.date.month == now.month &&
          e.date.day == now.day &&
          e.date.isAfter(now);
    }).toList()..sort((a, b) => a.date.compareTo(b.date));
    if (todayUpcoming.isNotEmpty) return todayUpcoming.first;

    // 3. Nearest upcoming overall
    final upcoming = eligibleEvents.where((e) => e.date.isAfter(now)).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    if (upcoming.isNotEmpty) return upcoming.first;

    return eligibleEvents.first;
  }

  void _checkAndTriggerSeen(LocalEvent activeEvent, AppDatabase db) {
    if (_markedSeenEvents.contains(activeEvent.id)) return;
    _markedSeenEvents.add(activeEvent.id);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final assignment = await db.getAssignmentForEvent(activeEvent.id);
      if (assignment != null && assignment.seenAt == null) {
        await db.markAssignmentSeenLocal(activeEvent.id);
        if (!mounted) return;
        final outbox = context.read<OutboxService?>();
        if (outbox != null) {
          await outbox.enqueueMutation(
            endpoint: ApiConstants.eventMyAssignmentSeen(activeEvent.id),
            httpMethod: 'POST',
            payload: {},
          );
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final l10n = AppLocalizations.of(context)!;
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

        if (activeEvent != null) {
          _checkAndTriggerSeen(activeEvent, db);
        }

        return LiveUpdateListener(
          scopes: const {'events', 'tasks', 'staff', 'notifications'},
          onUpdate: (liveEvent) {
            if (!mounted) return;
            if (liveEvent.eventId != null &&
                (liveEvent.type == 'event_assigned' ||
                    capProvider.activeEventId == null)) {
              capProvider.setActiveEventId(liveEvent.eventId);
            }
            AppToast.info(
              context,
              isRtl
                  ? 'تم تحديث بيانات الفعاليات'
                  : 'Assigned events updated',
            );
          },
          child: Scaffold(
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
                  l10n.appTitle,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2.5,
                  ),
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
              _buildConnectivityPill(connMonitor, isRtl, colors),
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceRaised,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: colors.border),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.business_rounded,
                        size: 14,
                        color: colors.accent,
                      ),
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
                      Text(
                        '•',
                        style: TextStyle(
                          color: colors.textSecondary.withValues(alpha: 0.5),
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(child: SyncFreshnessSubtitle()),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                if (activeEvent == null)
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
                      actionLabel: isRtl ? 'تحديث' : 'Refresh',
                      onAction: () {
                        if (connMonitor.isOnline) {
                          syncService.syncDelta(
                            source: 'today_empty_refresh',
                            force: true,
                          );
                        } else {
                          AppToast.noInternet(context);
                        }
                      },
                    ),
                  )
                else ...[
                  // Event Switcher dropdown (if more than 1 assigned event)
                  if (allEvents.length > 1) ...[
                    _buildEventSwitcher(allEvents, activeEvent, colors),
                    const SizedBox(height: 14),
                  ],

                  // 1. Cockpit Header Card (Status, Directions, Venue, Freshness)
                  _buildCockpitHeader(
                    context,
                    activeEvent,
                    colors,
                    isRtl,
                    l10n,
                  ),
                  const SizedBox(height: 14),

                  // 2. My Assignment Card
                  _buildAssignmentCard(
                    context,
                    db,
                    activeEvent,
                    colors,
                    isRtl,
                    l10n,
                    authProvider,
                  ),
                  const SizedBox(height: 16),

                  // 3. Sticky Segmented Control Bar (Overview | Guests | Tasks | Team)
                  _buildSegmentedControl(colors, isRtl, l10n),
                  const SizedBox(height: 16),

                  // 4. Active Section Content
                  _buildActiveSectionContent(
                    context,
                    db,
                    activeEvent,
                    colors,
                    isRtl,
                    l10n,
                    capProvider,
                    isSupervisor,
                    checkInSync,
                    authProvider,
                  ),
                ],
              ],
            ),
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

  Widget _buildEventSwitcher(
    List<LocalEvent> allEvents,
    LocalEvent current,
    AppColors colors,
  ) {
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
                  context.read<StaffCapabilitiesProvider>().setActiveEventId(
                    ev.id,
                  );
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

  Widget _buildCockpitHeader(
    BuildContext context,
    LocalEvent event,
    AppColors colors,
    bool isRtl,
    AppLocalizations l10n,
  ) {
    final countdownStr = EventCountdownFormatter.format(
      event.date,
      isArabic: isRtl,
    );
    final timeStr = DateFormat('h:mm a').format(event.date);
    final stage = _getStage(event);

    Color statusColor;
    String statusLabel;
    if (stage == CockpitStage.live) {
      statusColor = colors.success;
      statusLabel = isRtl ? 'مباشر الآن' : 'LIVE';
    } else if (stage == CockpitStage.after) {
      statusColor = colors.textSecondary;
      statusLabel = isRtl ? 'انتهت' : 'FINISHED';
    } else {
      statusColor = colors.accent;
      statusLabel = isRtl ? 'قادمة' : 'UPCOMING';
    }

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
                      fontSize: 18,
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
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.access_time_rounded, size: 15, color: colors.accent),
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
                            address: v.address,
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
                          address: event.venueAddress,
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

  Widget _buildAssignmentCard(
    BuildContext context,
    AppDatabase db,
    LocalEvent event,
    AppColors colors,
    bool isRtl,
    AppLocalizations l10n,
    AuthProvider auth,
  ) {
    return StreamBuilder<LocalEventAssignment?>(
      stream: db.watchAssignmentForEvent(event.id),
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

        final stage = _getStage(event);
        final isDeclineBlocked = stage != CockpitStage.before;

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
                const SizedBox(height: 12),

                // Teammates on my gate
                StreamBuilder<List<LocalEventAssignment>>(
                  stream: db.watchAssignmentsForEvent(event.id),
                  builder: (context, teamSnapshot) {
                    final team = teamSnapshot.data ?? [];
                    final myName = auth.fullName ?? auth.username ?? '';
                    final gateMates = team.where((m) {
                      return m.gateName == assignment?.gateName &&
                          (myName.isEmpty || m.staffName != myName) &&
                          m.staffId != assignment?.staffId &&
                          m.responseStatus != 'declined';
                    }).toList();

                    if (gateMates.isEmpty) return const SizedBox.shrink();

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isRtl ? 'زملاء البوابة:' : 'Gate Teammates:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: colors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: gateMates.map((mate) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: colors.surface,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: colors.border),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CircleAvatar(
                                    radius: 9,
                                    backgroundColor: colors.accent.withValues(
                                      alpha: 0.2,
                                    ),
                                    child: Text(
                                      mate.staffName.isNotEmpty
                                          ? mate.staffName[0]
                                          : 'S',
                                      style: TextStyle(
                                        fontSize: 9,
                                        color: colors.accent,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    mate.staffName,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: colors.textPrimary,
                                    ),
                                  ),
                                  if (mate.staffPhone.isNotEmpty) ...[
                                    const SizedBox(width: 6),
                                    InkWell(
                                      onTap: () => ExternalLauncher.openPhone(
                                        mate.staffPhone,
                                        context: context,
                                      ),
                                      child: Icon(
                                        Icons.phone_outlined,
                                        size: 14,
                                        color: colors.accent,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    InkWell(
                                      onTap: () =>
                                          ExternalLauncher.openWhatsAppChat(
                                            mate.staffPhone,
                                            '',
                                            context: context,
                                          ),
                                      child: const Icon(
                                        Icons.chat_bubble_outline_rounded,
                                        size: 14,
                                        color: Color(0xFF25D366),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 10),
                      ],
                    );
                  },
                ),

                // Secondary Action: "Can't make it"
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        if (isDeclineBlocked) {
                          _showDeclineBlockedDialog(
                            context,
                            event,
                            colors,
                            isRtl,
                            l10n,
                          );
                        } else {
                          DeclineAssignmentSheet.show(
                            context,
                            event: event,
                            assignment: assignment,
                          );
                        }
                      },
                      child: Text(
                        l10n.cantMakeIt,
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.textSecondary,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showDeclineBlockedDialog(
    BuildContext context,
    LocalEvent event,
    AppColors colors,
    bool isRtl,
    AppLocalizations l10n,
  ) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Icon(Icons.block_rounded, color: colors.warning, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.declineBlockedLiveTitle,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            l10n.declineBlockedLiveBody,
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                isRtl ? 'إغلاق' : 'Close',
                style: TextStyle(color: colors.textSecondary),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                AppToast.info(
                  context,
                  isRtl
                      ? 'تواصل مع مشرفك أو منظم الفعالية'
                      : 'Contact your event supervisor',
                );
              },
              child: Text(l10n.contactOrganizer),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSegmentedControl(
    AppColors colors,
    bool isRtl,
    AppLocalizations l10n,
  ) {
    final sections = [
      (CockpitSection.overview, l10n.tabOverview, Icons.dashboard_outlined),
      (CockpitSection.guests, l10n.tabGuests, Icons.people_outline_rounded),
      (CockpitSection.tasks, l10n.tabTasks, Icons.task_alt_outlined),
      (CockpitSection.team, l10n.tabTeam, Icons.groups_outlined),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: sections.map((sec) {
          final isSelected = _currentSection == sec.$1;
          return Padding(
            padding: const EdgeInsets.only(left: 8),
            child: AppFilterChip(
              label: sec.$2,
              isSelected: isSelected,
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _currentSection = sec.$1);
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildActiveSectionContent(
    BuildContext context,
    AppDatabase db,
    LocalEvent event,
    AppColors colors,
    bool isRtl,
    AppLocalizations l10n,
    StaffCapabilitiesProvider capProvider,
    bool isSupervisor,
    CheckInSyncService checkInSync,
    AuthProvider auth,
  ) {
    switch (_currentSection) {
      case CockpitSection.overview:
        return _buildOverviewSection(
          context,
          db,
          event,
          colors,
          isRtl,
          l10n,
          capProvider,
          isSupervisor,
          checkInSync,
          auth,
        );
      case CockpitSection.guests:
        return _buildGuestsSection(
          context,
          db,
          event,
          colors,
          isRtl,
          l10n,
          capProvider,
        );
      case CockpitSection.tasks:
        return _buildTasksSection(
          context,
          db,
          event,
          colors,
          isRtl,
          l10n,
          auth,
        );
      case CockpitSection.team:
        return _buildTeamSection(
          context,
          db,
          event,
          colors,
          isRtl,
          l10n,
          isSupervisor,
        );
    }
  }

  // -------------------------------------------------------------
  // SECTION: OVERVIEW (STAGE-AWARE: BEFORE / LIVE / AFTER)
  // -------------------------------------------------------------
  Widget _buildOverviewSection(
    BuildContext context,
    AppDatabase db,
    LocalEvent event,
    AppColors colors,
    bool isRtl,
    AppLocalizations l10n,
    StaffCapabilitiesProvider capProvider,
    bool isSupervisor,
    CheckInSyncService checkInSync,
    AuthProvider auth,
  ) {
    final stage = _getStage(event);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (stage == CockpitStage.before) ...[
          // BEFORE: Readiness Checklist
          _buildReadinessChecklistCard(context, db, event, colors, isRtl, l10n),
          const SizedBox(height: 14),

          // Big Primary Scan Button (Disabled until live or supervisor override)
          _buildBeforeStageScanButton(
            context,
            isSupervisor,
            colors,
            isRtl,
            l10n,
          ),
          const SizedBox(height: 14),
        ] else if (stage == CockpitStage.live) ...[
          // LIVE: Big Primary Scan Button
          _buildLiveScanButton(context, event, capProvider, colors, isRtl),
          const SizedBox(height: 14),

          // Attendance KPIs (Checked in, Remaining, Rate / 15m, Pending)
          _buildLiveAttendanceKpis(
            context,
            db,
            event,
            checkInSync,
            colors,
            isRtl,
            l10n,
          ),
          const SizedBox(height: 16),

          // Recent Arrivals Feed (Last 10)
          _buildRecentArrivalsFeed(context, db, event, colors, isRtl, l10n),
          const SizedBox(height: 14),
        ] else ...[
          // AFTER: Summary Wrap-Up
          _buildAfterStageSummary(
            context,
            db,
            event,
            colors,
            isRtl,
            l10n,
            auth,
          ),
          const SizedBox(height: 14),
        ],

        // Sync Status Chip
        _buildSyncStatusChip(context, checkInSync, colors, isRtl),
      ],
    );
  }

  Widget _buildReadinessChecklistCard(
    BuildContext context,
    AppDatabase db,
    LocalEvent event,
    AppColors colors,
    bool isRtl,
    AppLocalizations l10n,
  ) {
    return ElevatedFieldCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.checklist_rounded, size: 20, color: colors.accent),
                const SizedBox(width: 8),
                Text(
                  l10n.readinessChecklist,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: colors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // 1. Camera permission
            Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size: 18,
                  color: colors.success,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.cameraAccessReady,
                    style: TextStyle(
                      fontSize: 13,
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // 2. Synced guest data
            StreamBuilder<List<LocalEventGuest>>(
              stream: db.watchGuestsForEvent(event.id),
              builder: (context, snapshot) {
                final count = snapshot.data?.length ?? 0;
                return Row(
                  children: [
                    Icon(
                      count > 0
                          ? Icons.check_circle_rounded
                          : Icons.sync_rounded,
                      size: 18,
                      color: count > 0 ? colors.success : colors.warning,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.guestDataDownloaded(count),
                        style: TextStyle(
                          fontSize: 13,
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 10),

            // 3. Tables loaded
            StreamBuilder<List<LocalTable>>(
              stream: db.watchTablesForEvent(event.id),
              builder: (context, snapshot) {
                final count = snapshot.data?.length ?? 0;
                return Row(
                  children: [
                    Icon(
                      count > 0
                          ? Icons.check_circle_rounded
                          : Icons.table_bar_outlined,
                      size: 18,
                      color: count > 0 ? colors.success : colors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.tablesDataLoaded(count),
                        style: TextStyle(
                          fontSize: 13,
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 10),

            // 4. Instructions Read Checkbox
            InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _instructionsRead = !_instructionsRead);
              },
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(
                      _instructionsRead
                          ? Icons.check_box_rounded
                          : Icons.check_box_outline_blank_rounded,
                      size: 20,
                      color: _instructionsRead
                          ? colors.accent
                          : colors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.instructionsReadToggle,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: _instructionsRead
                              ? colors.textPrimary
                              : colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBeforeStageScanButton(
    BuildContext context,
    bool isSupervisor,
    AppColors colors,
    bool isRtl,
    AppLocalizations l10n,
  ) {
    if (isSupervisor) {
      return SizedBox(
        height: 52,
        width: double.infinity,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: colors.accent,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            elevation: 2,
          ),
          icon: const Icon(Icons.qr_code_scanner_rounded, size: 22),
          label: Text(
            l10n.supervisorEarlyScan,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          onPressed: () {
            HapticFeedback.mediumImpact();
            widget.onNavigateTab?.call(2);
          },
        ),
      );
    }

    return Container(
      height: 52,
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.surfaceRaised,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.lock_clock_rounded,
              size: 18,
              color: colors.textSecondary,
            ),
            const SizedBox(width: 8),
            Text(
              l10n.scanningOpensAtStart,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveScanButton(
    BuildContext context,
    LocalEvent event,
    StaffCapabilitiesProvider capProvider,
    AppColors colors,
    bool isRtl,
  ) {
    final canScan = capProvider.can('scan_tickets', event.id);

    return Column(
      children: [
        SizedBox(
          height: 54,
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: canScan ? colors.accent : colors.surfaceRaised,
              foregroundColor: canScan ? Colors.white : colors.textSecondary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: canScan ? 3 : 0,
            ),
            icon: const Icon(Icons.qr_code_scanner_rounded, size: 24),
            label: Text(
              isRtl ? 'مسح تذاكر QR' : 'Scan QR Ticket',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.2,
              ),
            ),
            onPressed: canScan
                ? () {
                    HapticFeedback.mediumImpact();
                    widget.onNavigateTab?.call(2);
                  }
                : null,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  side: BorderSide(color: colors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  backgroundColor: colors.surface,
                ),
                icon: Icon(
                  Icons.search_rounded,
                  size: 18,
                  color: colors.textPrimary,
                ),
                label: Text(
                  isRtl ? 'بحث يدوي' : 'Manual Lookup',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: colors.textPrimary,
                  ),
                ),
                onPressed: () {
                  HapticFeedback.lightImpact();
                  ManualLookupSheet.show(context, eventId: event.id);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLiveAttendanceKpis(
    BuildContext context,
    AppDatabase db,
    LocalEvent event,
    CheckInSyncService checkInSync,
    AppColors colors,
    bool isRtl,
    AppLocalizations l10n,
  ) {
    return StreamBuilder<List<LocalEventGuest>>(
      stream: db.watchGuestsForEvent(event.id),
      builder: (context, guestSnapshot) {
        final guests = guestSnapshot.data ?? [];
        final checkedInPeople = guests
            .where((g) => g.isCheckedIn)
            .fold<int>(0, (sum, g) => sum + 1 + g.allowedCompanions);
        final totalConfirmedPeople = guests
            .where((g) => g.rsvpStatus == 'confirmed')
            .fold<int>(0, (sum, g) => sum + 1 + g.allowedCompanions);
        final remainingPeople = totalConfirmedPeople > checkedInPeople
            ? totalConfirmedPeople - checkedInPeople
            : 0;

        return StreamBuilder<List<LocalCheckInLog>>(
          stream: db.watchCheckInLogsForEvent(event.id),
          builder: (context, logSnapshot) {
            final logs = logSnapshot.data ?? [];
            final fifteenMinsAgo = DateTime.now().subtract(
              const Duration(minutes: 15),
            );
            final recentScans15m = logs
                .where((l) => l.timestamp.isAfter(fifteenMinsAgo))
                .fold<int>(0, (sum, l) => sum + 1 + l.companionsCount);

            return Row(
              children: [
                Expanded(
                  child: _buildKpiBox(
                    label: isRtl ? 'حضروا' : 'Checked In',
                    value: '$checkedInPeople',
                    color: colors.success,
                    colors: colors,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildKpiBox(
                    label: isRtl ? 'المتبقي' : 'Remaining',
                    value: '$remainingPeople',
                    color: colors.accent,
                    colors: colors,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildKpiBox(
                    label: l10n.arrivalRate15m,
                    value: '+$recentScans15m',
                    color: const Color(0xFF00B894),
                    colors: colors,
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildKpiBox({
    required String label,
    required String value,
    required Color color,
    required AppColors colors,
  }) {
    return ElevatedFieldCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(fontSize: 10.5, color: colors.textSecondary),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentArrivalsFeed(
    BuildContext context,
    AppDatabase db,
    LocalEvent event,
    AppColors colors,
    bool isRtl,
    AppLocalizations l10n,
  ) {
    return StreamBuilder<List<LocalCheckInLog>>(
      stream: db.watchCheckInLogsForEvent(event.id),
      builder: (context, snapshot) {
        final logs = (snapshot.data ?? []).take(10).toList();

        return ElevatedFieldCard(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.history_rounded,
                          size: 18,
                          color: colors.accent,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          l10n.recentArrivals,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: colors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    if (logs.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colors.success.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${logs.length}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: colors.success,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (logs.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: Text(
                        l10n.noRecentArrivals,
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  )
                else
                  Column(
                    children: logs.map((log) {
                      final timeStr = DateFormat(
                        'h:mm a',
                      ).format(log.timestamp);
                      final gateStr = log.gateName.isNotEmpty
                          ? log.gateName
                          : (isRtl ? 'البوابة' : 'Gate');

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: colors.success.withValues(
                                alpha: 0.15,
                              ),
                              child: Icon(
                                Icons.check,
                                size: 14,
                                color: colors.success,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    log.guestName.isNotEmpty
                                        ? log.guestName
                                        : (log.guestId != null
                                            ? '${isRtl ? "ضيف" : "Guest"} #${log.guestId}'
                                            : '${isRtl ? "دخول جماعي" : "Pass Entry"} (${log.partySize})'),
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: colors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    '$gateStr • $timeStr',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (log.companionsCount > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.accent.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  '+${log.companionsCount}',
                                  style: TextStyle(
                                    fontSize: 10,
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

  Widget _buildAfterStageSummary(
    BuildContext context,
    AppDatabase db,
    LocalEvent event,
    AppColors colors,
    bool isRtl,
    AppLocalizations l10n,
    AuthProvider auth,
  ) {
    return StreamBuilder<List<LocalEventGuest>>(
      stream: db.watchGuestsForEvent(event.id),
      builder: (context, guestSnapshot) {
        final guests = guestSnapshot.data ?? [];
        final arrivedCount = guests.where((g) => g.isCheckedIn).length;
        final totalConfirmed = guests
            .where((g) => g.rsvpStatus == 'confirmed')
            .length;
        final noShowCount = (totalConfirmed - arrivedCount).clamp(
          0,
          totalConfirmed,
        );

        return StreamBuilder<List<LocalTask>>(
          stream: db.watchTasksForEvent(event.id),
          builder: (context, taskSnapshot) {
            final tasks = taskSnapshot.data ?? [];
            final doneTasks = tasks.where((t) => t.isCompleted).length;

            return StreamBuilder<LocalEventAssignment?>(
              stream: db.watchAssignmentForEvent(event.id),
              builder: (context, assignSnapshot) {
                final myStaffId = assignSnapshot.data?.staffId;
                return StreamBuilder<List<LocalCheckInLog>>(
                  stream: db.watchCheckInLogsForEvent(event.id),
                  builder: (context, logSnapshot) {
                    final logs = logSnapshot.data ?? [];
                    final myName = auth.fullName ?? auth.username ?? '';
                    final scansByMe = logs
                        .where(
                          (l) =>
                              (myStaffId != null && l.staffId == myStaffId) ||
                              (myName.isNotEmpty && l.staffName == myName),
                        )
                        .length;

                    return ElevatedFieldCard(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.summarize_rounded,
                                  size: 20,
                                  color: colors.accent,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  l10n.summaryWrapUp,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: colors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildKpiBox(
                                    label: l10n.totalArrived,
                                    value: '$arrivedCount',
                                    color: colors.success,
                                    colors: colors,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildKpiBox(
                                    label: l10n.noShows,
                                    value: '$noShowCount',
                                    color: colors.warning,
                                    colors: colors,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildKpiBox(
                                    label: l10n.scansByMe,
                                    value: '$scansByMe',
                                    color: colors.accent,
                                    colors: colors,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildKpiBox(
                                    label: l10n.tasksDone,
                                    value: '$doneTasks/${tasks.length}',
                                    color: const Color(0xFF00B894),
                                    colors: colors,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  // -------------------------------------------------------------
  // SECTION: GUESTS (EMBEDDED GUEST LIST, SEARCH & CAPABILITY GATED)
  // -------------------------------------------------------------
  Widget _buildGuestsSection(
    BuildContext context,
    AppDatabase db,
    LocalEvent event,
    AppColors colors,
    bool isRtl,
    AppLocalizations l10n,
    StaffCapabilitiesProvider capProvider,
  ) {
    if (!capProvider.can('view_guests', event.id)) {
      return Padding(
        padding: const EdgeInsets.only(top: 24),
        child: AppEmptyState(
          icon: Icons.lock_outline_rounded,
          title: isRtl ? 'عرض الضيوف غير متاح' : 'Guest List Restricted',
          description: isRtl
              ? 'ليس لديك صلاحية عرض قائمة الضيوف في هذه الفعالية. يرجى التواصل مع مشرفك.'
              : 'You do not have permission to view guests for this event.',
        ),
      );
    }

    final canViewPhones = capProvider.can('view_phone_numbers', event.id);
    final canCheckIn =
        capProvider.can('scan_tickets', event.id) ||
        capProvider.can('manual_checkin', event.id);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Search bar
        AppTextField(
          name: 'guest_search',
          controller: _guestSearchController,
          hintText: l10n.searchGuestsHint,
          prefixIcon: Icons.search_rounded,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),

        // Filter chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              AppFilterChip(
                label: l10n.guestFilterAll,
                isSelected: _guestFilter == 'all',
                onTap: () => setState(() => _guestFilter = 'all'),
              ),
              const SizedBox(width: 8),
              AppFilterChip(
                label: l10n.guestFilterArrived,
                isSelected: _guestFilter == 'arrived',
                onTap: () => setState(() => _guestFilter = 'arrived'),
              ),
              const SizedBox(width: 8),
              AppFilterChip(
                label: l10n.guestFilterNotArrived,
                isSelected: _guestFilter == 'not_arrived',
                onTap: () => setState(() => _guestFilter = 'not_arrived'),
              ),
              const SizedBox(width: 8),
              AppFilterChip(
                label: l10n.guestFilterConfirmed,
                isSelected: _guestFilter == 'confirmed',
                onTap: () => setState(() => _guestFilter = 'confirmed'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        StreamBuilder<List<LocalEventGuest>>(
          stream: db.watchGuestsForEvent(event.id),
          builder: (context, snapshot) {
            final allGuests = snapshot.data ?? [];
            final query = _guestSearchController.text.trim().toLowerCase();

            final filtered = allGuests.where((g) {
              if (query.isNotEmpty) {
                final matchName = g.name.toLowerCase().contains(query);
                final matchPhone = g.phone.toLowerCase().contains(query);
                if (!matchName && !matchPhone) return false;
              }
              if (_guestFilter == 'arrived' && !g.isCheckedIn) return false;
              if (_guestFilter == 'not_arrived' && g.isCheckedIn) return false;
              if (_guestFilter == 'confirmed' && g.rsvpStatus != 'confirmed') {
                return false;
              }
              return true;
            }).toList();

            if (filtered.isEmpty) {
              return Padding(
                padding: const EdgeInsets.only(top: 24),
                child: Center(
                  child: Text(
                    isRtl ? 'لا توجد نتائج مطابقة' : 'No matching guests found',
                    style: TextStyle(color: colors.textSecondary, fontSize: 13),
                  ),
                ),
              );
            }

            return RepaintBoundary(
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: filtered.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final guest = filtered[index];
                  final displayPhone = canViewPhones
                      ? guest.phone
                      : (guest.phone.length > 6
                            ? '${guest.phone.substring(0, 3)}****${guest.phone.substring(guest.phone.length - 3)}'
                            : '••••••••');

                  return ElevatedFieldCard(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: guest.isCheckedIn
                                ? colors.success.withValues(alpha: 0.15)
                                : colors.surfaceRaised,
                            child: Icon(
                              guest.isCheckedIn
                                  ? Icons.check_circle_rounded
                                  : Icons.person_outline_rounded,
                              size: 18,
                              color: guest.isCheckedIn
                                  ? colors.success
                                  : colors.textSecondary,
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
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: colors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  displayPhone,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: colors.textSecondary,
                                  ),
                                ),
                                if (guest.tableNumber?.isNotEmpty == true) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    '${isRtl ? "طاولة:" : "Table:"} ${guest.tableNumber}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: colors.accent,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (canCheckIn)
                            IconButton(
                              icon: Icon(
                                guest.isCheckedIn
                                    ? Icons.undo_rounded
                                    : Icons.check_circle_outline_rounded,
                                color: guest.isCheckedIn
                                    ? colors.warning
                                    : colors.success,
                              ),
                              tooltip: guest.isCheckedIn
                                  ? l10n.undoCheckIn
                                  : 'Check-In',
                              onPressed: () async {
                                HapticFeedback.lightImpact();
                                if (guest.isCheckedIn) {
                                  await db.markGuestNotCheckedIn(guest.id);
                                } else {
                                  await db.markGuestCheckedIn(guest.qrToken);
                                }
                              },
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // SECTION: TASKS (EMBEDDED TASKS LIST)
  // -------------------------------------------------------------
  Widget _buildTasksSection(
    BuildContext context,
    AppDatabase db,
    LocalEvent event,
    AppColors colors,
    bool isRtl,
    AppLocalizations l10n,
    AuthProvider auth,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Task filter chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              AppFilterChip(
                label: isRtl ? 'الكل' : 'All',
                isSelected: _taskFilter == 'all',
                onTap: () => setState(() => _taskFilter = 'all'),
              ),
              const SizedBox(width: 8),
              AppFilterChip(
                label: isRtl ? 'مهامي' : 'My Tasks',
                isSelected: _taskFilter == 'mine',
                onTap: () => setState(() => _taskFilter = 'mine'),
              ),
              const SizedBox(width: 8),
              AppFilterChip(
                label: isRtl ? 'غير مسندة' : 'Unassigned',
                isSelected: _taskFilter == 'unassigned',
                onTap: () => setState(() => _taskFilter = 'unassigned'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        StreamBuilder<LocalEventAssignment?>(
          stream: db.watchAssignmentForEvent(event.id),
          builder: (context, assignSnapshot) {
            final myStaffId = assignSnapshot.data?.staffId;
            return StreamBuilder<List<LocalTask>>(
              stream: db.watchTasksForEvent(event.id),
              builder: (context, snapshot) {
                final tasks = snapshot.data ?? [];

                final filtered = tasks.where((t) {
                  if (_taskFilter == 'mine' &&
                      (myStaffId == null || t.assignedToId != myStaffId)) {
                    return false;
                  }
                  if (_taskFilter == 'unassigned' && t.assignedToId != null) {
                    return false;
                  }
                  return true;
                }).toList();

                if (filtered.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: Center(
                      child: Text(
                        l10n.noAssignedTasks,
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  );
                }

                return RepaintBoundary(
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final task = filtered[index];

                      return ElevatedFieldCard(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              IconButton(
                                icon: Icon(
                                  task.isCompleted
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_unchecked_rounded,
                                  color: task.isCompleted
                                      ? colors.success
                                      : colors.textSecondary,
                                ),
                                onPressed: () async {
                                  HapticFeedback.lightImpact();
                                  await (db.update(
                                    db.tasksTable,
                                  )..where((t) => t.id.equals(task.id))).write(
                                    TasksTableCompanion(
                                      isCompleted: Value(!task.isCompleted),
                                      completedAt: Value(
                                        !task.isCompleted
                                            ? DateTime.now()
                                            : null,
                                      ),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      task.title,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: task.isCompleted
                                            ? colors.textSecondary
                                            : colors.textPrimary,
                                        decoration: task.isCompleted
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                    if (task.dueDate != null) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        DateFormat(
                                          'MMM d, h:mm a',
                                        ).format(task.dueDate!),
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: colors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.accent.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  task.priority.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: colors.accent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // SECTION: TEAM (TEAMMATES ON GATES & SUPERVISOR GATES OVERVIEW)
  // -------------------------------------------------------------
  Widget _buildTeamSection(
    BuildContext context,
    AppDatabase db,
    LocalEvent event,
    AppColors colors,
    bool isRtl,
    AppLocalizations l10n,
    bool isSupervisor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isSupervisor) ...[
          _buildSupervisorGatesOverview(context, db, event.id, colors, isRtl),
          const SizedBox(height: 16),
        ],

        Text(
          isRtl ? 'جميع موظفي الفعالية' : 'All Event Staff',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),

        StreamBuilder<List<LocalEventAssignment>>(
          stream: db.watchAssignmentsForEvent(event.id),
          builder: (context, snapshot) {
            final assignments = snapshot.data ?? [];
            if (assignments.isEmpty) {
              return Padding(
                padding: const EdgeInsets.only(top: 24),
                child: Center(
                  child: Text(
                    isRtl
                        ? 'لا يوجد موظفون مسجلون لهذه الفعالية'
                        : 'No staff registered for this event',
                    style: TextStyle(color: colors.textSecondary, fontSize: 13),
                  ),
                ),
              );
            }

            // Group by gate
            final grouped = <String, List<LocalEventAssignment>>{};
            for (final a in assignments) {
              final gate = a.gateName.isNotEmpty
                  ? a.gateName
                  : (isRtl ? 'البوابة الرئيسية' : 'Main Gate');
              grouped.putIfAbsent(gate, () => []).add(a);
            }

            return RepaintBoundary(
              child: Column(
                children: grouped.entries.map((entry) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ElevatedFieldCard(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.meeting_room_outlined,
                                  size: 16,
                                  color: colors.accent,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  entry.key,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: colors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ...entry.value.map((staff) {
                              final isDeclined =
                                  staff.responseStatus == 'declined';

                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 13,
                                      backgroundColor: isDeclined
                                          ? const Color(
                                              0xFFE74C3C,
                                            ).withValues(alpha: 0.15)
                                          : colors.accent.withValues(
                                              alpha: 0.15,
                                            ),
                                      child: Text(
                                        staff.staffName.isNotEmpty
                                            ? staff.staffName[0]
                                            : 'S',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: isDeclined
                                              ? const Color(0xFFE74C3C)
                                              : colors.accent,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        staff.staffName,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: isDeclined
                                              ? colors.textSecondary
                                              : colors.textPrimary,
                                          decoration: isDeclined
                                              ? TextDecoration.lineThrough
                                              : null,
                                        ),
                                      ),
                                    ),
                                    if (isDeclined)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(
                                            0xFFE74C3C,
                                          ).withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                        child: Text(
                                          isRtl ? 'معتذر' : 'Declined',
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFFE74C3C),
                                          ),
                                        ),
                                      )
                                    else if (staff.staffPhone.isNotEmpty) ...[
                                      IconButton(
                                        icon: Icon(
                                          Icons.phone_outlined,
                                          size: 16,
                                          color: colors.accent,
                                        ),
                                        onPressed: () =>
                                            ExternalLauncher.openPhone(
                                              staff.staffPhone,
                                              context: context,
                                            ),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.chat_bubble_outline_rounded,
                                          size: 16,
                                          color: Color(0xFF25D366),
                                        ),
                                        onPressed: () =>
                                            ExternalLauncher.openWhatsAppChat(
                                              staff.staffPhone,
                                              '',
                                              context: context,
                                            ),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildSupervisorGatesOverview(
    BuildContext context,
    AppDatabase db,
    int eventId,
    AppColors colors,
    bool isRtl,
  ) {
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
    AppColors colors,
    bool isRtl,
  ) {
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
