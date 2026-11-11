import 'package:events/src/features/home/data/models/dashboard_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DashboardCounts Model Tests', () {
    test('exposes both totalInvited/confirmed and totalGuests/confirmedGuests aliases', () {
      const counts = DashboardCounts(
        totalInvited: 42,
        confirmed: 30,
        awaiting: 10,
        declined: 2,
        checkedIn: 25,
      );

      expect(counts.totalInvited, equals(42));
      expect(counts.totalGuests, equals(42));
      expect(counts.confirmed, equals(30));
      expect(counts.confirmedGuests, equals(30));
      expect(counts.awaiting, equals(10));
      expect(counts.declined, equals(2));
      expect(counts.checkedIn, equals(25));
    });

    test('parses from JSON correctly with total_invited or invited fallback', () {
      final json1 = {
        'total_invited': 100,
        'confirmed': 75,
        'awaiting': 20,
        'declined': 5,
        'checked_in': 50,
      };
      final counts1 = DashboardCounts.fromJson(json1);
      expect(counts1.totalGuests, equals(100));
      expect(counts1.confirmedGuests, equals(75));

      final json2 = {
        'invited': 50,
        'confirmed': 40,
        'awaiting': 8,
        'declined': 2,
        'checked_in': 30,
      };
      final counts2 = DashboardCounts.fromJson(json2);
      expect(counts2.totalGuests, equals(50));
      expect(counts2.confirmedGuests, equals(40));
    });
  });
}

