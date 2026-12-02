import '../../../../core/database/app_database.dart';

class GuestItemModel {
  final int id;
  final int eventId;
  final int? tableId;
  final String? tableNumber;
  final String name;
  final String phone;
  final int allowedCompanions;
  final int confirmedCompanions;
  final String rsvpStatus; // pending, confirmed, declined
  final String whatsappStatus; // not_sent, queued, sent, delivered, read, failed
  final String whatsappError;
  final DateTime? whatsappSentAt;
  final DateTime? whatsappDeliveredAt;
  final DateTime? whatsappReadAt;
  final DateTime? whatsappFailedAt;
  final String rsvpSource; // manual, whatsapp, public_link
  final bool doNotMessage;
  final DateTime? rsvpSentAt;
  final DateTime? rsvpRespondedAt;
  final String qrToken;
  final bool isConfirmed;
  final bool isCheckedIn;
  final bool seatLocked;
  final DateTime? confirmedAt;
  final DateTime createdAt;

  const GuestItemModel({
    required this.id,
    required this.eventId,
    this.tableId,
    this.tableNumber,
    required this.name,
    required this.phone,
    this.allowedCompanions = 0,
    this.confirmedCompanions = 0,
    this.rsvpStatus = 'pending',
    this.whatsappStatus = 'not_sent',
    this.whatsappError = '',
    this.whatsappSentAt,
    this.whatsappDeliveredAt,
    this.whatsappReadAt,
    this.whatsappFailedAt,
    this.rsvpSource = 'manual',
    this.doNotMessage = false,
    this.rsvpSentAt,
    this.rsvpRespondedAt,
    required this.qrToken,
    this.isConfirmed = false,
    this.isCheckedIn = false,
    this.seatLocked = false,
    this.confirmedAt,
    required this.createdAt,
  });

  bool get isAccepted => rsvpStatus.toLowerCase() == 'confirmed';
  bool get isDeclined => rsvpStatus.toLowerCase() == 'declined';
  bool get isPending => rsvpStatus.toLowerCase() == 'pending';

  int get totalPartySize => 1 + (isAccepted ? confirmedCompanions : allowedCompanions);

  String get initials {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return trimmed[0].toUpperCase();
  }

  factory GuestItemModel.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic val) {
      if (val == null) return DateTime.now();
      return DateTime.tryParse(val.toString()) ?? DateTime.now();
    }

    DateTime? parseNullableDate(dynamic val) {
      if (val == null) return null;
      return DateTime.tryParse(val.toString());
    }

    return GuestItemModel(
      id: json['id'] as int? ?? 0,
      eventId: json['event'] as int? ?? 0,
      tableId: json['table'] as int?,
      tableNumber: (json['table_name'] ?? json['table_number']) as String?,
      name: json['name'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      allowedCompanions: json['allowed_companions'] as int? ?? 0,
      confirmedCompanions: json['confirmed_companions'] as int? ?? 0,
      rsvpStatus: json['rsvp_status'] as String? ??
          (json['is_confirmed'] == true ? 'confirmed' : 'pending'),
      whatsappStatus: json['whatsapp_status'] as String? ?? 'not_sent',
      whatsappError: json['whatsapp_error']?.toString() ?? '',
      whatsappSentAt: parseNullableDate(json['whatsapp_sent_at']),
      whatsappDeliveredAt: parseNullableDate(json['whatsapp_delivered_at']),
      whatsappReadAt: parseNullableDate(json['whatsapp_read_at']),
      whatsappFailedAt: parseNullableDate(json['whatsapp_failed_at']),
      rsvpSource: json['rsvp_source']?.toString() ?? 'manual',
      doNotMessage: json['do_not_message'] as bool? ?? false,
      rsvpSentAt: parseNullableDate(json['rsvp_sent_at']),
      rsvpRespondedAt: parseNullableDate(json['rsvp_responded_at']),
      qrToken: json['qr_token']?.toString() ?? '',
      isConfirmed: json['is_confirmed'] as bool? ?? false,
      isCheckedIn: json['is_checked_in'] as bool? ?? false,
      seatLocked: json['seat_locked'] as bool? ?? false,
      confirmedAt: parseNullableDate(json['confirmed_at']),
      createdAt: parseDate(json['created_at']),
    );
  }

  factory GuestItemModel.fromLocal(LocalEventGuest local) {
    return GuestItemModel(
      id: local.id,
      eventId: local.eventId,
      tableId: local.tableId,
      tableNumber: local.tableNumber,
      name: local.name,
      phone: local.phone,
      allowedCompanions: local.allowedCompanions,
      confirmedCompanions: local.confirmedCompanions,
      rsvpStatus: local.rsvpStatus,
      whatsappStatus: local.whatsappStatus,
      whatsappError: local.whatsappError,
      whatsappSentAt: local.whatsappSentAt,
      whatsappDeliveredAt: local.whatsappDeliveredAt,
      whatsappReadAt: local.whatsappReadAt,
      whatsappFailedAt: local.whatsappFailedAt,
      rsvpSource: local.rsvpSource,
      doNotMessage: local.doNotMessage,
      rsvpSentAt: local.rsvpSentAt,
      rsvpRespondedAt: local.rsvpRespondedAt,
      qrToken: local.qrToken,
      isConfirmed: local.rsvpStatus.toLowerCase() == 'confirmed',
      isCheckedIn: local.isCheckedIn,
      seatLocked: false,
      confirmedAt: local.rsvpRespondedAt,
      createdAt: local.updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'event': eventId,
      if (tableId != null) 'table': tableId,
      if (tableNumber != null) 'table_number': tableNumber,
      'name': name,
      'phone': phone,
      'allowed_companions': allowedCompanions,
      'confirmed_companions': confirmedCompanions,
      'rsvp_status': rsvpStatus,
      'whatsapp_status': whatsappStatus,
      'whatsapp_error': whatsappError,
      if (whatsappSentAt != null)
        'whatsapp_sent_at': whatsappSentAt!.toIso8601String(),
      if (whatsappDeliveredAt != null)
        'whatsapp_delivered_at': whatsappDeliveredAt!.toIso8601String(),
      if (whatsappReadAt != null)
        'whatsapp_read_at': whatsappReadAt!.toIso8601String(),
      if (whatsappFailedAt != null)
        'whatsapp_failed_at': whatsappFailedAt!.toIso8601String(),
      'rsvp_source': rsvpSource,
      'do_not_message': doNotMessage,
      if (rsvpRespondedAt != null)
        'rsvp_responded_at': rsvpRespondedAt!.toIso8601String(),
      'qr_token': qrToken,
      'is_confirmed': isConfirmed,
      'is_checked_in': isCheckedIn,
      'seat_locked': seatLocked,
      if (confirmedAt != null) 'confirmed_at': confirmedAt!.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }

  GuestItemModel copyWith({
    int? id,
    int? eventId,
    int? tableId,
    String? tableNumber,
    String? name,
    String? phone,
    int? allowedCompanions,
    int? confirmedCompanions,
    String? rsvpStatus,
    String? whatsappStatus,
    String? whatsappError,
    DateTime? whatsappSentAt,
    DateTime? whatsappDeliveredAt,
    DateTime? whatsappReadAt,
    DateTime? whatsappFailedAt,
    String? rsvpSource,
    bool? doNotMessage,
    DateTime? rsvpSentAt,
    DateTime? rsvpRespondedAt,
    String? qrToken,
    bool? isConfirmed,
    bool? isCheckedIn,
    bool? seatLocked,
    DateTime? confirmedAt,
    DateTime? createdAt,
  }) {
    return GuestItemModel(
      id: id ?? this.id,
      eventId: eventId ?? this.eventId,
      tableId: tableId ?? this.tableId,
      tableNumber: tableNumber ?? this.tableNumber,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      allowedCompanions: allowedCompanions ?? this.allowedCompanions,
      confirmedCompanions: confirmedCompanions ?? this.confirmedCompanions,
      rsvpStatus: rsvpStatus ?? this.rsvpStatus,
      whatsappStatus: whatsappStatus ?? this.whatsappStatus,
      whatsappError: whatsappError ?? this.whatsappError,
      whatsappSentAt: whatsappSentAt ?? this.whatsappSentAt,
      whatsappDeliveredAt: whatsappDeliveredAt ?? this.whatsappDeliveredAt,
      whatsappReadAt: whatsappReadAt ?? this.whatsappReadAt,
      whatsappFailedAt: whatsappFailedAt ?? this.whatsappFailedAt,
      rsvpSource: rsvpSource ?? this.rsvpSource,
      doNotMessage: doNotMessage ?? this.doNotMessage,
      rsvpSentAt: rsvpSentAt ?? this.rsvpSentAt,
      rsvpRespondedAt: rsvpRespondedAt ?? this.rsvpRespondedAt,
      qrToken: qrToken ?? this.qrToken,
      isConfirmed: isConfirmed ?? this.isConfirmed,
      isCheckedIn: isCheckedIn ?? this.isCheckedIn,
      seatLocked: seatLocked ?? this.seatLocked,
      confirmedAt: confirmedAt ?? this.confirmedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class BulkCreateResult {
  final int createdCount;
  final int duplicatesCount;
  final List<Map<String, dynamic>> duplicates;
  final List<Map<String, dynamic>> errors;
  final List<GuestItemModel> guests;

  const BulkCreateResult({
    required this.createdCount,
    required this.duplicatesCount,
    this.duplicates = const [],
    this.errors = const [],
    this.guests = const [],
  });

  factory BulkCreateResult.fromJson(Map<String, dynamic> json) {
    final list = json['guests'] as List? ?? [];
    return BulkCreateResult(
      createdCount: json['created_count'] as int? ?? 0,
      duplicatesCount: json['duplicates_count'] as int? ?? 0,
      duplicates: (json['duplicates'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .toList(),
      errors: (json['errors'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .toList(),
      guests: list
          .whereType<Map<String, dynamic>>()
          .map((g) => GuestItemModel.fromJson(g))
          .toList(),
    );
  }
}

