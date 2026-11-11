import 'package:flutter_test/flutter_test.dart';
import 'package:events/src/core/utils/countdown_formatter.dart';

void main() {
  group('EventCountdownFormatter', () {
    final fixedNow = DateTime(2026, 11, 4, 12, 0);

    test('Upcoming in days and hours - Arabic', () {
      final start = fixedNow.add(const Duration(days: 3, hours: 4));
      final formatted = EventCountdownFormatter.format(
        date: start,
        status: 'upcoming',
        now: fixedNow,
        isArabic: true,
      );
      expect(formatted, 'يبدأ خلال 3 أيام و 4 ساعات');
    });

    test('Upcoming in days and hours - English', () {
      final start = fixedNow.add(const Duration(days: 3, hours: 4));
      final formatted = EventCountdownFormatter.format(
        date: start,
        status: 'upcoming',
        now: fixedNow,
        isArabic: false,
      );
      expect(formatted, 'Starts in 3d 4h');
    });

    test('Upcoming in dual days (2 days) - Arabic', () {
      final start = fixedNow.add(const Duration(days: 2));
      final formatted = EventCountdownFormatter.format(
        date: start,
        status: 'upcoming',
        now: fixedNow,
        isArabic: true,
      );
      expect(formatted, 'يبدأ خلال يومين');
    });

    test('Upcoming in hours and minutes - Arabic', () {
      final start = fixedNow.add(const Duration(hours: 2, minutes: 15));
      final formatted = EventCountdownFormatter.format(
        date: start,
        status: 'upcoming',
        now: fixedNow,
        isArabic: true,
      );
      expect(formatted, 'يبدأ خلال ساعتين و 15 دقيقة');
    });

    test('Live now with endsAt - Arabic', () {
      final start = fixedNow.subtract(const Duration(hours: 1));
      final end = fixedNow.add(const Duration(hours: 1, minutes: 20));
      final formatted = EventCountdownFormatter.format(
        date: start,
        endsAt: end,
        status: 'live',
        now: fixedNow,
        isArabic: true,
      );
      expect(formatted, 'جارٍ الآن · ينتهي خلال ساعة و 20 دقيقة');
    });

    test('Live now with endsAt - English', () {
      final start = fixedNow.subtract(const Duration(hours: 1));
      final end = fixedNow.add(const Duration(hours: 1, minutes: 20));
      final formatted = EventCountdownFormatter.format(
        date: start,
        endsAt: end,
        status: 'live',
        now: fixedNow,
        isArabic: false,
      );
      expect(formatted, 'Live now · ends in 1h 20m');
    });

    test('Finished event elapsed time - Arabic dual days', () {
      final start = fixedNow.subtract(const Duration(days: 2));
      final formatted = EventCountdownFormatter.format(
        date: start,
        status: 'finished',
        now: fixedNow,
        isArabic: true,
      );
      expect(formatted, 'انتهى منذ يومين');
    });

    test('Cancelled event', () {
      final start = fixedNow.add(const Duration(days: 5));
      final formattedAr = EventCountdownFormatter.format(
        date: start,
        status: 'cancelled',
        now: fixedNow,
        isArabic: true,
      );
      expect(formattedAr, 'ملغاة');

      final formattedEn = EventCountdownFormatter.format(
        date: start,
        status: 'cancelled',
        now: fixedNow,
        isArabic: false,
      );
      expect(formattedEn, 'Cancelled');
    });
  });
}

