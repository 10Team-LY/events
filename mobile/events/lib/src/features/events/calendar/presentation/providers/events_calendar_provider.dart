import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:events/src/core/database/app_database.dart';
import 'package:events/src/features/home/data/models/event_summary_model.dart';
import 'package:events/src/features/home/data/models/venue_model.dart';
import 'package:events/src/features/events/data/repositories/events_repository.dart';
import 'package:events/src/features/events/calendar/domain/calendar_models.dart';
import 'package:events/src/features/events/calendar/domain/calendar_slot_math.dart';
import 'package:events/src/features/events/calendar/domain/workspace_timezone.dart';

class EventsCalendarProvider extends ChangeNotifier {
  final EventsRepository _eventsRepo;
  final AppDatabase? _db;

  CalendarViewMode _viewMode = CalendarViewMode.month;
  CalendarViewMode get viewMode => _viewMode;

  bool _isCalendarModeActive = false;
  bool get isCalendarModeActive => _isCalendarModeActive;

  DateTime _focusedDate = DateTime.now();
  DateTime get focusedDate => _focusedDate;

  DateTime _selectedDate = DateTime.now();
  DateTime get selectedDate => _selectedDate;

  int? _selectedVenueId; // null = all venues
  int? get selectedVenueId => _selectedVenueId;

  CalendarSlotSelection? _activeSlot;
  CalendarSlotSelection? get activeSlot => _activeSlot;

  bool _isLoadingRange = false;
  bool get isLoadingRange => _isLoadingRange;

  bool _isRangeNotDownloaded = false;
  bool get isRangeNotDownloaded => _isRangeNotDownloaded;

  String? _rangeError;
  String? get rangeError => _rangeError;

  List<LocalVenue> _venues = [];
  List<LocalVenue> get venues => _venues;
  Map<int, VenueModel> _venuesMap = {};

  List<LocalEvent> _rawFocusedEvents = [];
  List<LocalEvent> _rawCurrentMonthEvents = [];

  List<EventSummaryModel> _allEvents = [];
  List<EventSummaryModel> _currentMonthEvents = [];
  Map<String, List<EventSummaryModel>> _eventsByDay = {};

  StreamSubscription? _venuesSub;
  StreamSubscription? _eventsSub;
  StreamSubscription? _currentMonthEventsSub;
  Timer? _debounceFetchTimer;

  static const int syncPastDays = 90;
  static const int syncFutureDays = 365;

  EventsCalendarProvider(this._eventsRepo, [this._db]) {
    _initStreams();
  }

  void _initStreams() {
    if (_db == null) return;

    // 1. Watch venues
    _venuesSub = _db.watchVenues().listen((venueList) {
      _venues = venueList;
      _venuesMap = {
        for (final v in venueList)
          v.id: VenueModel(
            id: v.id,
            name: v.name,
            address: v.address,
            city: v.city,
            capacity: v.capacity,
          ),
      };
      if (_rawCurrentMonthEvents.isNotEmpty) {
        _currentMonthEvents = _rawCurrentMonthEvents.map((e) {
          final venue = _venuesMap[e.venueId];
          return EventSummaryModel.fromLocal(e, venue);
        }).toList();
      }
      if (_rawFocusedEvents.isNotEmpty) {
        _allEvents = _rawFocusedEvents.map((e) {
          final venue = _venuesMap[e.venueId];
          return EventSummaryModel.fromLocal(e, venue);
        }).toList();
      }
      _rebuildEventBuckets();
    });

    // 2. Watch current month events (Dashboard & widgets decoupled from calendar focus)
    final now = DateTime.now();
    final startOfCurrentMonth = DateTime(now.year, now.month, 1);
    final endOfCurrentMonth = DateTime(now.year, now.month + 1, 0);
    final curFrom = startOfCurrentMonth.subtract(const Duration(days: 7));
    final curTo = endOfCurrentMonth.add(const Duration(days: 7));

    _currentMonthEventsSub = _db
        .watchEventsInRange(from: curFrom, to: curTo)
        .listen((localEvents) {
          _rawCurrentMonthEvents = localEvents;
          _currentMonthEvents = localEvents.map((e) {
            final venue = _venuesMap[e.venueId];
            return EventSummaryModel.fromLocal(e, venue);
          }).toList();
          notifyListeners();
        });

    // 3. Watch focused month events for calendar view
    _updateEventsSubscription();
  }

  void _updateEventsSubscription() {
    _eventsSub?.cancel();
    if (_db == null) return;

    // Determine current month window with 7-day padding
    final startOfMonth = DateTime(_focusedDate.year, _focusedDate.month, 1);
    final endOfMonth = DateTime(_focusedDate.year, _focusedDate.month + 1, 0);
    final from = startOfMonth.subtract(const Duration(days: 7));
    final to = endOfMonth.add(const Duration(days: 7));

    _eventsSub = _db.watchEventsInRange(from: from, to: to).listen((
      localEvents,
    ) {
      _rawFocusedEvents = localEvents;
      _allEvents = localEvents.map((e) {
        final venue = _venuesMap[e.venueId];
        return EventSummaryModel.fromLocal(e, venue);
      }).toList();
      _rebuildEventBuckets();
    });

    // Check if range is outside standard bootstrap sync window
    _checkAndFetchRangeIfNeeded(from, to);
  }

  void _rebuildEventBuckets() {
    final Map<String, List<EventSummaryModel>> buckets = {};

    for (final event in _allEvents) {
      // Split event slices if spanning multiple days
      final slices = WorkspaceTimezone.sliceEventByDays(event);
      for (final slice in slices) {
        final key = WorkspaceTimezone.dayKey(slice.day);
        buckets.putIfAbsent(key, () => []).add(slice.event);
      }
    }

    _eventsByDay = buckets;
    notifyListeners();
  }

  void _checkAndFetchRangeIfNeeded(DateTime from, DateTime to) {
    _debounceFetchTimer?.cancel();
    _isRangeNotDownloaded = false;
    _rangeError = null;

    final now = DateTime.now();
    final bootstrapStart = now.subtract(const Duration(days: syncPastDays));
    final bootstrapEnd = now.add(const Duration(days: syncFutureDays));

    // If within standard bootstrap sync, no remote range fetch is needed
    if (!from.isBefore(bootstrapStart) && !to.isAfter(bootstrapEnd)) {
      notifyListeners();
      return;
    }

    // Debounce network request by 300ms to allow smooth month swiping
    _debounceFetchTimer = Timer(const Duration(milliseconds: 300), () async {
      if (_db == null) return;
      final isLoaded = await _db.isRangeLoaded(from, to);
      if (isLoaded) return;

      _isLoadingRange = true;
      notifyListeners();

      try {
        await _eventsRepo.fetchAndCacheRange(from: from, to: to);
        _isLoadingRange = false;
        _isRangeNotDownloaded = false;
        notifyListeners();
      } catch (e) {
        _isLoadingRange = false;
        _isRangeNotDownloaded = true;
        _rangeError = e.toString();
        notifyListeners();
      }
    });
  }

  // ---------- ACCESSORS ----------

  List<EventSummaryModel> eventsForDay(DateTime day) {
    final key = WorkspaceTimezone.dayKey(day);
    final list = _eventsByDay[key] ?? const [];
    if (_selectedVenueId != null) {
      return list.where((e) => e.effectiveVenueId == _selectedVenueId).toList();
    }
    return list;
  }

  List<EventSummaryModel> get eventsForSelectedDay =>
      eventsForDay(_selectedDate);

  List<EventSummaryModel> get eventsInFocusedMonth {
    final year = _focusedDate.year;
    final month = _focusedDate.month;
    return _allEvents
        .where((e) => e.date.year == year && e.date.month == month)
        .toList();
  }

  /// Events for the real-time present month (DateTime.now()), decoupled from calendar navigation.
  List<EventSummaryModel> get eventsInCurrentMonth {
    final now = DateTime.now();
    final source = (_db != null || _currentMonthEvents.isNotEmpty)
        ? _currentMonthEvents
        : _allEvents;
    return source
        .where((e) => e.date.year == now.year && e.date.month == now.month)
        .toList();
  }

  /// Upcoming events scheduled in the current month (from today onward).
  List<EventSummaryModel> get upcomingEventsInCurrentMonth {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final list = eventsInCurrentMonth
        .where((e) => !e.date.isBefore(today))
        .toList();
    list.sort((a, b) => a.date.compareTo(b.date));
    return list;
  }

  /// Number of distinct venues booked in the currently focused month.
  int get activeVenuesCountInFocusedMonth {
    final venues = <int>{};
    for (final e in eventsInFocusedMonth) {
      final vid = e.effectiveVenueId ?? e.venueId;
      if (vid != null) venues.add(vid);
    }
    return venues.length;
  }

  /// Count of upcoming events in the currently focused month.
  int get upcomingEventsCountInFocusedMonth {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return eventsInFocusedMonth.where((e) => !e.date.isBefore(today)).length;
  }

  List<EventSummaryModel> get upcomingEvents {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final list = _allEvents.where((e) => !e.date.isBefore(today)).toList();
    list.sort((a, b) => a.date.compareTo(b.date));
    return list;
  }

  @visibleForTesting
  void setEventsForTesting(
    List<EventSummaryModel> events, {
    List<EventSummaryModel>? currentMonthEvents,
  }) {
    _allEvents = events;
    _currentMonthEvents = currentMonthEvents ?? events;
    _rebuildEventBuckets();
  }

  // ---------- VIEW ACTIONS ----------

  void setCalendarModeActive(bool active) {
    if (_isCalendarModeActive == active) return;
    _isCalendarModeActive = active;
    notifyListeners();
  }

  void setViewMode(CalendarViewMode mode) {
    if (_viewMode == mode) return;
    _viewMode = mode;
    _activeSlot = null;
    notifyListeners();
  }

  void setFocusedDate(DateTime date) {
    final monthChanged =
        _focusedDate.year != date.year || _focusedDate.month != date.month;
    _focusedDate = date;
    _selectedDate = date;
    _activeSlot = null;

    if (monthChanged) {
      _updateEventsSubscription();
    } else {
      notifyListeners();
    }
  }

  void setSelectedDate(DateTime date) {
    _selectedDate = date;
    _activeSlot = null;
    notifyListeners();
  }

  void previousMonth() {
    final prev = DateTime(_focusedDate.year, _focusedDate.month - 1, 1);
    setFocusedDate(prev);
  }

  void nextMonth() {
    final next = DateTime(_focusedDate.year, _focusedDate.month + 1, 1);
    setFocusedDate(next);
  }

  void previousDay() {
    final prev = _selectedDate.subtract(const Duration(days: 1));
    setFocusedDate(prev);
  }

  void nextDay() {
    final next = _selectedDate.add(const Duration(days: 1));
    setFocusedDate(next);
  }

  void jumpToToday() {
    setFocusedDate(DateTime.now());
  }

  void setSelectedVenueId(int? venueId) {
    if (_selectedVenueId == venueId) return;
    _selectedVenueId = venueId;
    _activeSlot = null;
    notifyListeners();
  }

  // ---------- SLOT SELECTION & CONFLICTS ----------

  void selectSlot({
    required int venueId,
    required String venueName,
    required DateTime date,
    required TimeOfDay startTime,
    Duration duration = const Duration(hours: 1),
  }) {
    final initialSlot = CalendarSlotSelection(
      venueId: venueId,
      venueName: venueName,
      date: date,
      startTime: startTime,
      duration: duration,
    );

    final conflict = CalendarSlotMath.findSlotConflict(initialSlot, _allEvents);

    _activeSlot = initialSlot.copyWith(
      hasConflict: conflict != null,
      conflictingEventTitle: conflict?.title,
    );
    notifyListeners();
  }

  void updateSlotDuration(Duration duration) {
    if (_activeSlot == null) return;
    final updated = _activeSlot!.copyWith(duration: duration);
    final conflict = CalendarSlotMath.findSlotConflict(updated, _allEvents);

    _activeSlot = updated.copyWith(
      hasConflict: conflict != null,
      conflictingEventTitle: conflict?.title,
    );
    notifyListeners();
  }

  void clearSlot() {
    if (_activeSlot != null) {
      _activeSlot = null;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _debounceFetchTimer?.cancel();
    _venuesSub?.cancel();
    _eventsSub?.cancel();
    _currentMonthEventsSub?.cancel();
    super.dispose();
  }
}
