import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:events/src/core/database/app_database.dart';
import 'package:events/src/core/network/api_constants.dart';
import 'package:events/src/core/network/dio_client.dart';
import 'package:events/src/features/guests/data/repositories/directory_guest_repository.dart';
import 'package:events/src/features/guests/presentation/providers/directory_guests_provider.dart';
import 'package:events/src/features/staff/data/repositories/staff_repository.dart';
import 'package:events/src/features/staff/presentation/providers/staff_provider.dart';
import 'package:events/src/features/venues/data/repositories/venues_repository.dart';
import 'package:events/src/features/venues/presentation/providers/venues_provider.dart';

class RecordingHttpAdapter implements HttpClientAdapter {
  final List<RequestOptions> recordedRequests = [];
  final Map<String, dynamic> Function(RequestOptions options) handler;

  RecordingHttpAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    recordedRequests.add(options);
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late Dio dio;
  late DioClient dioClient;
  late RecordingHttpAdapter adapter;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    dio = Dio(BaseOptions(baseUrl: 'http://localhost:8000/api/'));
    dioClient = DioClient(dio: dio);
  });

  tearDown(() async {
    await db.close();
  });

  group('Bulk Operations Network Architecture & Request Count Assertions', () {
    test('Deleting 10 directory guests dispatches EXACTLY 1 bulk HTTP POST and 0 GET requests', () async {
      // 1. Seed 10 directory guests into Drift SQLite
      final guestIds = List.generate(10, (i) => i + 1);
      final companions = guestIds.map((id) => DirectoryGuestsTableCompanion.insert(
        id: Value(id),
        name: 'Guest $id',
        phone: Value('+21891123456$id'),
      )).toList();
      for (final c in companions) {
        await db.into(db.directoryGuestsTable).insert(c);
      }

      final initialGuests = await db.getDirectoryGuests();
      expect(initialGuests.length, equals(10));

      // 2. Configure HTTP Adapter tracking
      adapter = RecordingHttpAdapter((options) {
        if (options.path.contains(ApiConstants.directoryGuestsBulkDelete)) {
          final reqIds = (options.data['ids'] as List).cast<int>();
          return {
            'statusCode': 200,
            'data': {
              'data': {
                'deleted_count': reqIds.length,
                'deleted_ids': reqIds,
              },
              'changes': {},
              'deleted': {'guests': reqIds},
              'cursor': 1050,
            },
          };
        }
        return {'statusCode': 200, 'data': {}};
      });
      dio.httpClientAdapter = adapter;

      // 3. Initialize Repository & Provider
      final repo = DirectoryGuestRepository(dioClient, db);
      final provider = DirectoryGuestsProvider(repo, database: db);

      // Select all 10 guests
      for (final id in guestIds) {
        provider.toggleSelection(id);
      }
      expect(provider.selectedCount, equals(10));

      // 4. Execute deleteSelected
      final success = await provider.deleteSelected();
      expect(success, isTrue);

      // 5. CRITICAL ARCHITECTURAL ASSERTION: Exactly 1 HTTP request sent!
      expect(adapter.recordedRequests.length, equals(1));
      final req = adapter.recordedRequests.first;
      expect(req.method, equals('POST'));
      expect(req.path, contains(ApiConstants.directoryGuestsBulkDelete));
      expect((req.data['ids'] as List).length, equals(10));
      expect(req.headers['Idempotency-Key'], isNotNull);

      // Assert zero GET requests were made
      final getRequests = adapter.recordedRequests.where((r) => r.method == 'GET').toList();
      expect(getRequests.isEmpty, isTrue);

      // Assert Drift SQLite deleted all 10 guests
      final remainingGuests = await db.getDirectoryGuests();
      expect(remainingGuests.isEmpty, isTrue);
    });

    test('Deleting multiple staff members dispatches EXACTLY 1 bulk HTTP POST request', () async {
      final staffIds = [20, 21, 22];

      adapter = RecordingHttpAdapter((options) {
        if (options.path.contains(ApiConstants.staffBulkDelete)) {
          return {
            'statusCode': 200,
            'data': {
              'data': {
                'deleted_count': 3,
                'deleted_ids': staffIds,
                'failed_count': 0,
                'failed': [],
              },
              'changes': {},
              'deleted': {'staff': staffIds},
              'cursor': 1055,
            },
          };
        }
        return {'statusCode': 200, 'data': {}};
      });
      dio.httpClientAdapter = adapter;

      final repo = StaffRepository(dioClient, database: db);
      final provider = StaffProvider(repo, database: db);

      for (final id in staffIds) {
        provider.startSelection(id);
      }
      expect(provider.selectedCount, equals(3));

      final success = await provider.deleteSelected();
      expect(success, isTrue);

      // CRITICAL ASSERTION: Exactly 1 HTTP request
      expect(adapter.recordedRequests.length, equals(1));
      final req = adapter.recordedRequests.first;
      expect(req.method, equals('POST'));
      expect(req.path, contains(ApiConstants.staffBulkDelete));
      expect(req.data['ids'], equals(staffIds));
      expect(req.headers['Idempotency-Key'], isNotNull);
    });

    test('Venues bulk delete and bulk archive each dispatch EXACTLY 1 HTTP request', () async {
      adapter = RecordingHttpAdapter((options) {
        return {
          'statusCode': 200,
          'data': {
            'data': {'success': true},
            'changes': {},
            'deleted': {},
            'cursor': 1060,
          },
        };
      });
      dio.httpClientAdapter = adapter;

      final repo = VenuesRepository(dioClient, db);
      final provider = VenuesProvider(repo, database: db);

      // 1. Bulk Delete test
      provider.startSelection(1);
      provider.toggleSelection(2);
      provider.toggleSelection(3);
      expect(provider.selectedCount, equals(3));

      await provider.deleteSelected();

      expect(adapter.recordedRequests.length, equals(1));
      expect(adapter.recordedRequests[0].method, equals('POST'));
      expect(adapter.recordedRequests[0].path, contains(ApiConstants.venuesBulkDelete));
      expect(adapter.recordedRequests[0].data['ids'], equals([1, 2, 3]));

      // 2. Bulk Archive test
      provider.startSelection(4);
      provider.toggleSelection(5);
      await provider.setArchiveSelected(false);

      expect(adapter.recordedRequests.length, equals(2));
      expect(adapter.recordedRequests[1].method, equals('POST'));
      expect(adapter.recordedRequests[1].path, contains(ApiConstants.venuesBulkArchive));
      expect(adapter.recordedRequests[1].data['ids'], equals([4, 5]));
      expect(adapter.recordedRequests[1].data['is_active'], isFalse);
    });
  });
}
