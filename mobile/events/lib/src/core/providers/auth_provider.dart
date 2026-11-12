import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import '../network/dio_client.dart';
import '../utils/secure_storage_service.dart';

class AuthProvider extends ChangeNotifier {
  final SecureStorageService _secureStorage;
  final Dio? _dio;

  bool _isCheckingAuth = true;
  bool _isAuthenticated = false;
  String? _role;
  String? _tenantSlug;
  String? _fullName;
  String? _username;
  String? _organizationName;
  String? _phoneNumber;
  String? _email;
  Set<String> _permissions = <String>{};
  bool _mustChangePassword = false;

  AuthProvider({
    SecureStorageService? secureStorage,
    Dio? dio,
  })  : _secureStorage = secureStorage ?? SecureStorageService(),
        _dio = dio;

  bool get isCheckingAuth => _isCheckingAuth;
  bool get isAuthenticated => _isAuthenticated;
  String? get role => _role;
  String? get tenantSlug => _tenantSlug;
  String? get fullName => _fullName;
  String? get username => _username;
  String? get organizationName => _organizationName;
  String? get phoneNumber => _phoneNumber;
  String? get email => _email;
  Set<String> get permissions => _permissions;
  bool get mustChangePassword => _mustChangePassword;

  bool get isOwner {
    final r = _role?.toLowerCase();
    return r == 'owner' || r == 'organizer';
  }
  bool get isStaff => _role?.toLowerCase() == 'staff';

  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  static bool _isUuidOrRawId(String? s) {
    if (s == null || s.trim().isEmpty) return true;
    final trimmed = s.trim().toLowerCase();
    // Standard UUID with hyphens
    if (_uuidPattern.hasMatch(trimmed)) return true;
    // UUID without hyphens (32 hex characters)
    if (RegExp(r'^[0-9a-f]{32}$').hasMatch(trimmed)) return true;
    // Slugs containing a UUID
    if (trimmed.contains(RegExp(r'[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}'))) return true;
    // Machine IDs with length >= 16 and high digit density
    if (trimmed.length >= 16 &&
        RegExp(r'^[a-z0-9_\-]+$').hasMatch(trimmed) &&
        RegExp(r'\d{4,}').hasMatch(trimmed)) {
      return true;
    }
    return false;
  }

  /// Safe human-readable display name for the logged-in user.
  /// Never displays a raw UUID or tenant machine slug.
  String get displayName {
    if (_fullName != null && _fullName!.trim().isNotEmpty && !_isUuidOrRawId(_fullName)) {
      return _fullName!.trim();
    }
    if (_username != null && _username!.trim().isNotEmpty && !_isUuidOrRawId(_username)) {
      return _username!.trim();
    }
    if (_organizationName != null && _organizationName!.trim().isNotEmpty && !_isUuidOrRawId(_organizationName)) {
      return _organizationName!.trim();
    }
    if (isOwner) return 'المنظم';
    if (isStaff) return 'الموظف';
    return 'المستخدم';
  }

  /// Context-aware localized display name.
  String getLocalizedDisplayName(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    if (_fullName != null && _fullName!.trim().isNotEmpty && !_isUuidOrRawId(_fullName)) {
      return _fullName!.trim();
    }
    if (_username != null && _username!.trim().isNotEmpty && !_isUuidOrRawId(_username)) {
      return _username!.trim();
    }
    if (_organizationName != null && _organizationName!.trim().isNotEmpty && !_isUuidOrRawId(_organizationName)) {
      return _organizationName!.trim();
    }
    if (isOwner) return isArabic ? 'المنظم' : 'Organizer';
    if (isStaff) return isArabic ? 'موظف بوابة' : 'Gate Staff';
    return isArabic ? 'المستخدم' : 'User';
  }

  /// Safe human-readable organization or workspace name.
  /// Never displays a raw UUID.
  String get displayWorkspace {
    if (_organizationName != null && _organizationName!.trim().isNotEmpty && !_isUuidOrRawId(_organizationName)) {
      return _organizationName!.trim();
    }
    if (_tenantSlug != null && _tenantSlug!.trim().isNotEmpty && !_isUuidOrRawId(_tenantSlug)) {
      return _tenantSlug!.trim();
    }
    if (_fullName != null && _fullName!.trim().isNotEmpty && !_isUuidOrRawId(_fullName)) {
      return _fullName!.trim();
    }
    return 'مساحة العمل';
  }

  /// Context-aware localized workspace name.
  String getLocalizedWorkspace(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    if (_organizationName != null && _organizationName!.trim().isNotEmpty && !_isUuidOrRawId(_organizationName)) {
      return _organizationName!.trim();
    }
    if (_tenantSlug != null && _tenantSlug!.trim().isNotEmpty && !_isUuidOrRawId(_tenantSlug)) {
      return _tenantSlug!.trim();
    }
    if (_fullName != null && _fullName!.trim().isNotEmpty && !_isUuidOrRawId(_fullName)) {
      return _fullName!.trim();
    }
    return isArabic ? 'مساحة العمل' : 'Main Workspace';
  }

  /// Context-aware localized role title.
  String getLocalizedRole(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final r = (_role ?? '').toLowerCase();
    if (r == 'owner' || r == 'organizer') {
      return isArabic ? 'المنظم' : 'OWNER';
    }
    if (r == 'staff') {
      return isArabic ? 'موظف بوابة' : 'STAFF';
    }
    if (r == 'admin') {
      return isArabic ? 'مسؤول النظام' : 'ADMIN';
    }
    return isArabic ? 'مستخدم' : 'USER';
  }

  /// Clean single-character avatar initial derived from [displayName].
  String get initial {
    final name = displayName.trim();
    if (name.isEmpty) return 'U';
    final runes = name.runes;
    if (runes.isEmpty) return 'U';
    return String.fromCharCode(runes.first).toUpperCase();
  }

  /// Context-aware avatar initial derived from [getLocalizedDisplayName].
  String getLocalizedInitial(BuildContext context) {
    final name = getLocalizedDisplayName(context).trim();
    if (name.isEmpty) return 'U';
    final runes = name.runes;
    if (runes.isEmpty) return 'U';
    return String.fromCharCode(runes.first).toUpperCase();
  }

  /// Updates user full name locally and syncs with backend /api/accounts/me/
  Future<bool> updateFullName(String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty || _isUuidOrRawId(trimmed)) return false;
    _fullName = trimmed;
    await _secureStorage.writeFullName(trimmed);
    notifyListeners();

    try {
      final dio = _dio ?? DioClient.instance?.dio;
      if (dio != null) {
        await dio.patch('accounts/me/', data: {'full_name': trimmed});
      }
      return true;
    } catch (e) {
      debugPrint('AuthProvider.updateFullName network sync warning: $e');
      return true; // Local state and secure storage already updated
    }
  }

  bool hasPermission(String permission) {
    if (isOwner) return true;
    return _permissions.contains(permission);
  }

  Future<void> checkAuthStatus() async {
    _isCheckingAuth = true;
    notifyListeners();

    try {
      final token = await _secureStorage.readAccessToken();
      if (token != null && token.isNotEmpty) {
        _isAuthenticated = true;
        _role = await _secureStorage.readUserRole();
        _tenantSlug = await _secureStorage.readTenantSlug();
        _fullName = await _secureStorage.readFullName();
        _username = await _secureStorage.readUsername();
        _organizationName = await _secureStorage.readOrganizationName();
        _permissions = await _secureStorage.readPermissions();
        _mustChangePassword = await _secureStorage.readMustChangePassword();

        // Fetch fresh profile in the background to ensure real name & tenant name are up to date
        fetchUserProfile();
      } else {
        _resetState();
      }
    } catch (e) {
      _resetState();
    } finally {
      _isCheckingAuth = false;
      notifyListeners();
    }
  }

  void setAuthenticated({
    required String role,
    required String tenantSlug,
    String? fullName,
    String? username,
    String? organizationName,
    Set<String> permissions = const <String>{},
    bool mustChangePassword = false,
  }) {
    _isAuthenticated = true;
    _role = role;
    _tenantSlug = tenantSlug;
    if (fullName != null && fullName.isNotEmpty) {
      _fullName = fullName;
      _secureStorage.writeFullName(fullName);
    }
    if (username != null && username.isNotEmpty) {
      _username = username;
      _secureStorage.writeUsername(username);
    }
    if (organizationName != null && organizationName.isNotEmpty) {
      _organizationName = organizationName;
      _secureStorage.writeOrganizationName(organizationName);
    }
    _permissions = permissions;
    _mustChangePassword = mustChangePassword;
    _secureStorage.writeMustChangePassword(mustChangePassword);
    notifyListeners();

    // Trigger profile sync in the background
    fetchUserProfile();
  }

  /// Calls `/api/accounts/me/` to refresh full name, username, organization name, role & permissions
  Future<void> fetchUserProfile() async {
    if (!_isAuthenticated) return;
    try {
      final dio = _dio ?? DioClient.instance?.dio;
      if (dio == null) return;
      final response = await dio.get('accounts/me/');
      if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
        final data = response.data as Map<String, dynamic>;
        bool changed = false;

        final newFullName = data['full_name'] as String?;
        if (newFullName != null && newFullName.isNotEmpty && newFullName != _fullName) {
          _fullName = newFullName;
          await _secureStorage.writeFullName(newFullName);
          changed = true;
        }

        final newUsername = data['username'] as String?;
        if (newUsername != null && newUsername.isNotEmpty && newUsername != _username) {
          _username = newUsername;
          await _secureStorage.writeUsername(newUsername);
          changed = true;
        }

        final newOrgName = (data['tenant_name'] ?? data['organization_name']) as String?;
        if (newOrgName != null && newOrgName.isNotEmpty && newOrgName != _organizationName) {
          _organizationName = newOrgName;
          await _secureStorage.writeOrganizationName(newOrgName);
          changed = true;
        }

        final newPhone = data['phone_number'] as String?;
        if (newPhone != null && newPhone != _phoneNumber) {
          _phoneNumber = newPhone;
          changed = true;
        }

        final newEmail = data['email'] as String?;
        if (newEmail != null && newEmail != _email) {
          _email = newEmail;
          changed = true;
        }

        if (data['permissions'] is List) {
          final newPerms = (data['permissions'] as List).map((e) => e.toString()).toSet();
          if (!setEquals(newPerms, _permissions)) {
            _permissions = newPerms;
            await _secureStorage.writePermissions(newPerms);
            changed = true;
          }
        }

        if (changed) {
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('AuthProvider.fetchUserProfile non-critical: $e');
    }
  }

  void clearMustChangePassword() {
    _mustChangePassword = false;
    _secureStorage.writeMustChangePassword(false);
    notifyListeners();
  }

  Future<void> logout() async {
    await _secureStorage.clearAll();
    _resetState();
    notifyListeners();
  }

  void _resetState() {
    _isAuthenticated = false;
    _role = null;
    _tenantSlug = null;
    _fullName = null;
    _username = null;
    _organizationName = null;
    _phoneNumber = null;
    _email = null;
    _permissions = <String>{};
    _mustChangePassword = false;
  }
}
