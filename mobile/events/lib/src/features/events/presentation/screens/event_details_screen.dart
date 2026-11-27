import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/live_update/live_update_listener.dart';
import '../../../../core/network/api_error_parser.dart';
import '../../../../core/sync/sync_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/countdown_formatter.dart';
import '../../../../core/utils/external_launcher.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_pull_to_refresh.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/elevated_card.dart';
import 'package:events/l10n/app_localizations.dart';
import '../../../../routing/app_router.dart';
import '../../../home/data/models/event_summary_model.dart';
import '../../../home/presentation/providers/navigation_provider.dart';
import '../../data/repositories/events_repository.dart';
import 'package:events/src/features/staff/data/models/staff_member_model.dart';
import 'package:events/src/features/staff/presentation/providers/staff_provider.dart';
import 'package:events/src/features/staff/presentation/widgets/staff_picker_sheet.dart';
import '../providers/events_provider.dart';
import '../widgets/event_seating_tab.dart';
import '../widgets/event_staff_tab.dart';
import '../widgets/guests_tab_view.dart';
import 'event_form_screen.dart';

class EventDetailsScreen extends StatefulWidget {
  final int eventId;
  final EventSummaryModel? initialEvent;
  final int initialTabIndex;

  const EventDetailsScreen({
    super.key,
    required this.eventId,
    this.initialEvent,
    this.initialTabIndex = 0,
  });

  static Future<void> push(
    BuildContext context, {
    required int eventId,
    EventSummaryModel? initialEvent,
    int initialTabIndex = 0,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EventDetailsScreen(
          eventId: eventId,
          initialEvent: initialEvent,
          initialTabIndex: initialTabIndex,
        ),
      ),
    );
  }

  @override
  State<EventDetailsScreen> createState() => _EventDetailsScreenState();
}

class _EventDetailsScreenState extends State<EventDetailsScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final TabController _tabController;
  Timer? _countdownTimer;

  EventSummaryModel? _event;
  bool _isLoading = true;
  String? _errorMessage;
  StreamSubscription? _eventSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tabController = TabController(
      length: 4,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 3),
    );
    _event = widget.initialEvent;
    _loadEvent();
    _startCountdownTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<StaffProvider>().refreshStaff();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _countdownTimer?.cancel();
    _eventSub?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startCountdownTimer();
    } else if (state == AppLifecycleState.paused) {
      _countdownTimer?.cancel();
    }
  }

  void _startCountdownTimer() {
    _countdownTimer?.cancel();
    // Update every minute to keep the countdown fresh without draining battery
    _countdownTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _loadEvent() async {
    setState(() {
      _isLoading = _event == null;
      _errorMessage = null;
    });

    final db = context.read<AppDatabase?>();
    if (db != null) {
      // 1. Check local cache immediately - zero network read
      final local = await db.getEvent(widget.eventId);
      if (local != null && mounted) {
        setState(() {
          _event = EventSummaryModel.fromLocal(local);
          _isLoading = false;
        });
      }

      // 2. Attach reactive stream for live updates without network
      _eventSub ??= db.watchEvent(widget.eventId).listen((localEvent) {
        if (localEvent != null && mounted) {
          setState(() {
            _event = EventSummaryModel.fromLocal(localEvent);
            _isLoading = false;
          });
        }
      });
      return;
    }

    if (!mounted) return;

    try {
      final repo = context.read<EventsRepository>();
      final loaded = await repo.fetchEvent(widget.eventId);
      if (mounted) {
        setState(() {
          _event = loaded;
          _isLoading = false;
        });
        // Also update parent list
        context.read<EventsProvider>().updateEventInList(loaded);
      }
    } catch (e) {
      if (mounted && _event == null) {
        setState(() {
          _errorMessage = ApiErrorParser.parse(e);
          _isLoading = false;
        });
      }
    }
  }

  /// Explicit pull-to-refresh
  Future<void> _refreshEvent() async {
    final syncService = context.read<SyncService?>();
    if (syncService != null) {
      try {
        await syncService.syncDelta(
          source: 'event_details_pull_to_refresh',
          force: true,
        );
      } catch (e) {
        if (mounted) {
          AppToast.error(context, e.toString());
        }
      }
      return;
    }

    try {
      final repo = context.read<EventsRepository>();
      final loaded = await repo.fetchEvent(widget.eventId);
      if (mounted) {
        setState(() {
          _event = loaded;
          _isLoading = false;
        });
        context.read<EventsProvider>().updateEventInList(loaded);
      }
    } catch (e) {
      if (mounted) {
        AppToast.error(context, ApiErrorParser.parse(e));
      }
    }
  }

  Future<void> _openDirections() async {
    final v = _event?.venue;
    final lat = v?.latitude;
    final lng = v?.longitude;
    final fallbackUrl = v?.mapsUrl;

    await ExternalLauncher.openDirections(
      lat,
      lng,
      label: _event?.effectiveVenueName,
      fallbackUrl: fallbackUrl,
      context: context,
    );
  }

  Future<void> _shareDirections() async {
    final v = _event?.venue;
    final venueName = _event?.effectiveVenueName ?? 'Venue';
    final lat = v?.latitude;
    final lng = v?.longitude;
    final mapLink = (lat != null && lng != null)
        ? 'https://maps.google.com/?q=$lat,$lng'
        : (v?.mapsUrl ?? '');

    final text =
        'Location of ${_event?.title ?? 'Event'} at $venueName:\n$mapLink';
    await ExternalLauncher.openWhatsAppShare(text, context: context);
  }

  Future<void> _openEditEvent() async {
    if (_event == null) return;
    final updated = await EventFormScreen.push(context, initialEvent: _event);
    if (updated != null && mounted) {
      setState(() => _event = updated);
      _loadEvent();
    }
  }

  void _handleBack(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      try {
        context.read<NavigationProvider>().setIndex(1);
      } catch (_) {}
      context.go(RouteNames.authGate);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    final scaffoldBg = isDark
        ? AppColors.darkScaffold
        : AppColors.lightScaffold;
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

    if (_isLoading && _event == null) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          _handleBack(context);
        },
        child: Scaffold(
          backgroundColor: scaffoldBg,
          appBar: AppBar(
            leading: AppBackButton(onPressed: () => _handleBack(context)),
            title: Text(l10n.eventDetailsHeader),
            backgroundColor: cardBg,
          ),
          body: const Center(
            child: CircularProgressIndicator(color: Color(0xFF8B6BF7)),
          ),
        ),
      );
    }

    if (_errorMessage != null && _event == null) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          _handleBack(context);
        },
        child: Scaffold(
          backgroundColor: scaffoldBg,
          appBar: AppBar(
            leading: AppBackButton(onPressed: () => _handleBack(context)),
            title: Text(l10n.eventDetailsHeader),
            backgroundColor: cardBg,
          ),
          body: AppEmptyState(
            icon: Icons.error_outline_rounded,
            title: l10n.serverError,
            description: _errorMessage!,
            actionLabel: l10n.retryBtn,
            onAction: _loadEvent,
          ),
        ),
      );
    }

    final ev = _event!;
    final countdownText = EventCountdownFormatter.format(
      date: ev.date,
      endsAt: ev.endsAt,
      status: ev.status,
      isArabic: isArabic,
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleBack(context);
      },
      child: Scaffold(
        backgroundColor: scaffoldBg,
        appBar: AppBar(
          leading: AppBackButton(onPressed: () => _handleBack(context)),
          title: Text(
            ev.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 17,
            ),
          ),
          backgroundColor: cardBg,
          foregroundColor: textPrimary,
          elevation: 0,
          actions: [
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: l10n.editEventAction,
              onPressed: _openEditEvent,
            ),
          ],
          bottom: TabBar(
            controller: _tabController,
            labelColor: const Color(0xFF8B6BF7),
            unselectedLabelColor: textSecondary,
            indicatorColor: const Color(0xFF8B6BF7),
            indicatorWeight: 3,
            labelStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
            tabs: [
              Tab(text: l10n.overviewTab),
              Tab(text: isArabic ? 'فريق العمل' : 'Staff'),
              Tab(text: '${l10n.guestsHeader} (${ev.totalInvitedPeople})'),
              const Tab(text: 'Seating'),
            ],
          ),
        ),
        body: LiveUpdateListener(
          scopes: {'event:${widget.eventId}', 'events'},
          onUpdate: (event) {
            if (mounted) {
              final isAr = Localizations.localeOf(context).languageCode == 'ar';
              AppToast.info(
                context,
                isAr
                    ? 'تم تحديث بيانات الفعالية مباشرة'
                    : 'Event details updated live',
              );
            }
          },
          child: TabBarView(
            controller: _tabController,
            children: [
              // Tab 1: Overview
              AppPullToRefresh(
                onRefresh: _refreshEvent,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Live Countdown Banner Card
                    if (countdownText.isNotEmpty)
                      _buildCountdownBanner(
                        ev,
                        countdownText,
                        cardBg,
                        cardBorder,
                        textPrimary,
                        isDark,
                      ),

                    const SizedBox(height: 14),

                    // Venue Card with 1-Tap Directions
                    _buildVenueCard(
                      ev,
                      cardBg,
                      cardBorder,
                      textPrimary,
                      textSecondary,
                      l10n,
                    ),

                    const SizedBox(height: 16),

                    // KPI Metrics Grid
                    _buildKpiMetricsGrid(
                      ev,
                      cardBg,
                      cardBorder,
                      textPrimary,
                      textSecondary,
                      l10n,
                    ),

                    const SizedBox(height: 16),

                    // Quick Actions
                    _buildQuickActionsRow(
                      ev,
                      cardBg,
                      cardBorder,
                      textPrimary,
                      l10n,
                    ),

                    const SizedBox(height: 16),

                    // Assigned Gate Staff Card
                    _buildAssignedStaffCard(
                      ev,
                      cardBg,
                      cardBorder,
                      textPrimary,
                      textSecondary,
                      l10n,
                    ),

                    // Description Card
                    if (ev.description.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      ElevatedFieldCard(
                        backgroundColor: cardBg,
                        borderRadius: 14,
                        padding: const EdgeInsets.all(16),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: cardBorder),
                          ),
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'About this Event',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: textPrimary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                ev.description,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: textSecondary,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 32),
                  ],
                ),
              ),

              // Tab 2: Staff
              EventStaffTab(eventId: ev.id, event: ev),

              // Tab 3: Guests
              GuestsTabView(
                eventId: ev.id,
                isOwner: true,
                onGuestMetricsChanged: _loadEvent,
              ),

              // Tab 4: Seating
              SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: EventSeatingTab(
                  eventId: ev.id,
                  onGoBackToGuests: () => _tabController.animateTo(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCountdownBanner(
    EventSummaryModel ev,
    String countdownText,
    Color cardBg,
    Color cardBorder,
    Color textPrimary,
    bool isDark,
  ) {
    Color bannerColor = const Color(0xFF8B6BF7);
    if (ev.isLive) bannerColor = const Color(0xFF10B981);
    if (ev.isCancelled) bannerColor = const Color(0xFFEF4444);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bannerColor.withValues(alpha: isDark ? 0.2 : 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: bannerColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: bannerColor.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.timer_outlined, color: bannerColor, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  countdownText,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: bannerColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${ev.date.year}-${ev.date.month.toString().padLeft(2, '0')}-${ev.date.day.toString().padLeft(2, '0')} at ${ev.date.hour.toString().padLeft(2, '0')}:${ev.date.minute.toString().padLeft(2, '0')}',
                  style: TextStyle(
                    fontSize: 12,
                    color: textPrimary.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVenueCard(
    EventSummaryModel ev,
    Color cardBg,
    Color cardBorder,
    Color textPrimary,
    Color textSecondary,
    AppLocalizations l10n,
  ) {
    return ElevatedFieldCard(
      backgroundColor: cardBg,
      borderRadius: 14,
      padding: const EdgeInsets.all(14),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: cardBorder),
        ),
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF8B6BF7).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.location_on_rounded,
                color: Color(0xFF8B6BF7),
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ev.effectiveVenueName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    ev.effectiveVenueAddress.isNotEmpty
                        ? ev.effectiveVenueAddress
                        : (ev.venue?.city ?? 'Location'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: textSecondary),
                  ),
                ],
              ),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF8B6BF7),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.directions_rounded, size: 16),
              label: Text(
                l10n.directionsBtn,
                style: const TextStyle(fontSize: 12),
              ),
              onPressed: _openDirections,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKpiMetricsGrid(
    EventSummaryModel ev,
    Color cardBg,
    Color cardBorder,
    Color textPrimary,
    Color textSecondary,
    AppLocalizations l10n,
  ) {
    final s = ev.guestSummary;
    final total = ev.totalInvitedPeople;
    final confirmed = s.confirmed;
    final declined = s.declined;
    final pending = s.pending;
    final checkedIn = s.checkedIn;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Attendance Overview',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: textPrimary,
              ),
            ),
            if (ev.expectedGuests > 0)
              Text(
                '${((total / ev.expectedGuests) * 100).toInt()}% of target',
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF8B6BF7),
                  fontWeight: FontWeight.bold,
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildKpiTile(
                l10n.totalGuestsKpi,
                '$total',
                const Color(0xFF8B6BF7),
                cardBg,
                cardBorder,
                textPrimary,
                textSecondary,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildKpiTile(
                l10n.confirmedKpi,
                '$confirmed',
                const Color(0xFF10B981),
                cardBg,
                cardBorder,
                textPrimary,
                textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _buildKpiTile(
                l10n.declinedKpi,
                '$declined',
                const Color(0xFFEF4444),
                cardBg,
                cardBorder,
                textPrimary,
                textSecondary,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildKpiTile(
                l10n.noReplyKpi,
                '$pending',
                const Color(0xFF94A3B8),
                cardBg,
                cardBorder,
                textPrimary,
                textSecondary,
              ),
            ),
            if (ev.isLive || ev.isFinished) ...[
              const SizedBox(width: 8),
              Expanded(
                child: _buildKpiTile(
                  l10n.checkedInKpi,
                  '$checkedIn',
                  const Color(0xFF3B82F6),
                  cardBg,
                  cardBorder,
                  textPrimary,
                  textSecondary,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildKpiTile(
    String label,
    String value,
    Color accent,
    Color cardBg,
    Color cardBorder,
    Color textPrimary,
    Color textSecondary,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: textSecondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionsRow(
    EventSummaryModel ev,
    Color cardBg,
    Color cardBorder,
    Color textPrimary,
    AppLocalizations l10n,
  ) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              side: const BorderSide(color: Color(0xFF8B6BF7)),
            ),
            icon: const Icon(
              Icons.person_add_alt_1_rounded,
              size: 18,
              color: Color(0xFF8B6BF7),
            ),
            label: Text(
              l10n.addGuestsAction,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF8B6BF7),
                fontWeight: FontWeight.bold,
              ),
            ),
            onPressed: () => _tabController.animateTo(1),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              side: BorderSide(color: cardBorder),
            ),
            icon: const Icon(Icons.share_location_rounded, size: 18),
            label: Text(
              l10n.shareDirectionsBtn,
              style: TextStyle(fontSize: 13, color: textPrimary),
            ),
            onPressed: _shareDirections,
          ),
        ),
      ],
    );
  }

  Widget _buildAssignedStaffCard(
    EventSummaryModel ev,
    Color cardBg,
    Color cardBorder,
    Color textPrimary,
    Color textSecondary,
    AppLocalizations l10n,
  ) {
    final staffProv = context.watch<StaffProvider>();
    final assignedStaff = staffProv.allStaff
        .where((s) => s.assignedEventIds.contains(ev.id))
        .toList();
    final seenIds = assignedStaff.map((s) => s.id).toSet();
    for (final asm in ev.assignedStaffMembers) {
      if (!seenIds.contains(asm.staffId)) {
        final existingInAll = staffProv.allStaff
            .where((s) => s.id == asm.staffId)
            .firstOrNull;
        if (existingInAll != null) {
          assignedStaff.add(existingInAll);
        } else {
          assignedStaff.add(
            StaffMemberModel(
              id: asm.staffId,
              fullName: asm.displayName,
              username: asm.username,
              phoneNumber: asm.phone,
              defaultRole: asm.role,
              assignedEvents: [
                StaffAssignedEventModel(id: ev.id, title: ev.title),
              ],
            ),
          );
        }
        seenIds.add(asm.staffId);
      }
    }

    return ElevatedFieldCard(
      backgroundColor: cardBg,
      borderRadius: 14,
      padding: const EdgeInsets.all(16),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: cardBorder),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0284C7).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.badge_rounded,
                        color: Color(0xFF0284C7),
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      l10n.assignedGateStaff,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: textPrimary,
                      ),
                    ),
                  ],
                ),
                TextButton.icon(
                  onPressed: () => _manageEventStaff(ev, assignedStaff, l10n),
                  icon: const Icon(Icons.edit_rounded, size: 16),
                  label: Text(l10n.manageStaff),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF0284C7),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (assignedStaff.isEmpty)
              Text(
                l10n.noStaffAssignedToEvent,
                style: TextStyle(fontSize: 13, color: textSecondary),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: assignedStaff.map((staff) {
                  return ActionChip(
                    avatar: CircleAvatar(
                      backgroundColor: const Color(0xFF0284C7),
                      child: Text(
                        staff.initials,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    label: Text(
                      staff.fullName,
                      style: TextStyle(fontSize: 12, color: textPrimary),
                    ),
                    onPressed: () => context.push('/staff/${staff.id}'),
                    backgroundColor: cardBorder.withValues(alpha: 0.5),
                    side: BorderSide(color: cardBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _manageEventStaff(
    EventSummaryModel ev,
    List<StaffMemberModel> currentAssigned,
    AppLocalizations l10n,
  ) async {
    final staffProv = context.read<StaffProvider>();
    final currentIds = currentAssigned.map((s) => s.id).toSet();

    final selected = await StaffPickerSheet.showMulti(
      context,
      initialSelectedIds: currentIds,
      title: l10n.manageStaff,
    );

    if (selected != null && mounted) {
      final selectedIds = selected.map((s) => s.id).toList();
      try {
        await staffProv.assignStaffToEvent(ev.id, selectedIds);
        if (mounted) {
          AppToast.success(context, l10n.staffAssignedUpdatedSuccess);
        }
      } catch (e) {
        if (mounted) {
          AppToast.error(context, ApiErrorParser.parse(e));
        }
      }
    }
  }
}
