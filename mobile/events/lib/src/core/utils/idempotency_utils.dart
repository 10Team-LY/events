import 'dart:math';

/// Generates an RFC 4122 compliant UUID v4 to be used as an Idempotency-Key.
String generateIdempotencyKey() {
  final random = Random.secure();
  final values = List<int>.generate(16, (i) => random.nextInt(256));
  // Set version to 0100 (UUID v4)
  values[6] = (values[6] & 0x0f) | 0x40;
  // Set variant to 10xx (RFC 4122)
  values[8] = (values[8] & 0x3f) | 0x80;
  final hex = values.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20, 32)}';
}

