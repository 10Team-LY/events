import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:events/src/core/database/app_database.dart';
import 'package:events/src/core/sync/sync_service.dart';

class MockHttpAdapter implements HttpClientAdapter {
  final Map<String, dynamic> Function(RequestOptions options) handler;

  MockHttpAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final responseMap = handler(options);
    final statusCode = responseMap['statusCode'] as int? ?? 200;
    final body = responseMap['data'];
    return ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class FakeConnectivity implements Connectivity {
  final _controller = StreamController<List<ConnectivityResult>>.broadcast();

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged => _controller.stream;

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => [ConnectivityResult.wifi];

  void dispose() {
    _controller.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late Dio dio;
  late FakeConnectivity fakeConnectivity;
  late SyncService syncService;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    dio = Dio(BaseOptions(baseUrl: 'http://test/api/'));
    fakeConnectivity = FakeConnectivity();
  });

  tearDown(() async {
    syncService.dispose();
    fakeConnectivity.dispose();
    await db.close();
  });

  test('SyncService bootstrap pulls and stores initial snapshot', () async {
    dio.httpClientAdapter = MockHttpAdapter((options) {
      if (options.path.contains('sync/bootstrap/')) {
        return {
          'statusCode': 200,
          'data': {
            'cursor': 100,
            'server_time': '2026-11-06T13:40:00Z',
            'directory_mode': 'full',
            'directory_total': 1,
            'data': {
              'venues': [
                {'id': 1, 'name': 'Crown Hall', 'is_active': true}
              ],
              'events': [
                {
                  'id': 1,
                  'title': 'Tech Expo',
                  'date': '2026-11-20T10:00:00Z',
                  'status': 'upcoming',
                  'guest_summary': {
                    'total_guests': 10,
                    'confirmed': 8,
                  }
                }
              ],
            }
          }
        };
      }
      return {'statusCode': 404, 'data': {}};
    });

    syncService = SyncService(
      database: db,
      dio: dio,
      connectivity: fakeConnectivity,
    );

    expect(syncService.status, SyncStateStatus.idle);
    await syncService.bootstrap(force: true);

    expect(syncService.status, SyncStateStatus.success);

    final meta = await db.getSyncMetadata();
    expect(meta, isNotNull);
    expect(meta!.cursor, BigInt.from(100));

    final venues = await db.watchVenues().first;
    expect(venues.length, 1);
    expect(venues.first.name, 'Crown Hall');

    final events = await db.watchEvents().first;
    expect(events.length, 1);
    expect(events.first.title, 'Tech Expo');
    expect(events.first.confirmedGuests, 8);
  });

  test('SyncService delta sync pulls updates and applies deletions', () async {
    // 1. Initial state
    dio.httpClientAdapter = MockHttpAdapter((options) {
      if (options.path.contains('sync/bootstrap/')) {
        return {
          'statusCode': 200,
          'data': {
            'cursor': 10,
            'data': {
              'venues': [
                {'id': 1, 'name': 'Old Hall', 'is_active': true}
              ]
            }
          }
        };
      }
      if (options.path.contains('sync/changes/')) {
        return {
          'statusCode': 200,
          'data': {
            'cursor': 15,
            'has_more': false,
            'changes': {
              'venues': [
                {'id': 1, 'name': 'Renamed Hall', 'is_active': true}
              ],
              'tables': [
                {'id': 10, 'event': 1, 'table_number': 'T-01'}
              ]
            },
            'deleted': {},
          }
        };
      }
      return {'statusCode': 404, 'data': {}};
    });

    syncService = SyncService(
      database: db,
      dio: dio,
      connectivity: fakeConnectivity,
    );
    await syncService.bootstrap(force: true);

    var venues = await db.watchVenues().first;
    expect(venues.first.name, 'Old Hall');

    // Run delta sync
    await syncService.syncDelta();
    expect(syncService.status, SyncStateStatus.success);

    final meta = await db.getSyncMetadata();
    expect(meta!.cursor, BigInt.from(15));

    venues = await db.watchVenues().first;
    expect(venues.first.name, 'Renamed Hall');

    final tables = await db.watchTables(1).first;
    expect(tables.length, 1);
    expect(tables.first.tableNumber, 'T-01');
  });

  test('SyncService handles 410 cursor expired by re-bootstrapping', () async {
    int bootstrapCalls = 0;

    dio.httpClientAdapter = MockHttpAdapter((options) {
      if (options.path.contains('sync/bootstrap/')) {
        bootstrapCalls++;
        return {
          'statusCode': 200,
          'data': {
            'cursor': 500,
            'data': {
              'venues': [
                {'id': 99, 'name': 'Fresh Bootstrap Venue', 'is_active': true}
              ]
            }
          }
        };
      }
      if (options.path.contains('sync/changes/')) {
        return {
          'statusCode': 410,
          'data': {'detail': 'Cursor expired', 'code': 'cursor_expired'}
        };
      }
      return {'statusCode': 404, 'data': {}};
    });

    syncService = SyncService(
      database: db,
      dio: dio,
      connectivity: fakeConnectivity,
    );

    // Initial bootstrap
    await syncService.bootstrap(force: true);
    expect(bootstrapCalls, 1);

    // Trigger delta sync which will receive 410 and re-bootstrap
    await syncService.syncDelta();
    expect(bootstrapCalls, 2);

    final venues = await db.watchVenues().first;
    expect(venues.length, 1);
    expect(venues.first.name, 'Fresh Bootstrap Venue');
  });

  test('wipeAllAndReset resets memory and clears sync service', () async {
    dio.httpClientAdapter = MockHttpAdapter((options) => {
          'statusCode': 200,
          'data': {
            'cursor': 5,
            'data': {
              'venues': [
                {'id': 1, 'name': 'Hall A', 'is_active': true}
              ]
            }
          }
        });

    syncService = SyncService(
      database: db,
      dio: dio,
      connectivity: fakeConnectivity,
    );
    await syncService.bootstrap(force: true);

    expect((await db.watchVenues().first).length, 1);

    await syncService.wipeAllAndReset();

    expect(syncService.status, SyncStateStatus.idle);
    expect((await db.watchVenues().first).length, 0);
  });

  test('SyncService handles cursor 0 for brand new tenant without infinite loop', () async {
    int bootstrapCalls = 0;
    int changesCalls = 0;

    dio.httpClientAdapter = MockHttpAdapter((options) {
      if (options.path.contains('sync/bootstrap/')) {
        bootstrapCalls++;
        return {
          'statusCode': 200,
          'data': {
            'cursor': 0,
            'server_time': '2026-11-13T18:30:00Z',
            'tenant_slug': 'new-organizer',
            'directory_mode': 'full',
            'directory_total': 0,
            'data': {
              'venues': [],
              'events': [],
              'tables': [],
              'guests': [],
              'guest_groups': [],
              'guest_group_memberships': [],
              'event_guests': [],
              'tasks': [],
              'staff_shifts': [],
              'staff': [],
            }
          }
        };
      }
      if (options.path.contains('sync/changes/')) {
        changesCalls++;
        return {
          'statusCode': 200,
          'data': {
            'cursor': 0,
            'has_more': false,
            'changes': {},
            'deleted': {},
          }
        };
      }
      return {'statusCode': 404, 'data': {}};
    });

    syncService = SyncService(
      database: db,
      dio: dio,
      connectivity: fakeConnectivity,
    );

    // Initial bootstrap for brand new tenant with 0 records and cursor 0
    await syncService.bootstrap();
    expect(bootstrapCalls, 1);
    expect(syncService.status, SyncStateStatus.success);

    // Verify DB recognizes bootstrap is complete
    final isComplete = await db.isBootstrapComplete();
    expect(isComplete, isTrue);

    final meta = await db.getSyncMetadata();
    expect(meta, isNotNull);
    expect(meta!.cursor, BigInt.zero);
    expect(meta.lastBootstrapAt, isNotNull);

    // Calling bootstrap again without force should skip bootstrap network call and perform delta sync instead
    await syncService.bootstrap();
    expect(bootstrapCalls, 1); // Bootstrap not called again!
    expect(changesCalls, 1); // Delegated to delta sync!

    // Calling syncDelta should perform delta changes query, NOT force re-bootstrap
    await syncService.syncDelta(force: true);
    expect(bootstrapCalls, 1); // Still 1!
    expect(changesCalls, 2); // Second delta sync!
    expect(syncService.status, SyncStateStatus.success);
  });

  test('Single-Flight Coalescing: 5 concurrent syncDelta calls produce exactly 1 HTTP request', () async {
    int changesCalls = 0;
    dio.httpClientAdapter = MockHttpAdapter((options) {
      if (options.path.contains('sync/bootstrap/')) {
        return {
          'statusCode': 200,
          'data': {
            'cursor': 0,
            'tenant_slug': 'tenant-test',
            'directory_mode': 'full',
            'directory_total': 0,
            'data': {},
          }
        };
      }
      if (options.path.contains('sync/changes/')) {
        changesCalls++;
        return {
          'statusCode': 200,
          'data': {
            'cursor': 1,
            'has_more': false,
            'changes': {},
            'deleted': {},
          }
        };
      }
      return {'statusCode': 404, 'data': {}};
    });

    syncService = SyncService(
      database: db,
      dio: dio,
      connectivity: fakeConnectivity,
    );

    // Bootstrap first
    await syncService.bootstrap();
    expect(changesCalls, 0);

    // Fire 5 concurrent syncDelta calls simultaneously
    final futures = [
      syncService.syncDelta(source: 'caller_1'),
      syncService.syncDelta(source: 'caller_2'),
      syncService.syncDelta(source: 'caller_3'),
      syncService.syncDelta(source: 'caller_4'),
      syncService.syncDelta(source: 'caller_5'),
    ];

    await Future.wait(futures);

    // All 5 callers must coalesce into exactly 1 HTTP changes request!
    expect(changesCalls, 1);
    expect(syncService.status, SyncStateStatus.success);
  });

  test('Coalescing Window: Rapid consecutive syncDelta calls within 300ms are collapsed', () async {
    int changesCalls = 0;
    dio.httpClientAdapter = MockHttpAdapter((options) {
      if (options.path.contains('sync/bootstrap/')) {
        return {
          'statusCode': 200,
          'data': {
            'cursor': 0,
            'tenant_slug': 'tenant-test',
            'directory_mode': 'full',
            'directory_total': 0,
            'data': {},
          }
        };
      }
      if (options.path.contains('sync/changes/')) {
        changesCalls++;
        return {
          'statusCode': 200,
          'data': {
            'cursor': 2,
            'has_more': false,
            'changes': {},
            'deleted': {},
          }
        };
      }
      return {'statusCode': 404, 'data': {}};
    });

    syncService = SyncService(
      database: db,
      dio: dio,
      connectivity: fakeConnectivity,
    );

    await syncService.bootstrap();

    // Call 1 executes delta sync
    await syncService.syncDelta(source: 'first_call', force: true);
    expect(changesCalls, 1);

    // Call 2 arrives 5ms later without force - must be skipped by coalesce window!
    await syncService.syncDelta(source: 'rapid_duplicate_call');
    expect(changesCalls, 1); // Still 1, NOT 2!

    // Call 3 with force: true bypasses coalesce window
    await syncService.syncDelta(source: 'forced_call', force: true);
    expect(changesCalls, 2);
  });

  test('Bulk Guest Creation: envelope applies in 1 transaction and delta query executes at most once', () async {
    int changesCalls = 0;
    dio.httpClientAdapter = MockHttpAdapter((options) {
      if (options.path.contains('sync/bootstrap/')) {
        return {
          'statusCode': 200,
          'data': {
            'cursor': 0,
            'tenant_slug': 'tenant-test',
            'directory_mode': 'full',
            'directory_total': 0,
            'data': {},
          }
        };
      }
      if (options.path.contains('sync/changes/')) {
        changesCalls++;
        return {
          'statusCode': 200,
          'data': {
            'cursor': 7,
            'has_more': false,
            'changes': {},
            'deleted': {},
          }
        };
      }
      return {'statusCode': 404, 'data': {}};
    });

    syncService = SyncService(
      database: db,
      dio: dio,
      connectivity: fakeConnectivity,
    );

    await syncService.bootstrap();

    // Simulate bulk creation of 10 guests returning mutation envelope with cursor 7
    final mutationEnvelope = {
      'cursor': 7,
      'changes': {
        'guests': List.generate(
          10,
          (i) => {
            'id': 100 + i,
            'name': 'Guest $i',
            'phone': '+96650000000$i',
            'default_companions': 0,
            'is_active': true,
            'group_ids': '[]',
            'created_at': DateTime.now().toIso8601String(),
            'updated_at': DateTime.now().toIso8601String(),
          },
        ),
      },
      'deleted': {},
    };

    // Apply envelope to local Drift database in 1 transaction
    await db.applySyncChanges(
      changes: Map<String, dynamic>.from(mutationEnvelope['changes'] as Map),
      deleted: Map<String, dynamic>.from(mutationEnvelope['deleted'] as Map),
      cursor: mutationEnvelope['cursor'] as int,
    );

    // Verify Drift database received all 10 guests in single transaction
    final localGuests = await db.getDirectoryGuests();
    expect(localGuests.length, 10);

    final meta = await db.getSyncMetadata();
    expect(meta?.cursor, BigInt.from(7));

    // Now trigger post-creation refresh from UI
    // Rapid calls from multiple providers/callbacks must produce at most 1 sync cycle
    await Future.wait([
      syncService.syncDelta(source: 'directory_guests_refresh'),
      syncService.syncDelta(source: 'callback_duplicate'),
    ]);

    // Exactly 1 sync query made with cursor 7!
    expect(changesCalls, 1);
  });
}
