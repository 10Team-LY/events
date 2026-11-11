class SyncItemPayload {
  final String qrToken;
  final int companionsCount;
  final DateTime scannedAt;
  final String idempotencyKey;
  final String deviceInfo;

  const SyncItemPayload({
    required this.qrToken,
    this.companionsCount = 0,
    required this.scannedAt,
    required this.idempotencyKey,
    this.deviceInfo = 'Flutter Mobile',
  });

  Map<String, dynamic> toJson() {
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
      qrToken: json['qr_token'] as String? ?? '',
      companionsCount: json['companions_count'] as int? ?? 0,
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

  const SyncResultItem({
    required this.idempotencyKey,
    required this.status,
    this.reason,
  });

  bool get isAccepted => status.toLowerCase() == 'accepted';
  bool get isDuplicate => status.toLowerCase() == 'duplicate';
  bool get isInvalid => status.toLowerCase() == 'invalid';

  factory SyncResultItem.fromJson(Map<String, dynamic> json) {
    return SyncResultItem(
      idempotencyKey: json['idempotency_key'] as String? ?? '',
      status: json['status'] as String? ?? 'invalid',
      reason: json['reason'] as String?,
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
