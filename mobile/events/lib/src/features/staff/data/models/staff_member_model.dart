import 'dart:convert';
import 'package:drift/drift.dart';
import '../../../../core/database/app_database.dart';

class StaffAssignedEventModel {
  final int id;
  final String title;
  final DateTime? date;
  final String status;
  final String venueName;

  const StaffAssignedEventModel({
    required this.id,
    required this.title,
    this.date,
    this.status = 'upcoming',
    this.venueName = '',
  });

  factory StaffAssignedEventModel.fromJson(Map<String, dynamic> json) {
    return StaffAssignedEventModel(
      id: json['id'] as int? ?? 0,
      title: json['title'] as String? ?? '',
      date: json['date'] != null ? DateTime.tryParse(json['date'] as String) : null,
      status: json['status'] as String? ?? 'upcoming',
      venueName: json['venue_name'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'date': date?.toIso8601String(),
      'status': status,
      'venue_name': venueName,
    };
  }
}

class StaffMemberModel {
  final int id;
  final String username;
  final String email;
  final String fullName;
  final String phoneNumber;
  final String role;
  final String defaultRole;
  final bool isActive;
  final String status;
  final int assignedEventsCount;
  final List<StaffAssignedEventModel> assignedEvents;
  final DateTime? invitedAt;
  final DateTime? lastLogin;
  final DateTime? disabledAt;
  final DateTime? createdAt;
  final bool mustChangePassword;

  const StaffMemberModel({
    required this.id,
    this.username = '',
    this.email = '',
    required this.fullName,
    required this.phoneNumber,
    this.role = 'staff',
    this.defaultRole = 'gate_scanner',
    this.isActive = true,
    this.status = 'invited',
    this.assignedEventsCount = 0,
    this.assignedEvents = const [],
    this.invitedAt,
    this.lastLogin,
    this.disabledAt,
    this.createdAt,
    this.mustChangePassword = false,
  });

  factory StaffMemberModel.fromJson(Map<String, dynamic> json) {
    // Parse assigned events if present
    List<StaffAssignedEventModel> events = [];
    if (json['assigned_events'] != null && json['assigned_events'] is List) {
      events = (json['assigned_events'] as List)
          .whereType<Map<String, dynamic>>()
          .map(StaffAssignedEventModel.fromJson)
          .toList();
    }

    final rawName = (json['full_name'] as String? ?? '').trim();
    final fName = (json['first_name'] as String? ?? '').trim();
    final lName = (json['last_name'] as String? ?? '').trim();
    final phone = (json['phone_number'] as String? ?? '').trim();
    final uName = (json['username'] as String? ?? '').trim();

    String resolvedName;
    if (rawName.isNotEmpty && !_isUuidOrRawId(rawName)) {
      resolvedName = rawName;
    } else if ((fName.isNotEmpty || lName.isNotEmpty) && !_isUuidOrRawId('$fName $lName')) {
      resolvedName = '$fName $lName'.trim();
    } else if (uName.isNotEmpty && !_isUuidOrRawId(uName)) {
      resolvedName = uName;
    } else if (phone.isNotEmpty) {
      resolvedName = phone;
    } else {
      resolvedName = 'منظم البوابة';
    }

    final rawStatus = json['status'] as String?;
    final isActiveVal = json['is_active'] as bool? ?? true;
    final derivedStatus = rawStatus ?? (!isActiveVal ? 'disabled' : (json['last_login'] == null ? 'invited' : 'active'));

    return StaffMemberModel(
      id: json['id'] as int? ?? 0,
      username: json['username'] as String? ?? '',
      email: json['email'] as String? ?? '',
      fullName: resolvedName,
      phoneNumber: json['phone_number'] as String? ?? '',
      role: json['role'] as String? ?? 'staff',
      defaultRole: json['default_role'] as String? ?? 'gate_scanner',
      isActive: isActiveVal,
      status: derivedStatus,
      assignedEventsCount: (json['assigned_events_count'] as int?) ?? events.length,
      assignedEvents: events,
      invitedAt: json['invited_at'] != null ? DateTime.tryParse(json['invited_at'] as String) : null,
      lastLogin: json['last_login'] != null ? DateTime.tryParse(json['last_login'] as String) : null,
      disabledAt: json['disabled_at'] != null ? DateTime.tryParse(json['disabled_at'] as String) : null,
      createdAt: json['date_joined'] != null ? DateTime.tryParse(json['date_joined'] as String) : null,
      mustChangePassword: json['must_change_password'] as bool? ?? false,
    );
  }

  factory StaffMemberModel.fromLocal(LocalStaff local) {
    List<int> eventIds = [];
    try {
      final decoded = jsonDecode(local.assignedEventIds);
      if (decoded is List) {
        eventIds = decoded
            .map((e) => (e is num) ? e.toInt() : int.tryParse(e.toString()) ?? 0)
            .where((e) => e > 0)
            .toList();
      }
    } catch (_) {}

    final assignedEvents = eventIds.map((id) => StaffAssignedEventModel(id: id, title: '')).toList();

    return StaffMemberModel(
      id: local.id,
      username: local.username,
      email: local.email,
      fullName: local.fullName,
      phoneNumber: local.phoneNumber,
      role: local.role,
      defaultRole: 'gate_scanner',
      isActive: local.isActive,
      status: local.status,
      assignedEventsCount: local.assignedEventsCount > 0 ? local.assignedEventsCount : eventIds.length,
      assignedEvents: assignedEvents,
      invitedAt: local.invitedAt,
      lastLogin: local.lastLogin,
      disabledAt: local.disabledAt,
      createdAt: local.createdAt,
      mustChangePassword: local.mustChangePassword,
    );
  }

  StaffTableCompanion toCompanion() {
    final eventIds = assignedEvents.map((e) => e.id).toList();
    return StaffTableCompanion(
      id: Value(id),
      username: Value(username),
      email: Value(email),
      fullName: Value(fullName),
      phoneNumber: Value(phoneNumber),
      role: Value(role),
      isActive: Value(isActive),
      status: Value(status),
      assignedEventsCount: Value(assignedEventsCount),
      assignedEventIds: Value(jsonEncode(eventIds)),
      invitedAt: Value(invitedAt),
      lastLogin: Value(lastLogin),
      disabledAt: Value(disabledAt),
      createdAt: Value(createdAt),
      mustChangePassword: Value(mustChangePassword),
    );
  }

  static bool _isUuidOrRawId(String? s) {
    if (s == null || s.trim().isEmpty) return true;
    final trimmed = s.trim().toLowerCase();
    if (RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$').hasMatch(trimmed)) return true;
    if (RegExp(r'^[0-9a-f]{32}$').hasMatch(trimmed)) return true;
    if (trimmed.contains(RegExp(r'[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}'))) return true;
    if (trimmed.length >= 16 &&
        RegExp(r'^[a-z0-9_\-]+$').hasMatch(trimmed) &&
        RegExp(r'\d{4,}').hasMatch(trimmed)) {
      return true;
    }
    return false;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'email': email,
      'full_name': fullName,
      'phone_number': phoneNumber,
      'role': role,
      'default_role': defaultRole,
      'is_active': isActive,
      'status': status,
      'assigned_events_count': assignedEventsCount,
      'assigned_events': assignedEvents.map((e) => e.toJson()).toList(),
      'invited_at': invitedAt?.toIso8601String(),
      'last_login': lastLogin?.toIso8601String(),
      'disabled_at': disabledAt?.toIso8601String(),
      'date_joined': createdAt?.toIso8601String(),
      'must_change_password': mustChangePassword,
    };
  }

  /// Initials for avatar representation (e.g., "Ahmad Gatekeeper" -> "AG")
  String get initials {
    final clean = fullName.trim();
    if (clean.isEmpty || _isUuidOrRawId(clean)) return 'S';
    final parts = clean.split(RegExp(r'\s+'));
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      final first = parts[0].runes.first;
      final second = parts[1].runes.first;
      return '${String.fromCharCode(first)}${String.fromCharCode(second)}'.toUpperCase();
    }
    final runes = clean.runes;
    return runes.isNotEmpty ? String.fromCharCode(runes.first).toUpperCase() : 'S';
  }

  bool get isInvited => status == 'invited';
  bool get isCurrentlyActive => isActive && status == 'active';
  bool get isDisabled => !isActive || status == 'disabled';

  /// Convenience alias for phoneNumber
  String get phone => phoneNumber;

  /// Set of assigned event IDs for fast lookup
  Set<int> get assignedEventIds => assignedEvents.map((e) => e.id).toSet();

  StaffMemberModel copyWith({
    int? id,
    String? username,
    String? email,
    String? fullName,
    String? phoneNumber,
    String? role,
    String? defaultRole,
    bool? isActive,
    String? status,
    int? assignedEventsCount,
    List<StaffAssignedEventModel>? assignedEvents,
    DateTime? invitedAt,
    DateTime? lastLogin,
    DateTime? disabledAt,
    DateTime? createdAt,
    bool? mustChangePassword,
  }) {
    return StaffMemberModel(
      id: id ?? this.id,
      username: username ?? this.username,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      role: role ?? this.role,
      defaultRole: defaultRole ?? this.defaultRole,
      isActive: isActive ?? this.isActive,
      status: status ?? this.status,
      assignedEventsCount: assignedEventsCount ?? this.assignedEventsCount,
      assignedEvents: assignedEvents ?? this.assignedEvents,
      invitedAt: invitedAt ?? this.invitedAt,
      lastLogin: lastLogin ?? this.lastLogin,
      disabledAt: disabledAt ?? this.disabledAt,
      createdAt: createdAt ?? this.createdAt,
      mustChangePassword: mustChangePassword ?? this.mustChangePassword,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StaffMemberModel && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

class CreateStaffResponse {
  final StaffMemberModel staff;
  final String temporaryPassword;
  final bool mustChangePassword;
  final DateTime? tempPasswordExpiresAt;

  const CreateStaffResponse({
    required this.staff,
    required this.temporaryPassword,
    this.mustChangePassword = true,
    this.tempPasswordExpiresAt,
  });

  factory CreateStaffResponse.fromJson(Map<String, dynamic> json) {
    // Top-level payload or inside envelope 'data'
    final rawData = json['data'] is Map<String, dynamic> ? json['data'] as Map<String, dynamic> : json;
    final staffModel = StaffMemberModel.fromJson(rawData);
    final tempPw = (rawData['temporary_password'] as String?) ?? (json['temporary_password'] as String?) ?? '';
    final expires = (rawData['temp_password_expires_at'] as String?) ?? (json['temp_password_expires_at'] as String?);

    return CreateStaffResponse(
      staff: staffModel,
      temporaryPassword: tempPw,
      mustChangePassword: rawData['must_change_password'] as bool? ?? true,
      tempPasswordExpiresAt: expires != null ? DateTime.tryParse(expires) : null,
    );
  }
}

class BulkCreateStaffResponse {
  final int createdCount;
  final int duplicatesCount;
  final List<StaffMemberModel> staff;
  final List<Map<String, dynamic>> duplicates;

  const BulkCreateStaffResponse({
    required this.createdCount,
    required this.duplicatesCount,
    required this.staff,
    this.duplicates = const [],
  });

  factory BulkCreateStaffResponse.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'] is Map<String, dynamic> ? json['data'] as Map<String, dynamic> : json;
    final staffList = (rawData['staff'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(StaffMemberModel.fromJson)
        .toList();
    final dupList = (rawData['duplicates'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .toList();

    return BulkCreateStaffResponse(
      createdCount: rawData['created_count'] as int? ?? staffList.length,
      duplicatesCount: rawData['duplicates_count'] as int? ?? dupList.length,
      staff: staffList,
      duplicates: dupList,
    );
  }
}

class BulkDeleteStaffResult {
  final int deletedCount;
  final List<int> deletedIds;
  final int failedCount;
  final List<Map<String, dynamic>> failed;

  const BulkDeleteStaffResult({
    required this.deletedCount,
    required this.deletedIds,
    required this.failedCount,
    required this.failed,
  });

  bool get hasFailures => failedCount > 0;
}
