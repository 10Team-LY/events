import 'package:flutter/widgets.dart';

/// Represents an international country dialing code, flag, and formatting rules.
class CountryCode {
  final String nameEn;
  final String nameAr;
  final String dialCode; // e.g. "+218"
  final String isoCode; // e.g. "LY"
  final String flag; // Unicode flag emoji, e.g. "🇱🇾"
  final String example; // Example national number, e.g. "927633595"
  final int minLength;
  final int maxLength;

  const CountryCode({
    required this.nameEn,
    required this.nameAr,
    required this.dialCode,
    required this.isoCode,
    required this.flag,
    required this.example,
    this.minLength = 8,
    this.maxLength = 15,
  });

  /// Returns localized country name according to active locale.
  String localizedName(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    return isArabic ? nameAr : nameEn;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CountryCode &&
          runtimeType == other.runtimeType &&
          dialCode == other.dialCode &&
          isoCode == other.isoCode;

  @override
  int get hashCode => dialCode.hashCode ^ isoCode.hashCode;

  @override
  String toString() => '$flag $dialCode ($isoCode)';
}

/// Static catalog of country codes. Libya is the primary default.
class CountryCodes {
  CountryCodes._();

  /// Default country for the entire platform: Libya (+218).
  static const CountryCode defaultCountry = CountryCode(
    nameEn: 'Libya',
    nameAr: 'ليبيا',
    dialCode: '+218',
    isoCode: 'LY',
    flag: '🇱🇾',
    example: '927633595',
    minLength: 9,
    maxLength: 10,
  );

  /// Synchronous catalog of countries, prioritizing Arab countries with Libya at index 0.
  static const List<CountryCode> all = [
    defaultCountry,
    CountryCode(
      nameEn: 'Saudi Arabia',
      nameAr: 'المملكة العربية السعودية',
      dialCode: '+966',
      isoCode: 'SA',
      flag: '🇸🇦',
      example: '512345678',
      minLength: 9,
      maxLength: 9,
    ),
    CountryCode(
      nameEn: 'Egypt',
      nameAr: 'مصر',
      dialCode: '+20',
      isoCode: 'EG',
      flag: '🇪🇬',
      example: '1012345678',
      minLength: 10,
      maxLength: 10,
    ),
    CountryCode(
      nameEn: 'Tunisia',
      nameAr: 'تونس',
      dialCode: '+216',
      isoCode: 'TN',
      flag: '🇹🇳',
      example: '20123456',
      minLength: 8,
      maxLength: 8,
    ),
    CountryCode(
      nameEn: 'Algeria',
      nameAr: 'الجزائر',
      dialCode: '+213',
      isoCode: 'DZ',
      flag: '🇩🇿',
      example: '551234567',
      minLength: 9,
      maxLength: 9,
    ),
    CountryCode(
      nameEn: 'Morocco',
      nameAr: 'المغرب',
      dialCode: '+212',
      isoCode: 'MA',
      flag: '🇲🇦',
      example: '612345678',
      minLength: 9,
      maxLength: 9,
    ),
    CountryCode(
      nameEn: 'Jordan',
      nameAr: 'الأردن',
      dialCode: '+962',
      isoCode: 'JO',
      flag: '🇯🇴',
      example: '791234567',
      minLength: 9,
      maxLength: 9,
    ),
    CountryCode(
      nameEn: 'United Arab Emirates',
      nameAr: 'الإمارات العربية المتحدة',
      dialCode: '+971',
      isoCode: 'AE',
      flag: '🇦🇪',
      example: '501234567',
      minLength: 9,
      maxLength: 9,
    ),
    CountryCode(
      nameEn: 'Kuwait',
      nameAr: 'الكويت',
      dialCode: '+965',
      isoCode: 'KW',
      flag: '🇰🇼',
      example: '51234567',
      minLength: 8,
      maxLength: 8,
    ),
    CountryCode(
      nameEn: 'Qatar',
      nameAr: 'قطر',
      dialCode: '+974',
      isoCode: 'QA',
      flag: '🇶🇦',
      example: '33123456',
      minLength: 8,
      maxLength: 8,
    ),
    CountryCode(
      nameEn: 'Bahrain',
      nameAr: 'البحرين',
      dialCode: '+973',
      isoCode: 'BH',
      flag: '🇧🇭',
      example: '36123456',
      minLength: 8,
      maxLength: 8,
    ),
    CountryCode(
      nameEn: 'Oman',
      nameAr: 'عُمان',
      dialCode: '+968',
      isoCode: 'OM',
      flag: '🇴🇲',
      example: '91234567',
      minLength: 8,
      maxLength: 8,
    ),
    CountryCode(
      nameEn: 'Iraq',
      nameAr: 'العراق',
      dialCode: '+964',
      isoCode: 'IQ',
      flag: '🇮🇶',
      example: '7912345678',
      minLength: 10,
      maxLength: 10,
    ),
    CountryCode(
      nameEn: 'Lebanon',
      nameAr: 'لبنان',
      dialCode: '+961',
      isoCode: 'LB',
      flag: '🇱🇧',
      example: '71123456',
      minLength: 8,
      maxLength: 8,
    ),
    CountryCode(
      nameEn: 'Syria',
      nameAr: 'سوريا',
      dialCode: '+963',
      isoCode: 'SY',
      flag: '🇸🇾',
      example: '941234567',
      minLength: 9,
      maxLength: 9,
    ),
    CountryCode(
      nameEn: 'Palestine',
      nameAr: 'فلسطين',
      dialCode: '+970',
      isoCode: 'PS',
      flag: '🇵🇸',
      example: '599123456',
      minLength: 9,
      maxLength: 9,
    ),
    CountryCode(
      nameEn: 'Sudan',
      nameAr: 'السودان',
      dialCode: '+249',
      isoCode: 'SD',
      flag: '🇸🇩',
      example: '912345678',
      minLength: 9,
      maxLength: 9,
    ),
    CountryCode(
      nameEn: 'Yemen',
      nameAr: 'اليمن',
      dialCode: '+967',
      isoCode: 'YE',
      flag: '🇾🇪',
      example: '771234567',
      minLength: 9,
      maxLength: 9,
    ),
    CountryCode(
      nameEn: 'Mauritania',
      nameAr: 'موريتانيا',
      dialCode: '+222',
      isoCode: 'MR',
      flag: '🇲🇷',
      example: '22123456',
      minLength: 8,
      maxLength: 8,
    ),
    CountryCode(
      nameEn: 'Somalia',
      nameAr: 'الصومال',
      dialCode: '+252',
      isoCode: 'SO',
      flag: '🇸🇴',
      example: '612345678',
      minLength: 9,
      maxLength: 9,
    ),
    CountryCode(
      nameEn: 'Turkey',
      nameAr: 'تركيا',
      dialCode: '+90',
      isoCode: 'TR',
      flag: '🇹🇷',
      example: '5012345678',
      minLength: 10,
      maxLength: 10,
    ),
    CountryCode(
      nameEn: 'United Kingdom',
      nameAr: 'المملكة المتحدة',
      dialCode: '+44',
      isoCode: 'GB',
      flag: '🇬🇧',
      example: '7911123456',
      minLength: 10,
      maxLength: 10,
    ),
    CountryCode(
      nameEn: 'United States',
      nameAr: 'الولايات المتحدة',
      dialCode: '+1',
      isoCode: 'US',
      flag: '🇺🇸',
      example: '2025550123',
      minLength: 10,
      maxLength: 10,
    ),
    CountryCode(
      nameEn: 'Canada',
      nameAr: 'كندا',
      dialCode: '+1',
      isoCode: 'CA',
      flag: '🇨🇦',
      example: '4165550123',
      minLength: 10,
      maxLength: 10,
    ),
    CountryCode(
      nameEn: 'Germany',
      nameAr: 'ألمانيا',
      dialCode: '+49',
      isoCode: 'DE',
      flag: '🇩🇪',
      example: '15123456789',
      minLength: 10,
      maxLength: 11,
    ),
    CountryCode(
      nameEn: 'France',
      nameAr: 'فرنسا',
      dialCode: '+33',
      isoCode: 'FR',
      flag: '🇫🇷',
      example: '612345678',
      minLength: 9,
      maxLength: 9,
    ),
    CountryCode(
      nameEn: 'Italy',
      nameAr: 'إيطاليا',
      dialCode: '+39',
      isoCode: 'IT',
      flag: '🇮🇹',
      example: '3123456789',
      minLength: 9,
      maxLength: 10,
    ),
    CountryCode(
      nameEn: 'Spain',
      nameAr: 'إسبانيا',
      dialCode: '+34',
      isoCode: 'ES',
      flag: '🇪🇸',
      example: '612345678',
      minLength: 9,
      maxLength: 9,
    ),
    CountryCode(
      nameEn: 'Malaysia',
      nameAr: 'ماليزيا',
      dialCode: '+60',
      isoCode: 'MY',
      flag: '🇲🇾',
      example: '123456789',
      minLength: 9,
      maxLength: 10,
    ),
  ];

  /// Finds a country by dial code (e.g. "+218" or "218").
  static CountryCode? findByDialCode(String dialCode) {
    final clean = dialCode.startsWith('+') ? dialCode : '+$dialCode';
    for (final c in all) {
      if (c.dialCode == clean) return c;
    }
    return null;
  }

  /// Finds a country by 2-letter ISO code (e.g. "LY" or "ly").
  static CountryCode? findByIso(String isoCode) {
    final upper = isoCode.toUpperCase();
    for (final c in all) {
      if (c.isoCode == upper) return c;
    }
    return null;
  }

  /// Extracts the matching country code and national number from a full phone number.
  /// If no country matches, falls back to [defaultCountry].
  static ({CountryCode country, String nationalNumber}) extractCountry(
    String? fullPhone, {
    CountryCode fallback = defaultCountry,
  }) {
    if (fullPhone == null || fullPhone.trim().isEmpty) {
      return (country: fallback, nationalNumber: '');
    }

    String cleaned = fullPhone.trim().replaceAll(RegExp(r'[\s\-\(\)]'), '');
    if (cleaned.startsWith('00')) {
      cleaned = '+${cleaned.substring(2)}';
    }

    if (cleaned.startsWith('+')) {
      // Find longest matching dial code
      CountryCode? bestMatch;
      for (final c in all) {
        if (cleaned.startsWith(c.dialCode)) {
          if (bestMatch == null || c.dialCode.length > bestMatch.dialCode.length) {
            bestMatch = c;
          }
        }
      }

      if (bestMatch != null) {
        final national = cleaned.substring(bestMatch.dialCode.length);
        return (country: bestMatch, nationalNumber: national);
      }
    }

    // Number entered without '+'
    // If it starts with Libya local prefixes (091, 092, etc.) or just '0'
    if (cleaned.startsWith('0')) {
      return (country: fallback, nationalNumber: cleaned.substring(1));
    }

    // If it starts with dial code without plus (e.g. 21892...)
    for (final c in all) {
      final codeDigits = c.dialCode.replaceFirst('+', '');
      if (cleaned.startsWith(codeDigits) && cleaned.length > codeDigits.length + 6) {
        return (country: c, nationalNumber: cleaned.substring(codeDigits.length));
      }
    }

    return (country: fallback, nationalNumber: cleaned);
  }
}
