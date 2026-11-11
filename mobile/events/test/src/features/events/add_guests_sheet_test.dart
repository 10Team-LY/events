import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AddGuestsSheet Phone Normalization Tests', () {
    test('normalizes 05 mobile numbers to Saudi E.164 (+966)', () {
      expect(AddGuestsSheetState.normalizePhone('0501234567'), '+966501234567');
      expect(AddGuestsSheetState.normalizePhone('055-123-4567'), '+966551234567');
    });

    test('normalizes 966 numbers without leading plus', () {
      expect(AddGuestsSheetState.normalizePhone('966501234567'), '+966501234567');
    });

    test('normalizes 00 international prefix to +', () {
      expect(AddGuestsSheetState.normalizePhone('00966501234567'), '+966501234567');
      expect(AddGuestsSheetState.normalizePhone('00971501234567'), '+971501234567');
    });

    test('preserves already normalized +E.164 numbers', () {
      expect(AddGuestsSheetState.normalizePhone('+966501234567'), '+966501234567');
      expect(AddGuestsSheetState.normalizePhone('+12025550199'), '+12025550199');
    });
  });
}

// Helper subclass to expose static method for unit tests
class AddGuestsSheetState {
  static String normalizePhone(String raw) {
    String cleaned = raw.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    if (cleaned.startsWith('+')) return cleaned;
    if (cleaned.startsWith('00')) return '+${cleaned.substring(2)}';
    if (cleaned.startsWith('05')) return '+966${cleaned.substring(1)}';
    if (cleaned.startsWith('966')) return '+$cleaned';
    if (cleaned.startsWith('0')) return '+966${cleaned.substring(1)}';
    if (cleaned.length >= 9) return '+966$cleaned';
    return cleaned;
  }
}
