import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import '../network/dio_client.dart';
import '../notifications/notification_service.dart';
import '../utils/secure_storage_service.dart';

enum AuthStatus {
  unauthenticated,
  authenticated,
  authenticatedOffline,
}

class AuthProvider extends ChangeNotifier {
  final SecureStorageService _secureStorage;
  final Dio? _dio;

  bool _isCheckingAuth = true;
  AuthStatus _status = AuthStatus.unauthenticated;
  bool _isGracePeriodExpired = false;
  DateTime? _lastServerVerifiedAt;
  int? _customGraceDays;

  String? _role;
  String? _defaultRole;
  String? _tenantSlug;
  String? _fullName;
  String? _username;
  String? _organizationName;
  String? _phoneNumber;
  String? _email;
  Set<String> _permissions = <String>{};
  bool _mustChangePassword = false;
  bool _hasUsablePassword = true;
  int _deletionGraceDays = 7;
  bool _isLoggingOut = false;
  bool _skipRemoteLogoutCleanup = false;

  AuthProvider({
    SecureStorageService? secureStorage,
    Dio? dio,
  })  : _secureStorage = secureStorage ?? SecureStorageService(),
        _dio = dio;

  bool get isCheckingAuth => _isCheckingAuth;
  AuthStatus get authStatus => _status;
  bool get isAuthenticated =>
      _status == AuthStatus.authenticated || _status == AuthStatus.authenticatedOffline;
  bool get isOfflineSession => _status == AuthStatus.authenticatedOffline;
  bool get isGracePeriodExpired => _isGracePeriodExpired;
  DateTime? get lastServerVerifiedAt => _lastServerVerifiedAt;

  int get offlineGraceDays => _customGraceDays ?? (isStaff ? 7 : 14);
  void setOfflineGraceDays(int days) {
    _customGraceDays = days;
  }

  String? get role => _role;
  String? get defaultRole => _defaultRole;
  String? get tenantSlug => _tenantSlug;
  String? get fullName => _fullName;
  String? get username => _username;
  String? get organizationName => _organizationName;
  String? get phoneNumber => _phoneNumber;
  String? get email => _email;
  Set<String> get permissions => _permissions;
  bool get mustChangePassword => _mustChangePassword;
  bool get hasUsablePassword => _hasUsablePassword;
  int get deletionGraceDays => _deletionGraceDays;
  bool get skipRemoteLogoutCleanup => _skipRemoteLogoutCleanup;

  bool get isOwner {
    final r = _role?.toLowerCase();
    return r == 'owner' || r == 'organizer';
  }
  bool get isStaff => _role?.toLowerCase() == 'staff';
  bool get isSupervisor => isStaff && _defaultRole?.toLowerCase() == 'supervisor';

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
      final def = (_defaultRole ?? '').toLowerCase();
      if (def == 'supervisor') {
        return isArabic ? 'مشرف ميداني' : 'SUPERVISOR';
      }
      if (def == 'reception') {
        return isArabic ? 'استقبال' : 'RECEPTION';
      }
      if (def == 'usher') {
        return isArabic ? 'مرشد' : 'USHER';
      }
      if (def == 'gate_scanner') {
        return isArabic ? 'ماسح البوابة' : 'GATE SCANNER';
      }
      return isArabic ? 'موظف' : 'STAFF';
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

  /// Marks session as actively verified by backend on 2xx authenticated response
  void markServerVerified() {
    final wasOffline = _status == AuthStatus.authenticatedOffline;
    _status = AuthStatus.authenticated;
    _lastServerVerifiedAt = DateTime.now();
    _secureStorage.writeLastServerVerifiedAt(_lastServerVerifiedAt!);
    if (wasOffline) {
      notifyListeners();
    }
  }

  Future<void> checkAuthStatus() async {
    _isCheckingAuth = true;
    _isGracePeriodExpired = false;
    notifyListeners();

    try {
      final token = await _secureStorage.readAccessToken();
      final refreshToken = await _secureStorage.readRefreshToken();

      // If no token stored, user is not logged in
      if ((token == null || token.isEmpty) && (refreshToken == null || refreshToken.isEmpty)) {
        _resetState();
        return;
      }

      // Restore user details from local secure storage
      _role = await _secureStorage.readUserRole();
      _defaultRole = await _secureStorage.readDefaultRole();
      _tenantSlug = await _secureStorage.readTenantSlug();
      _fullName = await _secureStorage.readFullName();
      _username = await _secureStorage.readUsername();
      _organizationName = await _secureStorage.readOrganizationName();
      _permissions = await _secureStorage.readPermissions();
      _mustChangePassword = await _secureStorage.readMustChangePassword();
      _hasUsablePassword = (await _secureStorage.readHasUsablePassword()) ?? true;
      _deletionGraceDays = (await _secureStorage.readDeletionGraceDays()) ?? 7;
      _lastServerVerifiedAt = await _secureStorage.readLastServerVerifiedAt();

      // Enforce offline grace period
      if (_lastServerVerifiedAt != null) {
        final days = DateTime.now().difference(_lastServerVerifiedAt!).inDays;
        if (days > offlineGraceDays) {
          _isGracePeriodExpired = true;
          _status = AuthStatus.unauthenticated;
          return;
        }
      }

      // Restored offline-first session without waiting for network!
      _status = AuthStatus.authenticatedOffline;

      // Register device token with backend
      unawaited(NotificationService.instance.registerDeviceToken());

      // Lazy background check without delaying first frame or route navigation
      fetchUserProfile();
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
    String? defaultRole,
    String? fullName,
    String? username,
    String? organizationName,
    Set<String> permissions = const <String>{},
    bool mustChangePassword = false,
    bool hasUsablePassword = true,
    int deletionGraceDays = 7,
  }) {
    _status = AuthStatus.authenticated;
    _isGracePeriodExpired = false;
    _lastServerVerifiedAt = DateTime.now();
    _secureStorage.writeLastServerVerifiedAt(_lastServerVerifiedAt!);

    _role = role;
    _defaultRole = defaultRole;
    if (defaultRole != null && defaultRole.isNotEmpty) {
      _secureStorage.writeDefaultRole(defaultRole);
    }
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
    _hasUsablePassword = hasUsablePassword;
    _deletionGraceDays = deletionGraceDays;
    _secureStorage.writeMustChangePassword(mustChangePassword);
    _secureStorage.writeHasUsablePassword(hasUsablePassword);
    _secureStorage.writeDeletionGraceDays(deletionGraceDays);
    notifyListeners();

    // Trigger device registration with backend
    unawaited(NotificationService.instance.registerDeviceToken());

    // Trigger profile sync in the background
    fetchUserProfile();
  }

  /// Calls `/api/accounts/me/` with a short timeout to refresh profile in background
  Future<void> fetchUserProfile() async {
    if (!isAuthenticated) return;
    try {
      final dio = _dio ?? DioClient.instance?.dio;
      if (dio == null) return;
      final response = await dio.get(
        'accounts/me/',
        options: Options(
          sendTimeout: const Duration(milliseconds: 3000),
          receiveTimeout: const Duration(milliseconds: 3000),
        ),
      );
      if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
        final data = response.data as Map<String, dynamic>;
        bool changed = false;

        _status = AuthStatus.authenticated;
        _lastServerVerifiedAt = DateTime.now();
        await _secureStorage.writeLastServerVerifiedAt(_lastServerVerifiedAt!);

        final newFullName = data['full_name'] as String?;
        if (newFullName != null && newFullName.isNotEmpty && newFullName != _fullName) {
          _fullName = newFullName;
          await _secureStorage.writeFullName(newFullName);
          changed = true;
        }

        final newDefaultRole = data['default_role'] as String?;
        if (newDefaultRole != null && newDefaultRole != _defaultRole) {
          _defaultRole = newDefaultRole;
          await _secureStorage.writeDefaultRole(newDefaultRole);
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

        if (data['has_usable_password'] is bool) {
          final hasPwd = data['has_usable_password'] as bool;
          if (hasPwd != _hasUsablePassword) {
            _hasUsablePassword = hasPwd;
            await _secureStorage.writeHasUsablePassword(hasPwd);
            changed = true;
          }
        }

        if (data['deletion_grace_days'] is num) {
          final grace = (data['deletion_grace_days'] as num).toInt();
          if (grace != _deletionGraceDays) {
            _deletionGraceDays = grace;
            await _secureStorage.writeDeletionGraceDays(grace);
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

  final List<Future<void> Function()> _logoutHooks = [];

  /// Register an asynchronous cleanup callback (e.g., database wipe, memory reset)
  /// executed immediately whenever logout is triggered.
  void registerLogoutHook(Future<void> Function() hook) {
    _logoutHooks.add(hook);
  }

  Future<void> logout({
    Future<void> Function()? onBeforeReset,
    bool skipRemoteCleanup = false,
  }) async {
    if (_isLoggingOut) return;
    _isLoggingOut = true;
    _skipRemoteLogoutCleanup = skipRemoteCleanup;
    try {
      if (onBeforeReset != null) {
        try {
          await onBeforeReset();
        } catch (e) {
          debugPrint('AuthProvider.logout onBeforeReset error: $e');
        }
      }
      for (final hook in _logoutHooks) {
        try {
          await hook();
        } catch (e) {
          debugPrint('AuthProvider.logout hook error: $e');
        }
      }
      await _secureStorage.clearAll();
      _resetState();
      notifyListeners();
    } finally {
      _skipRemoteLogoutCleanup = false;
      _isLoggingOut = false;
    }
  }

  void _resetState() {
    _status = AuthStatus.unauthenticated;
    _role = null;
    _defaultRole = null;
    _tenantSlug = null;
    _fullName = null;
    _username = null;
    _organizationName = null;
    _phoneNumber = null;
    _email = null;
    _permissions = <String>{};
    _mustChangePassword = false;
    _hasUsablePassword = true;
    _deletionGraceDays = 7;
    _lastServerVerifiedAt = null;
  }
}
