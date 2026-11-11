import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:events/src/core/database/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('AppDatabase Local-First Sync Tests', () {
    test('applySyncChanges stores all entity tiers and updates sync metadata', () async {
      final changesPayload = {
        'venues': [
          {
            'id': 1,
            'name': 'Riyadh Exhibition Center',
            'city': 'Riyadh',
            'latitude': 24.7136,
            'longitude': 46.6753,
            'capacity': 500,
            'is_active': true,
            'version': 1,
          }
        ],
        'events': [
          {
            'id': 10,
            'title': 'AI Leadership Summit',
            'date': '2026-11-15T10:00:00Z',
            'venue_name': 'Riyadh Exhibition Center',
            'status': 'upcoming',
            'guest_summary': {
              'total_guests': 25,
              'confirmed': 20,
              'declined': 2,
              'pending': 3,
              'checked_in': 0,
              'confirmed_people': 30,
            },
            'version': 1,
          }
        ],
        'tables': [
          {
            'id': 101,
            'event': 10,
            'table_number': 'T-01',
            'capacity': 8,
            'seated_count': 6,
            'version': 1,
          }
        ],
        'guests': [
          {
            'id': 50,
            'name': 'Tariq Al-Mansoor',
            'phone': '+966509998877',
            'default_companions': 2,
            'group_ids': [1, 2],
            'version': 1,
          }
        ],
        'guest_groups': [
          {
            'id': 1,
            'name': 'VIPs',
            'color': 'amber',
            'member_count': 5,
            'version': 1,
          }
        ],
        'guest_group_memberships': [
          {
            'id': 501,
            'guest': 50,
            'group': 1,
            'version': 1,
          }
        ],
        'event_guests': [
          {
            'id': 99,
            'event': 10,
            'guest': 50,
            'name': 'Tariq Al-Mansoor',
            'phone': '+966509998877',
            'snapshot_name': 'Tariq Al-Mansoor',
            'snapshot_phone': '+966509998877',
            'allowed_companions': 2,
            'confirmed_companions': 1,
            'qr_token': 'test-qr-token-1234',
            'rsvp_status': 'confirmed',
            'table': 101,
            'table_number': 'T-01',
            'is_checked_in': false,
            'version': 1,
          }
        ],
        'tasks': [
          {
            'id': 301,
            'event': 10,
            'title': 'Prepare badges',
            'is_completed': false,
            'priority': 'high',
            'version': 1,
          }
        ],
        'staff_shifts': [
          {
            'id': 401,
            'event': 10,
            'staff': 5,
            'gate_name': 'Gate A',
            'start_time': '2026-11-15T09:00:00Z',
            'end_time': '2026-11-15T18:00:00Z',
            'version': 1,
          }
        ],
      };

      await db.applySyncChanges(
        changes: changesPayload,
        deleted: {},
        cursor: 42,
        serverTime: '2026-11-06T13:30:00Z',
        directoryMode: 'full',
        directoryTotal: 1,
      );

      // Verify metadata
      final meta = await db.getSyncMetadata();
      expect(meta, isNotNull);
      expect(meta!.cursor, BigInt.from(42));
      expect(meta.directoryMode, 'full');
      expect(meta.directoryTotal, 1);

      // Verify reactive stream reads
      final venues = await db.watchVenues().first;
      expect(venues.length, 1);
      expect(venues.first.name, 'Riyadh Exhibition Center');

      final events = await db.watchEvents().first;
      expect(events.length, 1);
      expect(events.first.title, 'AI Leadership Summit');
      expect(events.first.totalGuests, 25);
      expect(events.first.confirmedGuests, 20);

      final tables = await db.watchTables(10).first;
      expect(tables.length, 1);
      expect(tables.first.tableNumber, 'T-01');

      final dirGuests = await db.watchDirectoryGuests().first;
      expect(dirGuests.length, 1);
      expect(dirGuests.first.name, 'Tariq Al-Mansoor');

      final groups = await db.watchGuestGroups().first;
      expect(groups.length, 1);
      expect(groups.first.name, 'VIPs');

      final eventGuests = await db.watchEventGuests(10).first;
      expect(eventGuests.length, 1);
      expect(eventGuests.first.name, 'Tariq Al-Mansoor');
      expect(eventGuests.first.qrToken, 'test-qr-token-1234');

      final tasks = await db.watchTasks(10).first;
      expect(tasks.length, 1);
      expect(tasks.first.title, 'Prepare badges');

      final shifts = await db.watchStaffShifts(10).first;
      expect(shifts.length, 1);
      expect(shifts.first.gateName, 'Gate A');
    });

    test('applySyncChanges processes deletions properly', () async {
      await db.applySyncChanges(
        changes: {
          'venues': [
            {'id': 1, 'name': 'Hall A', 'is_active': true},
            {'id': 2, 'name': 'Hall B', 'is_active': true},
          ],
        },
        deleted: {},
        cursor: 1,
      );

      var venues = await db.watchVenues().first;
      expect(venues.length, 2);

      // Delete Hall A
      await db.applySyncChanges(
        changes: {},
        deleted: {
          'venues': [1],
        },
        cursor: 2,
      );

      venues = await db.watchVenues().first;
      expect(venues.length, 1);
      expect(venues.first.id, 2);
    });

    test('wipeAllData clears all local tables for logout/tenant-switch', () async {
      await db.applySyncChanges(
        changes: {
          'venues': [{'id': 1, 'name': 'Venue 1', 'is_active': true}],
          'events': [{'id': 1, 'title': 'Event 1', 'date': '2026-11-20T12:00:00Z', 'is_active': true}],
        },
        deleted: {},
        cursor: 10,
      );

      expect((await db.watchVenues().first).length, 1);
      expect((await db.watchEvents().first).length, 1);

      await db.wipeAllData();

      expect((await db.watchVenues().first).length, 0);
      expect((await db.watchEvents().first).length, 0);
      expect(await db.getSyncMetadata(), isNull);
    });

    test('Offline check-in scanner compatibility helpers work seamlessly', () async {
      await db.applySyncChanges(
        changes: {
          'event_guests': [
            {
              'id': 1,
              'event': 100,
              'name': 'Fahad',
              'phone': '+966500000001',
              'qr_token': 'qr-fahad-123',
              'allowed_companions': 1,
              'is_checked_in': false,
            }
          ]
        },
        deleted: {},
        cursor: 1,
      );

      // Lookup by QR token
      final guest = await db.getGuestByQrToken('qr-fahad-123');
      expect(guest, isNotNull);
      expect(guest!.name, 'Fahad');
      expect(guest.isCheckedIn, isFalse);

      // Mark checked in
      await db.markGuestCheckedIn('qr-fahad-123');
      final checkedInGuest = await db.getGuestByQrToken('qr-fahad-123');
      expect(checkedInGuest!.isCheckedIn, isTrue);

      // Search guests
      final searchResult = await db.searchGuests(100, 'Fahad');
      expect(searchResult.length, 1);

      // Pending scan operations
      await db.insertPendingScan(
        PendingScansCompanion.insert(
          idempotencyKey: 'idemp-001',
          eventId: 100,
          qrToken: 'qr-fahad-123',
          scannedAt: DateTime.now(),
        ),
      );

      final pendingList = await db.getPendingScans();
      expect(pendingList.length, 1);
      expect(pendingList.first.idempotencyKey, 'idemp-001');

      final pendingCount = await db.watchPendingScansCount().first;
      expect(pendingCount, 1);

      await db.updateScanStatus('idemp-001', 'synced');
      final updatedPendingCount = await db.watchPendingScansCount().first;
      expect(updatedPendingCount, 0);
    });
  });
}

