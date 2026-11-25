import 'package:flutter_test/flutter_test.dart';
import 'package:events/src/features/events/wizard/domain/event_draft_models.dart';
import 'package:events/src/features/events/wizard/domain/seating_engine.dart';

void main() {
  group('SeatingEngine', () {
    test('calculatePartySeats correctly accounts for rsvp status and companions', () {
      expect(SeatingEngine.calculatePartySeats('declined', 0, 2), 0);
      expect(SeatingEngine.calculatePartySeats('confirmed', 2, 5), 3); // 1 + 2
      expect(SeatingEngine.calculatePartySeats('pending', 0, 1), 2); // 1 + 1
      expect(SeatingEngine.calculatePartySeats('pending', 0, 0), 1); // 1 + 0
    });

    test('generateTables generates expected number of tables', () {
      final tables = SeatingEngine.generateTables(
        count: 3,
        capacity: 10,
        startNumber: 1,
      );

      expect(tables.length, 3);
      expect(tables[0].tableNumber, '1');
      expect(tables[0].capacity, 10);
      expect(tables[1].tableNumber, '2');
      expect(tables[2].tableNumber, '3');
    });

    test('autoSeatGuests sequential mode fills tables in order', () {
      const tables = [
        DraftTable(tableNumber: '1', name: 'Table 1', capacity: 4),
        DraftTable(tableNumber: '2', name: 'Table 2', capacity: 4),
      ];

      const guests = [
        DraftGuest(guestId: 1, snapshotName: 'Guest 1', snapshotPhone: '111', allowedCompanions: 1), // 2 seats
        DraftGuest(guestId: 2, snapshotName: 'Guest 2', snapshotPhone: '222', allowedCompanions: 1), // 2 seats
        DraftGuest(guestId: 3, snapshotName: 'Guest 3', snapshotPhone: '333', allowedCompanions: 0), // 1 seat
      ];

      final result = SeatingEngine.autoSeatGuests(
        guests: guests,
        tables: tables,
        mode: 'sequential',
      );

      expect(result.unseatedCount, 0);

      // Guest 1 and Guest 2 should be at Table 1 (4 seats filled)
      final g1 = result.updatedGuests.firstWhere((g) => g.guestId == 1);
      final g2 = result.updatedGuests.firstWhere((g) => g.guestId == 2);
      expect(g1.tableNumber, '1');
      expect(g2.tableNumber, '1');

      // Guest 3 should be at Table 2 (1 seat)
      final g3 = result.updatedGuests.firstWhere((g) => g.guestId == 3);
      expect(g3.tableNumber, '2');
    });

    test('autoSeatGuests balanced mode distributes guests across tables', () {
      const tables = [
        DraftTable(tableNumber: '1', name: 'Table 1', capacity: 6),
        DraftTable(tableNumber: '2', name: 'Table 2', capacity: 6),
      ];

      const guests = [
        DraftGuest(guestId: 1, snapshotName: 'Guest 1', snapshotPhone: '111', allowedCompanions: 0),
        DraftGuest(guestId: 2, snapshotName: 'Guest 2', snapshotPhone: '222', allowedCompanions: 0),
        DraftGuest(guestId: 3, snapshotName: 'Guest 3', snapshotPhone: '333', allowedCompanions: 0),
        DraftGuest(guestId: 4, snapshotName: 'Guest 4', snapshotPhone: '444', allowedCompanions: 0),
      ];

      final result = SeatingEngine.autoSeatGuests(
        guests: guests,
        tables: tables,
        mode: 'balanced',
      );

      expect(result.unseatedCount, 0);
      final t1Count = result.updatedGuests.where((g) => g.tableNumber == '1').length;
      final t2Count = result.updatedGuests.where((g) => g.tableNumber == '2').length;
      expect(t1Count, 2);
      expect(t2Count, 2);
    });

    test('autoSeatGuests groups family/group together', () {
      const tables = [
        DraftTable(tableNumber: '1', name: 'Table 1', capacity: 5),
        DraftTable(tableNumber: '2', name: 'Table 2', capacity: 5),
      ];

      const guests = [
        DraftGuest(guestId: 1, snapshotName: 'Al-Farouq A', snapshotPhone: '111', groupId: 10, allowedCompanions: 1), // 2 heads
        DraftGuest(guestId: 2, snapshotName: 'Al-Farouq B', snapshotPhone: '222', groupId: 10, allowedCompanions: 1), // 2 heads
        DraftGuest(guestId: 3, snapshotName: 'Other C', snapshotPhone: '333', allowedCompanions: 0), // 1 head
      ];

      final result = SeatingEngine.autoSeatGuests(
        guests: guests,
        tables: tables,
        mode: 'balanced',
        keepGroups: true,
      );

      final g1 = result.updatedGuests.firstWhere((g) => g.guestId == 1);
      final g2 = result.updatedGuests.firstWhere((g) => g.guestId == 2);
      expect(g1.tableNumber, isNotNull);
      expect(g1.tableNumber, equals(g2.tableNumber));
    });

    test('autoSeatGuests reports overflow when table capacity is exceeded', () {
      const tables = [
        DraftTable(tableNumber: '1', name: 'Small Table', capacity: 2),
      ];

      const guests = [
        DraftGuest(guestId: 1, snapshotName: 'Guest 1', snapshotPhone: '111', allowedCompanions: 1), // 2 seats -> fits
        DraftGuest(guestId: 2, snapshotName: 'Guest 2', snapshotPhone: '222', allowedCompanions: 0), // 1 seat -> overflow!
      ];

      final result = SeatingEngine.autoSeatGuests(
        guests: guests,
        tables: tables,
        mode: 'sequential',
      );

      expect(result.unseatedCount, 1);
      expect(result.unseatedGuestNames, contains('Guest 2'));
    });

    test('getTableOccupancy computes seated heads and available seats accurately', () {
      const table = DraftTable(tableNumber: '1', name: 'VIP 1', capacity: 8);
      const guests = [
        DraftGuest(guestId: 1, snapshotName: 'G1', snapshotPhone: '1', tableNumber: '1', allowedCompanions: 1), // 2 heads
        DraftGuest(guestId: 2, snapshotName: 'G2', snapshotPhone: '2', tableNumber: '1', allowedCompanions: 2), // 3 heads
        DraftGuest(guestId: 3, snapshotName: 'G3', snapshotPhone: '3', tableNumber: '2', allowedCompanions: 0), // Table 2
      ];

      final occ = SeatingEngine.getTableOccupancy(table, guests);
      expect(occ.seatedHeads, 5);
      expect(occ.seatedParties, 2);
      expect(occ.availableSeats, 3);
      expect(occ.isFull, false);
      expect(occ.isOverCapacity, false);
    });
  });
}
