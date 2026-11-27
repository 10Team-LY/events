import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../../core/network/api_constants.dart';
import '../../../core/network/auth_repository.dart';
import '../../../core/utils/secure_storage_service.dart';
import '../data/dto/signup_models.dart';

enum LoginState { initial, loading, success, failure }

class LoginProvider extends ChangeNotifier {
  final AuthRepository _authRepository;
  final SecureStorageService _secureStorage;

  LoginState _state = LoginState.initial;
  String? _errorMessage;
  String? _role;
  String? _defaultRole;
  String? _tenantSlug;
  String? _fullName;
  String? _username;
  String? _organizationName;

  LoginState get state => _state;
  String? get errorMessage => _errorMessage;
  String? get role => _role;
  String? get defaultRole => _defaultRole;
  String? get tenantSlug => _tenantSlug;
  String? get fullName => _fullName;
  String? get username => _username;
  String? get organizationName => _organizationName;
  bool get isLoading => _state == LoginState.loading;

  LoginProvider({
    required AuthRepository authRepository,
    required SecureStorageService secureStorage,
  }) : _authRepository = authRepository,
       _secureStorage = secureStorage;

  Future<void> submitLogin(String username, String password) async {
    if (_state == LoginState.loading) return;

    _state = LoginState.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final request = UnifiedLoginRequest(
        username: username,
        password: password,
      );
      final response = await _authRepository.login(request);
      await _processSuccessfulLogin(response);
    } on AuthException catch (e) {
      _state = LoginState.failure;
      _errorMessage = e.message;
      notifyListeners();
    } catch (e) {
      _state = LoginState.failure;
      _errorMessage = "An unexpected error occurred.";
      notifyListeners();
    }
  }

  Future<void> signInWithGoogle() async {
    if (_state == LoginState.loading) return;

    _state = LoginState.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final googleSignIn = GoogleSignIn(
        serverClientId: ApiConstants.googleWebClientId,
        clientId: kIsWeb
            ? null
            : (defaultTargetPlatform == TargetPlatform.iOS
                ? ApiConstants.googleIosClientId
                : null),
        scopes: const ['email', 'profile', 'openid'],
      );

      // Clear any cached Google account session so the account chooser list is always presented
      try {
        await googleSignIn.signOut();
      } catch (_) {}

      final account = await googleSignIn.signIn();
      if (account == null) {
        // User cancelled the Google sign in dialog
        _state = LoginState.initial;
        notifyListeners();
        return;
      }

      final auth = await account.authentication;
      final idToken = auth.idToken;

      if (idToken == null || idToken.isEmpty) {
        _state = LoginState.failure;
        _errorMessage = "تعذر الحصول على رمز التحقق من Google.";
        notifyListeners();
        return;
      }

      final response = await _authRepository.googleLogin(idToken);
      await _processSuccessfulLogin(response);
    } on AuthException catch (e) {
      debugPrint('[GOOGLE_SIGN_IN_AUTH_EXCEPTION] ${e.message}');
      _state = LoginState.failure;
      _errorMessage = e.message;
      notifyListeners();
    } catch (e, stackTrace) {
      debugPrint('[GOOGLE_SIGN_IN_ERROR] $e\n$stackTrace');
      _state = LoginState.failure;
      _errorMessage = "حدث خطأ أثناء تسجيل الدخول عبر Google. يرجى المحاولة لاحقاً.";
      notifyListeners();
    }
  }

  Future<void> _processSuccessfulLogin(UnifiedLoginResponse response) async {
    final previousTenant = await _secureStorage.readTenantSlug();
    final isTenantChanged = previousTenant != null &&
        previousTenant.isNotEmpty &&
        response.tenantSlug.isNotEmpty &&
        previousTenant != response.tenantSlug;
    if (isTenantChanged) {
      await _secureStorage.clearAll();
    }

    await _secureStorage.writeAccessToken(response.access);
    await _secureStorage.writeRefreshToken(response.refresh);
    if (response.tenantSlug.isNotEmpty) {
      await _secureStorage.writeTenantSlug(response.tenantSlug);
    }
    if (response.role.isNotEmpty) {
      await _secureStorage.writeUserRole(response.role);
    }
    if (response.defaultRole != null && response.defaultRole!.isNotEmpty) {
      await _secureStorage.writeDefaultRole(response.defaultRole!);
    }
    if (response.fullName != null && response.fullName!.isNotEmpty) {
      await _secureStorage.writeFullName(response.fullName!);
    }
    if (response.username != null && response.username!.isNotEmpty) {
      await _secureStorage.writeUsername(response.username!);
    }
    if (response.organizationName != null && response.organizationName!.isNotEmpty) {
      await _secureStorage.writeOrganizationName(response.organizationName!);
    }
    await _secureStorage.writePermissions(response.permissions.toSet());
    await _secureStorage.writeMustChangePassword(response.mustChangePassword);

    _role = response.role;
    _defaultRole = response.defaultRole;
    _tenantSlug = response.tenantSlug;
    _fullName = response.fullName;
    _username = response.username;
    _organizationName = response.organizationName;
    _state = LoginState.success;
    notifyListeners();
  }
}

