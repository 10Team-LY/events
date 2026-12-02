/// Utility for normalizing and formatting phone numbers across the GuestFlow platform.
/// Ensures consistent compliance with WhatsApp wa.me requirements (digits only, no +, no leading 00)
/// and E.164 international standard formatting.
class PhoneNormalizer {
  PhoneNormalizer._();

  static const String defaultCountryCode = '218';

  /// Converts Arabic-Indic digits (٠-٩) and Eastern Arabic digits to standard Latin digits (0-9).
  static String normalizeDigits(String input) {
    const arabicIndic = '٠١٢٣٤٥٦٧٨٩';
    const easternArabic = '۰۱۲۳۴۵۶۷۸۹';

    final buffer = StringBuffer();
    for (int i = 0; i < input.length; i++) {
      final char = input[i];
      final arabicIdx = arabicIndic.indexOf(char);
      if (arabicIdx != -1) {
        buffer.write(arabicIdx);
        continue;
      }
      final easternIdx = easternArabic.indexOf(char);
      if (easternIdx != -1) {
        buffer.write(easternIdx);
        continue;
      }
      buffer.write(char);
    }
    return buffer.toString();
  }

  /// Normalizes a raw phone number into an international digits-only string
  /// suitable for WhatsApp API (`wa.me/<digits>` and `whatsapp://send?phone=<digits>`).
  ///
  /// Rules:
  /// - Strips whitespace, hyphens, brackets, dots, and + signs.
  /// - Converts Arabic-Indic numbers to Latin digits.
  /// - Strips international dialing prefixes (e.g. `00` -> stripped).
  /// - Converts domestic numbers starting with `0` (e.g. `050...`) to international with [defaultCountryCode].
  /// - Returns `null` if the normalized digits are invalid (fewer than 8 or more than 15 digits).
  static String? toWhatsAppDigits(
    String? rawPhone, {
    String fallbackCountryCode = defaultCountryCode,
  }) {
    if (rawPhone == null) return null;
    final converted = normalizeDigits(rawPhone.trim());
    if (converted.isEmpty) return null;

    // Remove all non-digit characters except leading +
    String cleaned = converted.replaceAll(RegExp(r'[\s\-\(\)\.]'), '');
    if (cleaned.isEmpty) return null;

    // Handle leading '+'
    if (cleaned.startsWith('+')) {
      cleaned = cleaned.substring(1);
    }

    // Handle leading '00'
    if (cleaned.startsWith('00')) {
      cleaned = cleaned.substring(2);
    }

    // Handle domestic numbers starting with specific country prefixes
    if (cleaned.startsWith('09') && cleaned.length == 10) {
      // Libyan domestic e.g. 0927633595 -> 218927633595
      cleaned = '218${cleaned.substring(1)}';
    } else if (cleaned.startsWith('0')) {
      final withoutZero = cleaned.substring(1);
      final cleanCountry = fallbackCountryCode.replaceAll('+', '');
      cleaned = '$cleanCountry$withoutZero';
    } else if (cleaned.length == 9 && (cleaned.startsWith('9') || cleaned.startsWith('5'))) {
      // 9-digit domestic number without leading 0
      final cleanCountry = fallbackCountryCode.replaceAll('+', '');
      cleaned = '$cleanCountry$cleaned';
    }

    // Strip any remaining non-digit characters
    cleaned = cleaned.replaceAll(RegExp(r'[^\d]'), '');

    // Validate international digits length (ITU-T E.164 allows up to 15 digits, minimum ~8 digits)
    if (cleaned.length < 8 || cleaned.length > 15) {
      return null;
    }

    return cleaned;
  }

  /// Formats phone number into standard E.164 format with leading '+' (e.g. `+966501234567`).
  /// Suitable for tel: dialing and API payloads.
  static String? toE164(
    String? rawPhone, {
    String fallbackCountryCode = defaultCountryCode,
  }) {
    final digits = toWhatsAppDigits(
      rawPhone,
      fallbackCountryCode: fallbackCountryCode,
    );
    if (digits == null) return null;
    return '+$digits';
  }
}

