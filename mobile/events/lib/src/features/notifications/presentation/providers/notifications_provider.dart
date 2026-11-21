import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/sync/sync_service.dart';
import '../../data/models/notification_item_model.dart';
import '../../data/repositories/notifications_repository.dart';

class NotificationsProvider extends ChangeNotifier {
  final NotificationsRepository _repository;
  final SyncService _syncService;

  List<NotificationItemModel> _allNotifications = [];
  int _unreadCount = 0;
  bool _unreadOnly = false;
  bool _isLoading = false;

  StreamSubscription<List<NotificationItemModel>>? _notificationsSub;
  StreamSubscription<int>? _unreadCountSub;

  NotificationsProvider({
    required NotificationsRepository repository,
    required SyncService syncService,
  })  : _repository = repository,
        _syncService = syncService {
    _initStreams();
  }

  List<NotificationItemModel> get notifications {
    if (_unreadOnly) {
      return _allNotifications.where((n) => !n.isRead).toList();
    }
    return _allNotifications;
  }

  int get unreadCount => _unreadCount;
  bool get unreadOnly => _unreadOnly;
  bool get isLoading => _isLoading;

  void _initStreams() {
    _notificationsSub = _repository.watchNotifications().listen((list) {
      _allNotifications = list;
      notifyListeners();
    });

    _unreadCountSub = _repository.watchUnreadCount().listen((count) {
      _unreadCount = count;
      notifyListeners();
    });
  }

  void setFilter({required bool unreadOnly}) {
    if (_unreadOnly != unreadOnly) {
      _unreadOnly = unreadOnly;
      notifyListeners();
    }
  }

  Future<void> markAsRead(int id) async {
    await _repository.markAsRead([id]);
  }

  Future<void> markAllAsRead() async {
    await _repository.markAllAsRead();
  }

  Future<void> refresh() async {
    _isLoading = true;
    notifyListeners();
    try {
      await _syncService.syncDelta(source: 'notifications_pull_refresh', force: true);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _notificationsSub?.cancel();
    _unreadCountSub?.cancel();
    super.dispose();
  }
}
