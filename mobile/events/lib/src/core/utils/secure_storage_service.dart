import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  static const String _storageKeyAccessToken = 'access_token';
  static const String _storageKeyRefreshToken = 'refresh_token';
  static const String _storageKeyTenantSlug = 'tenant_slug';
  static const String _storageKeyUserId = 'user_id';
  static const String _storageKeyUsername = 'username';
  static const String _storageKeyUserRole = 'user_role';

  final FlutterSecureStorage _storage;

  const SecureStorageService._(this._storage);

  factory SecureStorageService({FlutterSecureStorage? storage}) {
    return SecureStorageService._(
      storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(
              encryptedSharedPreferences: true,
            ),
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

  Future<String?> readUserRole() =>
      _storage.read(key: _storageKeyUserRole);

  Future<void> writeUserRole(String role) => _storage.write(
        key: _storageKeyUserRole,
        value: role,
      );

  Future<void> deleteUserRole() =>
      _storage.delete(key: _storageKeyUserRole);

  Future<void> clearAll() async {
    await _storage.deleteAll();
  }

  Future<bool> hasTenantSlug() async {
    final slug = await readTenantSlug();
    return slug != null && slug.trim().isNotEmpty;
  }
}
