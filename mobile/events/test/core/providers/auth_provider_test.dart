import 'package:flutter_test/flutter_test.dart';
import 'package:events/src/core/providers/auth_provider.dart';
import 'package:events/src/core/utils/secure_storage_service.dart';

class FakeSecureStorageService implements SecureStorageService {
  final Map<String, String> _store = {};

  @override
  Future<void> clearAll() async => _store.clear();

  @override
  Future<void> deleteAccessToken() async => _store.remove('access_token');

  @override
  Future<void> deleteFullName() async => _store.remove('full_name');

  @override
  Future<void> deleteMustChangePassword() async => _store.remove('must_change_password');

  @override
  Future<void> deleteLastServerVerifiedAt() async => _store.remove('last_server_verified_at');

  @override
  Future<DateTime?> readLastServerVerifiedAt() async {
    final val = _store['last_server_verified_at'];
    return val != null ? DateTime.tryParse(val) : null;
  }

  @override
  Future<void> writeLastServerVerifiedAt(DateTime dt) async =>
      _store['last_server_verified_at'] = dt.toIso8601String();

  @override
  Future<void> deleteOrganizationName() async => _store.remove('organization_name');

  @override
  Future<void> deletePermissions() async => _store.remove('user_permissions');

  @override
  Future<void> deleteRefreshToken() async => _store.remove('refresh_token');

  @override
  Future<void> deleteTenantSlug() async => _store.remove('tenant_slug');

  @override
  Future<void> deleteUserId() async => _store.remove('user_id');

  @override
  Future<void> deleteUserRole() async => _store.remove('user_role');

  @override
  Future<void> deleteUsername() async => _store.remove('username');

  @override
  Future<bool> hasTenantSlug() async => _store.containsKey('tenant_slug');

  @override
  Future<String?> readAccessToken() async => _store['access_token'];

  @override
  Future<String?> readFullName() async => _store['full_name'];

  @override
  Future<bool> readMustChangePassword() async => _store['must_change_password'] == 'true';

  @override
  Future<String?> readOrganizationName() async => _store['organization_name'];

  @override
  Future<Set<String>> readPermissions() async => <String>{};

  @override
  Future<String?> readRefreshToken() async => _store['refresh_token'];

  @override
  Future<String?> readTenantSlug() async => _store['tenant_slug'];

  @override
  Future<String?> readUserId() async => _store['user_id'];

  @override
  Future<String?> readUserRole() async => _store['user_role'];

  @override
  Future<String?> readUsername() async => _store['username'];

  @override
  Future<void> writeAccessToken(String token) async => _store['access_token'] = token;

  @override
  Future<void> writeFullName(String fullName) async => _store['full_name'] = fullName;

  @override
  Future<void> writeMustChangePassword(bool mustChange) async =>
      _store['must_change_password'] = mustChange.toString();

  @override
  Future<void> writeOrganizationName(String orgName) async =>
      _store['organization_name'] = orgName;

  @override
  Future<void> writePermissions(Set<String> permissions) async {}

  @override
  Future<void> writeRefreshToken(String token) async => _store['refresh_token'] = token;

  @override
  Future<void> writeTenantSlug(String slug) async => _store['tenant_slug'] = slug;

  @override
  Future<void> writeUserId(int id) async => _store['user_id'] = id.toString();

  @override
  Future<void> writeUserRole(String role) async => _store['user_role'] = role;

  @override
  Future<void> writeUsername(String username) async => _store['username'] = username;

  @override
  Future<void> deleteDefaultRole() async => _store.remove('default_role');

  @override
  Future<String?> readDefaultRole() async => _store['default_role'];

  @override
  Future<void> writeDefaultRole(String role) async => _store['default_role'] = role;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeSecureStorageService fakeStorage;

  setUp(() {
    fakeStorage = FakeSecureStorageService();
  });

  group('AuthProvider Display Name & Workspace Resolution Tests', () {
    test('uses fullName when valid human name is provided', () {
      final auth = AuthProvider(secureStorage: fakeStorage);
      auth.setAuthenticated(
        role: 'owner',
        tenantSlug: '941a63c7-9fb0-4e03-9c03-516c606b9577',
        fullName: 'محمود أبو قمر',
        organizationName: 'شركة النور للفعاليات',
      );

      expect(auth.displayName, equals('محمود أبو قمر'));
      expect(auth.displayWorkspace, equals('شركة النور للفعاليات'));
      expect(auth.initial, equals('م'));
    });

    test('rejects raw UUID in fullName or tenantSlug and falls back safely', () {
      final auth = AuthProvider(secureStorage: fakeStorage);
      auth.setAuthenticated(
        role: 'owner',
        tenantSlug: '941a63c7-9fb0-4e03-9c03-516c606b9577',
        fullName: '941a63c7-9fb0-4e03-9c03-516c606b9577',
      );

      // Raw UUID is filtered out, falls back to role localized name
      expect(auth.displayName, equals('المنظم'));
      expect(auth.displayWorkspace, equals('مساحة العمل'));
      expect(auth.initial, equals('ا'));
    });

    test('handles staff accounts with username fallback', () {
      final auth = AuthProvider(secureStorage: fakeStorage);
      auth.setAuthenticated(
        role: 'staff',
        tenantSlug: 'test_tenant_uuid',
        fullName: '',
        username: 'ahmed_gate',
        organizationName: 'Grand Hyatt Events',
      );

      expect(auth.displayName, equals('ahmed_gate'));
      expect(auth.displayWorkspace, equals('Grand Hyatt Events'));
      expect(auth.initial, equals('A'));
    });

    test('handles staff accounts with Arabic fullName', () {
      final auth = AuthProvider(secureStorage: fakeStorage);
      auth.setAuthenticated(
        role: 'staff',
        tenantSlug: '941a63c7-9fb0-4e03-9c03-516c606b9577',
        fullName: 'سالم أحمد',
        organizationName: 'قاعة الروابي',
      );

      expect(auth.displayName, equals('سالم أحمد'));
      expect(auth.displayWorkspace, equals('قاعة الروابي'));
      expect(auth.initial, equals('س'));
    });

    test('clean uppercase Latin initial extraction', () {
      final auth = AuthProvider(secureStorage: fakeStorage);
      auth.setAuthenticated(
        role: 'owner',
        tenantSlug: 'slug_123',
        fullName: 'sarah connor',
      );

      expect(auth.initial, equals('S'));
    });
  });
}
