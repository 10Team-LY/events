class AttentionItemModel {
  final String type;
  final int count;
  final String description;
  final String actionCode;

  const AttentionItemModel({
    required this.type,
    required this.count,
    required this.description,
    this.actionCode = '',
  });

  factory AttentionItemModel.fromJson(Map<String, dynamic> json) {
    return AttentionItemModel(
      type: json['type'] as String? ?? 'general',
      count: json['count'] as int? ?? 0,
      description: json['description'] as String? ?? '',
      actionCode: json['action_code'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'count': count,
      'description': description,
      'action_code': actionCode,
    };
  }
}
