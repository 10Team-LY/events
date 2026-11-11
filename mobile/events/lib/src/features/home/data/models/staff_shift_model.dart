import '../../../../core/database/app_database.dart';

class StaffShiftModel {
  final int id;
  final int eventId;
  final int staffId;
  final String gateName;
  final DateTime startTime;
  final DateTime endTime;
  final String instructions;

  const StaffShiftModel({
    required this.id,
    this.eventId = 0,
    this.staffId = 0,
    required this.gateName,
    required this.startTime,
    required this.endTime,
    this.instructions = '',
  });

  bool get isOngoing {
    final now = DateTime.now();
    return now.isAfter(startTime) && now.isBefore(endTime);
  }

  factory StaffShiftModel.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic val) {
      if (val == null) return DateTime.now();
      return DateTime.tryParse(val.toString()) ?? DateTime.now();
    }

    return StaffShiftModel(
      id: json['id'] as int? ?? 0,
      eventId: json['event'] as int? ?? 0,
      staffId: json['staff'] as int? ?? 0,
      gateName: json['gate_name'] as String? ?? 'Gate',
      startTime: parseDate(json['start_time']),
      endTime: parseDate(json['end_time']),
      instructions: json['instructions'] as String? ?? '',
    );
  }

  factory StaffShiftModel.fromLocal(LocalStaffShift local) {
    return StaffShiftModel(
      id: local.id,
      eventId: local.eventId,
      staffId: local.staffId,
      gateName: local.gateName,
      startTime: local.startTime,
      endTime: local.endTime,
      instructions: local.instructions,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'event': eventId,
      'staff': staffId,
      'gate_name': gateName,
      'start_time': startTime.toIso8601String(),
      'end_time': endTime.toIso8601String(),
      'instructions': instructions,
    };
  }
}
