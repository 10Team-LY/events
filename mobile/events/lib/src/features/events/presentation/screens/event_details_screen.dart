import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/live_update/live_update_listener.dart';
import '../../../../core/network/api_error_parser.dart';
import '../../../../core/network/connectivity/action_policy.dart';
import '../../../../core/network/connectivity/connectivity_gate.dart';
import '../../../../core/network/connectivity/connectivity_monitor.dart';
import '../../../../core/sync/sync_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/countdown_formatter.dart';
import '../../../../core/utils/external_launcher.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_pull_to_refresh.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/elevated_card.dart';
import '../../../../core/widgets/role_gate.dart';
import 'package:events/l10n/app_localizations.dart';
import '../../../../routing/app_router.dart';
import '../../../../core/widgets/app_stacked_bar.dart';
import '../../../home/data/models/event_summary_model.dart';
import '../../../home/data/models/venue_model.dart';
import '../../../home/presentation/providers/navigation_provider.dart';
import '../../../invitations/presentation/screens/invitation_designer_screen.dart';
import '../../../invitations/presentation/widgets/event_invitations_tab.dart';
import '../../data/repositories/events_repository.dart';
import '../../wizard/domain/event_draft_models.dart';
import 'package:events/src/features/staff/presentation/providers/staff_provider.dart';
import 'package:events/src/features/staff/presentation/widgets/staff_picker_sheet.dart';
import 'package:events/src/features/venues/presentation/screens/venue_form_screen.dart';
import '../providers/events_provider.dart';
import '../widgets/event_pass_tab.dart';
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
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late TabController _tabController;
  Timer? _countdownTimer;

  EventSummaryModel? _event;
  VenueModel? _resolvedVenue;
  List<EventStaffWithDetails> _eventStaff = const [];
  List<LocalEventGuest> _localGuests = const [];
  List<DraftStaffAssignment> _draftStaff = const [];
  bool _isLoading = true;
  String? _errorMessage;
  StreamSubscription? _eventSub;
  StreamSubscription? _venueSub;
  StreamSubscription? _eventStaffSub;
  StreamSubscription? _guestsSub;
  int? _watchingVenueId;

  int _tabCountFor(EventSummaryModel? ev) =>
      (ev?.isEventPassMode ?? false) ? 2 : 5;

  void _syncTabControllerLength(EventSummaryModel? ev, {int? preferredIndex}) {
    final desiredLen = _tabCountFor(ev);
    if (_tabController.length == desiredLen) {
      if (preferredIndex != null) {
        final target = preferredIndex.clamp(0, desiredLen - 1);
        if (_tabController.index != target) {
          _tabController.index = target;
        }
      }
      return;
    }
    final nextIdx = (preferredIndex ?? _tabController.index).clamp(0, desiredLen - 1);
    final old = _tabController;
    _tabController = TabController(
      length: desiredLen,
      vsync: this,
      initialIndex: nextIdx,
    );
    old.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final initialLen = _tabCountFor(widget.initialEvent);
    _tabController = TabController(
      length: initialLen,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, initialLen - 1),
    );
    _event = widget.initialEvent;
    _resolvedVenue = widget.initialEvent?.venue;
    _loadEvent();
    _startCountdownTimer();
  }

  @override
  void didUpdateWidget(covariant EventDetailsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.eventId != oldWidget.eventId) {
      _event = widget.initialEvent;
      _resolvedVenue = widget.initialEvent?.venue;
      _localGuests = const [];
      _eventStaff = const [];
      _syncTabControllerLength(
        _event,
        preferredIndex: widget.initialTabIndex,
      );
      _loadEvent();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _countdownTimer?.cancel();
    _eventSub?.cancel();
    _venueSub?.cancel();
    _eventStaffSub?.cancel();
    _guestsSub?.cancel();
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

  void _attachVenueStream(AppDatabase db, int? venueId) {
    if (venueId == null) {
      _venueSub?.cancel();
      _venueSub = null;
      _watchingVenueId = null;
      return;
    }
    if (_watchingVenueId == venueId && _venueSub != null) return;
    _watchingVenueId = venueId;
    _venueSub?.cancel();
    db.getVenue(venueId).then((localVenue) {
      if (localVenue != null && mounted) {
        setState(() => _resolvedVenue = VenueModel.fromLocal(localVenue));
      }
    });
    _venueSub = db.watchVenue(venueId).listen((localVenue) {
      if (mounted) {
        setState(() {
          _resolvedVenue =
              localVenue != null ? VenueModel.fromLocal(localVenue) : null;
        });
      }
    });
  }

  void _attachEventDetailsStreams(AppDatabase db, EventSummaryModel ev) {
    _attachVenueStream(db, ev.effectiveVenueId);

    _eventStaffSub ??= db.watchEventStaff(widget.eventId).listen((rows) {
      if (mounted) {
        setState(() => _eventStaff = rows);
      }
    });

    _guestsSub ??= db.watchEventGuests(widget.eventId).listen((guests) {
      if (mounted) {
        setState(() => _localGuests = guests);
      }
    });

    if (ev.isDraft && ev.draftId != null) {
      db.getDraft(ev.draftId!).then((draftRow) {
        if (draftRow != null && mounted) {
          try {
            final payload = EventDraft.deserializePayload(draftRow.payloadJson);
            setState(() {
              _draftStaff =
                  payload.staff.where((s) => s.included).toList();
            });
          } catch (_) {}
        }
      });
    }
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
        final model = EventSummaryModel.fromLocal(local, _resolvedVenue);
        setState(() {
          _syncTabControllerLength(model, preferredIndex: widget.initialTabIndex);
          _event = model;
          _isLoading = false;
        });
        _attachEventDetailsStreams(db, model);
      } else if (_event != null && mounted) {
        _attachEventDetailsStreams(db, _event!);
      }

      // 2. Attach reactive stream for live updates without network
      _eventSub ??= db.watchEvent(widget.eventId).listen((localEvent) {
        if (localEvent != null && mounted) {
          final model = EventSummaryModel.fromLocal(localEvent, _resolvedVenue);
          setState(() {
            _syncTabControllerLength(model);
            _event = model;
            _isLoading = false;
          });
          _attachEventDetailsStreams(db, model);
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
          _syncTabControllerLength(loaded, preferredIndex: widget.initialTabIndex);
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

  Future<VenueModel?> _resolveVenue() async {
    if (_resolvedVenue != null) return _resolvedVenue;
    if (_event?.venue != null) return _event!.venue;
    final vId = _event?.effectiveVenueId;
    if (vId != null) {
      try {
        final db = context.read<AppDatabase?>();
        final localVenue = await db?.getVenue(vId);
        if (localVenue != null) {
          final model = VenueModel.fromLocal(localVenue);
          if (mounted) {
            setState(() => _resolvedVenue = model);
          }
          return model;
        }
      } catch (_) {}
    }
    return null;
  }

  Future<void> _openDirections() async {
    final v = await _resolveVenue();
    if (!mounted) return;
    final lat = v?.latitude;
    final lng = v?.longitude;
    final fallbackUrl = v?.mapsUrl;
    final label =
        (v?.name.isNotEmpty == true ? v!.name : _event?.effectiveVenueName) ??
        '';
    final address = (v?.address.isNotEmpty == true
            ? v!.address
            : _event?.effectiveVenueAddress) ??
        '';

    await ExternalLauncher.openDirections(
      lat,
      lng,
      placeId: v?.placeId,
      label: label,
      address: address,
      fallbackUrl: fallbackUrl,
      onEditVenueLocation: v != null
          ? () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => VenueFormScreen(initialVenue: v),
                ),
              );
            }
          : null,
      context: context,
    );
  }

  Future<void> _shareDirections() async {
    final v = await _resolveVenue();
    if (!mounted) return;
    final venueName =
        (v?.name.isNotEmpty == true ? v!.name : _event?.effectiveVenueName) ??
        'Venue';
    final lat = v?.latitude;
    final lng = v?.longitude;
    final mapLink = (lat != null && lng != null && !(lat == 0.0 && lng == 0.0))
        ? 'https://maps.google.com/?q=$lat,$lng'
        : (v?.mapsUrl.isNotEmpty == true
            ? v!.mapsUrl
            : ExternalLauncher.googleSearchUri(
                [venueName, v?.address ?? _event?.effectiveVenueAddress ?? '']
                    .where((s) => s.trim().isNotEmpty)
                    .join(', '),
              ).toString());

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
            isScrollable: !ev.isEventPassMode,
            labelColor: context.colors.accent,
            unselectedLabelColor: textSecondary,
            indicatorColor: context.colors.accent,
            indicatorWeight: 3,
            labelStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
            tabs: ev.isEventPassMode
                ? [
                    Tab(text: l10n.overviewTab),
                    Tab(text: l10n.tabPass),
                  ]
                : [
                    Tab(text: l10n.overviewTab),
                    Tab(text: isArabic ? 'فريق العمل' : 'Staff'),
                    Tab(text: '${l10n.guestsHeader} (${ev.totalInvitedPeople})'),
                    const Tab(text: 'Seating'),
                    Tab(text: l10n.tabInvitations),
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

              if (ev.isEventPassMode)
                // Tab 2 (Event Pass Mode): Pass & Hosts Management
                EventPassTab(event: ev)
              else ...[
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
                // Tab 5: Invitations Center
                StreamBuilder<InvitationStatusCounters>(
                  stream: context.read<AppDatabase>().watchInvitationCounters(
                    ev.id,
                  ),
                  initialData: const InvitationStatusCounters(),
                  builder: (context, snapshot) {
                    return EventInvitationsTab(
                      event: ev,
                      guests: _localGuests,
                      counters:
                          snapshot.data ?? const InvitationStatusCounters(),
                      isOwner: true,
                    );
                  },
                ),
              ],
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
    final venueName = _resolvedVenue?.name.isNotEmpty == true
        ? _resolvedVenue!.name
        : ev.effectiveVenueName;
    final venueAddress = _resolvedVenue?.address.isNotEmpty == true
        ? _resolvedVenue!.address
        : ev.effectiveVenueAddress;
    final venueCity = _resolvedVenue?.city ?? ev.venue?.city ?? '';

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
                    venueName,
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
                    venueAddress.isNotEmpty
                        ? venueAddress
                        : (venueCity.isNotEmpty ? venueCity : 'Location'),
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
    if (ev.isEventPassMode) {
      return _buildPassKpiMetricsGrid(
        ev,
        cardBg,
        cardBorder,
        textPrimary,
        textSecondary,
        l10n,
      );
    }

    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final s = ev.guestSummary;

    final int total;
    final int confirmed;
    final int declined;
    final int pending;
    final int checkedIn;

    if (_localGuests.isNotEmpty) {
      total = _localGuests.length;
      confirmed = _localGuests
          .where((g) {
            final r = g.rsvpStatus.toLowerCase();
            return r == 'confirmed' || r == 'accepted';
          })
          .length;
      declined = _localGuests
          .where((g) => g.rsvpStatus.toLowerCase() == 'declined')
          .length;
      pending = _localGuests.length - confirmed - declined;
      checkedIn = _localGuests.where((g) => g.isCheckedIn).length;
    } else {
      confirmed = s.confirmed;
      declined = s.declined;
      pending = s.pending;
      checkedIn = s.checkedIn;
      total = ev.totalInvitedPeople > 0
          ? ev.totalInvitedPeople
          : (confirmed + declined + pending);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              isArabic ? 'نظرة عامة على الحضور' : 'Attendance Overview',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: textPrimary,
              ),
            ),
            if (ev.expectedGuests > 0)
              Text(
                isArabic
                    ? '${((total / ev.expectedGuests) * 100).toInt()}% من المستهدف'
                    : '${((total / ev.expectedGuests) * 100).toInt()}% of target',
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF8B6BF7),
                  fontWeight: FontWeight.bold,
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (confirmed + declined + pending > 0) ...[
          AppStackedBar(
            confirmed: confirmed,
            declined: declined,
            pending: pending,
            height: 8,
            borderRadius: 4,
            showLegend: true,
          ),
          const SizedBox(height: 12),
        ],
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

  Widget _buildPassKpiMetricsGrid(
    EventSummaryModel ev,
    Color cardBg,
    Color cardBorder,
    Color textPrimary,
    Color textSecondary,
    AppLocalizations l10n,
  ) {
    final db = context.watch<AppDatabase?>();
    final colors = context.colors;
    final fallbackEntered = ev.passSummary?.enteredCount ?? 0;
    final fallbackQuota = ev.passSummary?.totalQuota;

    Widget buildGrid(PassEntryStats stats) {
      final totalEntered = stats.totalEntered > 0 || db != null
          ? stats.totalEntered
          : fallbackEntered;
      final totalQuota = stats.totalQuota ?? fallbackQuota;
      final quotaText = totalQuota != null ? '$totalQuota' : '∞';
      final isOverQuota = totalQuota != null && totalEntered > totalQuota;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.entryStatsTitle,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: textPrimary,
                ),
              ),
              if (totalQuota != null && totalQuota > 0)
                Text(
                  '${((totalEntered / totalQuota) * 100).toInt()}%',
                  style: TextStyle(
                    fontSize: 12,
                    color: isOverQuota ? colors.danger : colors.accent,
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
                  l10n.checkedInKpi,
                  '$totalEntered / $quotaText',
                  isOverQuota ? colors.danger : colors.success,
                  cardBg,
                  cardBorder,
                  textPrimary,
                  textSecondary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildKpiTile(
                  l10n.last15MinRateLabel,
                  '${stats.last15MinEntered}',
                  colors.accent,
                  cardBg,
                  cardBorder,
                  textPrimary,
                  textSecondary,
                ),
              ),
            ],
          ),
        ],
      );
    }

    if (db == null) {
      return buildGrid(
        PassEntryStats(totalEntered: fallbackEntered, totalQuota: fallbackQuota),
      );
    }

    return StreamBuilder<PassEntryStats>(
      stream: db.watchPassEntryStats(ev.id),
      builder: (context, snapshot) {
        return buildGrid(
          snapshot.data ??
              PassEntryStats(
                totalEntered: fallbackEntered,
                totalQuota: fallbackQuota,
              ),
        );
      },
    );
  }

  Widget _buildQuickActionsRow(
    EventSummaryModel ev,
    Color cardBg,
    Color cardBorder,
    Color textPrimary,
    AppLocalizations l10n,
  ) {
    final colors = context.colors;

    Future<void> openDesigner() async {
      final monitor = context.read<ConnectivityMonitor?>();
      if (monitor != null) {
        final allowed = await ConnectivityGate.ensureActionAllowed(
          context,
          action: AppAction.designInvitation,
          monitorOverride: monitor,
        );
        if (!allowed || !mounted) return;
      }
      if (!mounted) return;
      context.push(
        '/events/${ev.id}/invitation',
        extra: InvitationDesignerArgs(
          eventId: ev.id,
          initialConfig: ev.invitationConfig,
          eventTitle: ev.title,
          eventDate: ev.date,
          venueName: ev.effectiveVenueName,
          venueAddress: ev.effectiveVenueAddress,
        ),
      );
    }

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            side: BorderSide(color: colors.accent),
          ),
          icon: Icon(
            ev.isEventPassMode
                ? Icons.qr_code_2_rounded
                : Icons.person_add_alt_1_rounded,
            size: 18,
            color: colors.accent,
          ),
          label: Text(
            ev.isEventPassMode ? l10n.openPassTabBtn : l10n.addGuestsAction,
            style: TextStyle(
              fontSize: 13,
              color: colors.accent,
              fontWeight: FontWeight.bold,
            ),
          ),
          onPressed: () =>
              _tabController.animateTo(ev.isEventPassMode ? 1 : 2),
        ),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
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
        RoleGate(
          requireOwner: true,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              side: BorderSide(color: colors.accent.withValues(alpha: 0.55)),
            ),
            icon: Icon(Icons.palette_outlined, size: 18, color: colors.accent),
            label: Text(
              l10n.invitationQuickAction,
              style: TextStyle(
                fontSize: 13,
                color: colors.accent,
                fontWeight: FontWeight.w600,
              ),
            ),
            onPressed: openDesigner,
          ),
        ),
        if (!ev.isEventPassMode)
          RoleGate(
            requireOwner: true,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                side: BorderSide(color: colors.accent),
              ),
              icon: Icon(Icons.send_rounded, size: 18, color: colors.accent),
              label: Text(
                l10n.sendInvitationsBtn,
                style: TextStyle(
                  fontSize: 13,
                  color: colors.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onPressed: () => _tabController.animateTo(4),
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
    final db = context.read<AppDatabase?>();

    final List<({int id, String name, String initials, bool isDeclined})> chips;
    if (ev.isDraft && _draftStaff.isNotEmpty) {
      chips = _draftStaff.map((d) {
        final parts = d.staffName.trim().split(RegExp(r'\s+'));
        final initials = parts.length >= 2
            ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
            : (d.staffName.isNotEmpty ? d.staffName[0].toUpperCase() : 'S');
        return (
          id: d.staffId,
          name: d.staffName,
          initials: initials,
          isDeclined: false,
        );
      }).toList();
    } else if (db != null) {
      chips = _eventStaff
          .map(
            (es) => (
              id: es.staffId,
              name: es.displayName,
              initials: es.initials,
              isDeclined: es.assignment.responseStatus == 'declined',
            ),
          )
          .toList();
    } else {
      chips = ev.assignedStaffMembers
          .map(
            (asm) => (
              id: asm.staffId,
              name: asm.displayName,
              initials: asm.initials,
              isDeclined: false,
            ),
          )
          .toList();
    }

    final currentAssignedIds = chips.map((c) => c.id).toSet();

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
                if (!ev.isDraft)
                  TextButton.icon(
                    onPressed: () =>
                        _manageEventStaff(ev, currentAssignedIds, l10n),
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
            if (chips.isEmpty)
              Text(
                l10n.noStaffAssignedToEvent,
                style: TextStyle(fontSize: 13, color: textSecondary),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: chips.map((staff) {
                  return ActionChip(
                    avatar: CircleAvatar(
                      backgroundColor: staff.isDeclined
                          ? const Color(0xFFEF4444)
                          : const Color(0xFF0284C7),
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
                      staff.name,
                      style: TextStyle(
                        fontSize: 12,
                        color: textPrimary,
                        decoration: staff.isDeclined
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    onPressed: () => context.push('/staff/${staff.id}'),
                    backgroundColor: cardBorder.withValues(alpha: 0.5),
                    side: BorderSide(
                      color: staff.isDeclined
                          ? const Color(0xFFEF4444).withValues(alpha: 0.5)
                          : cardBorder,
                    ),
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
    Set<int> currentIds,
    AppLocalizations l10n,
  ) async {
    final staffProv = context.read<StaffProvider>();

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
