import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_error_parser.dart';
import '../../../../core/sync/sync_service.dart';
import '../../../../core/utils/arabic_text_utils.dart';
import '../../data/models/staff_member_model.dart';
import '../../data/repositories/staff_repository.dart';

enum StaffFilter { all, active, invited, disabled }

class StaffProvider extends ChangeNotifier {
  final StaffRepository _repository;
  final AppDatabase? _database;
  final SyncService? _syncService;

  StreamSubscription? _staffSub;

  StaffProvider(
    this._repository, {
    AppDatabase? database,
    SyncService? syncService,
  })  : _database = database,
        _syncService = syncService {
    if (_database != null) {
      _initDriftStream();
    }
  }

  void _initDriftStream() {
    _primeFromLocal();
    _staffSub = _database?.watchStaff().listen((localStaff) {
      _staffList = localStaff.map((s) => StaffMemberModel.fromLocal(s)).toList();
      _isLoading = false;
      notifyListeners();
    });
  }

  Future<void> _primeFromLocal() async {
    if (_database == null) return;
    try {
      final localStaff = await _database.getStaffList();
      if (localStaff.isNotEmpty && _staffList.isEmpty) {
        _staffList = localStaff.map((s) => StaffMemberModel.fromLocal(s)).toList();
        notifyListeners();
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _staffSub?.cancel();
    super.dispose();
  }

  StaffRepository get repository => _repository;

  List<StaffMemberModel> _staffList = [];
  bool _isLoading = false;
  String? _errorMessage;
  StaffFilter _currentFilter = StaffFilter.all;
  String _searchQuery = '';

  final Set<int> _selectedIds = {};
  bool _isMultiSelectMode = false;

  List<StaffMemberModel> get allStaff => _staffList;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  StaffFilter get currentFilter => _currentFilter;
  String get searchQuery => _searchQuery;

  Set<int> get selectedIds => Set.unmodifiable(_selectedIds);
  bool get isMultiSelectMode => _isMultiSelectMode;
  int get selectedCount => _selectedIds.length;

  bool isStaffSelected(int id) => _selectedIds.contains(id);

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
    _selectedIds.addAll(filteredStaff.map((s) => s.id));
    _isMultiSelectMode = true;
    notifyListeners();
  }

  void clearSelection() {
    _selectedIds.clear();
    _isMultiSelectMode = false;
    notifyListeners();
  }

  /// Complete local reset on logout or tenant switch to prevent cross-tenant staff leakage.
  void clear() {
    _staffList = [];
    _selectedIds.clear();
    _isMultiSelectMode = false;
    _searchQuery = '';
    _errorMessage = null;
    _currentFilter = StaffFilter.all;
    notifyListeners();
  }

  int get totalCount => _staffList.length;
  int get activeCount => _staffList.where((s) => s.isCurrentlyActive).length;
  int get invitedCount => _staffList.where((s) => s.isInvited).length;
  int get disabledCount => _staffList.where((s) => s.isDisabled).length;

  /// Returns staff filtered by current status chip and real-time search query.
  List<StaffMemberModel> get filteredStaff {
    return _staffList.where((staff) {
      // 1. Status Filter
      switch (_currentFilter) {
        case StaffFilter.all:
          break;
        case StaffFilter.active:
          if (!staff.isCurrentlyActive) return false;
          break;
        case StaffFilter.invited:
          if (!staff.isInvited) return false;
          break;
        case StaffFilter.disabled:
          if (!staff.isDisabled) return false;
          break;
      }

      // 2. Search Query with Arabic normalization
      if (_searchQuery.trim().isNotEmpty) {
        final normQuery = normalizeArabicText(_searchQuery);
        final normName = normalizeArabicText(staff.fullName);
        final normPhone = staff.phoneNumber.replaceAll(RegExp(r'[\s\-\(\)\+]'), '');
        final cleanQuery = _searchQuery.replaceAll(RegExp(r'[\s\-\(\)\+]'), '');

        final matchesName = normName.contains(normQuery);
        final matchesPhone = normPhone.contains(cleanQuery);
        final matchesEmail = staff.email.toLowerCase().contains(_searchQuery.toLowerCase());

        if (!matchesName && !matchesPhone && !matchesEmail) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  void setFilter(StaffFilter filter) {
    if (_currentFilter != filter) {
      _currentFilter = filter;
      notifyListeners();
    }
  }

  void setSearchQuery(String query) {
    if (_searchQuery != query) {
      _searchQuery = query;
      notifyListeners();
    }
  }

  Future<void> loadStaff({bool silent = false}) async {
    if (_database != null) {
      if (_staffList.isEmpty) {
        await _primeFromLocal();
      }
      return;
    }

    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final list = await _repository.getStaffList();
      _staffList = list;
      _errorMessage = null;
    } catch (e) {
      if (_staffList.isEmpty) {
        _errorMessage = e.toString();
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Explicit pull-to-refresh for staff list
  Future<void> refreshStaff() async {
    if (_database != null) {
      if (_syncService != null) {
        try {
          await _syncService.syncDelta(source: 'staff_pull_to_refresh', force: true);
        } catch (e) {
          _errorMessage = e.toString();
        }
      }
      await _primeFromLocal();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final list = await _repository.getStaffList();
      _staffList = list;
      _errorMessage = null;
    } catch (e) {
      _errorMessage = ApiErrorParser.parse(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<CreateStaffResponse> createStaff({
    required String fullName,
    required String phoneNumber,
    String? email,
    String? defaultRole,
    List<int>? eventIds,
  }) async {
    final response = await _repository.createStaff(
      fullName: fullName,
      phoneNumber: phoneNumber,
      email: email,
      defaultRole: defaultRole,
      eventIds: eventIds,
    );

    // Prepend newly created staff member to local list
    _staffList = [response.staff, ..._staffList];
    notifyListeners();
    return response;
  }

  Future<BulkCreateStaffResponse> bulkCreateStaff({
    required List<Map<String, dynamic>> staffList,
    List<int>? eventIds,
  }) async {
    final response = await _repository.bulkCreateStaff(
      staff: staffList,
      eventIds: eventIds,
    );

    if (response.staff.isNotEmpty) {
      _staffList = [...response.staff, ..._staffList];
      notifyListeners();
    }
    return response;
  }

  Future<StaffMemberModel> updateStaff(
    int staffId, {
    String? fullName,
    String? phoneNumber,
    String? email,
    String? defaultRole,
  }) async {
    final updated = await _repository.updateStaff(
      staffId,
      fullName: fullName,
      phoneNumber: phoneNumber,
      email: email,
      defaultRole: defaultRole,
    );

    final idx = _staffList.indexWhere((s) => s.id == staffId);
    if (idx != -1) {
      _staffList[idx] = updated;
      notifyListeners();
    }
    return updated;
  }

  Future<StaffMemberModel> deactivateStaff(int staffId) async {
    final updated = await _repository.deactivateStaff(staffId);
    final idx = _staffList.indexWhere((s) => s.id == staffId);
    if (idx != -1) {
      _staffList[idx] = updated;
      notifyListeners();
    }
    return updated;
  }

  Future<StaffMemberModel> activateStaff(int staffId) async {
    final updated = await _repository.activateStaff(staffId);
    final idx = _staffList.indexWhere((s) => s.id == staffId);
    if (idx != -1) {
      _staffList[idx] = updated;
      notifyListeners();
    }
    return updated;
  }

  Future<String> resetPassword(int staffId) async {
    final newPassword = await _repository.resetPassword(staffId);
    // Mark staff member as invited/mustChangePassword locally
    final idx = _staffList.indexWhere((s) => s.id == staffId);
    if (idx != -1) {
      _staffList[idx] = _staffList[idx].copyWith(
        status: 'invited',
        mustChangePassword: true,
      );
      notifyListeners();
    }
    return newPassword;
  }

  Future<void> assignStaffToEvent(int eventId, List<int> staffIds) async {
    await _repository.assignStaffToEvent(eventId, staffIds);
    await loadStaff();
  }

  Future<void> replaceEventStaff(
    int eventId,
    List<Map<String, dynamic>> staffItems,
  ) async {
    await _repository.replaceEventStaff(eventId, staffItems);
    await loadStaff();
  }

  Future<({int renotifiedCount, List<int> skippedRateLimited})> renotifyEventStaff(
    int eventId,
    List<int> staffIds, {
    bool readd = false,
  }) async {
    return _repository.renotifyEventStaff(eventId, staffIds, readd: readd);
  }

  Future<StaffMemberModel> assignEvents(int staffId, List<int> eventIds) async {
    final updated = await _repository.assignEvents(staffId, eventIds);
    final idx = _staffList.indexWhere((s) => s.id == staffId);
    if (idx != -1) {
      _staffList[idx] = updated;
      notifyListeners();
    }
    return updated;
  }

  Future<void> deleteStaff(int staffId) async {
    await _repository.deleteStaff(staffId);
    _staffList.removeWhere((s) => s.id == staffId);
    _selectedIds.remove(staffId);
    if (_selectedIds.isEmpty) {
      _isMultiSelectMode = false;
    }
    notifyListeners();
  }

  /// Bulk deletes all currently selected staff members using a single API request.
  Future<bool> deleteSelected() async {
    if (_selectedIds.isEmpty) return false;
    final idsToDelete = _selectedIds.toList();
    try {
      final result = await _repository.bulkDeleteStaff(idsToDelete);
      _staffList.removeWhere((s) => result.deletedIds.contains(s.id));
      _selectedIds.removeWhere((id) => result.deletedIds.contains(id));
      if (_selectedIds.isEmpty) {
        _isMultiSelectMode = false;
      }
      notifyListeners();
      return result.deletedCount > 0;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  StaffMemberModel? getStaffById(int id) {
    try {
      return _staffList.firstWhere((s) => s.id == id);
    } catch (_) {
      return null;
    }
  }
}
