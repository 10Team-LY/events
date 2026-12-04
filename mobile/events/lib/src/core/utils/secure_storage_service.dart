import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  static const String _storageKeyAccessToken = 'access_token';
  static const String _storageKeyRefreshToken = 'refresh_token';
  static const String _storageKeyTenantSlug = 'tenant_slug';
  static const String _storageKeyUserId = 'user_id';
  static const String _storageKeyUsername = 'username';
  static const String _storageKeyFullName = 'full_name';
  static const String _storageKeyOrganizationName = 'organization_name';
  static const String _storageKeyUserRole = 'user_role';
  static const String _storageKeyDefaultRole = 'default_role';
  static const String _storageKeyPermissions = 'user_permissions';
  static const String _storageKeyMustChangePassword = 'must_change_password';
  static const String _storageKeyLastServerVerifiedAt = 'last_server_verified_at';
  static const String _storageKeyHasUsablePassword = 'has_usable_password';
  static const String _storageKeyDeletionGraceDays = 'deletion_grace_days';

  final FlutterSecureStorage _storage;

  const SecureStorageService._(this._storage);

  factory SecureStorageService({FlutterSecureStorage? storage}) {
    return SecureStorageService._(
      storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(),
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock,
            ),
          ),
    );
  }

  Future<String?> readTenantSlug() =>
      _storage.read(key: _storageKeyTenantSlug);

  Future<void> writeTenantSlug(String slug) => _storage.write(
        key: _storageKeyTenantSlug,
        value: slug,
      );

  Future<void> deleteTenantSlug() =>
      _storage.delete(key: _storageKeyTenantSlug);

  Future<String?> readAccessToken() =>
      _storage.read(key: _storageKeyAccessToken);

  Future<void> writeAccessToken(String token) => _storage.write(
        key: _storageKeyAccessToken,
        value: token,
      );

  Future<void> deleteAccessToken() =>
      _storage.delete(key: _storageKeyAccessToken);

  Future<String?> readRefreshToken() =>
      _storage.read(key: _storageKeyRefreshToken);

  Future<void> writeRefreshToken(String token) => _storage.write(
        key: _storageKeyRefreshToken,
        value: token,
      );

  Future<void> deleteRefreshToken() =>
      _storage.delete(key: _storageKeyRefreshToken);

  Future<String?> readUserId() =>
      _storage.read(key: _storageKeyUserId);

  Future<void> writeUserId(int id) => _storage.write(
        key: _storageKeyUserId,
        value: id.toString(),
      );

  Future<void> deleteUserId() =>
      _storage.delete(key: _storageKeyUserId);

  Future<String?> readUsername() =>
      _storage.read(key: _storageKeyUsername);

  Future<void> writeUsername(String username) => _storage.write(
        key: _storageKeyUsername,
        value: username,
      );

  Future<void> deleteUsername() =>
      _storage.delete(key: _storageKeyUsername);

  Future<String?> readFullName() =>
      _storage.read(key: _storageKeyFullName);

  Future<void> writeFullName(String fullName) => _storage.write(
        key: _storageKeyFullName,
        value: fullName,
      );

  Future<void> deleteFullName() =>
      _storage.delete(key: _storageKeyFullName);

  Future<String?> readOrganizationName() =>
      _storage.read(key: _storageKeyOrganizationName);

  Future<void> writeOrganizationName(String orgName) => _storage.write(
        key: _storageKeyOrganizationName,
        value: orgName,
      );

  Future<void> deleteOrganizationName() =>
      _storage.delete(key: _storageKeyOrganizationName);

  Future<String?> readUserRole() =>
      _storage.read(key: _storageKeyUserRole);

  Future<void> writeUserRole(String role) => _storage.write(
        key: _storageKeyUserRole,
        value: role,
      );

  Future<void> deleteUserRole() =>
      _storage.delete(key: _storageKeyUserRole);

  Future<String?> readDefaultRole() =>
      _storage.read(key: _storageKeyDefaultRole);

  Future<void> writeDefaultRole(String role) => _storage.write(
        key: _storageKeyDefaultRole,
        value: role,
      );

  Future<void> deleteDefaultRole() =>
      _storage.delete(key: _storageKeyDefaultRole);

  Future<Set<String>> readPermissions() async {
    final raw = await _storage.read(key: _storageKeyPermissions);
    if (raw == null || raw.isEmpty) return <String>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toSet();
      }
    } catch (_) {}
    return <String>{};
  }

  Future<void> writePermissions(Set<String> permissions) => _storage.write(
        key: _storageKeyPermissions,
        value: jsonEncode(permissions.toList()),
      );

  Future<void> deletePermissions() =>
      _storage.delete(key: _storageKeyPermissions);

  Future<bool> readMustChangePassword() async {
    final val = await _storage.read(key: _storageKeyMustChangePassword);
    return val == 'true';
  }

  Future<void> writeMustChangePassword(bool mustChange) => _storage.write(
        key: _storageKeyMustChangePassword,
        value: mustChange.toString(),
      );

  Future<void> deleteMustChangePassword() =>
      _storage.delete(key: _storageKeyMustChangePassword);

  Future<DateTime?> readLastServerVerifiedAt() async {
    final val = await _storage.read(key: _storageKeyLastServerVerifiedAt);
    if (val == null || val.isEmpty) return null;
    try {
      return DateTime.parse(val);
    } catch (_) {
      return null;
    }
  }

  Future<void> writeLastServerVerifiedAt(DateTime dt) => _storage.write(
        key: _storageKeyLastServerVerifiedAt,
        value: dt.toIso8601String(),
      );

  Future<void> deleteLastServerVerifiedAt() =>
      _storage.delete(key: _storageKeyLastServerVerifiedAt);

  Future<bool?> readHasUsablePassword() async {
    final val = await _storage.read(key: _storageKeyHasUsablePassword);
    if (val == null || val.isEmpty) return null;
    return val == 'true';
  }

  Future<void> writeHasUsablePassword(bool value) => _storage.write(
        key: _storageKeyHasUsablePassword,
        value: value.toString(),
      );

  Future<int?> readDeletionGraceDays() async {
    final val = await _storage.read(key: _storageKeyDeletionGraceDays);
    if (val == null || val.isEmpty) return null;
    return int.tryParse(val);
  }

  Future<void> writeDeletionGraceDays(int days) => _storage.write(
        key: _storageKeyDeletionGraceDays,
        value: days.toString(),
      );

  Future<void> clearAll() async {
    await _storage.deleteAll();
  }

  Future<bool> hasTenantSlug() async {
    final slug = await readTenantSlug();
    return slug != null && slug.trim().isNotEmpty;
  }
}
