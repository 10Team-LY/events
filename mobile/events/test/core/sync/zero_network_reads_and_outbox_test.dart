import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:events/src/core/database/app_database.dart';
import 'package:events/src/core/sync/outbox_service.dart';
import 'package:events/src/core/sync/sync_service.dart';
import 'package:events/src/features/home/presentation/providers/dashboard_provider.dart';
import 'package:events/src/features/home/data/repositories/dashboard_repository.dart';
import 'package:events/src/features/staff/presentation/providers/staff_provider.dart';
import 'package:events/src/features/staff/data/repositories/staff_repository.dart';
import 'package:events/src/features/venues/presentation/providers/venues_provider.dart';
import 'package:events/src/features/venues/data/repositories/venues_repository.dart';
import 'package:events/src/features/guests/presentation/providers/guests_provider.dart';
import 'package:events/src/features/guests/data/repositories/guest_repository.dart';
import 'package:events/src/features/events/presentation/providers/events_provider.dart';
import 'package:events/src/features/events/data/repositories/events_repository.dart';

class CountingMockAdapter implements HttpClientAdapter {
  int getRequestCount = 0;
  int postRequestCount = 0;
  int patchRequestCount = 0;
  int deleteRequestCount = 0;
  final List<RequestOptions> requests = [];

  ResponseBody? mockResponse;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    switch (options.method.toUpperCase()) {
      case 'GET':
        getRequestCount++;
        break;
      case 'POST':
        postRequestCount++;
        break;
      case 'PATCH':
        patchRequestCount++;
        break;
      case 'DELETE':
        deleteRequestCount++;
        break;
    }

    if (mockResponse != null) {
      return mockResponse!;
    }

    return ResponseBody.fromString(
      jsonEncode({'data': {}, 'changes': {}, 'deleted': {}}),
      200,
      headers: {
        'content-type': ['application/json']
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class FakeDashboardRepository extends Fake implements DashboardRepository {}
class FakeStaffRepository extends Fake implements StaffRepository {}
class FakeVenuesRepository extends Fake implements VenuesRepository {}
class FakeGuestRepository extends Fake implements GuestRepository {}
class FakeEventsRepository extends Fake implements EventsRepository {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late Dio dio;
  late CountingMockAdapter mockAdapter;
  late SyncService syncService;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    dio = Dio();
    mockAdapter = CountingMockAdapter();
    dio.httpClientAdapter = mockAdapter;

    syncService = SyncService(
      database: db,
      dio: dio,
    );
  });

  tearDown(() async {
    syncService.dispose();
    await db.close();
  });

  group('Zero-Network Reads Enforced Across Providers', () {
    test('DashboardProvider.loadDashboard() produces 0 HTTP requests when database is present', () async {
      final dashProv = DashboardProvider(
        FakeDashboardRepository(),
        database: db,
        syncService: syncService,
      );

      // Seed local event
      await db.into(db.eventsTable).insert(
        EventsTableCompanion.insert(
          id: const Value(10),
          title: 'Local Event',
          date: DateTime(2026, 12, 1, 19, 0),
          status: const Value('upcoming'),
        ),
      );

      await pumpEventQueue();

      // Calling loadDashboard must NOT trigger syncDelta or any HTTP GET
      await dashProv.loadDashboard();
      expect(mockAdapter.getRequestCount, equals(0));
      expect(dashProv.events.length, equals(1));
      expect(dashProv.events.first.title, equals('Local Event'));

      dashProv.dispose();
    });

    test('StaffProvider.loadStaff() produces 0 HTTP requests when database is present', () async {
      final staffProv = StaffProvider(
        FakeStaffRepository(),
        database: db,
        syncService: syncService,
      );

      // Seed local staff
      await db.into(db.staffTable).insert(
        StaffTableCompanion.insert(
          id: const Value(1),
          fullName: 'Ahmad Staff',
          phoneNumber: const Value('+966500000001'),
          role: const Value('organizer'),
          status: const Value('active'),
        ),
      );

      await pumpEventQueue();

      // Calling loadStaff must NOT trigger any network request
      await staffProv.loadStaff();
      expect(mockAdapter.getRequestCount, equals(0));
      expect(staffProv.allStaff.length, equals(1));
      expect(staffProv.allStaff.first.fullName, equals('Ahmad Staff'));

      staffProv.dispose();
    });

    test('VenuesProvider.loadVenues() produces 0 HTTP requests when database is present', () async {
      final venuesProv = VenuesProvider(
        FakeVenuesRepository(),
        database: db,
        syncService: syncService,
      );

      // Seed local venue
      await db.into(db.venuesTable).insert(
        VenuesTableCompanion.insert(
          id: const Value(5),
          name: 'Grand Ballroom',
          city: const Value('Riyadh'),
          isActive: const Value(true),
        ),
      );

      await pumpEventQueue();

      // Calling loadVenues must NOT trigger any network request
      await venuesProv.loadVenues();
      expect(mockAdapter.getRequestCount, equals(0));
      expect(venuesProv.allVenues.length, equals(1));
      expect(venuesProv.allVenues.first.name, equals('Grand Ballroom'));

      venuesProv.dispose();
    });

    test('GuestsProvider.loadTables() produces 0 HTTP requests when database is present', () async {
      final guestsProv = GuestsProvider(
        FakeGuestRepository(),
        database: db,
        syncService: syncService,
      );

      guestsProv.setEventScope(10);

      // Calling loadTables must NOT trigger any network request
      await guestsProv.loadTables();
      expect(mockAdapter.getRequestCount, equals(0));

      guestsProv.dispose();
    });

    test('EventsProvider.loadEvents(refresh: false) produces 0 HTTP requests when database is present', () async {
      final eventsProv = EventsProvider(
        FakeEventsRepository(),
        database: db,
        syncService: syncService,
      );

      await db.into(db.eventsTable).insert(
        EventsTableCompanion.insert(
          id: const Value(20),
          title: 'Summit 2026',
          date: DateTime(2026, 12, 1, 10, 0),
          status: const Value('upcoming'),
        ),
      );

      await pumpEventQueue();

      await eventsProv.loadEvents(refresh: false);
      expect(mockAdapter.getRequestCount, equals(0));
      expect(eventsProv.events.length, equals(1));

      eventsProv.dispose();
    });
  });

  group('OutboxService Mutation Workflow & Reliability', () {
    test('Enqueueing mutation saves to Drift OutboxMutationsTable and processes with Idempotency-Key', () async {
      final outboxService = OutboxService(
        database: db,
        dio: dio,
      );

      final key = await outboxService.enqueueMutation(
        endpoint: '/api/events/events/',
        httpMethod: 'POST',
        payload: {'title': 'New Event', 'date': '2026-12-01T18:00:00Z'},
      );

      expect(key, isNotEmpty);

      // Wait for asynchronous outbox dispatch to complete
      await pumpEventQueue();

      // Verify requests intercepted by mockAdapter
      expect(mockAdapter.postRequestCount, equals(1));
      expect(mockAdapter.requests.first.path, equals('/api/events/events/'));
      expect(mockAdapter.requests.first.headers['Idempotency-Key'], equals(key));

      // After successful acknowledgment, outbox status is updated to 'synced'
      final mutations = await (db.select(db.outboxMutationsTable)..where((t) => t.idempotencyKey.equals(key))).get();
      expect(mutations.length, equals(1));
      expect(mutations.first.status, equals('synced'));

      outboxService.dispose();
    });

    test('Reconciles server envelope directly on acknowledgment without redundant GET', () async {
      mockAdapter.mockResponse = ResponseBody.fromString(
        jsonEncode({
          'changes': {
            'venues': [
              {
                'id': 100,
                'name': 'Reconciled Venue',
                'is_active': true,
                'city': 'Jeddah',
              }
            ]
          },
          'deleted': {},
          'cursor': 55,
        }),
        201,
        headers: {
          'content-type': ['application/json']
        },
      );

      final outboxService = OutboxService(
        database: db,
        dio: dio,
      );

      await outboxService.enqueueMutation(
        endpoint: '/api/venues/venues/',
        httpMethod: 'POST',
        payload: {'name': 'Reconciled Venue'},
      );

      await pumpEventQueue();

      // Check that venue was inserted directly into Drift via envelope reconciliation
      final venue = await db.getVenue(100);
      expect(venue, isNotNull);
      expect(venue?.name, equals('Reconciled Venue'));

      // 0 GET requests were made
      expect(mockAdapter.getRequestCount, equals(0));

      outboxService.dispose();
    });
  });

  group('Sync Loop Prevention', () {
    test('Inbound applySyncChanges updates Drift without creating outbound mutations', () async {
      expect(await db.getPendingOutboxCount(), equals(0));

      await db.applySyncChanges(
        changes: {
          'events': [
            {
              'id': 301,
              'title': 'Remote Inbound Event',
              'date': '2026-12-05T12:00:00Z',
              'status': 'upcoming',
              'is_active': true,
            }
          ]
        },
        deleted: {},
        cursor: 12,
      );

      // Verify event is present locally
      final event = await db.getEvent(301);
      expect(event, isNotNull);
      expect(event?.title, equals('Remote Inbound Event'));

      // Crucial: Outbox must remain completely empty (0 pending mutations)
      final outboxCount = await db.getPendingOutboxCount();
      expect(outboxCount, equals(0));
    });
  });
}
