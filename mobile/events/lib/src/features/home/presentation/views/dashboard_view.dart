import 'dart:async';
import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/widgets/app_toast.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/providers/auth_provider.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/layout/shell_insets.dart';
import '../../../../core/network/connectivity/action_policy.dart';
import '../../../../core/network/connectivity/connectivity_gate.dart';
import '../../../../core/network/connectivity/connectivity_monitor.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/countdown_formatter.dart';
import '../../../../routing/app_router.dart';
import '../../../../core/widgets/always_right_fab_location.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_progress_bar.dart';
import '../../../../core/widgets/app_pull_to_refresh.dart';
import '../../../../core/widgets/elevated_card.dart';
import '../../../../core/widgets/role_gate.dart';
import '../../../../core/widgets/sync_freshness_subtitle.dart';
import '../../data/models/attention_item_model.dart';
import '../../data/models/dashboard_model.dart';
import '../../data/models/event_summary_model.dart';
import '../../data/services/check_in_sync_service.dart';
import '../../../events/presentation/screens/event_details_screen.dart';
import '../../../invitations/presentation/screens/invitation_designer_screen.dart';
import '../../../invitations/presentation/widgets/send_invitations_sheet.dart';
import '../dialogs/create_venue_dialog.dart';
import '../dialogs/event_selector_dialog.dart';
import '../dialogs/event_summary_dialog.dart';
import '../dialogs/event_venue_dialog.dart';
import '../dialogs/manual_lookup_dialog.dart';
import '../dialogs/needs_attention_dialog.dart';
import '../dialogs/tasks_and_shift_dialog.dart';
import '../providers/dashboard_provider.dart';
import '../providers/navigation_provider.dart';
import '../widgets/dashboard_calendar_card.dart';
import '../widgets/hub_tiles_grid.dart';
import '../../../notifications/presentation/providers/notifications_provider.dart';
import 'qr_scanner_view.dart';

class DashboardView extends StatefulWidget {
  const DashboardView({super.key});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView>
    with WidgetsBindingObserver {
  static const int _realItemCount = 2;

  late final PageController _statusPageController;
  late final ValueNotifier<int> _statusPageIndexNotifier;
  Timer? _statusAutoScrollTimer;
  int _currentStatusPage = 0;
  bool _isUserInteractingWithStatus = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _statusPageController = PageController(initialPage: 0);
    _statusPageIndexNotifier = ValueNotifier<int>(0);
    _startStatusAutoScrollTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DashboardProvider>().loadDashboard();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _statusAutoScrollTimer?.cancel();
    _statusPageController.dispose();
    _statusPageIndexNotifier.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startStatusAutoScrollTimer();
    } else {
      _statusAutoScrollTimer?.cancel();
    }
  }

  void _startStatusAutoScrollTimer() {
    _statusAutoScrollTimer?.cancel();
    _statusAutoScrollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted ||
          _isUserInteractingWithStatus ||
          !_statusPageController.hasClients) {
        return;
      }
      final nextPage = (_currentStatusPage + 1) % _realItemCount;
      _statusPageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOutCubic,
      );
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
    // FAB is exclusively for gate staff accounts with an assigned event; hidden for organizer accounts
    final hasFab = authProvider.isStaff && selectedEvent != null;
    final baseInsets = ShellInsets.of(context);
    final insets = baseInsets.copyWith(fabVisible: hasFab);

    return ShellInsets(
      data: insets,
      child: Scaffold(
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
                    l10n.appTitle,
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
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: (isDark ? Colors.white : Colors.black).withValues(
                        alpha: 0.08,
                      ),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      (authProvider.role ?? 'Owner').toUpperCase(),
                      style: TextStyle(
                        color: textSecondary,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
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
                      onCreateEvent: () => context.pushNewEvent(),
                    );
                  } else if (authProvider.isOwner) {
                    context.pushNewEvent();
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
                    const SizedBox(width: 6),
                    Text(
                      '•',
                      style: TextStyle(
                        color: textSecondary.withValues(alpha: 0.5),
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Flexible(child: SyncFreshnessSubtitle()),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            // Notification bell with unread badge
            Builder(
              builder: (context) {
                final notifProvider = Provider.of<NotificationsProvider?>(
                  context,
                  listen: true,
                );
                final unread = notifProvider?.unreadCount ?? 0;
                return IconButton(
                  icon: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(Icons.notifications_outlined, size: 22),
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
                  tooltip: 'Notifications',
                  onPressed: () => context.push('/notifications'),
                );
              },
            ),

            // Connectivity pill: padded dot with expandable status, tap opens Settings
            StreamBuilder<int>(
              stream: syncService.watchPendingScansCount(),
              builder: (context, snapshot) {
                final pendingCount = snapshot.data ?? 0;
                final isOnline = syncService.isOnline;
                final isRtl = Directionality.of(context) == TextDirection.rtl;

                final statusText = !isOnline
                    ? (isRtl ? 'غير متصل' : 'Offline')
                    : (pendingCount > 0
                          ? '$pendingCount pending'
                          : (isRtl ? 'متصل' : 'Online'));

                final statusColor = isOnline
                    ? (pendingCount > 0
                          ? const Color(0xFFF39C12)
                          : const Color(0xFF00B894))
                    : const Color(0xFFE74C3C);

                return Padding(
                  padding: const EdgeInsetsDirectional.only(end: 12),
                  child: Center(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => context.push('/settings'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: statusColor.withValues(alpha: 0.28),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: statusColor,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              statusText,
                              style: TextStyle(
                                color: statusColor,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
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
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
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

                    // 2. Status Carousel (Responsive Metric Tiles & Calendar Overview Card)
                    _buildStatusCarousel(
                      context,
                      selectedEvent,
                      data,
                      cardBg,
                      cardBorder,
                      textPrimary,
                      textSecondary,
                      isDark,
                    ),
                    if (selectedEvent != null &&
                        selectedEvent.isEventPassMode &&
                        dashProvider.selectedEventPasses.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _buildPerPassBreakdownCard(
                        context,
                        selectedEvent,
                        dashProvider.selectedEventPasses,
                        dashProvider.selectedEventHosts,
                      ),
                    ] else if (selectedEvent != null &&
                        !selectedEvent.isEventPassMode &&
                        authProvider.isOwner) ...[
                      const SizedBox(height: 12),
                      _buildOptionalPersonalInvitesDesignCard(
                        context,
                        selectedEvent,
                      ),
                    ],
                    const SizedBox(height: 20),

                    // 3. Quick Actions
                    _buildQuickActions(
                      context,
                      authProvider,
                      selectedEvent,
                      isDark,
                    ),
                    const ShellScrollPadding(),
                  ],
                ),
              ),
        floatingActionButton: hasFab
            ? AnimatedScale(
                scale: MediaQuery.viewInsetsOf(context).bottom > 0 ? 0.0 : 1.0,
                duration: const Duration(milliseconds: 150),
                curve: Curves.easeOutCubic,
                child: StreamBuilder<int>(
                  stream: syncService.watchPendingScansCount(),
                  builder: (context, snapshot) {
                    final pendingCount = snapshot.data ?? 0;

                    return Tooltip(
                      message: l10n.scanTicketTooltip,
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(30),
                        child: InkWell(
                          onTap: () {
                            HapticFeedback.lightImpact();
                            QRScannerView.push(context, selectedEvent.id);
                          },
                          onLongPress: () {
                            HapticFeedback.mediumImpact();
                            ManualLookupDialog.show(context, selectedEvent.id);
                          },
                          borderRadius: BorderRadius.circular(30),
                          child: Ink(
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
                                  blurRadius: 18,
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
                                    letterSpacing: 0.2,
                                  ),
                                ),
                                if (pendingCount > 0) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE74C3C),
                                      borderRadius: BorderRadius.circular(10),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.2,
                                          ),
                                          blurRadius: 4,
                                          offset: const Offset(0, 1),
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      '$pendingCount',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              )
            : null,
        floatingActionButtonLocation: AlwaysRightFloatFabLocation.of(context),
      ),
    );
  }

  Widget _buildHeroBanner(
    BuildContext context,
    AuthProvider auth,
    EventSummaryModel? event,
    bool isDark,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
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

    if (event == null) {
      // Calm empty state when zero events
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: cardBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(
                  0xFF8B6BF7,
                ).withValues(alpha: isDark ? 0.20 : 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.event_note_rounded,
                color: Color(0xFF8B6BF7),
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.noEventsTitle,
                    style: TextStyle(
                      color: textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    auth.isOwner
                        ? l10n.step2CreateFirstEventDesc
                        : l10n.noAssignedEventsStaff,
                    style: TextStyle(color: textSecondary, fontSize: 11),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (auth.isOwner) ...[
              const SizedBox(width: 8),
              IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: const Color(
                    0xFF8B6BF7,
                  ).withValues(alpha: 0.15),
                  foregroundColor: const Color(0xFF8B6BF7),
                ),
                icon: const Icon(Icons.add_rounded, size: 20),
                tooltip: l10n.step2CreateFirstEvent,
                onPressed: () => context.pushNewEvent(),
              ),
            ],
          ],
        ),
      );
    }

    final countdownStr = EventCountdownFormatter.format(
      date: event.date,
      endsAt: event.endsAt,
      status: event.status,
      isArabic: isRtl,
    );

    final statusColor = event.isLive
        ? const Color(0xFF00B894)
        : event.isFinished
        ? Colors.grey
        : const Color(0xFF8B6BF7);

    final statusLabel = event.isLive
        ? (isRtl ? 'مباشر الآن' : 'Live Now')
        : event.isFinished
        ? (isRtl ? 'منتهية' : 'Finished')
        : (isRtl ? 'قادمة' : 'Upcoming');

    final dateStr =
        '${event.date.day}/${event.date.month} · ${event.date.hour.toString().padLeft(2, '0')}:${event.date.minute.toString().padLeft(2, '0')}';

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        EventDetailsScreen.push(
          context,
          eventId: event.id,
          initialEvent: event,
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: event.isLive
                ? const Color(
                    0xFF00B894,
                  ).withValues(alpha: isDark ? 0.45 : 0.35)
                : cardBorder,
            width: event.isLive ? 1.5 : 1,
          ),
          gradient: LinearGradient(
            colors: isDark
                ? [
                    (event.isLive
                            ? const Color(0xFF00B894)
                            : const Color(0xFF6C4CE8))
                        .withValues(alpha: 0.14),
                    cardBg,
                  ]
                : [
                    (event.isLive
                            ? const Color(0xFF00B894)
                            : const Color(0xFF6C4CE8))
                        .withValues(alpha: 0.08),
                    cardBg,
                  ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top Row: Status pill + Countdown + Chevron
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: statusColor,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        statusLabel,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    countdownStr,
                    style: TextStyle(
                      color: event.isLive
                          ? const Color(0xFF00B894)
                          : textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: textSecondary.withValues(alpha: 0.6),
                  size: 18,
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Event Title
            Text(
              event.title,
              style: TextStyle(
                color: textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: -0.2,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 10),

            // Bottom Info Row: Date/Time + Venue + Guests
            Row(
              children: [
                // Date & Time
                Icon(Icons.schedule_rounded, size: 14, color: textSecondary),
                const SizedBox(width: 4),
                Text(
                  dateStr,
                  style: TextStyle(color: textSecondary, fontSize: 11),
                ),
                const SizedBox(width: 12),

                // Venue
                Icon(
                  Icons.location_on_outlined,
                  size: 14,
                  color: textSecondary,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    event.effectiveVenueName.isNotEmpty
                        ? event.effectiveVenueName
                        : l10n.venueTbd,
                    style: TextStyle(color: textSecondary, fontSize: 11),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),

                // Guests / Pass Headcount Count
                Icon(
                  event.isEventPassMode
                      ? Icons.qr_code_2_rounded
                      : Icons.people_outline_rounded,
                  size: 14,
                  color: textSecondary,
                ),
                const SizedBox(width: 4),
                Builder(
                  builder: (context) {
                    final dashProv = context.read<DashboardProvider>();
                    final stats = dashProv.selectedEventPassStats;
                    final text = event.isEventPassMode
                        ? '${stats.totalEntered}/${stats.totalQuota ?? '∞'}'
                        : '${event.confirmedPeople}/${event.totalInvitedPeople}';
                    return Text(
                      text,
                      style: TextStyle(
                        color: textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCarousel(
    BuildContext context,
    EventSummaryModel? selectedEvent,
    DashboardModel? data,
    Color cardBg,
    Color cardBorder,
    Color textPrimary,
    Color textSecondary,
    bool isDark,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Listener(
          onPointerDown: (_) {
            _isUserInteractingWithStatus = true;
            _statusAutoScrollTimer?.cancel();
          },
          onPointerUp: (_) {
            _isUserInteractingWithStatus = false;
            _startStatusAutoScrollTimer();
          },
          onPointerCancel: (_) {
            _isUserInteractingWithStatus = false;
            _startStatusAutoScrollTimer();
          },
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (notification is ScrollStartNotification) {
                _isUserInteractingWithStatus = true;
                _statusAutoScrollTimer?.cancel();
              } else if (notification is ScrollEndNotification) {
                _isUserInteractingWithStatus = false;
                _startStatusAutoScrollTimer();
              }
              return false;
            },
            child: SizedBox(
              height: 250,
              child: PageView.builder(
                controller: _statusPageController,
                itemCount: _realItemCount,
                onPageChanged: (index) {
                  _currentStatusPage = index;
                  _statusPageIndexNotifier.value = index;
                },
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return _buildTwoColumnGrid(
                      context,
                      selectedEvent,
                      data,
                      cardBg,
                      cardBorder,
                      textPrimary,
                      textSecondary,
                      isDark,
                    );
                  } else {
                    return DashboardCalendarCard(
                      cardBg: cardBg,
                      cardBorder: cardBorder,
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                      isDark: isDark,
                    );
                  }
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder<int>(
          valueListenable: _statusPageIndexNotifier,
          builder: (context, activeIndex, _) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_realItemCount, (index) {
                final isActive = activeIndex == index;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (_statusPageController.hasClients) {
                      _statusPageController.animateToPage(
                        index,
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeInOutCubic,
                      );
                    }
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    height: 6,
                    width: isActive ? 18 : 6,
                    decoration: BoxDecoration(
                      color: isActive
                          ? const Color(0xFF8B6BF7)
                          : (isDark
                                ? const Color(0xFF3E4042)
                                : const Color(0xFFCED0D4)),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                );
              }),
            );
          },
        ),
      ],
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
                    context.pushNewEvent();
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
                              event != null ? event.status.toUpperCase() : '0',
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

            // Tile 2: Attendance & RSVP Progress (or Live Pass Headcount)
            SizedBox(
              width: itemWidth,
              child: Builder(
                builder: (context) {
                  final passStats = context.read<DashboardProvider>().selectedEventPassStats;
                  final isPassMode = event != null && event.isEventPassMode;
                  final passPct = isPassMode &&
                          passStats.totalQuota != null &&
                          passStats.totalQuota! > 0
                      ? ((passStats.totalEntered / passStats.totalQuota!) * 100)
                          .clamp(0.0, 100.0)
                      : 0.0;
                  final displayPct =
                      isPassMode ? passPct : percentages.checkedInPct;
                  final displayCount = isPassMode
                      ? '${passStats.totalEntered} / ${passStats.totalQuota ?? '∞'}'
                      : '${counts.checkedIn} / ${counts.totalInvited}';
                  final gs = event?.guestSummary;
                  final subtitleText = isPassMode
                      ? '${l10n.last15MinRateLabel}: ${passStats.last15MinEntered}'
                      : (event != null
                            ? '${l10n.statSent}: ${gs?.sent ?? 0} · ${l10n.rsvpAcceptedLabel}: ${gs?.confirmed ?? counts.confirmed} · ${l10n.rsvpDeclinedLabel}: ${gs?.declined ?? counts.declined} · ${l10n.rsvpNoReplyLabel}: ${gs?.pending ?? counts.awaiting}'
                            : l10n.arrivedBreakdown);

                  return InkWell(
                    onTap: () {
                      if (event != null && event.isEventPassMode) {
                        EventDetailsScreen.push(
                          context,
                          eventId: event.id,
                          initialEvent: event,
                          initialTabIndex: 1,
                        );
                      } else if (event != null) {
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
                                isPassMode
                                    ? Icons.qr_code_2_rounded
                                    : Icons.people_alt_rounded,
                                color: const Color(0xFF00B894),
                                size: 20,
                              ),
                              Text(
                                '${displayPct.toInt()}%',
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
                            displayCount,
                            style: TextStyle(
                              color: textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          AppProgressBar(
                            totalSteps: 10,
                            currentStep: ((displayPct / 10).clamp(0, 10)).toInt(),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            subtitleText,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: textSecondary, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            // Tile 3: Needs Attention
            SizedBox(
              width: itemWidth,
              child: Consumer<AppDatabase?>(
                builder: (context, db, _) {
                  if (db == null || event == null) {
                    return _buildAttentionCard(
                      context,
                      attentionItems,
                      cardBg,
                      textPrimary,
                      textSecondary,
                      l10n,
                    );
                  }

                  return StreamBuilder<List<LocalEventAssignment>>(
                    stream: db.watchAssignmentsForEvent(event.id),
                    builder: (context, snapshot) {
                      final assignments = snapshot.data ?? [];
                      final dynamicAlerts = List<AttentionItemModel>.from(
                        attentionItems,
                      );

                      final isArabic =
                          Localizations.localeOf(context).languageCode == 'ar';
                      final declined = assignments
                          .where((a) => a.responseStatus == 'declined')
                          .toList();
                      if (declined.isNotEmpty) {
                        dynamicAlerts.insert(
                          0,
                          AttentionItemModel(
                            type: 'staff_declined',
                            count: declined.length,
                            description: isArabic
                                ? '${declined.length} موظف اعتذر عن الحضور في ${event.title}'
                                : '${declined.length} staff declined in ${event.title}',
                            eventId: event.id,
                          ),
                        );
                      }

                      // Check for unstaffed gates
                      final gateStaffCounts = <String, int>{};
                      for (final a in assignments.where(
                        (a) => a.responseStatus != 'declined',
                      )) {
                        final gate = a.gateName.trim();
                        if (gate.isNotEmpty) {
                          gateStaffCounts[gate] =
                              (gateStaffCounts[gate] ?? 0) + 1;
                        }
                      }
                      for (final a in assignments) {
                        final gate = a.gateName.trim();
                        if (gate.isNotEmpty &&
                            (gateStaffCounts[gate] ?? 0) == 0) {
                          dynamicAlerts.add(
                            AttentionItemModel(
                              type: 'gate_no_staff',
                              count: 1,
                              description: isArabic
                                  ? 'بوابة $gate بدون موظف نشط في ${event.title}'
                                  : 'Gate $gate has no active staff in ${event.title}',
                              eventId: event.id,
                            ),
                          );
                          break;
                        }
                      }

                      return _buildAttentionCard(
                        context,
                        dynamicAlerts,
                        cardBg,
                        textPrimary,
                        textSecondary,
                        l10n,
                      );
                    },
                  );
                },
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
                        shift != null ? l10n.activeShiftView : l10n.viewDuties,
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

  Widget _buildAttentionCard(
    BuildContext context,
    List<AttentionItemModel> items,
    Color cardBg,
    Color textPrimary,
    Color textSecondary,
    AppLocalizations l10n,
  ) {
    return InkWell(
      onTap: () => NeedsAttentionDialog.show(context, items),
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
                  color: items.isNotEmpty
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
                        (items.isNotEmpty
                                ? const Color(0xFFE67E22)
                                : const Color(0xFF00B894))
                            .withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${items.length}',
                    style: TextStyle(
                      color: items.isNotEmpty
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
              items.isNotEmpty ? l10n.needsAttention : l10n.allClear,
              style: TextStyle(
                color: textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              items.isNotEmpty
                  ? l10n.alertsPending(items.length)
                  : l10n.noPendingAlerts,
              style: TextStyle(color: textSecondary, fontSize: 11),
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
    AuthProvider auth,
    EventSummaryModel? event,
    bool isDark,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final textPrimary = isDark
        ? const Color(0xFFE4E6EB)
        : const Color(0xFF050505);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            l10n.quickActions,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: textPrimary,
            ),
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              RoleGate(
                requireOwner: true,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: _buildActionChip(
                    context: context,
                    icon: Icons.add_rounded,
                    label: l10n.createEvent,
                    isDark: isDark,
                    onTap: () => context.pushNewEvent(),
                  ),
                ),
              ),
              RoleGate(
                requireOwner: true,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: _buildActionChip(
                    context: context,
                    icon: Icons.add_business_rounded,
                    label: l10n.createVenue,
                    isDark: isDark,
                    onTap: () => CreateVenueDialog.show(context),
                  ),
                ),
              ),
              RoleGate(
                requireOwner: true,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: _buildActionChip(
                    context: context,
                    icon: Icons.person_add_rounded,
                    label: l10n.inviteStaff,
                    isDark: isDark,
                    onTap: () => context.pushNewStaff(),
                  ),
                ),
              ),
              if (event != null) ...[
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: _buildActionChip(
                    context: context,
                    icon: Icons.qr_code_scanner_rounded,
                    label: l10n.scanTicket,
                    isDark: isDark,
                    accentColor: const Color(0xFF00B894),
                    onTap: () => QRScannerView.push(context, event.id),
                  ),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: _buildActionChip(
                    context: context,
                    icon: Icons.search_rounded,
                    label: l10n.gateLookup,
                    isDark: isDark,
                    onTap: () => ManualLookupDialog.show(context, event.id),
                  ),
                ),
                RoleGate(
                  requireOwner: true,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: _buildActionChip(
                      context: context,
                      icon: Icons.palette_outlined,
                      label: l10n.invitationQuickAction,
                      isDark: isDark,
                      onTap: () => _openInvitationDesigner(context, event),
                    ),
                  ),
                ),
                RoleGate(
                  requireOwner: true,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: _buildActionChip(
                      context: context,
                      icon: Icons.info_outline_rounded,
                      label: l10n.venueInfo,
                      isDark: isDark,
                      onTap: () => EventVenueDialog.show(context, event),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionChip({
    required BuildContext context,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required bool isDark,
    Color? accentColor,
  }) {
    final color = accentColor ?? const Color(0xFF8B6BF7);
    final textPrimary = isDark
        ? const Color(0xFFE4E6EB)
        : const Color(0xFF050505);

    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: isDark ? 0.12 : 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: color.withValues(alpha: isDark ? 0.28 : 0.20),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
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

    // Non-owner gate staff view
    if (event == null && !isOwner) {
      return Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF8B6BF7).withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFF8B6BF7).withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF8B6BF7).withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.info_outline_rounded,
                color: Color(0xFF8B6BF7),
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                l10n.noAssignedEventsStaff,
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
      );
    }

    if (!isOwner) return null;

    final int totalStepsCount;
    final int currentStep;
    final String stepTitle;
    final String stepDesc;
    final String stepActionLabel;
    final IconData stepIcon;
    final VoidCallback stepAction;

    if (event == null) {
      totalStepsCount = 4;
      currentStep = 2;
      stepTitle = l10n.step2CreateFirstEvent;
      stepDesc = l10n.step2CreateFirstEventDesc;
      stepActionLabel = l10n.createFirstEventBtn;
      stepIcon = Icons.add_rounded;
      stepAction = () => context.pushNewEvent();
    } else if (event.isDraft) {
      totalStepsCount = event.isEventPassMode ? 4 : 5;
      currentStep = event.wizardStep.clamp(1, totalStepsCount);
      stepTitle = 'Draft Event · Step $currentStep of $totalStepsCount';
      stepDesc = 'Continue setting up "${event.title}".';
      stepActionLabel = 'Continue Setup';
      stepIcon = Icons.edit_calendar_rounded;
      stepAction = () {
        if (event.draftId != null) {
          context.pushNewEvent(draftId: event.draftId);
        } else {
          context.pushEventSetup(event.id);
        }
      };
    } else if (event.isEventPassMode) {
      totalStepsCount = 4;
      final dashProv = context.read<DashboardProvider>();
      final hasHost = dashProv.selectedEventHosts.isNotEmpty;
      final hasDesign = event.invitationConfig.isNotEmpty;
      final hasSent =
          dashProv.selectedEventPasses.any((p) => p.pass.cardSentAt != null);

      if (!hasHost) {
        currentStep = 2;
        stepTitle = l10n.checklistAddHost;
        stepDesc = l10n.hostsSectionTitle;
        stepActionLabel = l10n.addHostBtn;
        stepIcon = Icons.person_add_outlined;
        stepAction = () => EventDetailsScreen.push(
              context,
              eventId: event.id,
              initialEvent: event,
              initialTabIndex: 1,
            );
      } else if (!hasDesign) {
        currentStep = 3;
        stepTitle = l10n.checklistDesignInvitation;
        stepDesc = l10n.designInvitationCardUnconfigured;
        stepActionLabel = l10n.invitationQuickAction;
        stepIcon = Icons.palette_outlined;
        stepAction = () => _openInvitationDesigner(context, event);
      } else if (!hasSent) {
        currentStep = 4;
        stepTitle = l10n.checklistSendCard;
        stepDesc = l10n.designInvitationCardTitle;
        stepActionLabel = l10n.sendCardToHostBtn;
        stepIcon = Icons.share_rounded;
        stepAction = () => EventDetailsScreen.push(
              context,
              eventId: event.id,
              initialEvent: event,
              initialTabIndex: 1,
            );
      } else {
        return null;
      }
    } else {
      final hasDesign = event.invitationConfig.isNotEmpty;
      final hasSent = event.guestSummary.sent > 0 || confirmedGuests > 0;
      totalStepsCount = 5;
      if (totalGuests == 0) {
        currentStep = 2;
        stepTitle = l10n.checklistAddGuests;
        stepDesc =
            '${l10n.checklistAddGuests} → ${l10n.checklistAssignSeating} → ${l10n.checklistDesignInvitation} → ${l10n.checklistSendInvites}';
        stepActionLabel = l10n.addGuestsBtn;
        stepIcon = Icons.group_add_rounded;
        stepAction = () => EventDetailsScreen.push(
          context,
          eventId: event.id,
          initialEvent: event,
          initialTabIndex: 2,
        );
      } else if (!hasDesign) {
        currentStep = 4;
        stepTitle = l10n.checklistDesignInvitation;
        stepDesc =
            '${l10n.checklistAddGuests} ✓ · ${l10n.checklistAssignSeating} → ${l10n.checklistDesignInvitation} → ${l10n.checklistSendInvites}';
        stepActionLabel = l10n.invitationQuickAction;
        stepIcon = Icons.palette_outlined;
        stepAction = () => _openInvitationDesigner(context, event);
      } else if (!hasSent) {
        currentStep = 5;
        stepTitle = l10n.checklistSendInvites;
        stepDesc = l10n.setupReadyToInviteDesc(totalGuests);
        stepActionLabel = l10n.sendInvitesBtn;
        stepIcon = Icons.send_rounded;
        stepAction = () => EventDetailsScreen.push(
          context,
          eventId: event.id,
          initialEvent: event,
          initialTabIndex: 4,
        );
      } else {
        // Setup complete!
        return null;
      }
    }

    final cardBg = isDark ? const Color(0xFF242526) : Colors.white;
    final textPrimary = isDark
        ? const Color(0xFFE4E6EB)
        : const Color(0xFF050505);
    final textSecondary = isDark
        ? const Color(0xFFB0B3B8)
        : const Color(0xFF65676B);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(
            0xFF8B6BF7,
          ).withValues(alpha: isDark ? 0.35 : 0.22),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Circular Progress Indicator e.g. "2/4"
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 36,
                height: 36,
                child: CircularProgressIndicator(
                  value: currentStep / totalStepsCount,
                  strokeWidth: 3.2,
                  backgroundColor: const Color(
                    0xFF8B6BF7,
                  ).withValues(alpha: 0.15),
                  valueColor: const AlwaysStoppedAnimation(Color(0xFF8B6BF7)),
                ),
              ),
              Text(
                '$currentStep/$totalStepsCount',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF8B6BF7),
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  stepTitle,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  stepDesc,
                  style: TextStyle(fontSize: 11, color: textSecondary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          AppButton(
            label: stepActionLabel,
            icon: stepIcon,
            isFullWidth: false,
            height: 34,
            borderRadius: 10,
            onPressed: stepAction,
          ),
        ],
      ),
    );
  }

  Future<void> _openInvitationDesigner(
    BuildContext context,
    EventSummaryModel event,
  ) async {
    final monitor = context.read<ConnectivityMonitor?>();
    if (monitor != null) {
      final allowed = await ConnectivityGate.ensureActionAllowed(
        context,
        action: AppAction.designInvitation,
        monitorOverride: monitor,
      );
      if (!allowed || !context.mounted) return;
    }
    if (!context.mounted) return;
    context.push(
      '/events/${event.id}/invitation',
      extra: InvitationDesignerArgs(
        eventId: event.id,
        initialConfig: event.invitationConfig,
        eventTitle: event.title,
        eventDate: event.date,
        venueName: event.effectiveVenueName,
        venueAddress: event.effectiveVenueAddress,
      ),
    );
  }

  Widget _buildPerPassBreakdownCard(
    BuildContext context,
    EventSummaryModel event,
    List<EventPassWithLiveCount> passes,
    List<LocalEventHost> hosts,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;
    final hostById = <int, LocalEventHost>{for (final h in hosts) h.id: h};

    return ElevatedFieldCard(
      backgroundColor: colors.surface,
      borderRadius: 16,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.qr_code_2_rounded, color: colors.accent, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.perPassBreakdownTitle,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: colors.textPrimary,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => EventDetailsScreen.push(
                  context,
                  eventId: event.id,
                  initialEvent: event,
                  initialTabIndex: 1,
                ),
                child: Text(l10n.openPassTabBtn),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...passes.map((item) {
            final pass = item.pass;
            final host = pass.hostId != null ? hostById[pass.hostId!] : null;
            final label = pass.label.isNotEmpty
                ? pass.label
                : (host?.name ?? l10n.tabPass);
            final quota = pass.quota;
            final entered = item.liveEnteredCount;
            final overQuota = quota != null && entered > quota;

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        quota != null ? '$entered / $quota' : '$entered / ∞',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: overQuota ? colors.danger : colors.accent,
                        ),
                      ),
                    ],
                  ),
                  if (quota != null && quota > 0) ...[
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: (entered / quota).clamp(0.0, 1.0),
                        minHeight: 5,
                        backgroundColor: colors.border.withValues(alpha: 0.4),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          overQuota ? colors.danger : colors.success,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildOptionalPersonalInvitesDesignCard(
    BuildContext context,
    EventSummaryModel event,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;

    return ElevatedFieldCard(
      backgroundColor: colors.surface,
      borderRadius: 14,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: colors.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.palette_outlined,
                  color: colors.accent,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.designInvitationCardTitle,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.personalInvitesDispatchReady,
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              AppButton(
                label: l10n.invitationQuickAction,
                isFullWidth: false,
                height: 36,
                borderRadius: 10,
                onPressed: () => _openInvitationDesigner(context, event),
              ),
              AppButton(
                label: l10n.sendInvitationsBtn,
                icon: Icons.send_rounded,
                isFullWidth: false,
                height: 36,
                borderRadius: 10,
                onPressed: () =>
                    SendInvitationsSheet.show(context, eventId: event.id),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
