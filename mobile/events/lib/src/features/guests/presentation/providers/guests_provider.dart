import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_error_parser.dart';
import '../../../../core/sync/sync_service.dart';
import '../../../../core/utils/arabic_text_utils.dart';
import '../../data/models/guest_facet_counts.dart';
import '../../data/models/guest_model.dart';
import '../../data/models/table_model.dart';
import '../../data/repositories/guest_repository.dart';

class GuestsProvider extends ChangeNotifier {
  final GuestRepository _repository;
  final AppDatabase? _db;
  final SyncService? _syncService;

  StreamSubscription? _guestsSub;
  StreamSubscription? _tablesSub;
  List<LocalEventGuest> _rawLocalGuests = [];

  GuestsProvider(
    this._repository, {
    AppDatabase? database,
    SyncService? syncService,
  })  : _db = database,
        _syncService = syncService;

  int? _currentEventId;
  int? get currentEventId => _currentEventId;

  List<GuestItemModel> _guests = [];
  List<GuestItemModel> get guests => List.unmodifiable(_guests);

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isLoadingMore = false;
  bool get isLoadingMore => _isLoadingMore;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  int _totalCount = 0;
  int get totalCount => _totalCount;

  bool _hasNext = false;
  bool get hasNext => _hasNext;

  int _currentPage = 1;

  GuestFacetCounts _facets = const GuestFacetCounts();
  GuestFacetCounts get facets => _facets;

  GuestPeopleTotals _peopleTotals = const GuestPeopleTotals();
  GuestPeopleTotals get peopleTotals => _peopleTotals;

  // Filters
  String _rsvpFilter = 'all'; // all, confirmed, declined, pending
  String get rsvpFilter => _rsvpFilter;

  String? _inviteStatusFilter;
  String? get inviteStatusFilter => _inviteStatusFilter;

  String? _tableFilter; // 'assigned', 'unassigned', or table ID
  String? get tableFilter => _tableFilter;

  bool? _hasCompanionsFilter;
  bool? get hasCompanionsFilter => _hasCompanionsFilter;

  bool? _isCheckedInFilter;
  bool? get isCheckedInFilter => _isCheckedInFilter;

  bool? _needsFixingFilter;
  bool? get needsFixingFilter => _needsFixingFilter;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  String? _ordering;
  String? get ordering => _ordering;

  bool get hasActiveCustomFilters =>
      _rsvpFilter != 'all' ||
      _inviteStatusFilter != null ||
      _tableFilter != null ||
      _hasCompanionsFilter != null ||
      _isCheckedInFilter != null ||
      _needsFixingFilter != null ||
      _searchQuery.isNotEmpty;

  // Multi-Selection State
  final Set<int> _selectedIds = {};
  Set<int> get selectedIds => Set.unmodifiable(_selectedIds);
  bool get isSelectionMode => _selectedIds.isNotEmpty;
  int get selectedCount => _selectedIds.length;

  // Tables Cache
  List<TableModel> _tables = [];
  List<TableModel> get tables => List.unmodifiable(_tables);

  bool _isLoadingTables = false;
  bool get isLoadingTables => _isLoadingTables;

  // ---------------- Scope & Filter Setters ----------------

  void setEventScope(int? eventId) {
    if (_currentEventId == eventId) return;
    _currentEventId = eventId;
    _selectedIds.clear();

    if (_db != null) {
      _guestsSub?.cancel();
      _tablesSub?.cancel();

      if (eventId != null && eventId > 0) {
        _isLoading = true;
        _isLoadingTables = true;
        notifyListeners();

        _guestsSub = _db.watchEventGuests(eventId).listen((localGuests) {
          _rawLocalGuests = localGuests;
          _applyLocalGuests();
        });

        _tablesSub = _db.watchTables(eventId).listen((localTables) {
          _tables = localTables.map((t) => TableModel.fromLocal(t)).toList();
          _isLoadingTables = false;
          notifyListeners();
        });
      } else {
        _rawLocalGuests = [];
        _guests = [];
        _tables = [];
        _facets = const GuestFacetCounts();
        _peopleTotals = const GuestPeopleTotals();
        _totalCount = 0;
        _isLoading = false;
        _isLoadingTables = false;
        notifyListeners();
      }
      return;
    }

    loadGuests(refresh: true);
    if (eventId != null && eventId > 0) {
      loadTables();
    } else {
      _tables = [];
    }
  }

  void _applyLocalGuests() {
    final now = DateTime.now();
    final allGuestModels = _rawLocalGuests.map((g) => GuestItemModel.fromLocal(g)).toList();

    int confirmed = 0;
    int declined = 0;
    int pending = 0;
    int checkedIn = 0;
    int unassignedConfirmed = 0;
    int noReply3d = 0;
    int failedInvites = 0;
    int invalidPhone = 0;

    int totalInvited = 0;
    int confirmedTotal = 0;

    for (final g in allGuestModels) {
      if (g.isAccepted) {
        confirmed++;
        if (g.tableId == null) unassignedConfirmed++;
        confirmedTotal += (1 + g.confirmedCompanions);
      } else if (g.isDeclined) {
        declined++;
      } else {
        pending++;
        if (g.rsvpSentAt != null && now.difference(g.rsvpSentAt!).inDays >= 3) {
          noReply3d++;
        }
      }

      if (g.isCheckedIn) checkedIn++;
      if (g.whatsappStatus.toLowerCase() == 'failed') failedInvites++;
      if (g.phone.trim().isEmpty || !g.phone.trim().startsWith('+')) invalidPhone++;

      totalInvited += (1 + g.allowedCompanions);
    }

    _facets = GuestFacetCounts(
      all: allGuestModels.length,
      confirmed: confirmed,
      declined: declined,
      pending: pending,
      checkedIn: checkedIn,
      unassignedConfirmed: unassignedConfirmed,
      noReply3d: noReply3d,
      failedInvites: failedInvites,
      invalidPhone: invalidPhone,
    );

    _peopleTotals = GuestPeopleTotals(
      totalInvited: totalInvited,
      confirmedTotal: confirmedTotal,
    );

    var filtered = allGuestModels;

    if (_rsvpFilter != 'all') {
      filtered = filtered.where((g) => g.rsvpStatus.toLowerCase() == _rsvpFilter.toLowerCase()).toList();
    }
    if (_inviteStatusFilter != null && _inviteStatusFilter!.isNotEmpty) {
      filtered = filtered.where((g) => g.whatsappStatus.toLowerCase() == _inviteStatusFilter!.toLowerCase()).toList();
    }
    if (_tableFilter != null && _tableFilter!.isNotEmpty) {
      if (_tableFilter == 'assigned') {
        filtered = filtered.where((g) => g.tableId != null).toList();
      } else if (_tableFilter == 'unassigned') {
        filtered = filtered.where((g) => g.tableId == null).toList();
      } else {
        final tableId = int.tryParse(_tableFilter!);
        if (tableId != null) {
          filtered = filtered.where((g) => g.tableId == tableId).toList();
        }
      }
    }
    if (_hasCompanionsFilter != null) {
      filtered = filtered.where((g) => _hasCompanionsFilter!
          ? (g.allowedCompanions > 0 || g.confirmedCompanions > 0)
          : (g.allowedCompanions == 0 && g.confirmedCompanions == 0)).toList();
    }
    if (_isCheckedInFilter != null) {
      filtered = filtered.where((g) => g.isCheckedIn == _isCheckedInFilter).toList();
    }
    if (_needsFixingFilter != null) {
      filtered = filtered.where((g) => _needsFixingFilter!
          ? (g.phone.trim().isEmpty || !g.phone.trim().startsWith('+'))
          : (g.phone.trim().isNotEmpty && g.phone.trim().startsWith('+'))).toList();
    }
    if (_searchQuery.isNotEmpty) {
      final normQuery = normalizeArabicText(_searchQuery.toLowerCase());
      filtered = filtered.where((g) {
        final normName = normalizeArabicText(g.name.toLowerCase());
        final normPhone = g.phone.replaceAll(RegExp(r'[^0-9+]'), '');
        return normName.contains(normQuery) || normPhone.contains(normQuery);
      }).toList();
    }

    if (_ordering != null) {
      if (_ordering == 'name') {
        filtered.sort((a, b) => a.name.compareTo(b.name));
      } else if (_ordering == '-name') {
        filtered.sort((a, b) => b.name.compareTo(a.name));
      } else if (_ordering == '-created_at') {
        filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      } else if (_ordering == 'created_at') {
        filtered.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      } else if (_ordering == 'rsvp_status') {
        filtered.sort((a, b) => a.rsvpStatus.compareTo(b.rsvpStatus));
      }
    }

    _guests = filtered;
    _totalCount = filtered.length;
    _hasNext = false;
    _isLoading = false;
    notifyListeners();
  }

  void setRsvpFilter(String filter) {
    if (_rsvpFilter == filter) return;
    _rsvpFilter = filter;
    if (_db != null) {
      _applyLocalGuests();
    } else {
      loadGuests(refresh: true);
    }
  }

  void setInviteStatusFilter(String? status) {
    if (_inviteStatusFilter == status) return;
    _inviteStatusFilter = status;
    if (_db != null) {
      _applyLocalGuests();
    } else {
      loadGuests(refresh: true);
    }
  }

  void setTableFilter(String? table) {
    if (_tableFilter == table) return;
    _tableFilter = table;
    if (_db != null) {
      _applyLocalGuests();
    } else {
      loadGuests(refresh: true);
    }
  }

  void setHasCompanionsFilter(bool? value) {
    if (_hasCompanionsFilter == value) return;
    _hasCompanionsFilter = value;
    if (_db != null) {
      _applyLocalGuests();
    } else {
      loadGuests(refresh: true);
    }
  }

  void setIsCheckedInFilter(bool? value) {
    if (_isCheckedInFilter == value) return;
    _isCheckedInFilter = value;
    if (_db != null) {
      _applyLocalGuests();
    } else {
      loadGuests(refresh: true);
    }
  }

  void setNeedsFixingFilter(bool? value) {
    if (_needsFixingFilter == value) return;
    _needsFixingFilter = value;
    if (_db != null) {
      _applyLocalGuests();
    } else {
      loadGuests(refresh: true);
    }
  }

  void setSearchQuery(String query) {
    final clean = query.trim();
    if (_searchQuery == clean) return;
    _searchQuery = clean;
    if (_db != null) {
      _applyLocalGuests();
    } else {
      loadGuests(refresh: true);
    }
  }

  void setOrdering(String? ordering) {
    if (_ordering == ordering) return;
    _ordering = ordering;
    if (_db != null) {
      _applyLocalGuests();
    } else {
      loadGuests(refresh: true);
    }
  }

  void clearAllFilters() {
    _rsvpFilter = 'all';
    _inviteStatusFilter = null;
    _tableFilter = null;
    _hasCompanionsFilter = null;
    _isCheckedInFilter = null;
    _needsFixingFilter = null;
    _searchQuery = '';
    _ordering = null;
    if (_db != null) {
      _applyLocalGuests();
    } else {
      loadGuests(refresh: true);
    }
  }

  // ---------------- Selection Mode ----------------

  void toggleSelection(int guestId) {
    if (_selectedIds.contains(guestId)) {
      _selectedIds.remove(guestId);
    } else {
      _selectedIds.add(guestId);
    }
    notifyListeners();
  }

  void selectAll() {
    _selectedIds.addAll(_guests.map((g) => g.id));
    notifyListeners();
  }

  void clearSelection() {
    if (_selectedIds.isEmpty) return;
    _selectedIds.clear();
    notifyListeners();
  }

  // ---------------- Data Loading ----------------

  Future<void> loadGuests({bool refresh = false}) async {
    if (_db != null) {
      if (refresh && _syncService != null) {
        _isLoading = true;
        _errorMessage = null;
        notifyListeners();
        try {
          await _syncService.syncDelta(source: 'event_guests_refresh');
        } catch (e) {
          _errorMessage = ApiErrorParser.parse(e);
        }
      }
      _applyLocalGuests();
      return;
    }

    if (refresh) {
      _currentPage = 1;
      _hasNext = false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await _repository.fetchGuests(
        eventId: _currentEventId,
        rsvpStatus: _rsvpFilter == 'all' ? null : _rsvpFilter,
        inviteStatus: _inviteStatusFilter,
        table: _tableFilter,
        hasCompanions: _hasCompanionsFilter,
        isCheckedIn: _isCheckedInFilter,
        needsFixing: _needsFixingFilter,
        search: _searchQuery,
        ordering: _ordering,
        page: 1,
        pageSize: 20,
      );

      _guests = res.guests;
      _totalCount = res.totalCount;
      _hasNext = res.hasNext;
      _facets = res.facets;
      _peopleTotals = res.peopleTotals;
      _currentPage = 1;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = ApiErrorParser.parse(e);
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (_db != null || _isLoadingMore || !_hasNext || _isLoading) return;

    _isLoadingMore = true;
    notifyListeners();

    try {
      final nextPage = _currentPage + 1;
      final res = await _repository.fetchGuests(
        eventId: _currentEventId,
        rsvpStatus: _rsvpFilter == 'all' ? null : _rsvpFilter,
        inviteStatus: _inviteStatusFilter,
        table: _tableFilter,
        hasCompanions: _hasCompanionsFilter,
        isCheckedIn: _isCheckedInFilter,
        needsFixing: _needsFixingFilter,
        search: _searchQuery,
        ordering: _ordering,
        page: nextPage,
        pageSize: 20,
      );

      _guests.addAll(res.guests);
      _totalCount = res.totalCount;
      _hasNext = res.hasNext;
      _currentPage = nextPage;
      _isLoadingMore = false;
      notifyListeners();
    } catch (_) {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  // ---------------- Single Guest Actions ----------------

  Future<void> updateGuestRsvp(int guestId, String rsvpStatus) async {
    final updated = await _repository.updateGuestRsvp(guestId, rsvpStatus);
    final idx = _guests.indexWhere((g) => g.id == guestId);
    if (idx != -1) {
      _guests[idx] = updated;
      notifyListeners();
    }
  }

  Future<void> updateGuest(int guestId, Map<String, dynamic> data) async {
    if (data.containsKey('allowed_companions') && _db != null) {
      final comp = data['allowed_companions'] as int?;
      if (comp != null) {
        await _db.updateEventGuestCompanions(guestId, comp);
      }
    }
    final updated = await _repository.updateGuest(guestId, data);
    final idx = _guests.indexWhere((g) => g.id == guestId);
    if (idx != -1) {
      _guests[idx] = updated;
      notifyListeners();
    }
  }

  Future<void> deleteGuest(int guestId) async {
    await _repository.deleteGuest(guestId);
    _guests.removeWhere((g) => g.id == guestId);
    _selectedIds.remove(guestId);
    _totalCount = (_totalCount - 1).clamp(0, 999999);
    notifyListeners();
  }

  // ---------------- Bulk Actions ----------------

  Future<BulkActionResult> executeBulkAction({
    required String action,
    Map<String, dynamic>? payload,
  }) async {
    if (_selectedIds.isEmpty) {
      return const BulkActionResult(done: 0, skipped: 0);
    }

    final ids = _selectedIds.toList();
    final result = await _repository.bulkAction(
      eventId: _currentEventId,
      ids: ids,
      action: action,
      payload: payload,
    );

    clearSelection();
    if (_db == null) {
      await loadGuests(refresh: true);
    }
    return result;
  }

  Future<BulkActionResult> bulkAction({
    required String action,
    Map<String, dynamic>? payload,
  }) => executeBulkAction(action: action, payload: payload);

  // ---------------- Tables ----------------

  Future<void> loadTables() async {
    if (_db != null) {
      // Tables are streamed reactively from Drift via _tablesSub
      return;
    }

    if (_currentEventId == null || _currentEventId! <= 0) {
      _tables = [];
      notifyListeners();
      return;
    }

    _isLoadingTables = true;
    notifyListeners();

    try {
      _tables = await _repository.fetchTables(eventId: _currentEventId!);
      _isLoadingTables = false;
      notifyListeners();
    } catch (_) {
      _isLoadingTables = false;
      notifyListeners();
    }
  }

  Future<TableModel> createTable({
    required String tableNumber,
    required int capacity,
  }) async {
    if (_currentEventId == null) throw Exception('No event selected');
    final table = await _repository.createTable(
      eventId: _currentEventId!,
      tableNumber: tableNumber,
      capacity: capacity,
    );
    _tables.add(table);
    notifyListeners();
    return table;
  }

  Future<TableModel> updateTable(int tableId, {String? tableNumber, int? capacity}) async {
    final updated = await _repository.updateTable(
      tableId,
      tableNumber: tableNumber,
      capacity: capacity,
    );
    final idx = _tables.indexWhere((t) => t.id == tableId);
    if (idx != -1) {
      _tables[idx] = updated;
      notifyListeners();
    }
    return updated;
  }

  Future<void> deleteTable(int tableId) async {
    await _repository.deleteTable(tableId);
    _tables.removeWhere((t) => t.id == tableId);
    notifyListeners();
  }

  Future<List<TableModel>> generateTables({
    String prefix = 'Table',
    required int count,
    required int capacity,
    int? startNumber,
    int startFrom = 1,
  }) async {
    if (_currentEventId == null) throw Exception('No event selected');
    final generated = await _repository.generateTables(
      eventId: _currentEventId!,
      count: count,
      capacity: capacity,
      startNumber: startNumber ?? startFrom,
    );
    _tables.addAll(generated);
    notifyListeners();
    return generated;
  }

  // ---------------- Copy & Export ----------------

  Future<CopyGuestsResult> copyGuestsFromEvent({
    required int sourceEventId,
    required bool onlyConfirmed,
  }) async {
    if (_currentEventId == null) throw Exception('No target event selected');
    final result = await _repository.copyFromEvent(
      sourceEventId: sourceEventId,
      targetEventId: _currentEventId!,
      onlyConfirmed: onlyConfirmed,
    );
    await loadGuests(refresh: true);
    return result;
  }

  Future<CopyGuestsResult> copyFromEvent({
    required int sourceEventId,
    int? targetEventId,
    bool includeCompanions = true,
    bool onlyConfirmed = false,
  }) async {
    final target = targetEventId ?? _currentEventId;
    if (target == null) throw Exception('No target event selected');
    final result = await _repository.copyFromEvent(
      sourceEventId: sourceEventId,
      targetEventId: target,
      onlyConfirmed: onlyConfirmed,
    );
    await loadGuests(refresh: true);
    return result;
  }

  Future<String> exportCsv() => exportGuestsCsv();

  Future<String> exportGuestsCsv() async {
    final filters = <String, dynamic>{
      if (_rsvpFilter != 'all') 'rsvp_status': _rsvpFilter,
      if (_inviteStatusFilter != null) 'invite_status': _inviteStatusFilter,
      if (_tableFilter != null) 'table': _tableFilter,
      if (_hasCompanionsFilter != null) 'has_companions': _hasCompanionsFilter,
      if (_isCheckedInFilter != null) 'is_checked_in': _isCheckedInFilter,
      if (_needsFixingFilter != null) 'needs_fixing': _needsFixingFilter,
      if (_searchQuery.isNotEmpty) 'search': _searchQuery,
      if (_ordering != null) 'ordering': _ordering,
    };

    return await _repository.exportGuestsCsv(
      eventId: _currentEventId,
      filters: filters,
    );
  }

  @override
  void dispose() {
    _guestsSub?.cancel();
    _tablesSub?.cancel();
    super.dispose();
  }
}

