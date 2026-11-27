import 'dart:async';
import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import '../../../../core/sync/sync_service.dart';
import '../../data/models/notification_item_model.dart';
import '../../data/repositories/notifications_repository.dart';

class NotificationsProvider extends ChangeNotifier {
  final NotificationsRepository _repository;
  final SyncService _syncService;

  List<NotificationItemModel> _allNotifications = [];
  int _unseenCount = 0;
  bool _unreadOnly = false;
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  bool _isOfflinePaging = false;
  String? _oldestCursor;
  int _newIncomingCount = 0;
  int? _initialLatestId;

  StreamSubscription<List<NotificationItemModel>>? _notificationsSub;
  StreamSubscription<int>? _unseenCountSub;
  Future<void>? _activePagingFlight;

  final Set<int> _pendingReadIds = {};
  Timer? _readDebounceTimer;

  NotificationsProvider({
    required NotificationsRepository repository,
    required SyncService syncService,
  }) : _repository = repository,
       _syncService = syncService {
    _initStreams();
  }

  List<NotificationItemModel> get notifications {
    if (_unreadOnly) {
      return _allNotifications.where((n) => !n.isRead).toList();
    }
    return _allNotifications;
  }

  int get unseenCount => _unseenCount;
  int get unreadCount =>
      _unseenCount; // Bell badge reads unseen count (Facebook-style)
  bool get unreadOnly => _unreadOnly;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _hasMore;
  bool get isOfflinePaging => _isOfflinePaging;
  int get newIncomingCount => _newIncomingCount;

  void _initStreams() {
    _notificationsSub = _repository.watchNotifications().listen((list) {
      // Detect newly arriving notifications while screen is active
      if (_allNotifications.isNotEmpty && list.isNotEmpty) {
        final currentTopId = _initialLatestId ?? _allNotifications.first.id;
        final newItems = list.where((n) => n.id > currentTopId).length;
        if (newItems > 0 && newItems != _newIncomingCount) {
          _newIncomingCount = newItems;
        }
      } else if (list.isNotEmpty && _initialLatestId == null) {
        _initialLatestId = list.first.id;
      }

      _allNotifications = list;
      notifyListeners();
    });

    _unseenCountSub = _repository.watchUnseenCount().listen((count) {
      _unseenCount = count;
      notifyListeners();
    });
  }

  void resetNewIncoming() {
    if (_allNotifications.isNotEmpty) {
      _initialLatestId = _allNotifications.first.id;
    }
    _newIncomingCount = 0;
    notifyListeners();
  }

  void setFilter({required bool unreadOnly}) {
    if (_unreadOnly != unreadOnly) {
      _unreadOnly = unreadOnly;
      notifyListeners();
    }
  }

  /// Mark seen on screen open: immediately resets unseen badge
  Future<void> markSeen() async {
    _unseenCount = 0;
    notifyListeners();
    await _repository.markSeen();
  }

  /// Keyset pagination: load next page of older notifications
  Future<void> loadMore() async {
    if (_isLoadingMore || !_hasMore) return;
    if (_activePagingFlight != null) return;

    final completer = Completer<void>();
    _activePagingFlight = completer.future;

    _isLoadingMore = true;
    _isOfflinePaging = false;
    notifyListeners();

    try {
      String? cursorToUse = _oldestCursor;
      if (cursorToUse == null && _allNotifications.isNotEmpty) {
        final oldest = _allNotifications.last;
        final raw = '${oldest.createdAt.toIso8601String()}|${oldest.id}';
        cursorToUse = base64Url.encode(utf8.encode(raw)).replaceAll('=', '');
      }

      final result = await _repository.loadOlderNotifications(
        beforeCursor: cursorToUse,
        limit: 20,
      );

      _oldestCursor = result.nextCursor;
      _hasMore = result.hasMore;
    } catch (e) {
      debugPrint('[NOTIF_LOAD_MORE_ERROR] Keyset pagination error: $e');
      _isOfflinePaging = true;
    } finally {
      _isLoadingMore = false;
      _activePagingFlight = null;
      completer.complete();
      notifyListeners();
    }
  }

  /// Optimistically mark a single notification read with debounced server flush
  Future<void> markAsRead(int id) async {
    await _repository.markAsRead([id]);
    _pendingReadIds.add(id);

    _readDebounceTimer?.cancel();
    _readDebounceTimer = Timer(const Duration(seconds: 2), _flushPendingReads);
  }

  Future<void> markAllAsRead() async {
    _readDebounceTimer?.cancel();
    _pendingReadIds.clear();
    await _repository.markAllAsRead();
  }

  void _flushPendingReads() {
    _readDebounceTimer?.cancel();
    if (_pendingReadIds.isEmpty) return;
    final idsToFlush = _pendingReadIds.toList();
    _pendingReadIds.clear();
    _repository.markAsRead(idsToFlush).ignore();
  }

  Future<void> refresh() async {
    _isLoading = true;
    notifyListeners();
    try {
      await _syncService.syncDelta(
        source: 'notifications_pull_refresh',
        force: true,
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _flushPendingReads();
    _notificationsSub?.cancel();
    _unseenCountSub?.cancel();
    super.dispose();
  }
}
