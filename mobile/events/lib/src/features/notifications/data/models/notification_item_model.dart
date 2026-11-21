import 'dart:convert';
import '../../../../core/database/app_database.dart';

class NotificationItemModel {
  final int id;
  final int recipientId;
  final String type;
  final Map<String, dynamic> params;
  final int? eventId;
  final bool isRead;
  final DateTime? readAt;
  final DateTime createdAt;
  final int version;

  const NotificationItemModel({
    required this.id,
    required this.recipientId,
    required this.type,
    required this.params,
    this.eventId,
    required this.isRead,
    this.readAt,
    required this.createdAt,
    required this.version,
  });

  factory NotificationItemModel.fromLocal(LocalNotification local) {
    Map<String, dynamic> parsedParams = {};
    if (local.params.isNotEmpty) {
      try {
        final decoded = jsonDecode(local.params);
        if (decoded is Map<String, dynamic>) {
          parsedParams = decoded;
        }
      } catch (_) {}
    }

    return NotificationItemModel(
      id: local.id,
      recipientId: local.recipientId,
      type: local.type,
      params: parsedParams,
      eventId: local.eventId,
      isRead: local.isRead,
      readAt: local.readAt,
      createdAt: local.createdAt,
      version: local.version,
    );
  }

  NotificationItemModel copyWith({
    bool? isRead,
    DateTime? readAt,
  }) {
    return NotificationItemModel(
      id: id,
      recipientId: recipientId,
      type: type,
      params: params,
      eventId: eventId,
      isRead: isRead ?? this.isRead,
      readAt: readAt ?? this.readAt,
      createdAt: createdAt,
      version: version,
    );
  }
}
