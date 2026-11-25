class AttentionItemModel {
  final String type;
  final int count;
  final String description;
  final String actionCode;
  final int? eventId;

  const AttentionItemModel({
    required this.type,
    required this.count,
    required this.description,
    this.actionCode = '',
    this.eventId,
  });

  factory AttentionItemModel.fromJson(Map<String, dynamic> json) {
    return AttentionItemModel(
      type: json['type'] as String? ?? 'general',
      count: json['count'] as int? ?? 0,
      description: json['description'] as String? ?? '',
      actionCode: json['action_code'] as String? ?? '',
      eventId: json['event_id'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'count': count,
      'description': description,
      'action_code': actionCode,
      if (eventId != null) 'event_id': eventId,
    };
  }
}
