import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/widgets/app_toast.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/providers/auth_provider.dart';
import '../../../../routing/app_router.dart';
import '../../../../core/widgets/always_right_fab_location.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_progress_bar.dart';
import '../../../../core/widgets/app_pull_to_refresh.dart';
import '../../../../core/widgets/elevated_card.dart';
import '../../../../core/widgets/role_gate.dart';
import '../../data/models/dashboard_model.dart';
import '../../data/models/event_summary_model.dart';
import '../../data/services/check_in_sync_service.dart';
import '../dialogs/create_event_dialog.dart';
import '../dialogs/create_venue_dialog.dart';
import '../dialogs/event_selector_dialog.dart';
import '../dialogs/event_summary_dialog.dart';
import '../dialogs/event_venue_dialog.dart';
import '../dialogs/manual_lookup_dialog.dart';
import '../dialogs/needs_attention_dialog.dart';
import '../dialogs/tasks_and_shift_dialog.dart';
import '../providers/dashboard_provider.dart';
import '../providers/navigation_provider.dart';
import '../widgets/hub_tiles_grid.dart';
import 'qr_scanner_view.dart';

class DashboardView extends StatefulWidget {
  const DashboardView({super.key});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DashboardProvider>().loadDashboard();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final authProvider = context.watch<AuthProvider>();
    final dashProvider = context.watch<DashboardProvider>();
    final syncService = context.watch<CheckInSyncService>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final bgColor = isDark ? const Color(0xFF18191A) : const Color(0xFFF0F2F5);
    final cardBg = isDark ? const Color(0xFF242526) : Colors.white;
    final cardBorder = isDark
        ? const Color(0xFF3E4042)
        : const Color(0xFFE4E6EB);
    final textPrimary = isDark
        ? const Color(0xFFE4E6EB)
        : const Color(0xFF050505);
    final textSecondary = isDark
        ? const Color(0xFFB0B3B8)
        : const Color(0xFF65676B);

    final selectedEvent = dashProvider.selectedEvent;
    final data = dashProvider.dashboardData;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: cardBg,
        elevation: 0,
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'GuestFlow',
                  style: TextStyle(
                    color: textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF8B6BF7).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    authProvider.displayWorkspace,
                    style: const TextStyle(
                      color: Color(0xFF8B6BF7),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            GestureDetector(
              onTap: () {
                if (dashProvider.events.isNotEmpty) {
                  EventSelectorDialog.show(
                    context,
                    events: dashProvider.events,
                    selectedEvent: selectedEvent,
                    onSelect: (ev) => dashProvider.selectEvent(ev),
                  );
                } else if (authProvider.isOwner) {
                  CreateEventDialog.show(context);
                }
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      selectedEvent?.title ??
                          (authProvider.isOwner
                              ? l10n.step2CreateFirstEvent
                              : l10n.noEventsTitle),
                      style: TextStyle(color: textSecondary, fontSize: 12),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    dashProvider.events.isNotEmpty
                        ? Icons.keyboard_arrow_down_rounded
                        : (authProvider.isOwner
                            ? Icons.add_rounded
                            : Icons.info_outline_rounded),
                    size: 16,
                    color: textSecondary,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          // Connectivity and sync indicator
          StreamBuilder<int>(
            stream: syncService.watchPendingScansCount(),
            builder: (context, snapshot) {
              final pendingCount = snapshot.data ?? 0;
              final isOnline = syncService.isOnline;

              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isOnline
                          ? (pendingCount > 0
                                ? const Color(
                                    0xFFF39C12,
                                  ).withValues(alpha: 0.15)
                                : const Color(
                                    0xFF00B894,
                                  ).withValues(alpha: 0.15))
                          : const Color(0xFFE74C3C).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isOnline
                                ? (pendingCount > 0
                                      ? const Color(0xFFF39C12)
                                      : const Color(0xFF00B894))
                                : const Color(0xFFE74C3C),
                          ),
                        ),
                        if (pendingCount > 0) ...[
                          const SizedBox(width: 6),
                          Text(
                            '$pendingCount pending',
                            style: TextStyle(
                              color: isOnline
                                  ? const Color(0xFFF39C12)
                                  : const Color(0xFFE74C3C),
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: dashProvider.isLoading
          ? _buildLoadingSkeleton(isDark)
          : AppPullToRefresh(
              onRefresh: () => dashProvider.refresh(),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                children: [
                  // 0. Top Hub Tiles (Events & Venues)
                  HubTilesGrid(
                    hubSummary: data?.hubSummary,
                    selectedEvent: selectedEvent,
                    isOwner: authProvider.isOwner,
                    onOpenEvents: () =>
                        context.read<NavigationProvider>().setIndex(1),
                    onOpenVenues: () => context.push('/venues'),
                  ),
                  const SizedBox(height: 16),

                  // 1. Hero Welcome & Lifecycle Banner
                  _buildHeroBanner(
                    context,
                    authProvider,
                    selectedEvent,
                    isDark,
                  ),
                  const SizedBox(height: 16),

                  if (_buildSetupChecklistCard(
                        context,
                        authProvider.isOwner,
                        selectedEvent,
                        data,
                        isDark,
                      ) !=
                      null)
                    _buildSetupChecklistCard(
                      context,
                      authProvider.isOwner,
                      selectedEvent,
                      data,
                      isDark,
                    )!,

                  // 2. 2-Column Responsive Metric Tiles Grid
                  _buildTwoColumnGrid(
                    context,
                    selectedEvent,
                    data,
                    cardBg,
                    cardBorder,
                    textPrimary,
                    textSecondary,
                    isDark,
                  ),
                  const SizedBox(height: 20),

                  // 3. Quick Actions
                  _buildQuickActions(
                    context,
                    authProvider,
                    selectedEvent,
                    isDark,
                  ),
                ],
              ),
            ),
      floatingActionButton: selectedEvent != null
          ? StreamBuilder<int>(
              stream: syncService.watchPendingScansCount(),
              builder: (context, snapshot) {
                final pendingCount = snapshot.data ?? 0;

                return Tooltip(
                  message: l10n.scanTicketTooltip,
                  child: InkWell(
                    onLongPress: () {
                      ManualLookupDialog.show(context, selectedEvent.id);
                    },
                    borderRadius: BorderRadius.circular(30),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF6C4CE8), Color(0xFF8B6BF7)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(
                              0xFF6C4CE8,
                            ).withValues(alpha: 0.4),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.qr_code_scanner_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            l10n.scanTicket,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          if (pendingCount > 0) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE74C3C),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '$pendingCount',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            )
          : (authProvider.isOwner
              ? FloatingActionButton.extended(
                  heroTag: 'dashboard_create_event_fab',
                  onPressed: () => CreateEventDialog.show(context),
                  backgroundColor: const Color(0xFF7C3AED),
                  icon: const Icon(Icons.add_rounded, color: Colors.white),
                  label: Text(
                    l10n.createFirstEventBtn,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                )
              : null),
      floatingActionButtonLocation: const AlwaysRightFloatFabLocation(offsetY: 70),
    );
  }

  Widget _buildHeroBanner(
    BuildContext context,
    AuthProvider auth,
    EventSummaryModel? event,
    bool isDark,
  ) {
    final l10n = AppLocalizations.of(context)!;
    String lifecycleText = l10n.eventDashboard;
    if (event != null) {
      if (event.isLive) {
        lifecycleText = l10n.eventLiveNow;
      } else if (event.isUpcoming) {
        final diff = event.date.difference(DateTime.now()).inDays;
        lifecycleText = diff <= 0
            ? l10n.startsToday
            : l10n.startsInDays(diff);
      } else if (event.isFinished) {
        lifecycleText = l10n.postEventWrapUp;
      }
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF5B3BD4), const Color(0xFF7C5CFC)]
              : [const Color(0xFF6C4CE8), const Color(0xFF8B6BF7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(
              0xFF6C4CE8,
            ).withValues(alpha: isDark ? 0.4 : 0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                lifecycleText.toUpperCase(),
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  (auth.role ?? 'User').toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            event?.title ?? l10n.welcomeBack,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            event?.venueName.isNotEmpty == true
                ? event!.venueName
                : (auth.isOwner ? l10n.step2CreateFirstEventDesc : l10n.venueTbd),
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildTwoColumnGrid(
    BuildContext context,
    EventSummaryModel? event,
    DashboardModel? data,
    Color cardBg,
    Color cardBorder,
    Color textPrimary,
    Color textSecondary,
    bool isDark,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final isOwner = context.read<AuthProvider>().isOwner;
    final counts = data?.counts ?? const DashboardCounts();
    final percentages = data?.percentages ?? const DashboardPercentages();
    final attentionItems = data?.needsAttention ?? const [];
    final tasks = data?.myTasks ?? const [];
    final shift = data?.myShift;

    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = (constraints.maxWidth - 12) / 2;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            // Tile 1: Active Event & Venue
            SizedBox(
              width: itemWidth,
              child: InkWell(
                onTap: () {
                  if (event != null) {
                    EventVenueDialog.show(context, event);
                  } else if (isOwner) {
                    CreateEventDialog.show(context);
                  } else {
                    AppToast.info(context, l10n.noAssignedEventsStaff);
                  }
                },
                borderRadius: BorderRadius.circular(16),
                child: ElevatedFieldCard(
                  backgroundColor: cardBg,
                  borderRadius: 16,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Icon(
                            Icons.location_on_rounded,
                            color: Color(0xFF8B6BF7),
                            size: 20,
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: (event?.isLive ?? false)
                                  ? const Color(
                                      0xFF00B894,
                                    ).withValues(alpha: 0.15)
                                  : const Color(
                                      0xFF8B6BF7,
                                    ).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              event != null
                                  ? event.status.toUpperCase()
                                  : '0',
                              style: TextStyle(
                                color: (event?.isLive ?? false)
                                    ? const Color(0xFF00B894)
                                    : const Color(0xFF8B6BF7),
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        event != null
                            ? (event.venueName.isNotEmpty
                                ? event.venueName
                                : l10n.venueTbd)
                            : l10n.noEventsTitle,
                        style: TextStyle(
                          color: textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        event != null
                            ? '${event.date.day}/${event.date.month} • ${l10n.detailsArrow}'
                            : (isOwner
                                ? l10n.createFirstEventBtn
                                : l10n.noAssignedEventsStaff),
                        style: TextStyle(color: textSecondary, fontSize: 11),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Tile 2: Attendance & RSVP Progress
            SizedBox(
              width: itemWidth,
              child: InkWell(
                onTap: () {
                  if (event != null) {
                    EventSummaryDialog.show(
                      context,
                      event: event,
                      counts: counts,
                      percentages: percentages,
                    );
                  } else {
                    AppToast.info(context, l10n.noEventsTitle);
                  }
                },
                borderRadius: BorderRadius.circular(16),
                child: ElevatedFieldCard(
                  backgroundColor: cardBg,
                  borderRadius: 16,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Icon(
                            Icons.people_alt_rounded,
                            color: const Color(0xFF00B894),
                            size: 20,
                          ),
                          Text(
                            '${percentages.checkedInPct.toInt()}%',
                            style: const TextStyle(
                              color: Color(0xFF00B894),
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${counts.checkedIn} / ${counts.totalInvited}',
                        style: TextStyle(
                          color: textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      AppProgressBar(
                        totalSteps: 10,
                        currentStep: ((percentages.checkedInPct / 10).clamp(
                          0,
                          10,
                        )).toInt(),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.arrivedBreakdown,
                        style: TextStyle(color: textSecondary, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Tile 3: Needs Attention
            SizedBox(
              width: itemWidth,
              child: InkWell(
                onTap: () => NeedsAttentionDialog.show(context, attentionItems),
                borderRadius: BorderRadius.circular(16),
                child: ElevatedFieldCard(
                  backgroundColor: cardBg,
                  borderRadius: 16,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            color: attentionItems.isNotEmpty
                                ? const Color(0xFFE67E22)
                                : const Color(0xFF00B894),
                            size: 20,
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  (attentionItems.isNotEmpty
                                          ? const Color(0xFFE67E22)
                                          : const Color(0xFF00B894))
                                      .withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${attentionItems.length}',
                              style: TextStyle(
                                color: attentionItems.isNotEmpty
                                    ? const Color(0xFFE67E22)
                                    : const Color(0xFF00B894),
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        attentionItems.isNotEmpty
                            ? l10n.needsAttention
                            : l10n.allClear,
                        style: TextStyle(
                          color: textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        attentionItems.isNotEmpty
                            ? l10n.alertsPending(attentionItems.length)
                            : l10n.noPendingAlerts,
                        style: TextStyle(color: textSecondary, fontSize: 11),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Tile 4: My Tasks / Shift
            SizedBox(
              width: itemWidth,
              child: InkWell(
                onTap: () {
                  final isStaff = context.read<AuthProvider>().isStaff;
                  TasksAndShiftDialog.show(
                    context,
                    isStaff: isStaff,
                    shift: shift,
                    tasks: tasks,
                  );
                },
                borderRadius: BorderRadius.circular(16),
                child: ElevatedFieldCard(
                  backgroundColor: cardBg,
                  borderRadius: 16,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Icon(
                            Icons.assignment_turned_in_rounded,
                            color: Color(0xFF8B6BF7),
                            size: 20,
                          ),
                          Text(
                            '${tasks.where((t) => t.isCompleted).length}/${tasks.length}',
                            style: const TextStyle(
                              color: Color(0xFF8B6BF7),
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        shift != null ? shift.gateName : l10n.teamTasks,
                        style: TextStyle(
                          color: textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        shift != null
                            ? l10n.activeShiftView
                            : l10n.viewDuties,
                        style: TextStyle(color: textSecondary, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildQuickActions(
    BuildContext context,
    AuthProvider auth,
    EventSummaryModel? event,
    bool isDark,
  ) {
    final l10n = AppLocalizations.of(context)!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.quickActions,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              RoleGate(
                requireOwner: true,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: _buildActionChip(
                    icon: Icons.add_rounded,
                    label: l10n.createEvent,
                    onTap: () => CreateEventDialog.show(context),
                  ),
                ),
              ),
              RoleGate(
                requireOwner: true,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: _buildActionChip(
                    icon: Icons.add_business_rounded,
                    label: l10n.createVenue,
                    onTap: () => CreateVenueDialog.show(context),
                  ),
                ),
              ),
              RoleGate(
                requireOwner: true,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: _buildActionChip(
                    icon: Icons.person_add_rounded,
                    label: l10n.inviteStaff,
                    onTap: () => context.pushNewStaff(),
                  ),
                ),
              ),
              if (event != null) ...[
                _buildActionChip(
                  icon: Icons.qr_code_scanner_rounded,
                  label: l10n.scanTicket,
                  onTap: () => QRScannerView.push(context, event.id),
                ),
                const SizedBox(width: 8),
                _buildActionChip(
                  icon: Icons.search_rounded,
                  label: l10n.gateLookup,
                  onTap: () => ManualLookupDialog.show(context, event.id),
                ),
                const SizedBox(width: 8),
                RoleGate(
                  requireOwner: true,
                  child: _buildActionChip(
                    icon: Icons.add_task_rounded,
                    label: l10n.addTask,
                    onTap: () {
                      // Opens Task creation dialog
                    },
                  ),
                ),
                const SizedBox(width: 8),
                _buildActionChip(
                  icon: Icons.info_outline_rounded,
                  label: l10n.venueInfo,
                  onTap: () => EventVenueDialog.show(context, event),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionChip({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return AppButton(
      label: label,
      icon: icon,
      isFullWidth: false,
      height: 38,
      borderRadius: 12,
      onPressed: onTap,
    );
  }

  Widget _buildLoadingSkeleton(bool isDark) {
    return const Center(
      child: CircularProgressIndicator(color: Color(0xFF8B6BF7)),
    );
  }

  Widget? _buildSetupChecklistCard(
    BuildContext context,
    bool isOwner,
    EventSummaryModel? event,
    DashboardModel? data,
    bool isDark,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final totalGuests = data?.counts.totalGuests ?? 0;
    final confirmedGuests = data?.counts.confirmedGuests ?? 0;

    // Case 1: No active event (0 events)
    if (event == null) {
      if (!isOwner) {
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF8B6BF7).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFF8B6BF7).withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF8B6BF7).withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.info_outline_rounded,
                  color: Color(0xFF8B6BF7),
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  l10n.noAssignedEventsStaff,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            ],
          ),
        );
      }

      // Owner setup card: Create first event
      return Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF7C3AED).withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFF7C3AED).withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF7C3AED).withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.event_available_rounded,
                color: Color(0xFF7C3AED),
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.step2CreateFirstEvent,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.step2CreateFirstEventDesc,
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            AppButton(
              label: l10n.createFirstEventBtn,
              icon: Icons.add_rounded,
              isFullWidth: false,
              height: 38,
              onPressed: () {
                CreateEventDialog.show(context);
              },
            ),
          ],
        ),
      );
    }

    if (!isOwner) return null;

    // Case 2: Event exists but 0 guests
    if (totalGuests == 0) {
      return Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF7C3AED).withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFF7C3AED).withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF7C3AED).withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.group_add_rounded,
                color: Color(0xFF7C3AED),
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.setupAddGuestsTitle,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.setupAddGuestsDesc,
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            AppButton(
              label: l10n.addGuestsBtn,
              isFullWidth: false,
              height: 38,
              onPressed: () {
                AppToast.info(
                  context,
                  'Navigate to Guests tab to import or add guests',
                );
              },
            ),
          ],
        ),
      );
    }

    // Case 3: Guests exist but none confirmed / invitations pending
    if (totalGuests > 0 && confirmedGuests == 0) {
      return Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF00B894).withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFF00B894).withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF00B894).withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.send_rounded,
                color: Color(0xFF00B894),
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.setupReadyToInviteTitle,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.setupReadyToInviteDesc(totalGuests),
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            AppButton(
              label: l10n.sendInvitesBtn,
              isFullWidth: false,
              height: 38,
              onPressed: () {
                AppToast.info(context, 'Opening invitations review screen...');
              },
            ),
          ],
        ),
      );
    }

    return null;
  }
}
