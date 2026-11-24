import 'dart:async';
import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../models/notification_item_model.dart';

class NotificationPageResult {
  final List<NotificationItemModel> items;
  final String? nextCursor;
  final bool hasMore;

  const NotificationPageResult({
    required this.items,
    required this.nextCursor,
    required this.hasMore,
  });
}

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

  /// Reactive stream of unseen count for bell badge indicator (Facebook-style)
  Stream<int> watchUnseenCount() {
    return _database.watchUnseenNotificationCount();
  }

  /// Legacy stream of unread items count
  Stream<int> watchUnreadCount() {
    return _database.watchUnreadNotificationCount();
  }

  /// Get cached unseen count
  Future<int> getUnseenCount() {
    return _database.getUnseenNotificationCount();
  }

  /// Optimistic mark-seen: immediately resets local badge to 0 and updates server watermark
  Future<void> markSeen() async {
    // 1. Optimistic reset in local SQLite
    await _database.setUnseenNotificationCount(0);

    // 2. Best-effort network call
    try {
      await _dioClient.dio.post(ApiConstants.notificationsMarkSeen);
    } catch (e) {
      debugPrint('[NOTIF_MARK_SEEN_WARN] Server watermark update failed: $e');
    }
  }

  /// Keyset cursor pagination: fetch older notifications before cursor and upsert into Drift
  Future<NotificationPageResult> loadOlderNotifications({
    String? beforeCursor,
    int limit = 20,
  }) async {
    final queryParams = <String, dynamic>{'limit': limit};
    if (beforeCursor != null && beforeCursor.isNotEmpty) {
      queryParams['before'] = beforeCursor;
    }

    final resp = await _dioClient.dio.get(
      ApiConstants.notifications,
      queryParameters: queryParams,
    );

    if (resp.statusCode == 200 && resp.data is Map<String, dynamic>) {
      final data = resp.data as Map<String, dynamic>;
      final rawResults = (data['results'] as List?) ?? [];
      final nextCursor = data['next_cursor'] as String?;
      final hasMore = data['has_more'] as bool? ?? false;

      final companions = <NotificationsTableCompanion>[];
      final items = <NotificationItemModel>[];

      for (final raw in rawResults) {
        if (raw is Map<String, dynamic>) {
          final comp = _mapToCompanion(raw);
          companions.add(comp);
          items.add(NotificationItemModel(
            id: comp.id.value,
            recipientId: comp.recipientId.value,
            type: comp.type.value,
            params: raw['params'] is Map<String, dynamic>
                ? raw['params'] as Map<String, dynamic>
                : {},
            eventId: comp.eventId.value,
            isRead: comp.isRead.value,
            readAt: comp.readAt.value,
            createdAt: comp.createdAt.value,
            version: comp.version.value,
          ));
        }
      }

      // Upsert into Drift SQLite and prune to max 200 locally
      await _database.upsertNotifications(companions);

      return NotificationPageResult(
        items: items,
        nextCursor: nextCursor,
        hasMore: hasMore,
      );
    }

    return const NotificationPageResult(
      items: [],
      nextCursor: null,
      hasMore: false,
    );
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
        ApiConstants.notificationsMarkRead,
        data: {'all': true},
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

  NotificationsTableCompanion _mapToCompanion(Map<String, dynamic> m) {
    final rawParams = m['params'];
    final paramsStr = rawParams is Map
        ? jsonEncode(rawParams)
        : (rawParams?.toString() ?? '{}');

    DateTime createdAt = DateTime.now();
    if (m['created_at'] != null) {
      try {
        createdAt = DateTime.parse(m['created_at'].toString());
      } catch (_) {}
    }

    DateTime? readAt;
    if (m['read_at'] != null) {
      try {
        readAt = DateTime.parse(m['read_at'].toString());
      } catch (_) {}
    }

    int id = 0;
    if (m['id'] != null) {
      id = int.tryParse(m['id'].toString()) ?? 0;
    }

    int recipientId = 0;
    if (m['recipient'] != null) {
      recipientId = int.tryParse(m['recipient'].toString()) ?? 0;
    }

    int? eventId;
    if (m['event'] != null) {
      eventId = int.tryParse(m['event'].toString());
    }

    return NotificationsTableCompanion(
      id: Value(id),
      recipientId: Value(recipientId),
      type: Value(m['type']?.toString() ?? ''),
      params: Value(paramsStr),
      eventId: Value(eventId),
      isRead: Value(m['is_read'] == true || m['is_read'] == 'true'),
      readAt: Value(readAt),
      createdAt: Value(createdAt),
      version: Value(int.tryParse(m['version']?.toString() ?? '1') ?? 1),
      updatedAt: Value(DateTime.now()),
    );
  }
}
