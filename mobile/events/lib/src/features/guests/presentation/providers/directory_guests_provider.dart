import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_error_parser.dart';
import '../../../../core/sync/sync_service.dart';
import '../../../../core/utils/arabic_text_utils.dart';
import '../../data/models/directory_guest_model.dart';
import '../../data/repositories/directory_guest_repository.dart';

class DirectoryGuestsProvider extends ChangeNotifier {
  final DirectoryGuestRepository _repository;
  final AppDatabase? _db;
  final SyncService? _syncService;

  StreamSubscription? _guestsSub;
  StreamSubscription? _groupsSub;
  StreamSubscription? _membershipsSub;
  StreamSubscription? _metadataSub;
  String _directoryMode = 'full';

  List<LocalDirectoryGuest> _rawLocalGuests = [];
  List<LocalGuestGroup> _rawLocalGroups = [];
  List<LocalGuestGroupMembership> _rawLocalMemberships = [];

  DirectoryGuestsProvider(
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
    primeFromLocal();

    _metadataSub = _db!.watchSyncMetadata().listen((meta) {
      if (meta != null) {
        _directoryMode = meta.directoryMode;
      }
    });

    _groupsSub = _db.watchGuestGroups().listen((localGroups) {
      _rawLocalGroups = localGroups;
      _applyLocalGuests();
    });

    _membershipsSub = _db.watchGuestGroupMemberships().listen((localMemberships) {
      _rawLocalMemberships = localMemberships;
      _applyLocalGuests();
    });

    _guestsSub = _db.watchDirectoryGuests().listen((localGuests) {
      _rawLocalGuests = localGuests;
      _applyLocalGuests();
    });
  }

  Future<void> primeFromLocal() async {
    if (_db == null) return;
    try {
      final results = await Future.wait([
        _db.getDirectoryGuests(),
        _db.getGuestGroups(),
        _db.getGuestGroupMemberships(),
      ]);
      _rawLocalGuests = results[0] as List<LocalDirectoryGuest>;
      _rawLocalGroups = results[1] as List<LocalGuestGroup>;
      _rawLocalMemberships = results[2] as List<LocalGuestGroupMembership>;
      _applyLocalGuests();
    } catch (_) {}
  }

  void _applyLocalGuests() {
    // 1. Build guestId -> Set<groupId> map from reactive memberships table
    final guestGroupIdsMap = <int, Set<int>>{};
    for (final m in _rawLocalMemberships) {
      guestGroupIdsMap.putIfAbsent(m.guestId, () => <int>{}).add(m.groupId);
    }

    // 2. Unify group IDs per guest from BOTH reactive memberships table and denormalized groupIds column
    final guestFullGroupIdsMap = <int, Set<int>>{};
    final derivedGroupCounts = <int, int>{};

    for (final raw in _rawLocalGuests) {
      final combined = <int>{};
      final fromMemberships = guestGroupIdsMap[raw.id];
      if (fromMemberships != null) {
        combined.addAll(fromMemberships);
      }
      try {
        final decoded = jsonDecode(raw.groupIds);
        if (decoded is List) {
          for (final e in decoded) {
            final gid = (e as num).toInt();
            if (gid > 0) combined.add(gid);
          }
        }
      } catch (_) {}

      guestFullGroupIdsMap[raw.id] = combined;

      if (raw.isActive) {
        for (final gid in combined) {
          derivedGroupCounts[gid] = (derivedGroupCounts[gid] ?? 0) + 1;
        }
      }
    }

    // 3. Recompute accurate member counts for each group from unified active guest memberships
    _groups = _rawLocalGroups.map((g) {
      final actualCount = derivedGroupCounts[g.id] ?? g.memberCount;
      return GuestGroupModel.fromLocal(g).copyWith(memberCount: actualCount);
    }).toList();

    final groupsMap = {for (final g in _groups) g.id: g};
    final allGuests = <DirectoryGuestModel>[];

    for (final raw in _rawLocalGuests) {
      final combined = guestFullGroupIdsMap[raw.id] ?? const {};
      final guestGroups = combined
          .map((id) => groupsMap[id])
          .whereType<GuestGroupModel>()
          .toList();

      allGuests.add(DirectoryGuestModel.fromLocal(raw, guestGroups));
    }

    _allGuests = allGuests;
    var filtered = allGuests;

    if (_selectedGroupId != null) {
      filtered = filtered.where((g) {
        final hasInGroups = g.hasGroup(_selectedGroupId!);
        final hasInRaw = guestFullGroupIdsMap[g.id]?.contains(_selectedGroupId!) ?? false;
        return hasInGroups || hasInRaw;
      }).toList();
    }

    final query = _searchQuery.trim();
    if (query.isNotEmpty) {
      final normQuery = normalizeArabicText(query.toLowerCase());
      filtered = filtered.where((g) {
        final normName = normalizeArabicText(g.name.toLowerCase());
        final normPhone = g.phone.replaceAll(RegExp(r'[^0-9+]'), '');
        final normNotes = normalizeArabicText(g.notes.toLowerCase());
        return normName.contains(normQuery) ||
            normPhone.contains(normQuery) ||
            normNotes.contains(normQuery);
      }).toList();
    }

    _guests = filtered;
    _totalCount = filtered.length;
    _hasNext = false;
    _isLoading = false;
    notifyListeners();
  }

  List<DirectoryGuestModel> _allGuests = [];
  List<DirectoryGuestModel> _guests = [];
  List<GuestGroupModel> _groups = [];
  int? _selectedGroupId;
  String _searchQuery = '';
  bool _isLoading = false;
  String? _errorMessage;
  int _totalCount = 0;
  int _currentPage = 1;
  bool _hasNext = false;

  final Set<int> _selectedIds = {};
  bool _isMultiSelectMode = false;

  List<DirectoryGuestModel> get allGuests => _allGuests;
  List<DirectoryGuestModel> get guests => _guests;
  List<GuestGroupModel> get groups => _groups;
  int? get selectedGroupId => _selectedGroupId;
  String get searchQuery => _searchQuery;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int get totalCount => _totalCount;
  bool get hasNext => _hasNext;
  Set<int> get selectedIds => _selectedIds;
  bool get isMultiSelectMode => _isMultiSelectMode;
  bool get isSelectionMode => _isMultiSelectMode;
  int get selectedCount => _selectedIds.length;

  /// Complete local reset on logout or tenant switch to prevent cross-tenant guest leakage.
  void clear() {
    _allGuests = [];
    _guests = [];
    _groups = [];
    _rawLocalGuests = [];
    _rawLocalGroups = [];
    _rawLocalMemberships = [];
    _selectedIds.clear();
    _isMultiSelectMode = false;
    _searchQuery = '';
    _selectedGroupId = null;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> loadDirectory({bool silent = false}) async {
    if (_db != null) {
      // Local SQLite is the primary source of truth - zero network read
      if (_allGuests.isEmpty) {
        await primeFromLocal();
      }
      _applyLocalGuests();
      return;
    }

    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final results = await Future.wait([
        _repository.fetchGroups(),
        _repository.fetchGuests(
          search: _searchQuery,
          groupId: _selectedGroupId,
          page: 1,
        ),
      ]);

      _groups = results[0] as List<GuestGroupModel>;
      final guestResp = results[1] as PaginatedDirectoryGuestsResponse;
      if (guestResp.guests.isNotEmpty || _allGuests.isEmpty) {
        _guests = guestResp.guests;
        _allGuests = guestResp.guests;
        _totalCount = guestResp.totalCount;
        _hasNext = guestResp.hasNext;
        _currentPage = 1;
      }
    } catch (e) {
      _errorMessage = ApiErrorParser.parse(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadInitialData({bool silent = false}) => loadDirectory(silent: silent);

  Future<void> refresh() async {
    if (_db != null) {
      if (_syncService != null) {
        await _syncService.syncDelta(source: 'directory_guests_refresh');
      }
      await primeFromLocal();
      return;
    }
    await loadDirectory();
  }

  Future<void> setSelectedGroup(int? groupId) async {
    if (_selectedGroupId == groupId) return;
    _selectedGroupId = groupId;
    clearSelection();
    if (_db != null) {
      _applyLocalGuests();
    } else {
      await _loadGuestsPage(1);
    }
  }

  Future<void> setSearchQuery(String query) async {
    if (_searchQuery == query) return;
    _searchQuery = query;
    clearSelection();
    if (_db != null) {
      _applyLocalGuests();
    } else {
      await _loadGuestsPage(1);
    }
  }

  Future<void> loadMore() async {
    if ((_db != null && _directoryMode == 'full') || _isLoading || !_hasNext) return;
    final nextPage = _currentPage + 1;
    try {
      final resp = await _repository.fetchGuests(
        search: _searchQuery,
        groupId: _selectedGroupId,
        page: nextPage,
      );
      _guests = [..._guests, ...resp.guests];
      _totalCount = resp.totalCount;
      _hasNext = resp.hasNext;
      _currentPage = nextPage;
      notifyListeners();
    } catch (e) {
      _errorMessage = ApiErrorParser.parse(e);
      notifyListeners();
    }
  }

  Future<void> _loadGuestsPage(int page) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final resp = await _repository.fetchGuests(
        search: _searchQuery,
        groupId: _selectedGroupId,
        page: page,
      );
      _guests = resp.guests;
      _totalCount = resp.totalCount;
      _hasNext = resp.hasNext;
      _currentPage = page;
    } catch (e) {
      _errorMessage = ApiErrorParser.parse(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  bool isGuestSelected(int id) => _selectedIds.contains(id);

  Future<void> filterByGroup(int? groupId) => setSelectedGroup(groupId);

  Future<void> search(String query) => setSearchQuery(query);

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

  void selectAll() {
    _selectedIds.addAll(_guests.map((g) => g.id));
    _isMultiSelectMode = true;
    notifyListeners();
  }

  void clearSelection() {
    _selectedIds.clear();
    _isMultiSelectMode = false;
    notifyListeners();
  }

  Future<bool> createGuest({
    required String name,
    required String phone,
    int defaultCompanions = 0,
    String notes = '',
    List<int>? groupIds,
  }) async {
    try {
      final created = await _repository.createGuest(
        name: name,
        phone: phone,
        defaultCompanions: defaultCompanions,
        notes: notes,
        groupIds: groupIds,
      );
      _guests.insert(0, created);
      if (!_allGuests.any((g) => g.id == created.id)) {
        _allGuests.insert(0, created);
      }
      _totalCount += 1;
      // Refresh groups to update member counts
      _groups = await _repository.fetchGroups();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = ApiErrorParser.parse(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateGuest(
    int id, {
    String? name,
    String? phone,
    int? defaultCompanions,
    String? notes,
    bool? doNotMessage,
    bool? isActive,
    List<int>? groupIds,
  }) async {
    try {
      final updated = await _repository.updateGuest(
        id,
        name: name,
        phone: phone,
        defaultCompanions: defaultCompanions,
        notes: notes,
        doNotMessage: doNotMessage,
        isActive: isActive,
        groupIds: groupIds,
      );
      final idx = _guests.indexWhere((g) => g.id == id);
      if (idx != -1) {
        _guests[idx] = updated;
      }
      _groups = await _repository.fetchGroups();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = ApiErrorParser.parse(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteGuest(int id) async {
    try {
      await _repository.deleteGuest(id);
      _guests.removeWhere((g) => g.id == id);
      _totalCount = (_totalCount - 1).clamp(0, double.infinity).toInt();
      _selectedIds.remove(id);
      _groups = await _repository.fetchGroups();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = ApiErrorParser.parse(e);
      notifyListeners();
      return false;
    }
  }

  /// Bulk deletes all currently selected guests from the directory using a single API request.
  Future<bool> deleteSelected() async {
    if (_selectedIds.isEmpty) return false;
    final idsToDelete = _selectedIds.toList();
    try {
      await _repository.bulkDeleteGuests(idsToDelete);
      _guests.removeWhere((g) => idsToDelete.contains(g.id));
      _totalCount = (_totalCount - idsToDelete.length).clamp(0, double.infinity).toInt();
      _selectedIds.clear();
      _isMultiSelectMode = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = ApiErrorParser.parse(e);
      notifyListeners();
      return false;
    }
  }

  Future<GuestGroupModel?> createGroup(String name, String color, [String? description]) async {
    try {
      final created = await _repository.createGroup(name, color, description);
      final existingIdx = _groups.indexWhere((g) => g.id == created.id);
      if (existingIdx == -1) {
        _groups.add(created);
      } else {
        _groups[existingIdx] = created;
      }
      notifyListeners();
      return created;
    } catch (e) {
      _errorMessage = ApiErrorParser.parse(e);
      notifyListeners();
      return null;
    }
  }

  Future<bool> updateGroup(int id, String name, String color, [String? description]) async {
    try {
      final updated = await _repository.updateGroup(id, name, color, description);
      final idx = _groups.indexWhere((g) => g.id == id);
      if (idx != -1) {
        _groups[idx] = updated;
      }
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = ApiErrorParser.parse(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteGroup(int id) async {
    try {
      await _repository.deleteGroup(id);
      _groups.removeWhere((g) => g.id == id);
      if (_selectedGroupId == id) {
        _selectedGroupId = null;
        await _loadGuestsPage(1);
      } else {
        notifyListeners();
      }
      return true;
    } catch (e) {
      _errorMessage = ApiErrorParser.parse(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> addSelectedToGroup(int groupId) async {
    if (_selectedIds.isEmpty) return false;
    try {
      await _repository.addMembersToGroup(groupId, _selectedIds.toList());
      clearSelection();
      await refresh();
      return true;
    } catch (e) {
      _errorMessage = ApiErrorParser.parse(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> setGroupMembers(int groupId, List<int> guestIds) async {
    try {
      await _repository.setGroupMembers(groupId, guestIds);
      await refresh();
      return true;
    } catch (e) {
      _errorMessage = ApiErrorParser.parse(e);
      notifyListeners();
      return false;
    }
  }

  Future<String> exportCsv() async {
    return await _repository.exportCsv(
      search: _searchQuery,
      groupId: _selectedGroupId,
    );
  }

  @override
  void dispose() {
    _guestsSub?.cancel();
    _groupsSub?.cancel();
    _membershipsSub?.cancel();
    _metadataSub?.cancel();
    super.dispose();
  }
}
