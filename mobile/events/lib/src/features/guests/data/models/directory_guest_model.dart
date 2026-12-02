import 'package:material_ui/material_ui.dart';
import '../../../../core/database/app_database.dart';

class GuestGroupModel {
  final int id;
  final String name;
  final String color;
  final String description;
  final int memberCount;
  final DateTime? createdAt;

  const GuestGroupModel({
    required this.id,
    required this.name,
    this.color = 'amber',
    this.description = '',
    this.memberCount = 0,
    this.createdAt,
  });

  factory GuestGroupModel.fromJson(Map<String, dynamic> json) {
    return GuestGroupModel(
      id: json['id'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      color: json['color'] as String? ?? 'amber',
      description: json['description'] as String? ?? '',
      memberCount: json['member_count'] as int? ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  factory GuestGroupModel.fromLocal(LocalGuestGroup local) {
    return GuestGroupModel(
      id: local.id,
      name: local.name,
      color: local.color,
      description: local.description,
      memberCount: local.memberCount,
      createdAt: local.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'name': name, 'color': color, 'description': description};
  }

  Color get displayColor {
    switch (color.toLowerCase()) {
      case 'emerald':
      case 'green':
        return const Color(0xFF059669);
      case 'indigo':
        return const Color(0xFF4F46E5);
      case 'purple':
        return const Color(0xFF7C3AED);
      case 'rose':
      case 'red':
        return const Color(0xFFE11D48);
      case 'cyan':
      case 'teal':
        return const Color(0xFF0891B2);
      case 'orange':
        return const Color(0xFFEA580C);
      case 'blue':
        return const Color(0xFF2563EB);
      case 'amber':
      case 'yellow':
      default:
        return const Color(0xFFD97706);
    }
  }

  GuestGroupModel copyWith({
    int? id,
    String? name,
    String? color,
    String? description,
    int? memberCount,
    DateTime? createdAt,
  }) {
    return GuestGroupModel(
      id: id ?? this.id,
      name: name ?? this.name,
      color: color ?? this.color,
      description: description ?? this.description,
      memberCount: memberCount ?? this.memberCount,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class DirectoryGuestModel {
  final int id;
  final String name;
  final String phone;
  final String email;
  final int defaultCompanions;
  final String notes;
  final bool doNotMessage;
  final bool isActive;
  final List<GuestGroupModel> groups;
  final int eventsCount;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const DirectoryGuestModel({
    required this.id,
    required this.name,
    required this.phone,
    this.email = '',
    this.defaultCompanions = 0,
    this.notes = '',
    this.doNotMessage = false,
    this.isActive = true,
    this.groups = const [],
    this.eventsCount = 0,
    required this.createdAt,
    this.updatedAt,
  });

  String get initials {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return trimmed[0].toUpperCase();
  }

  int get totalPartySize => 1 + defaultCompanions;

  bool hasGroup(int groupId) => groups.any((g) => g.id == groupId);

  factory DirectoryGuestModel.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic val) {
      if (val == null) return DateTime.now();
      return DateTime.tryParse(val.toString()) ?? DateTime.now();
    }

    final groupsRaw = json['groups'] as List? ?? [];

    return DirectoryGuestModel(
      id: json['id'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      email: json['email'] as String? ?? '',
      defaultCompanions: json['default_companions'] as int? ?? 0,
      notes: json['notes'] as String? ?? '',
      doNotMessage: json['do_not_message'] as bool? ?? false,
      isActive: json['is_active'] as bool? ?? true,
      groups: groupsRaw
          .whereType<Map<String, dynamic>>()
          .map((g) => GuestGroupModel.fromJson(g))
          .toList(),
      eventsCount: json['events_count'] as int? ?? 0,
      createdAt: parseDate(json['created_at']),
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }

  factory DirectoryGuestModel.fromLocal(
    LocalDirectoryGuest local, [
    List<GuestGroupModel> groups = const [],
  ]) {
    return DirectoryGuestModel(
      id: local.id,
      name: local.name,
      phone: local.phone,
      email: '',
      defaultCompanions: local.defaultCompanions,
      notes: local.notes,
      doNotMessage: local.doNotMessage,
      isActive: local.isActive,
      groups: groups,
      eventsCount: 0,
      createdAt: local.updatedAt ?? DateTime.now(),
      updatedAt: local.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'email': email,
      'default_companions': defaultCompanions,
      'notes': notes,
      'do_not_message': doNotMessage,
      'is_active': isActive,
      'group_ids': groups.map((g) => g.id).toList(),
    };
  }

  DirectoryGuestModel copyWith({
    int? id,
    String? name,
    String? phone,
    String? email,
    int? defaultCompanions,
    String? notes,
    bool? doNotMessage,
    bool? isActive,
    List<GuestGroupModel>? groups,
    int? eventsCount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DirectoryGuestModel(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      defaultCompanions: defaultCompanions ?? this.defaultCompanions,
      notes: notes ?? this.notes,
      doNotMessage: doNotMessage ?? this.doNotMessage,
      isActive: isActive ?? this.isActive,
      groups: groups ?? this.groups,
      eventsCount: eventsCount ?? this.eventsCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
