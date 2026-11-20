import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_error_parser.dart';
import '../../../../core/sync/sync_service.dart';
import '../../../../core/utils/arabic_text_utils.dart';
import '../../../home/data/models/event_summary_model.dart';
import '../../../home/data/models/venue_model.dart';
import '../../data/repositories/venues_repository.dart';

enum VenuesFilter { all, withEvents, noEvents, active, archived, needsLocation }

class VenuesProvider extends ChangeNotifier {
  final VenuesRepository _repository;
  final AppDatabase? _db;
  final SyncService? _syncService;

  VenuesRepository get repository => _repository;

  StreamSubscription? _venuesSub;
  StreamSubscription? _eventsSub;
  List<LocalVenue> _rawLocalVenues = [];
  List<LocalEvent> _rawLocalEvents = [];

  List<VenueModel> _venues = [];
  VenueModel? _selectedVenue;
  VenuesFilter _currentFilter = VenuesFilter.all;
  String _searchQuery = '';
  bool _isLoading = false;
  String? _errorMessage;

  final Set<int> _selectedIds = {};
  bool _isMultiSelectMode = false;

  Set<int> get selectedIds => Set.unmodifiable(_selectedIds);
  bool get isMultiSelectMode => _isMultiSelectMode;
  int get selectedCount => _selectedIds.length;

  bool isVenueSelected(int id) => _selectedIds.contains(id);

  void toggleSelection(int id) {
    if (_selectedIds.contains(id)) {
      _selectedIds.remove(id);
      if (_selectedIds.isEmpty) {
        _isMultiSelectMode = false;
      }
    } else {
      _selectedIds.add(id);
      _isMultiSelectMode = true;
    }
    notifyListeners();
  }

  void startSelection(int id) {
    _selectedIds.add(id);
    _isMultiSelectMode = true;
    notifyListeners();
  }

  void selectAll() {
    _selectedIds.addAll(filteredVenues.map((v) => v.id));
    _isMultiSelectMode = true;
    notifyListeners();
  }

  void clearSelection() {
    _selectedIds.clear();
    _isMultiSelectMode = false;
    notifyListeners();
  }

  Future<bool> deleteSelected() async {
    if (_selectedIds.isEmpty) return false;
    final idsToDelete = _selectedIds.toList();
    try {
      await _repository.bulkDeleteVenues(idsToDelete);
      for (final id in idsToDelete) {
        invalidateVenueEvents(id);
      }
      _venues.removeWhere((v) => idsToDelete.contains(v.id));
      if (_selectedVenue != null && idsToDelete.contains(_selectedVenue!.id)) {
        _selectedVenue = null;
      }
      _selectedIds.clear();
      _isMultiSelectMode = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = ApiErrorParser.extractMessage(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> setArchiveSelected(bool isActive) async {
    if (_selectedIds.isEmpty) return false;
    final idsToToggle = _selectedIds.toList();
    try {
      await _repository.bulkSetArchiveVenues(idsToToggle, isActive);
      for (final id in idsToToggle) {
        final idx = _venues.indexWhere((v) => v.id == id);
        if (idx != -1) {
          _venues[idx] = _venues[idx].copyWith(isActive: isActive);
        }
      }
      _selectedIds.clear();
      _isMultiSelectMode = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = ApiErrorParser.extractMessage(e);
      notifyListeners();
      return false;
    }
  }

  // Cache per venue for lazy loading events
  final Map<int, List<EventSummaryModel>> _venueEventsCache = {};
  final Map<int, bool> _venueEventsLoading = {};
  final Map<int, String?> _venueEventsError = {};
  final Map<int, bool> _venueEventsHasMore = {};
  final Map<int, int> _venueEventsPage = {};

  VenuesProvider(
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
    _venuesSub = _db.watchAllVenues().listen((venues) {
      _rawLocalVenues = venues;
      _rebuildFromLocal();
    });

    _eventsSub = _db.watchEvents().listen((events) {
      _rawLocalEvents = events;
      _rebuildFromLocal();
    });
  }

  void _rebuildFromLocal() {
    if (_rawLocalVenues.isEmpty && _venues.isNotEmpty) {
      // Don't clear if local DB is still warming up unless explicitly wiped
    }

    final newVenues = <VenueModel>[];
    _venueEventsCache.clear();

    for (final v in _rawLocalVenues) {
      final matchingEvents = _rawLocalEvents
          .where((e) => e.venueId == v.id)
          .map((e) => EventSummaryModel.fromLocal(e))
          .toList()
        ..sort((a, b) => a.date.compareTo(b.date));

      _venueEventsCache[v.id] = matchingEvents;
      _venueEventsHasMore[v.id] = false;

      final summary = VenueEventsSummary(
        totalCount: matchingEvents.length,
        upcomingCount: matchingEvents.where((e) => e.isUpcoming).length,
        liveCount: matchingEvents.where((e) => e.isLive).length,
      );
      final eventState = matchingEvents.any((e) => e.isLive)
          ? 'live'
          : (matchingEvents.any((e) => e.isUpcoming) ? 'upcoming' : 'none');

      newVenues.add(
        VenueModel.fromLocal(
          v,
          summary,
          eventState,
        ),
      );
    }

    _venues = newVenues;
    if (_selectedVenue != null) {
      final match = _venues.where((v) => v.id == _selectedVenue!.id);
      _selectedVenue = match.isNotEmpty ? match.first : null;
    }
    _isLoading = false;
    notifyListeners();
  }

  List<VenueModel> get allVenues => _venues;
  List<VenueModel> get venues => _venues;
  VenueModel? get selectedVenue => _selectedVenue;
  VenuesFilter get currentFilter => _currentFilter;
  String get searchQuery => _searchQuery;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<EventSummaryModel>? getEventsForVenue(int venueId) => _venueEventsCache[venueId];
  bool isVenueEventsLoading(int venueId) => _venueEventsLoading[venueId] ?? false;
  String? getVenueEventsError(int venueId) => _venueEventsError[venueId];
  bool hasMoreVenueEvents(int venueId) => _venueEventsHasMore[venueId] ?? false;

  List<VenueModel> get filteredVenues {
    return _venues.where((v) {
      // 1. Status & Events Filter
      switch (_currentFilter) {
        case VenuesFilter.withEvents:
          if (!v.hasEvents) return false;
          break;
        case VenuesFilter.noEvents:
          if (v.hasEvents) return false;
          break;
        case VenuesFilter.active:
          if (!v.isActive) return false;
          break;
        case VenuesFilter.archived:
          if (v.isActive) return false;
          break;
        case VenuesFilter.needsLocation:
          if (v.hasLocation) return false;
          break;
        case VenuesFilter.all:
          break;
      }

      // 2. Search Query with Arabic Normalization
      if (_searchQuery.trim().isNotEmpty) {
        final queryNorm = normalizeArabicText(
          _searchQuery.trim().toLowerCase(),
        );
        final nameNorm = normalizeArabicText(v.name.toLowerCase());
        final cityNorm = normalizeArabicText(v.city.toLowerCase());
        final addressNorm = normalizeArabicText(v.address.toLowerCase());

        final matches =
            nameNorm.contains(queryNorm) ||
            cityNorm.contains(queryNorm) ||
            addressNorm.contains(queryNorm);

        if (!matches) return false;
      }

      return true;
    }).toList();
  }

  Future<void> loadVenues() async {
    if (_db != null) {
      _rebuildFromLocal();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _venues = await _repository.fetchVenues();
      if (_selectedVenue != null) {
        final match = _venues.where((v) => v.id == _selectedVenue!.id);
        _selectedVenue = match.isNotEmpty ? match.first : null;
      }
    } catch (e) {
      _errorMessage = ApiErrorParser.extractMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Explicit pull-to-refresh for venues
  Future<void> refreshVenues() async {
    if (_db != null) {
      if (_syncService != null) {
        try {
          await _syncService.syncDelta(source: 'venues_pull_to_refresh', force: true);
        } catch (e) {
          _errorMessage = ApiErrorParser.extractMessage(e);
        }
      }
      _rebuildFromLocal();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _venues = await _repository.fetchVenues();
      if (_selectedVenue != null) {
        final match = _venues.where((v) => v.id == _selectedVenue!.id);
        _selectedVenue = match.isNotEmpty ? match.first : null;
      }
    } catch (e) {
      _errorMessage = ApiErrorParser.extractMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadVenueEvents(int venueId, {bool refresh = false}) async {
    if (_db != null) {
      if (refresh && _syncService != null) {
        _venueEventsLoading[venueId] = true;
        notifyListeners();
        try {
          await _syncService.syncDelta();
        } catch (e) {
          _venueEventsError[venueId] = ApiErrorParser.extractMessage(e);
        } finally {
          _venueEventsLoading[venueId] = false;
          notifyListeners();
        }
      }
      return;
    }

    if (!refresh && _venueEventsCache.containsKey(venueId)) return;
    if (_venueEventsLoading[venueId] == true) return;

    _venueEventsLoading[venueId] = true;
    _venueEventsError[venueId] = null;
    if (refresh) {
      _venueEventsPage[venueId] = 1;
    }
    final page = _venueEventsPage[venueId] ?? 1;
    notifyListeners();

    try {
      final events = await _repository.fetchEventsForVenue(
        venueId: venueId,
        page: page,
        pageSize: 10,
        ordering: 'date',
      );
      _venueEventsCache[venueId] = events;
      _venueEventsHasMore[venueId] = events.length >= 10;
      _venueEventsPage[venueId] = page;
    } catch (e) {
      _venueEventsError[venueId] = ApiErrorParser.extractMessage(e);
    } finally {
      _venueEventsLoading[venueId] = false;
      notifyListeners();
    }
  }

  Future<void> loadMoreVenueEvents(int venueId) async {
    if (_venueEventsLoading[venueId] == true) return;
    if (_venueEventsHasMore[venueId] == false) return;

    final nextPage = (_venueEventsPage[venueId] ?? 1) + 1;
    _venueEventsLoading[venueId] = true;
    notifyListeners();

    try {
      final newEvents = await _repository.fetchEventsForVenue(
        venueId: venueId,
        page: nextPage,
        pageSize: 10,
        ordering: 'date',
      );
      final currentList = _venueEventsCache[venueId] ?? [];
      _venueEventsCache[venueId] = [...currentList, ...newEvents];
      _venueEventsPage[venueId] = nextPage;
      _venueEventsHasMore[venueId] = newEvents.length >= 10;
    } catch (e) {
      _venueEventsError[venueId] = ApiErrorParser.extractMessage(e);
    } finally {
      _venueEventsLoading[venueId] = false;
      notifyListeners();
    }
  }

  void invalidateVenueEvents([int? venueId]) {
    if (venueId == null) {
      _venueEventsCache.clear();
      _venueEventsPage.clear();
      _venueEventsHasMore.clear();
      _venueEventsError.clear();
    } else {
      _venueEventsCache.remove(venueId);
      _venueEventsPage.remove(venueId);
      _venueEventsHasMore.remove(venueId);
      _venueEventsError.remove(venueId);
    }
    notifyListeners();
  }

  void selectVenue(VenueModel? venue) {
    if (_selectedVenue?.id == venue?.id) return;
    _selectedVenue = venue;
    notifyListeners();
  }

  void setFilter(VenuesFilter filter) {
    if (_currentFilter == filter) return;
    _currentFilter = filter;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  Future<bool> setVenueActive(int id, bool isActive) async {
    try {
      final updated = await _repository.updateVenue(id, {
        'is_active': isActive,
      });
      final idx = _venues.indexWhere((v) => v.id == id);
      if (idx != -1) {
        _venues[idx] = updated;
      }
      if (_selectedVenue?.id == id) {
        _selectedVenue = updated;
      }
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = ApiErrorParser.extractMessage(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteVenue(int id) async {
    try {
      await _repository.deleteVenue(id);
      _venues.removeWhere((v) => v.id == id);
      if (_selectedVenue?.id == id) {
        _selectedVenue = null;
      }
      invalidateVenueEvents(id);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = ApiErrorParser.extractMessage(e);
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _venuesSub?.cancel();
    _eventsSub?.cancel();
    super.dispose();
  }
}

