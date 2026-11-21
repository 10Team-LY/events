import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../models/notification_item_model.dart';

class NotificationsRepository {
  final AppDatabase _database;
  final DioClient _dioClient;

  NotificationsRepository(this._database, this._dioClient);

  /// Reactive stream of notifications directly from Drift SQLite (Zero Network Reads)
  Stream<List<NotificationItemModel>> watchNotifications({bool? unreadOnly}) {
    return _database
        .watchNotifications(unreadOnly: unreadOnly)
        .map((list) => list.map(NotificationItemModel.fromLocal).toList());
  }

  /// Reactive stream of unread count for badge indicators
  Stream<int> watchUnreadCount() {
    return _database.watchUnreadNotificationCount();
  }

  /// Bulk mark notifications read: Optimistic local update + single trip network request
  Future<void> markAsRead(List<int> ids) async {
    if (ids.isEmpty) return;

    // 1. Optimistic write to Drift SQLite
    await _database.markNotificationsReadLocal(ids);

    // 2. Best-effort network call
    try {
      await _dioClient.dio.post(
        ApiConstants.notificationsMarkRead,
        data: {'ids': ids},
      );
    } catch (e) {
      debugPrint('[NOTIF_MARK_READ_NET_WARN] Bulk mark read failed: $e');
    }
  }

  /// Mark all unread notifications read: Optimistic local update + single trip network request
  Future<void> markAllAsRead() async {
    // 1. Optimistic write to Drift SQLite
    await _database.markAllNotificationsReadLocal();

    // 2. Best-effort network call
    try {
      await _dioClient.dio.post(
        ApiConstants.notificationsMarkAllRead,
      );
    } catch (e) {
      debugPrint('[NOTIF_MARK_ALL_READ_NET_WARN] Mark all read failed: $e');
    }
  }

  /// Fetch notification category preferences
  Future<List<Map<String, dynamic>>> getPreferences() async {
    try {
      final resp = await _dioClient.dio.get(ApiConstants.notificationsPreferences);
      final envelope = resp.data;
      if (envelope is Map && envelope['data'] is List) {
        return List<Map<String, dynamic>>.from(envelope['data']);
      }
      return [];
    } catch (e) {
      debugPrint('[NOTIF_PREF_FETCH_WARN] $e');
      return [];
    }
  }

  /// Update notification category preference
  Future<bool> updatePreference(String category, bool enabled) async {
    try {
      final resp = await _dioClient.dio.patch(
        ApiConstants.notificationsPreferences,
        data: {'category': category, 'enabled': enabled},
      );
      return resp.statusCode == 200;
    } catch (e) {
      debugPrint('[NOTIF_PREF_UPDATE_WARN] $e');
      return false;
    }
  }
}
