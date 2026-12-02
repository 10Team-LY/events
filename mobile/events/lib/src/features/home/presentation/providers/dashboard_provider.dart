import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_error_parser.dart';
import '../../../../core/sync/sync_service.dart';
import '../../data/models/dashboard_model.dart';
import '../../data/models/event_summary_model.dart';
import '../../data/models/task_model.dart';
import '../../data/models/venue_model.dart';
import '../../data/models/staff_shift_model.dart';
import '../../data/repositories/dashboard_repository.dart';

enum DashboardStatus { initial, loading, success, error, empty }

class DashboardProvider extends ChangeNotifier {
  final DashboardRepository _repository;
  DashboardRepository get repository => _repository;
  final AppDatabase? _db;
  final SyncService? _syncService;

  StreamSubscription? _eventsSub;
  StreamSubscription? _venuesSub;
  StreamSubscription? _tasksSub;
  StreamSubscription? _shiftsSub;
  StreamSubscription? _allPassTotalsSub;
  StreamSubscription? _allGuestSummariesSub;
  StreamSubscription? _passesSub;
  StreamSubscription? _hostsSub;
  StreamSubscription? _passStatsSub;

  List<LocalEvent> _rawLocalEvents = [];
  List<LocalVenue> _rawLocalVenues = [];
  List<LocalTask> _rawLocalTasks = [];
  List<LocalStaffShift> _rawLocalStaffShifts = [];
  Map<int, ({int passCount, int enteredTotal, int? quotaTotal, bool hasSent})>
      _passTotalsByEvent = const {};
  Map<int, LocalEventGuestSummary> _guestSummariesByEvent = const {};
  List<EventPassWithLiveCount> _selectedEventPasses = const [];
  List<LocalEventHost> _selectedEventHosts = const [];
  PassEntryStats _selectedEventPassStats = const PassEntryStats();

  List<EventPassWithLiveCount> get selectedEventPasses => _selectedEventPasses;
  List<LocalEventHost> get selectedEventHosts => _selectedEventHosts;
  PassEntryStats get selectedEventPassStats => _selectedEventPassStats;

  DashboardStatus _status = DashboardStatus.initial;
  DashboardStatus get status => _status;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  DashboardModel? _dashboardData;
  DashboardModel? get dashboardData => _dashboardData;

  List<EventSummaryModel> _events = [];
  List<EventSummaryModel> get events => _events;

  List<VenueModel> _venues = [];
  List<VenueModel> get venues => _venues;

  EventSummaryModel? _selectedEvent;
  EventSummaryModel? get selectedEvent => _selectedEvent;

  Timer? _liveAutoRefreshTimer;
  bool _isAutoRefreshing = false;

  DashboardProvider(
    this._repository, {
    AppDatabase? database,
    SyncService? syncService,
  })  : _db = database,
        _syncService = syncService {
    if (_db != null) {
      _initDriftStreams();
    }
  }

  void _initDriftStreams() {
    if (_db == null) return;
    _eventsSub = _db.watchEvents().listen((events) {
      _rawLocalEvents = events;
      _rebuildDashboardFromLocal();
    });

    _venuesSub = _db.watchVenues().listen((venues) {
      _rawLocalVenues = venues;
      _rebuildDashboardFromLocal();
    });

    _allPassTotalsSub = _db.watchPassTotalsByEvent().listen((totals) {
      _passTotalsByEvent = totals;
      _rebuildDashboardFromLocal();
    });

    _allGuestSummariesSub = _db.watchEventGuestSummariesByEvent().listen((
      summaries,
    ) {
      _guestSummariesByEvent = summaries;
      _rebuildDashboardFromLocal();
    });
  }

  void _rebuildDashboardFromLocal() {
    _venues = _rawLocalVenues.map((v) => VenueModel.fromLocal(v)).toList();
    final venueById = <int, VenueModel>{for (final v in _venues) v.id: v};
    _events = _rawLocalEvents.map((e) {
      final pt = _passTotalsByEvent[e.id];
      final passSummary = pt == null
          ? null
          : PassSummaryModel(
              passCount: pt.passCount,
              enteredCount: pt.enteredTotal,
              totalQuota: pt.quotaTotal,
            );
      return EventSummaryModel.fromLocal(
        e,
        e.venueId != null ? venueById[e.venueId!] : null,
        passSummary,
        _guestSummariesByEvent[e.id],
      );
    }).toList();

    if (_events.isEmpty) {
      _selectedEvent = null;
      _listenToEventDetails(null);
      _stopLiveTimer();
    } else if (_selectedEvent == null || !_events.any((e) => e.id == _selectedEvent!.id)) {
      _selectedEvent = _events.firstWhere(
        (e) => e.isLive,
        orElse: () => _events.firstWhere((e) => e.isUpcoming, orElse: () => _events.first),
      );
      _listenToEventDetails(_selectedEvent?.id);
    } else {
      _selectedEvent = _events.firstWhere((e) => e.id == _selectedEvent!.id);
    }

    _assembleDashboardModel();
  }

  void _listenToEventDetails(int? eventId) {
    _tasksSub?.cancel();
    _shiftsSub?.cancel();
    _passesSub?.cancel();
    _hostsSub?.cancel();
    _passStatsSub?.cancel();

    if (eventId != null && _db != null) {
      _tasksSub = _db.watchTasks(eventId).listen((tasks) {
        _rawLocalTasks = tasks;
        _assembleDashboardModel();
      });

      _shiftsSub = _db.watchStaffShifts(eventId).listen((shifts) {
        _rawLocalStaffShifts = shifts;
        _assembleDashboardModel();
      });

      _passesSub = _db.watchPassesWithLiveCountsForEvent(eventId).listen((passes) {
        _selectedEventPasses = passes;
        notifyListeners();
      });

      _hostsSub = _db.watchEventHostsForEvent(eventId).listen((hosts) {
        _selectedEventHosts = hosts;
        notifyListeners();
      });

      _passStatsSub = _db.watchPassEntryStats(eventId).listen((stats) {
        _selectedEventPassStats = stats;
        notifyListeners();
      });
    } else {
      _selectedEventPasses = const [];
      _selectedEventHosts = const [];
      _selectedEventPassStats = const PassEntryStats();
    }
  }

  void _assembleDashboardModel() {
    final upcomingEvents = _events.where((e) => e.isUpcoming).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final liveEvents = _events.where((e) => e.isLive).toList();

    NextEventSummaryModel? nextEvent;
    if (liveEvents.isNotEmpty) {
      final ev = liveEvents.first;
      nextEvent = NextEventSummaryModel(
        id: ev.id,
        title: ev.title,
        date: ev.date,
        status: ev.status,
        daysRemaining: 0,
        isLive: true,
      );
    } else if (upcomingEvents.isNotEmpty) {
      final ev = upcomingEvents.first;
      final days = ev.date.difference(DateTime.now()).inDays.clamp(0, 9999);
      nextEvent = NextEventSummaryModel(
        id: ev.id,
        title: ev.title,
        date: ev.date,
        status: ev.status,
        daysRemaining: days,
        isLive: false,
      );
    }

    final hubSummary = HubSummaryModel(
      events: EventHubSummaryModel(
        upcomingCount: upcomingEvents.length,
        totalCount: _events.length,
        nextEvent: nextEvent,
      ),
      venues: VenueHubSummaryModel(
        totalActive: _venues.where((v) => v.isActive).length,
        withoutLocation: _venues.where((v) => !v.hasLocation).length,
      ),
    );

    DashboardCounts counts = const DashboardCounts();
    DashboardPercentages percentages = const DashboardPercentages();

    if (_selectedEvent != null) {
      final gs = _selectedEvent!.guestSummary;
      final totalInvited = gs.invitedCount > 0 ? gs.invitedCount : _selectedEvent!.guestCount;
      final confirmed = gs.confirmed > 0 ? gs.confirmed : _selectedEvent!.confirmedCount;
      final awaiting = gs.pending;
      final declined = gs.declined;
      final checkedIn = gs.checkedIn > 0 ? gs.checkedIn : _selectedEvent!.checkedInCount;

      final confirmedPct = totalInvited > 0 ? (confirmed / totalInvited) * 100 : 0.0;
      final checkedInPct = confirmed > 0 ? (checkedIn / confirmed) * 100 : 0.0;

      counts = DashboardCounts(
        totalInvited: totalInvited,
        confirmed: confirmed,
        awaiting: awaiting,
        declined: declined,
        checkedIn: checkedIn,
      );
      percentages = DashboardPercentages(
        confirmedPct: confirmedPct,
        checkedInPct: checkedInPct,
      );
    }

    final myTasks = _rawLocalTasks.map((t) => TaskModel.fromLocal(t)).toList();
    final myShift = _rawLocalStaffShifts.isNotEmpty
        ? StaffShiftModel.fromLocal(_rawLocalStaffShifts.first)
        : null;

    _dashboardData = DashboardModel(
      event: _selectedEvent,
      counts: counts,
      percentages: percentages,
      needsAttention: const [],
      myTasks: myTasks,
      myShift: myShift,
      quickActions: const ['scan', 'add_guest', 'new_event'],
      hubSummary: hubSummary,
    );

    _status = DashboardStatus.success;
    _setupLiveTimerIfNeeded();
    notifyListeners();
  }

  bool get isLoading => _status == DashboardStatus.loading;
  bool get hasData => _dashboardData != null;
  bool get isEmpty => _status == DashboardStatus.empty;

  /// Load initial dashboard and events list strictly from local database without network calls
  Future<void> loadDashboard({bool refreshEvents = true}) async {
    _status = DashboardStatus.loading;
    _errorMessage = null;
    notifyListeners();

    if (_db != null) {
      _rebuildDashboardFromLocal();
      return;
    }

    try {
      if (refreshEvents || _events.isEmpty) {
        final futures = await Future.wait([
          _repository.fetchEvents(),
          _repository.fetchVenues(),
        ]);
        _events = futures[0] as List<EventSummaryModel>;
        _venues = futures[1] as List<VenueModel>;
      }

      if (_events.isEmpty) {
        _selectedEvent = null;
        _stopLiveTimer();
      } else if (_selectedEvent == null || !_events.any((e) => e.id == _selectedEvent!.id)) {
        // Pick first live event, or upcoming, or first available
        _selectedEvent = _events.firstWhere(
          (e) => e.isLive,
          orElse: () => _events.firstWhere((e) => e.isUpcoming, orElse: () => _events.first),
        );
      }

      await _fetchDashboardForSelectedEvent();
      _status = DashboardStatus.success;
    } catch (e) {
      _status = DashboardStatus.error;
      _errorMessage = e.toString();
    }

    _setupLiveTimerIfNeeded();
    notifyListeners();
  }

  /// Switch the active event and refresh dashboard metrics
  Future<void> selectEvent(EventSummaryModel event) async {
    if (_selectedEvent?.id == event.id) return;

    _selectedEvent = event;
    if (_db != null) {
      _listenToEventDetails(event.id);
      _assembleDashboardModel();
      return;
    }

    _status = DashboardStatus.loading;
    notifyListeners();

    try {
      await _fetchDashboardForSelectedEvent();
      _status = DashboardStatus.success;
    } catch (e) {
      _status = DashboardStatus.error;
      _errorMessage = e.toString();
    }

    _setupLiveTimerIfNeeded();
    notifyListeners();
  }

  /// Silent or manual refresh (pull-to-refresh)
  Future<void> refresh() async {
    if (_db != null) {
      if (_syncService != null) {
        try {
          await _syncService.syncDelta(source: 'dashboard_pull_to_refresh', force: true);
        } catch (e) {
          _errorMessage = e.toString();
        }
      }
      _rebuildDashboardFromLocal();
      return;
    }

    try {
      final futures = await Future.wait([
        _repository.fetchEvents(),
        _repository.fetchVenues(),
      ]);
      _events = futures[0] as List<EventSummaryModel>;
      _venues = futures[1] as List<VenueModel>;

      if (_events.isEmpty) {
        _selectedEvent = null;
        _stopLiveTimer();
      } else if (_selectedEvent != null) {
        // Refresh reference in case status or counts changed
        final match = _events.where((e) => e.id == _selectedEvent!.id);
        if (match.isNotEmpty) {
          _selectedEvent = match.first;
        }
      }
      await _fetchDashboardForSelectedEvent();
      _status = DashboardStatus.success;
      _errorMessage = null;
    } catch (e) {
      // Don't wipe existing data on soft refresh failure
      _errorMessage = e.toString();
    }
    _setupLiveTimerIfNeeded();
    notifyListeners();
  }

  Future<void> _fetchDashboardForSelectedEvent() async {
    final eventId = _selectedEvent?.id;
    _dashboardData = await _repository.fetchDashboard(eventId: eventId);
  }

  /// Optimistic task toggle with server sync and rollback
  Future<bool> toggleTask(int taskId, [bool? isCompleted]) async {
    if (_dashboardData == null) return false;

    final originalTasks = List<TaskModel>.from(_dashboardData!.myTasks);
    final taskIndex = originalTasks.indexWhere((t) => t.id == taskId);
    if (taskIndex == -1) return false;

    final targetCompleted = isCompleted ?? !originalTasks[taskIndex].isCompleted;

    final updatedTasks = List<TaskModel>.from(originalTasks);
    updatedTasks[taskIndex] = updatedTasks[taskIndex].copyWith(isCompleted: targetCompleted);

    // Apply optimistically
    _dashboardData = DashboardModel(
      event: _dashboardData!.event,
      counts: _dashboardData!.counts,
      percentages: _dashboardData!.percentages,
      needsAttention: _dashboardData!.needsAttention,
      myTasks: updatedTasks,
      myShift: _dashboardData!.myShift,
      quickActions: _dashboardData!.quickActions,
    );
    notifyListeners();

    try {
      final serverTask = await _repository.toggleTask(taskId, targetCompleted);
      updatedTasks[taskIndex] = serverTask;
      _dashboardData = DashboardModel(
        event: _dashboardData!.event,
        counts: _dashboardData!.counts,
        percentages: _dashboardData!.percentages,
        needsAttention: _dashboardData!.needsAttention,
        myTasks: updatedTasks,
        myShift: _dashboardData!.myShift,
        quickActions: _dashboardData!.quickActions,
      );
      notifyListeners();
      return true;
    } catch (e) {
      // Rollback on failure
      _dashboardData = DashboardModel(
        event: _dashboardData!.event,
        counts: _dashboardData!.counts,
        percentages: _dashboardData!.percentages,
        needsAttention: _dashboardData!.needsAttention,
        myTasks: originalTasks,
        myShift: _dashboardData!.myShift,
        quickActions: _dashboardData!.quickActions,
      );
      _errorMessage = 'Failed to update task: $e';
      notifyListeners();
      return false;
    }
  }

  /// Create a new event, reload events list, and select the newly created event
  Future<EventSummaryModel> createEvent({
    required String title,
    required DateTime date,
    String? venueName,
    String? venueAddress,
    int? venueId,
  }) async {
    _status = DashboardStatus.loading;
    notifyListeners();

    try {
      final newEvent = await _repository.createEvent(
        title: title,
        date: date,
        venueName: venueName,
        venueAddress: venueAddress,
        venueId: venueId,
      );

      _selectedEvent = newEvent;
      await loadDashboard(refreshEvents: true);
      return newEvent;
    } catch (e) {
      _status = _events.isEmpty ? DashboardStatus.empty : DashboardStatus.error;
      _errorMessage = ApiErrorParser.extractMessage(e, defaultMessage: 'Failed to create event');
      notifyListeners();
      rethrow;
    }
  }

  /// Create a new venue, append to local list, and notify listeners
  Future<VenueModel> createVenue({
    required String name,
    required String address,
    double? latitude,
    double? longitude,
    String? city,
    int? capacity,
    String? contactPhone,
    String? mapsUrl,
    String? placeId,
    String? mapsSourceUrl,
    String locationSource = 'pin',
    String? description,
  }) async {
    try {
      final newVenue = await _repository.createVenue(
        name: name,
        address: address,
        latitude: latitude,
        longitude: longitude,
        city: city,
        capacity: capacity,
        contactPhone: contactPhone,
        mapsUrl: mapsUrl,
        placeId: placeId,
        mapsSourceUrl: mapsSourceUrl,
        locationSource: locationSource,
        description: description,
      );

      _venues = [..._venues, newVenue];
      notifyListeners();
      return newVenue;
    } catch (e) {
      _errorMessage = ApiErrorParser.extractMessage(e, defaultMessage: 'Failed to create venue');
      notifyListeners();
      rethrow;
    }
  }

  /// Resolve Google Maps URL server-side (SSRF safe, free)
  Future<Map<String, dynamic>> resolveMapLink(String url) {
    return _repository.resolveMapLink(url);
  }

  void _setupLiveTimerIfNeeded() {
    _stopLiveTimer();
    if (_selectedEvent?.isLive == true) {
      _liveAutoRefreshTimer = Timer.periodic(const Duration(seconds: 30), (_) async {
        if (_isAutoRefreshing) return;
        _isAutoRefreshing = true;
        try {
          await _fetchDashboardForSelectedEvent();
          notifyListeners();
        } catch (_) {}
        _isAutoRefreshing = false;
      });
    }
  }

  void _stopLiveTimer() {
    _liveAutoRefreshTimer?.cancel();
    _liveAutoRefreshTimer = null;
  }

  /// Complete reset of in-memory dashboard and live event caches on logout or tenant switch.
  void clear() {
    _dashboardData = null;
    _events = [];
    _venues = [];
    _rawLocalEvents = [];
    _rawLocalVenues = [];
    _rawLocalTasks = [];
    _rawLocalStaffShifts = [];
    _passTotalsByEvent = const {};
    _guestSummariesByEvent = const {};
    _selectedEventPasses = const [];
    _selectedEventHosts = const [];
    _selectedEventPassStats = const PassEntryStats();
    _selectedEvent = null;
    _errorMessage = null;
    _status = DashboardStatus.initial;
    _stopLiveTimer();
    notifyListeners();
  }

  @override
  void dispose() {
    _eventsSub?.cancel();
    _venuesSub?.cancel();
    _tasksSub?.cancel();
    _shiftsSub?.cancel();
    _allPassTotalsSub?.cancel();
    _allGuestSummariesSub?.cancel();
    _passesSub?.cancel();
    _hostsSub?.cancel();
    _passStatsSub?.cancel();
    _stopLiveTimer();
    super.dispose();
  }
}
