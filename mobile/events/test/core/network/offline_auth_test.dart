import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:events/src/core/database/app_database.dart';
import 'package:events/src/core/network/auth_interceptor.dart';
import 'package:events/src/core/providers/auth_provider.dart';
import 'package:events/src/core/utils/secure_storage_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeStorage implements SecureStorageService {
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
  Future<Set<String>> readPermissions() async {
    final raw = _store['user_permissions'];
    if (raw == null || raw.isEmpty) return <String>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) return decoded.map((e) => e.toString()).toSet();
    } catch (_) {}
    return <String>{};
  }

  @override
  Future<bool> readMustChangePassword() async => _store['must_change_password'] == 'true';

  @override
  Future<DateTime?> readLastServerVerifiedAt() async {
    final raw = _store['last_server_verified_at'];
    return raw != null ? DateTime.tryParse(raw) : null;
  }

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
  Future<void> writeOrganizationName(String orgName) async =>
      _store['organization_name'] = orgName;

  @override
  Future<void> writeUserRole(String role) async => _store['user_role'] = role;

  @override
  Future<void> writePermissions(Set<String> permissions) async =>
      _store['user_permissions'] = jsonEncode(permissions.toList());

  @override
  Future<void> writeMustChangePassword(bool mustChange) async =>
      _store['must_change_password'] = mustChange.toString();

  @override
  Future<void> writeLastServerVerifiedAt(DateTime dt) async =>
      _store['last_server_verified_at'] = dt.toIso8601String();

  @override
  Future<void> deleteDefaultRole() async => _store.remove('default_role');

  @override
  Future<String?> readDefaultRole() async => _store['default_role'];

  @override
  Future<void> writeDefaultRole(String role) async => _store['default_role'] = role;
}

class _MockRequestHandler extends RequestInterceptorHandler {
  RequestOptions? nextOptions;
  DioException? rejectedError;

  @override
  void next(RequestOptions requestOptions) {
    nextOptions = requestOptions;
  }

  @override
  void reject(DioException error, [bool callHandler = false]) {
    rejectedError = error;
  }
}

class _MockErrorHandler extends ErrorInterceptorHandler {
  DioException? nextError;
  Response? resolvedResponse;

  @override
  void next(DioException err) {
    nextError = err;
  }

  @override
  void resolve(Response response) {
    resolvedResponse = response;
  }
}

/// Creates a fake JWT token with specified expiration time
String _createFakeJwt({required DateTime expiration}) {
  final header = base64Url.encode(utf8.encode(jsonEncode({'alg': 'HS256', 'typ': 'JWT'})));
  final payload = base64Url.encode(utf8.encode(jsonEncode({
    'exp': expiration.millisecondsSinceEpoch ~/ 1000,
    'user_id': 123,
    'role': 'organizer',
  })));
  return '$header.$payload.fakesignature';
}

void main() {
  group('AuthInterceptor - Offline Resilience & Classified Refresh', () {
    late _FakeStorage storage;
    late Dio dio;
    bool loggedOut = false;
    bool serverVerifiedCalled = false;

    setUp(() {
      storage = _FakeStorage();
      dio = Dio();
      loggedOut = false;
      serverVerifiedCalled = false;
    });

    test('Expired access token offline with connection error does NOT log out', () async {
      final expiredToken = _createFakeJwt(
        expiration: DateTime.now().subtract(const Duration(minutes: 10)),
      );
      await storage.writeAccessToken(expiredToken);
      await storage.writeRefreshToken('dummy-refresh');
      await storage.writeUserRole('organizer');

      final interceptor = AuthInterceptor(
        dio,
        storage,
        onLogout: () {
          loggedOut = true;
        },
        onServerVerified: () {
          serverVerifiedCalled = true;
        },
      );

      final handler = _MockRequestHandler();
      final options = RequestOptions(path: 'events/1/');

      await interceptor.onRequest(options, handler);

      // Session MUST be kept; onLogout must NOT be called
      expect(loggedOut, isFalse);
      expect(handler.rejectedError, isNull);
      expect(handler.nextOptions, isNotNull);
      // Access token was injected for offline/local continuity
      expect(handler.nextOptions!.headers['Authorization'], contains(expiredToken));
    });

    test('401 error with network failure during refresh does NOT log out', () async {
      await storage.writeAccessToken('old-access');
      await storage.writeRefreshToken('dummy-refresh');
      await storage.writeUserRole('organizer');

      final interceptor = AuthInterceptor(
        dio,
        storage,
        onLogout: () {
          loggedOut = true;
        },
      );

      final handler = _MockErrorHandler();
      final err = DioException(
        requestOptions: RequestOptions(path: 'events/'),
        response: Response(
          requestOptions: RequestOptions(path: 'events/'),
          statusCode: 401,
        ),
      );

      await interceptor.onError(err, handler);

      // Network error during refresh keeps the offline session
      expect(loggedOut, isFalse);
      expect(handler.nextError, isNotNull);
    });

    test('2xx authenticated response stamps lastServerVerifiedAt and notifies callback', () {
      final interceptor = AuthInterceptor(
        dio,
        storage,
        onLogout: () {},
        onServerVerified: () {
          serverVerifiedCalled = true;
        },
      );

      final handler = ResponseInterceptorHandler();
      final response = Response(
        requestOptions: RequestOptions(
          path: 'events/',
          headers: {'Authorization': 'Bearer test-token'},
        ),
        statusCode: 200,
      );

      interceptor.onResponse(response, handler);

      expect(serverVerifiedCalled, isTrue);
    });
  });

  group('AuthProvider - Offline Session Restore & Grace Window', () {
    late _FakeStorage storage;

    setUp(() {
      storage = _FakeStorage();
    });

    test('Cold start in airplane mode with stored session restores authenticatedOffline immediately', () async {
      await storage.writeAccessToken('valid-access-token');
      await storage.writeRefreshToken('valid-refresh-token');
      await storage.writeUserRole('organizer');
      await storage.writeTenantSlug('tenant-test');
      await storage.writeFullName('Organizer Name');
      await storage.writeLastServerVerifiedAt(DateTime.now().subtract(const Duration(days: 2)));

      final authProvider = AuthProvider(secureStorage: storage);
      await authProvider.checkAuthStatus();

      expect(authProvider.isCheckingAuth, isFalse);
      expect(authProvider.isAuthenticated, isTrue);
      expect(authProvider.isOfflineSession, isTrue);
      expect(authProvider.authStatus, equals(AuthStatus.authenticatedOffline));
      expect(authProvider.isGracePeriodExpired, isFalse);
      expect(authProvider.displayName, equals('Organizer Name'));
    });

    test('Cold start offline past OFFLINE_GRACE_DAYS flags grace period expired', () async {
      await storage.writeAccessToken('valid-access-token');
      await storage.writeRefreshToken('valid-refresh-token');
      await storage.writeUserRole('organizer');
      // 16 days ago exceeds default 14 days
      await storage.writeLastServerVerifiedAt(DateTime.now().subtract(const Duration(days: 16)));

      final authProvider = AuthProvider(secureStorage: storage);
      await authProvider.checkAuthStatus();

      expect(authProvider.isGracePeriodExpired, isTrue);
      expect(authProvider.isAuthenticated, isFalse);
      expect(authProvider.authStatus, equals(AuthStatus.unauthenticated));
    });

    test('Staff role has shorter 7-day grace period', () async {
      await storage.writeAccessToken('staff-access-token');
      await storage.writeRefreshToken('staff-refresh-token');
      await storage.writeUserRole('staff');
      // 9 days ago: valid for organizer (14d), but expired for staff (7d)
      await storage.writeLastServerVerifiedAt(DateTime.now().subtract(const Duration(days: 9)));

      final authProvider = AuthProvider(secureStorage: storage);
      await authProvider.checkAuthStatus();

      expect(authProvider.isStaff, isTrue);
      expect(authProvider.offlineGraceDays, equals(7));
      expect(authProvider.isGracePeriodExpired, isTrue);
      expect(authProvider.isAuthenticated, isFalse);
    });

    test('markServerVerified transitions status to authenticated and persists timestamp', () async {
      await storage.writeAccessToken('valid-access-token');
      final authProvider = AuthProvider(secureStorage: storage);

      authProvider.markServerVerified();

      expect(authProvider.authStatus, equals(AuthStatus.authenticated));
      expect(authProvider.lastServerVerifiedAt, isNotNull);
      final storedTimestamp = await storage.readLastServerVerifiedAt();
      expect(storedTimestamp, isNotNull);
    });
  });

  group('AppDatabase - Tier-1 Data & Bootstrap Completion Checks', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test('hasTier1Data returns false on empty database and true after inserting event or venue', () async {
      expect(await db.hasTier1Data(), isFalse);

      await db.into(db.venuesTable).insert(
            VenuesTableCompanion.insert(
              id: const Value(1),
              name: 'Grand Ballroom',
            ),
          );

      expect(await db.hasTier1Data(), isTrue);
    });

    test('isBootstrapComplete returns false initially and true after full bootstrap snapshot', () async {
      expect(await db.isBootstrapComplete(), isFalse);

      await db.into(db.syncMetadataTable).insert(
            SyncMetadataTableCompanion.insert(
              key: 'sync_state',
              cursor: Value(BigInt.from(100)),
              lastBootstrapAt: Value(DateTime.now()),
            ),
          );

      expect(await db.isBootstrapComplete(), isTrue);
    });
  });
}
