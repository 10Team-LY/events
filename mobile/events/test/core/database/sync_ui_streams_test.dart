import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:events/src/core/database/app_database.dart';
import 'package:events/src/features/events/data/repositories/events_repository.dart';
import 'package:events/src/features/events/presentation/providers/events_provider.dart';
import 'package:events/src/features/guests/data/repositories/guest_repository.dart';
import 'package:events/src/features/guests/presentation/providers/guests_provider.dart';
import 'package:events/src/features/guests/data/repositories/directory_guest_repository.dart';
import 'package:events/src/features/guests/presentation/providers/directory_guests_provider.dart';

class UnusedEventsRepository extends Fake implements EventsRepository {}
class UnusedGuestRepository extends Fake implements GuestRepository {}
class UnusedDirectoryGuestRepository extends Fake implements DirectoryGuestRepository {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('Phase C: Zero-API Local-First UI Streams Tests', () {
    test('EventsProvider reactively receives events from Drift stream and filters in-memory', () async {
      final provider = EventsProvider(
        UnusedEventsRepository(),
        database: db,
      );

      // Initially empty
      expect(provider.events, isEmpty);

      // Insert events into local Drift database
      await db.into(db.eventsTable).insert(
        EventsTableCompanion.insert(
          id: const Value(1),
          title: 'حفل زفاف ملكي',
          date: DateTime(2026, 12, 1, 18, 0),
          status: const Value('upcoming'),
        ),
      );
      await db.into(db.eventsTable).insert(
        EventsTableCompanion.insert(
          id: const Value(2),
          title: 'مؤتمر التقنية',
          date: DateTime(2026, 11, 10, 10, 0),
          status: const Value('live'),
        ),
      );

      // Give stream a tick to propagate
      await pumpEventQueue();

      // Provider default status is 'upcoming'
      expect(provider.events.length, equals(1));
      expect(provider.events.first.id, equals(1));
      expect(provider.events.first.title, equals('حفل زفاف ملكي'));

      // Switch status filter to 'live' - zero network call
      provider.setStatusFilter('live');
      expect(provider.events.length, equals(1));
      expect(provider.events.first.id, equals(2));

      // Switch to 'all' and search with Arabic normalization (حفل vs حفل)
      provider.setStatusFilter('all');
      expect(provider.events.length, equals(2));

      provider.onSearchChanged('تقنية');
      expect(provider.events.length, equals(1));
      expect(provider.events.first.title, equals('مؤتمر التقنية'));

      provider.dispose();
    });

    test('GuestsProvider reactively computes facets and people totals from local event_guests stream', () async {
      final provider = GuestsProvider(
        UnusedGuestRepository(),
        database: db,
      );

      provider.setEventScope(42);
      await pumpEventQueue();

      expect(provider.guests, isEmpty);
      expect(provider.facets.all, equals(0));

      // Insert tables for event 42
      await db.into(db.tablesTable).insert(
        TablesTableCompanion.insert(
          id: const Value(10),
          eventId: 42,
          tableNumber: 'VIP-1',
          capacity: const Value(10),
        ),
      );

      // Insert event guests for event 42
      await db.into(db.eventGuestsTable).insert(
        EventGuestsTableCompanion.insert(
          id: const Value(101),
          eventId: 42,
          name: 'محمد أحمد',
          phone: const Value('+966501112233'),
          snapshotName: 'محمد أحمد',
          allowedCompanions: const Value(2),
          confirmedCompanions: const Value(1),
          qrToken: 'qr_test_101',
          rsvpStatus: const Value('confirmed'),
          tableId: const Value(10),
          tableNumber: const Value('VIP-1'),
          isCheckedIn: const Value(true),
        ),
      );

      await db.into(db.eventGuestsTable).insert(
        EventGuestsTableCompanion.insert(
          id: const Value(102),
          eventId: 42,
          name: 'سارة علي',
          phone: const Value('+966504445566'),
          snapshotName: 'سارة علي',
          allowedCompanions: const Value(0),
          confirmedCompanions: const Value(0),
          qrToken: 'qr_test_102',
          rsvpStatus: const Value('pending'),
        ),
      );

      await pumpEventQueue();

      // Verify reactive stream update
      expect(provider.guests.length, equals(2));
      expect(provider.tables.length, equals(1));
      expect(provider.tables.first.tableNumber, equals('VIP-1'));

      // Verify reactive facets calculation
      expect(provider.facets.all, equals(2));
      expect(provider.facets.confirmed, equals(1));
      expect(provider.facets.pending, equals(1));
      expect(provider.facets.checkedIn, equals(1));
      expect(provider.facets.unassignedConfirmed, equals(0)); // confirmed guest has table 10

      // Verify people totals: 101 has 1+2=3 invited, 102 has 1+0=1 invited -> total 4
      // Confirmed people: 101 has 1+1=2 confirmed
      expect(provider.peopleTotals.totalInvited, equals(4));
      expect(provider.peopleTotals.confirmedTotal, equals(2));

      // Test local status filter
      provider.setRsvpFilter('confirmed');
      expect(provider.guests.length, equals(1));
      expect(provider.guests.first.id, equals(101));

      provider.dispose();
    });

    test('DirectoryGuestsProvider reactively streams directory contacts and groups in full mode', () async {
      final provider = DirectoryGuestsProvider(
        UnusedDirectoryGuestRepository(),
        database: db,
      );

      // Insert group
      await db.into(db.guestGroupsTable).insert(
        GuestGroupsTableCompanion.insert(
          id: const Value(5),
          name: 'VIP Guests',
          color: const Value('indigo'),
          memberCount: const Value(1),
        ),
      );

      // Insert directory contact with group 5
      await db.into(db.directoryGuestsTable).insert(
        DirectoryGuestsTableCompanion.insert(
          id: const Value(201),
          name: 'خالد عبدالله',
          phone: const Value('+966555123456'),
          groupIds: const Value('[5]'),
          defaultCompanions: const Value(1),
        ),
      );

      await pumpEventQueue();

      expect(provider.groups.length, equals(1));
      expect(provider.groups.first.name, equals('VIP Guests'));

      expect(provider.guests.length, equals(1));
      expect(provider.guests.first.id, equals(201));
      expect(provider.guests.first.name, equals('خالد عبدالله'));
      expect(provider.guests.first.hasGroup(5), isTrue);

      // In-memory group filtering
      provider.setSelectedGroup(5);
      expect(provider.guests.length, equals(1));

      provider.setSelectedGroup(999); // Non-existent group
      expect(provider.guests, isEmpty);

      provider.dispose();
    });
  });
}
