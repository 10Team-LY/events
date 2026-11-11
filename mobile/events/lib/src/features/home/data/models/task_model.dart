import '../../../../core/database/app_database.dart';

class TaskModel {
  final int id;
  final int eventId;
  final String title;
  final String description;
  final int? assignedToId;
  final String? assignedToUsername;
  final String priority;
  final bool isCompleted;
  final DateTime? dueDate;
  final DateTime? completedAt;

  const TaskModel({
    required this.id,
    this.eventId = 0,
    required this.title,
    this.description = '',
    this.assignedToId,
    this.assignedToUsername,
    this.priority = 'medium',
    this.isCompleted = false,
    this.dueDate,
    this.completedAt,
  });

  bool get isHighPriority => priority.toLowerCase() == 'high';
  bool get isOverdue => dueDate != null && !isCompleted && dueDate!.isBefore(DateTime.now());

  TaskModel copyWith({
    int? id,
    int? eventId,
    String? title,
    String? description,
    int? assignedToId,
    String? assignedToUsername,
    String? priority,
    bool? isCompleted,
    DateTime? dueDate,
    DateTime? completedAt,
  }) {
    return TaskModel(
      id: id ?? this.id,
      eventId: eventId ?? this.eventId,
      title: title ?? this.title,
      description: description ?? this.description,
      assignedToId: assignedToId ?? this.assignedToId,
      assignedToUsername: assignedToUsername ?? this.assignedToUsername,
      priority: priority ?? this.priority,
      isCompleted: isCompleted ?? this.isCompleted,
      dueDate: dueDate ?? this.dueDate,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  factory TaskModel.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      return DateTime.tryParse(val.toString());
    }

    return TaskModel(
      id: json['id'] as int? ?? 0,
      eventId: json['event'] as int? ?? 0,
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      assignedToId: json['assigned_to'] as int?,
      assignedToUsername: json['assigned_to_username'] as String?,
      priority: json['priority'] as String? ?? 'medium',
      isCompleted: json['is_completed'] as bool? ?? false,
      dueDate: parseDate(json['due_date']),
      completedAt: parseDate(json['completed_at']),
    );
  }

  factory TaskModel.fromLocal(LocalTask local) {
    return TaskModel(
      id: local.id,
      eventId: local.eventId,
      title: local.title,
      description: local.description,
      assignedToId: local.assignedToId,
      assignedToUsername: null,
      priority: local.priority,
      isCompleted: local.isCompleted,
      dueDate: local.dueDate,
      completedAt: local.completedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'event': eventId,
      'title': title,
      'description': description,
      'assigned_to': assignedToId,
      if (assignedToUsername != null) 'assigned_to_username': assignedToUsername,
      'priority': priority,
      'is_completed': isCompleted,
      if (dueDate != null) 'due_date': dueDate!.toIso8601String(),
      if (completedAt != null) 'completed_at': completedAt!.toIso8601String(),
    };
  }
}
