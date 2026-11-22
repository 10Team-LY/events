import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:events/src/core/database/app_database.dart';
import 'package:events/src/core/providers/auth_provider.dart';
import 'package:events/src/core/sync/sync_service.dart';
import 'package:events/src/features/home/presentation/providers/dashboard_provider.dart';
import 'package:events/src/features/home/data/repositories/dashboard_repository.dart';
import 'package:events/src/features/staff/presentation/providers/staff_provider.dart';
import 'package:events/src/features/staff/data/repositories/staff_repository.dart';
import 'package:events/src/core/network/dio_client.dart';
import 'package:events/src/core/utils/secure_storage_service.dart';

class _FakeSecureStorage implements SecureStorageService {
  final Map<String, String> _store = {};

  @override
  Future<void> clearAll() async => _store.clear();

  @override
  Future<void> deleteAccessToken() async => _store.remove('access_token');
  @override
  Future<void> deleteRefreshToken() async => _store.remove('refresh_token');
  @override
  Future<void> deleteTenantSlug() async => _store.remove('tenant_slug');
  @override
  Future<void> deleteUserId() async => _store.remove('user_id');
  @override
  Future<void> deleteUsername() async => _store.remove('username');
  @override
  Future<void> deleteFullName() async => _store.remove('full_name');
  @override
  Future<void> deleteOrganizationName() async => _store.remove('organization_name');
  @override
  Future<void> deleteUserRole() async => _store.remove('user_role');
  @override
  Future<void> deletePermissions() async => _store.remove('user_permissions');
  @override
  Future<void> deleteMustChangePassword() async => _store.remove('must_change_password');
  @override
  Future<void> deleteLastServerVerifiedAt() async => _store.remove('last_server_verified_at');

  @override
  Future<bool> hasTenantSlug() async => _store.containsKey('tenant_slug');

  @override
  Future<String?> readAccessToken() async => _store['access_token'];
  @override
  Future<String?> readRefreshToken() async => _store['refresh_token'];
  @override
  Future<String?> readTenantSlug() async => _store['tenant_slug'];
  @override
  Future<String?> readUserId() async => _store['user_id'];
  @override
  Future<String?> readUsername() async => _store['username'];
  @override
  Future<String?> readFullName() async => _store['full_name'];
  @override
  Future<String?> readOrganizationName() async => _store['organization_name'];
  @override
  Future<String?> readUserRole() async => _store['user_role'];
  @override
  Future<Set<String>> readPermissions() async => {};
  @override
  Future<bool> readMustChangePassword() async => false;
  @override
  Future<DateTime?> readLastServerVerifiedAt() async => null;

  @override
  Future<void> writeAccessToken(String token) async => _store['access_token'] = token;
  @override
  Future<void> writeRefreshToken(String token) async => _store['refresh_token'] = token;
  @override
  Future<void> writeTenantSlug(String slug) async => _store['tenant_slug'] = slug;
  @override
  Future<void> writeUserId(int id) async => _store['user_id'] = id.toString();
  @override
  Future<void> writeUsername(String username) async => _store['username'] = username;
  @override
  Future<void> writeFullName(String fullName) async => _store['full_name'] = fullName;
  @override
  Future<void> writeOrganizationName(String orgName) async => _store['organization_name'] = orgName;
  @override
  Future<void> writeUserRole(String role) async => _store['user_role'] = role;
  @override
  Future<void> writePermissions(Set<String> perms) async {}
  @override
  Future<void> writeMustChangePassword(bool mustChange) async {}
  @override
  Future<void> writeLastServerVerifiedAt(DateTime dt) async {}
  @override
  Future<void> deleteDefaultRole() async => _store.remove('default_role');
  @override
  Future<String?> readDefaultRole() async => _store['default_role'];
  @override
  Future<void> writeDefaultRole(String role) async => _store['default_role'] = role;
}

class MockSyncHttpAdapter implements HttpClientAdapter {
  final Map<String, dynamic> Function(RequestOptions options) handler;

  MockSyncHttpAdapter(this.handler);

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late Dio dio;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/'));
  });

  tearDown(() async {
    await db.close();
  });

  group('Tenant Isolation & Session Purge Tests', () {
    test('db.wipeAllData() purges all entity tables and metadata completely', () async {
      // 1. Seed Tenant A records
      await db.applySyncChanges(
        changes: {
          'venues': [
            {
              'id': 1,
              'name': 'Grand Ballroom',
              'city': 'Riyadh',
              'is_active': true,
              'version': 1,
            }
          ],
          'events': [
            {
              'id': 101,
              'title': 'Gala Dinner A',
              'date': DateTime.now().toIso8601String(),
              'is_active': true,
              'version': 1,
            }
          ],
          'directory_guests': [
            {
              'id': 201,
              'name': 'VIP Guest A',
              'phone': '+966500000001',
              'version': 1,
            }
          ],
        },
        deleted: {},
        cursor: 10,
      );

      await db.setActiveTenantSlug('tenant-a');

      expect(await db.hasTier1Data(), isTrue);
      expect(await db.getActiveTenantSlug(), equals('tenant-a'));
      expect((await db.getVenues()).length, equals(1));
      expect((await db.getEvents()).length, equals(1));

      // 2. Perform full database wipe
      await db.wipeAllData();

      // 3. Verify clean slate
      expect(await db.hasTier1Data(), isFalse);
      expect(await db.getActiveTenantSlug(), isNull);
      expect(await db.getSyncMetadata(), isNull);
      expect((await db.getVenues()).isEmpty, isTrue);
      expect((await db.getEvents()).isEmpty, isTrue);
    });

    test('SyncService.bootstrap() purges Tenant A data when invoked for Tenant B', () async {
      // 1. Pre-seed database with Tenant A data
      await db.applySyncChanges(
        changes: {
          'venues': [
            {
              'id': 1,
              'name': 'Tenant A Hall',
              'city': 'Jeddah',
              'is_active': true,
              'version': 1,
            }
          ],
          'events': [
            {
              'id': 101,
              'title': 'Tenant A Wedding',
              'date': DateTime.now().toIso8601String(),
              'is_active': true,
              'version': 1,
            }
          ],
        },
        deleted: {},
        cursor: 15,
      );
      await db.setActiveTenantSlug('tenant-a');

      expect(await db.hasTier1Data(), isTrue);
      expect(await db.getActiveTenantSlug(), equals('tenant-a'));

      // 2. Mock bootstrap response for Tenant B (empty workspace)
      dio.httpClientAdapter = MockSyncHttpAdapter((options) {
        if (options.path.contains('sync/bootstrap/')) {
          return {
            'statusCode': 200,
            'data': {
              'cursor': 1,
              'server_time': '2026-11-13T18:00:00Z',
              'tenant_slug': 'tenant-b',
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
              },
            },
          };
        }
        return {'statusCode': 404, 'data': {}};
      });

      final syncService = SyncService(
        database: db,
        dio: dio,
      );

      // 3. Trigger bootstrap with new tenantSlug 'tenant-b'
      await syncService.bootstrap(tenantSlug: 'tenant-b');

      // 4. Verify Tenant A data was cleanly wiped, and Tenant B starts with 0 records
      expect(await db.hasTier1Data(), isFalse);
      expect(await db.getActiveTenantSlug(), equals('tenant-b'));
      expect((await db.getVenues()).isEmpty, isTrue);
      expect((await db.getEvents()).isEmpty, isTrue);
    });

    test('StaffProvider.clear() resets in-memory staff list across logins', () {
      final dioClient = DioClient.withDio(dio);
      final staffRepo = StaffRepository(dioClient, database: db);
      final staffProvider = StaffProvider(staffRepo);

      // Verify clear resets all in-memory lists
      staffProvider.clear();
      expect(staffProvider.allStaff.isEmpty, isTrue);
      expect(staffProvider.selectedCount, equals(0));
      expect(staffProvider.isMultiSelectMode, isFalse);
      expect(staffProvider.searchQuery, isEmpty);
      expect(staffProvider.errorMessage, isNull);
    });

    test('DashboardProvider.clear() resets in-memory dashboard data', () {
      final dioClient = DioClient.withDio(dio);
      final dashboardRepo = DashboardRepository(dioClient, db);
      final dashboardProvider = DashboardProvider(dashboardRepo, database: db);

      dashboardProvider.clear();
      expect(dashboardProvider.events.isEmpty, isTrue);
      expect(dashboardProvider.venues.isEmpty, isTrue);
      expect(dashboardProvider.selectedEvent, isNull);
      expect(dashboardProvider.dashboardData, isNull);
      expect(dashboardProvider.errorMessage, isNull);
    });

    test('AuthProvider central logout hooks execute upon logout', () async {
      final authProvider = AuthProvider(secureStorage: _FakeSecureStorage(), dio: dio);
      bool hookExecuted = false;

      authProvider.registerLogoutHook(() async {
        hookExecuted = true;
      });

      await authProvider.logout();

      expect(hookExecuted, isTrue);
      expect(authProvider.isAuthenticated, isFalse);
    });
  });
}
