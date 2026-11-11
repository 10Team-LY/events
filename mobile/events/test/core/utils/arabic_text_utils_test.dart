import 'package:flutter_test/flutter_test.dart';
import 'package:events/src/core/utils/arabic_text_utils.dart';

void main() {
  group('Arabic Text Normalization Helper', () {
    test('strips Arabic Harakat / diacritics', () {
      expect(normalizeArabicText('الرِّيَاضُ'), equals('الرياض'));
      expect(normalizeArabicText('قَاعَةُ الأُمَرَاءِ'), equals('قاعه الامراء'));
      expect(normalizeArabicText('مَسْجِدٌ'), equals('مسجد'));
    });

    test('strips Tatweel (ـ)', () {
      expect(normalizeArabicText('مـكـة'), equals('مكه'));
      expect(normalizeArabicText('الـقـاهـرة'), equals('القاهره'));
    });

    test('normalizes all Alef forms to plain Alef (ا)', () {
      expect(normalizeArabicText('أحمد'), equals('احمد'));
      expect(normalizeArabicText('إبراهيم'), equals('ابراهيم'));
      expect(normalizeArabicText('آمنة'), equals('امنه'));
      expect(normalizeArabicText('ٱمرؤ'), equals('امرؤ'));
    });

    test('normalizes Alef Maqsura (ى) to Ya (ي)', () {
      expect(normalizeArabicText('موسى'), equals('موسي'));
      expect(normalizeArabicText('كبرى'), equals('كبري'));
    });

    test('normalizes Ta Marbuta (ة) to Ha (ه)', () {
      expect(normalizeArabicText('قاعة'), equals('قاعه'));
      expect(normalizeArabicText('المدينة'), equals('المدينه'));
      expect(normalizeArabicText('مملكة'), equals('مملكه'));
    });

    test('lowercases Latin characters', () {
      expect(normalizeArabicText('Grand Royal Ballroom'), equals('grand royal ballroom'));
      expect(normalizeArabicText('فندق Grand Hyatt'), equals('فندق grand hyatt'));
    });

    test('collapses consecutive whitespaces and trims', () {
      expect(normalizeArabicText('  قاعة    الملوك  '), equals('قاعه الملوك'));
      expect(normalizeArabicText('\tقاعة\nالأفراح  '), equals('قاعه الافراح'));
    });

    test('handles null and empty input gracefully', () {
      expect(normalizeArabicText(null), equals(''));
      expect(normalizeArabicText(''), equals(''));
      expect(normalizeArabicText('   '), equals(''));
    });
  });
}

