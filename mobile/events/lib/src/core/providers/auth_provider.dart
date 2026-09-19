import 'package:flutter/foundation.dart';
import '../utils/secure_storage_service.dart';

class AuthProvider extends ChangeNotifier {
  final SecureStorageService _secureStorage;

  bool _isCheckingAuth = true;
  bool _isAuthenticated = false;
  String? _role;
  String? _tenantSlug;

  AuthProvider({SecureStorageService? secureStorage})
      : _secureStorage = secureStorage ?? SecureStorageService();

  bool get isCheckingAuth => _isCheckingAuth;
  bool get isAuthenticated => _isAuthenticated;
  String? get role => _role;
  String? get tenantSlug => _tenantSlug;

  Future<void> checkAuthStatus() async {
    _isCheckingAuth = true;
    notifyListeners();

    try {
      final token = await _secureStorage.readAccessToken();
      if (token != null && token.isNotEmpty) {
        _isAuthenticated = true;
        _role = await _secureStorage.readUserRole();
        _tenantSlug = await _secureStorage.readTenantSlug();
      } else {
        _isAuthenticated = false;
        _role = null;
        _tenantSlug = null;
      }
    } catch (e) {
      _isAuthenticated = false;
      _role = null;
      _tenantSlug = null;
    } finally {
      _isCheckingAuth = false;
      notifyListeners();
    }
  }

  void setAuthenticated({required String role, required String tenantSlug}) {
    _isAuthenticated = true;
    _role = role;
    _tenantSlug = tenantSlug;
    notifyListeners();
  }

  Future<void> logout() async {
    await _secureStorage.clearAll();
    _isAuthenticated = false;
    _role = null;
    _tenantSlug = null;
    notifyListeners();
  }
}
