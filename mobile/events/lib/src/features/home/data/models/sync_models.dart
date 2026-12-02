class SyncItemPayload {
  final String? type;
  final String qrToken;
  final int companionsCount;
  final String? passToken;
  final int partySize;
  final String source;
  final String gateName;
  final DateTime scannedAt;
  final String idempotencyKey;
  final String deviceInfo;

  const SyncItemPayload({
    this.type,
    this.qrToken = '',
    this.companionsCount = 0,
    this.passToken,
    this.partySize = 1,
    this.source = 'scan',
    this.gateName = '',
    required this.scannedAt,
    required this.idempotencyKey,
    this.deviceInfo = 'Flutter Mobile',
  });

  bool get isPassEntry => type == 'pass_entry' || passToken != null;

  Map<String, dynamic> toJson() {
    if (isPassEntry) {
      return {
        'type': 'pass_entry',
        'pass_token': passToken ?? qrToken,
        'party_size': partySize,
        'source': source,
        'gate_name': gateName,
        'scanned_at': scannedAt.toIso8601String(),
        'idempotency_key': idempotencyKey,
        'device_info': deviceInfo,
      };
    }
    return {
      'qr_token': qrToken,
      'companions_count': companionsCount,
      'scanned_at': scannedAt.toIso8601String(),
      'idempotency_key': idempotencyKey,
      'device_info': deviceInfo,
    };
  }

  factory SyncItemPayload.fromJson(Map<String, dynamic> json) {
    return SyncItemPayload(
      type: json['type'] as String?,
      qrToken: json['qr_token'] as String? ?? '',
      companionsCount: json['companions_count'] as int? ?? 0,
      passToken: json['pass_token'] as String?,
      partySize: json['party_size'] as int? ?? 1,
      source: json['source'] as String? ?? 'scan',
      gateName: json['gate_name'] as String? ?? '',
      scannedAt: DateTime.tryParse(json['scanned_at'].toString()) ?? DateTime.now(),
      idempotencyKey: json['idempotency_key'] as String? ?? '',
      deviceInfo: json['device_info'] as String? ?? 'Flutter Mobile',
    );
  }
}

class SyncResultItem {
  final String idempotencyKey;
  final String status; // 'accepted' | 'duplicate' | 'invalid'
  final String? reason;
  final List<String> flags;
  final int? enteredCount;
  final int? passId;

  const SyncResultItem({
    required this.idempotencyKey,
    required this.status,
    this.reason,
    this.flags = const [],
    this.enteredCount,
    this.passId,
  });

  bool get isAccepted => status.toLowerCase() == 'accepted';
  bool get isDuplicate => status.toLowerCase() == 'duplicate';
  bool get isInvalid => status.toLowerCase() == 'invalid';

  factory SyncResultItem.fromJson(Map<String, dynamic> json) {
    return SyncResultItem(
      idempotencyKey: json['idempotency_key'] as String? ?? '',
      status: json['status'] as String? ?? 'invalid',
      reason: json['reason'] as String?,
      flags: (json['flags'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      enteredCount: json['entered_count'] as int?,
      passId: json['pass_id'] as int?,
    );
  }
}

class GuestLookupItem {
  final int id;
  final String name;
  final String phone;
  final String? tableNumber;
  final int allowedCompanions;
  final bool isCheckedIn;
  final String qrToken;

  const GuestLookupItem({
    required this.id,
    required this.name,
    required this.phone,
    this.tableNumber,
    this.allowedCompanions = 0,
    this.isCheckedIn = false,
    required this.qrToken,
  });

  factory GuestLookupItem.fromJson(Map<String, dynamic> json) {
    return GuestLookupItem(
      id: json['id'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      tableNumber: json['table_number']?.toString(),
      allowedCompanions: json['allowed_companions'] as int? ?? 0,
      isCheckedIn: json['is_checked_in'] as bool? ?? false,
      qrToken: json['qr_token'] as String? ?? '',
    );
  }
}
