import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_error_parser.dart';
import '../../../../core/sync/sync_service.dart';
import '../../../../core/utils/arabic_text_utils.dart';
import '../../../home/data/models/event_summary_model.dart';
import '../../../home/data/models/venue_model.dart';
import '../../data/repositories/events_repository.dart';

enum EventsLoadingState { initial, loading, loadingMore, success, error, empty }

class EventsProvider extends ChangeNotifier {
  final EventsRepository _repository;
  final AppDatabase? _db;
  final SyncService? _syncService;

  StreamSubscription? _eventsSub;
  StreamSubscription? _draftsSub;
  StreamSubscription? _venuesSub;
  StreamSubscription? _passesSub;
  StreamSubscription? _guestSummariesSub;
  List<LocalEvent> _rawLocalEvents = [];
  List<LocalEventDraft> _rawLocalDrafts = [];
  List<LocalVenue> _rawLocalVenues = [];
  Map<int, ({int passCount, int enteredTotal, int? quotaTotal, bool hasSent})>
      _passTotalsByEvent = const {};
  Map<int, LocalEventGuestSummary> _guestSummariesByEvent = const {};

  EventsLoadingState _state = EventsLoadingState.initial;
  EventsLoadingState get state => _state;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  List<EventSummaryModel> _events = [];
  List<EventSummaryModel> get events => _events;

  String _selectedStatus = 'upcoming'; // 'upcoming' (default), 'live', 'finished', 'cancelled'
  String get selectedStatus => _selectedStatus;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  int _currentPage = 1;
  bool _hasNext = false;
  bool get hasNext => _hasNext;

  int _totalCount = 0;
  int get totalCount => _totalCount;

  bool _isOffline = false;
  bool get isOffline => _isOffline;

  Timer? _searchDebounce;

  EventsProvider(
    this._repository, {
    AppDatabase? database,
    SyncService? syncService,
  })  : _db = database,
        _syncService = syncService {
    if (_db != null) {
      _initDriftStream();
    }
  }

  void _initDriftStream() {
    _eventsSub = _db!.watchEvents().listen((localEvents) {
      _rawLocalEvents = localEvents;
      _applyLocalFilter();
    });
    _draftsSub = _db.watchDrafts().listen((localDrafts) {
      _rawLocalDrafts = localDrafts;
      _applyLocalFilter();
    });
    _venuesSub = _db.watchVenues().listen((localVenues) {
      _rawLocalVenues = localVenues;
      _applyLocalFilter();
    });
    _passesSub = _db.watchPassTotalsByEvent().listen((totals) {
      _passTotalsByEvent = totals;
      _applyLocalFilter();
    });
    _guestSummariesSub = _db.watchEventGuestSummariesByEvent().listen((
      summaries,
    ) {
      _guestSummariesByEvent = summaries;
      _applyLocalFilter();
    });
  }

  void _applyLocalFilter() {
    final venueById = <int, VenueModel>{
      for (final v in _rawLocalVenues) v.id: VenueModel.fromLocal(v),
    };
    final allEvents = _rawLocalEvents.map((e) {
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
    final allDrafts = _rawLocalDrafts.map((d) => EventSummaryModel.fromLocalDraft(d)).toList();

    var filtered = allEvents;

    // Filter by status
    if (_selectedStatus == 'draft') {
      filtered = allDrafts;
    } else if (_selectedStatus.isNotEmpty && _selectedStatus.toLowerCase() != 'all') {
      filtered = filtered.where((e) {
        if (_selectedStatus == 'live') return e.isLive;
        if (_selectedStatus == 'upcoming') return e.isUpcoming;
        if (_selectedStatus == 'finished') return e.isFinished;
        if (_selectedStatus == 'cancelled') return e.isCancelled;
        return e.status.toLowerCase() == _selectedStatus.toLowerCase();
      }).toList();
    }

    // Filter by search query (Arabic-normalized)
    final query = _searchQuery.trim();
    if (query.isNotEmpty) {
      final normQuery = normalizeArabicText(query.toLowerCase());
      filtered = filtered.where((e) {
        final normTitle = normalizeArabicText(e.title.toLowerCase());
        final normVenue = normalizeArabicText(e.venueName.toLowerCase());
        return normTitle.contains(normQuery) || normVenue.contains(normQuery);
      }).toList();
    }

    _events = filtered;
    _totalCount = filtered.length;
    _hasNext = false;
    _state = _events.isEmpty ? EventsLoadingState.empty : EventsLoadingState.success;
    notifyListeners();
  }

  bool get isLoading => _state == EventsLoadingState.loading;
  bool get isLoadingMore => _state == EventsLoadingState.loadingMore;

  /// Load initial or refreshed events list
  Future<void> loadEvents({bool refresh = false}) async {
    if (_db != null) {
      if (refresh && _syncService != null) {
        _state = EventsLoadingState.loading;
        _errorMessage = null;
        notifyListeners();
        try {
          await _syncService.syncDelta();
        } catch (e) {
          _errorMessage = ApiErrorParser.parse(e);
        }
      }
      _applyLocalFilter();
      return;
    }

    if (refresh) {
      _currentPage = 1;
    }

    _state = EventsLoadingState.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _repository.fetchEvents(
        status: _selectedStatus,
        search: _searchQuery,
        page: 1,
        pageSize: 15,
      );

      _events = result.events;
      _totalCount = result.totalCount;
      _hasNext = result.hasNext;
      _currentPage = 1;
      _isOffline = false;

      _state = _events.isEmpty ? EventsLoadingState.empty : EventsLoadingState.success;
    } catch (e) {
      _errorMessage = ApiErrorParser.parse(e);
      _state = EventsLoadingState.error;
    }

    notifyListeners();
  }

  /// Paginated infinite scroll loader
  Future<void> loadMore() async {
    if (_db != null || !_hasNext || isLoading || isLoadingMore) return;

    _state = EventsLoadingState.loadingMore;
    notifyListeners();

    try {
      final nextPage = _currentPage + 1;
      final result = await _repository.fetchEvents(
        status: _selectedStatus,
        search: _searchQuery,
        page: nextPage,
        pageSize: 15,
      );

      _events.addAll(result.events);
      _totalCount = result.totalCount;
      _hasNext = result.hasNext;
      _currentPage = nextPage;
      _state = EventsLoadingState.success;
    } catch (_) {
      // Don't kill the whole list on loadMore failure
      _state = EventsLoadingState.success;
    }

    notifyListeners();
  }

  /// Switch status filter chip
  void setStatusFilter(String status) {
    if (_selectedStatus == status) return;
    _selectedStatus = status;
    if (_db != null) {
      _applyLocalFilter();
    } else {
      loadEvents(refresh: true);
    }
  }

  /// Real-time search with debounce or instant local filter
  void onSearchChanged(String query) {
    _searchQuery = query;
    if (_db != null) {
      _applyLocalFilter();
    } else {
      _searchDebounce?.cancel();
      _searchDebounce = Timer(const Duration(milliseconds: 300), () {
        loadEvents(refresh: true);
      });
    }
  }

  /// Clear active search
  void clearSearch() {
    if (_searchQuery.isEmpty) return;
    _searchQuery = '';
    if (_db != null) {
      _applyLocalFilter();
    } else {
      loadEvents(refresh: true);
    }
  }

  /// Cancel event
  Future<EventSummaryModel?> cancelEvent(int eventId, {String? reason}) async {
    try {
      final updated = await _repository.cancelEvent(eventId, reason: reason);
      _replaceOrRemoveEvent(updated);
      notifyListeners();
      return updated;
    } catch (e) {
      _errorMessage = ApiErrorParser.parse(e);
      notifyListeners();
      return null;
    }
  }

  /// Duplicate event
  Future<EventSummaryModel?> duplicateEvent(int eventId) async {
    try {
      final duplicated = await _repository.duplicateEvent(eventId);
      if (_selectedStatus == 'upcoming') {
        _events.insert(0, duplicated);
        _totalCount++;
        _state = EventsLoadingState.success;
        notifyListeners();
      }
      return duplicated;
    } catch (e) {
      _errorMessage = ApiErrorParser.parse(e);
      notifyListeners();
      return null;
    }
  }

  /// Delete event (guarded against 409 when guests exist, or local delete if draft)
  Future<bool> deleteEvent(int eventId, {String? draftId}) async {
    if (draftId != null && _db != null) {
      await _db.deleteDraft(draftId);
      _events.removeWhere((e) => e.draftId == draftId);
      _totalCount = (_totalCount - 1).clamp(0, 999999);
      if (_events.isEmpty) {
        _state = EventsLoadingState.empty;
      }
      notifyListeners();
      return true;
    }

    try {
      await _repository.deleteEvent(eventId);
      _events.removeWhere((e) => e.id == eventId);
      _totalCount = (_totalCount - 1).clamp(0, 999999);
      if (_events.isEmpty) {
        _state = EventsLoadingState.empty;
      }
      notifyListeners();
      return true;
    } on EventHasGuestsException {
      rethrow;
    } catch (e) {
      _errorMessage = ApiErrorParser.parse(e);
      notifyListeners();
      return false;
    }
  }

  /// Update event in list in-place (e.g. after edit or guest counts change)
  void updateEventInList(EventSummaryModel updatedEvent) {
    _replaceOrRemoveEvent(updatedEvent);
    notifyListeners();
  }

  void _replaceOrRemoveEvent(EventSummaryModel updatedEvent) {
    final index = _events.indexWhere((e) => e.id == updatedEvent.id);
    if (index != -1) {
      // If status changed and doesn't match active filter, remove from view
      if (_selectedStatus.isNotEmpty &&
          updatedEvent.status.toLowerCase() != _selectedStatus.toLowerCase()) {
        _events.removeAt(index);
        _totalCount = (_totalCount - 1).clamp(0, 999999);
        if (_events.isEmpty) {
          _state = EventsLoadingState.empty;
        }
      } else {
        _events[index] = updatedEvent;
      }
    }
  }

  @override
  void dispose() {
    _eventsSub?.cancel();
    _draftsSub?.cancel();
    _venuesSub?.cancel();
    _passesSub?.cancel();
    _guestSummariesSub?.cancel();
    _searchDebounce?.cancel();
    super.dispose();
  }
}

