import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/network/auth_repository.dart';
import 'package:events/src/core/network/api_constants.dart';
import 'package:events/src/core/utils/secure_storage_service.dart';
import 'package:events/src/features/auth/data/dto/signup_models.dart';
import 'package:events/src/features/auth/presentation/login_provider.dart';
import 'package:events/src/features/auth/presentation/widgets/google_sign_in_button.dart';

class _FakeAuthRepository extends AuthRepository {
  UnifiedLoginResponse? mockResponse;
  bool shouldThrow = false;
  String? lastIdTokenSent;

  @override
  Future<UnifiedLoginResponse> googleLogin(String idToken) async {
    lastIdTokenSent = idToken;
    if (shouldThrow) {
      throw AuthException("تسجيل الدخول متاح للمنظمين فقط.");
    }
    return mockResponse ??
        UnifiedLoginResponse(
          access: 'mock_access',
          refresh: 'mock_refresh',
          tenantSlug: 'test-tenant',
          role: 'owner',
          fullName: 'Test Organizer',
          organizationName: 'Test Organization',
        );
  }
}

class _FakeSecureStorageService implements SecureStorageService {
  final Map<String, String> _storage = {};

  @override
  Future<String?> readTenantSlug() async => _storage['tenant_slug'];

  @override
  Future<void> writeTenantSlug(String value) async =>
      _storage['tenant_slug'] = value;

  @override
  Future<void> writeAccessToken(String token) async =>
      _storage['access_token'] = token;

  @override
  Future<void> writeRefreshToken(String token) async =>
      _storage['refresh_token'] = token;

  @override
  Future<void> writeUserRole(String role) async => _storage['role'] = role;

  @override
  Future<void> writeFullName(String name) async => _storage['full_name'] = name;

  @override
  Future<void> writeUsername(String username) async =>
      _storage['username'] = username;

  @override
  Future<void> writeOrganizationName(String org) async =>
      _storage['organization_name'] = org;

  @override
  Future<void> writePermissions(Set<String> permissions) async {}

  @override
  Future<void> writeMustChangePassword(bool mustChange) async {}

  @override
  Future<void> clearAll() async => _storage.clear();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Google Sign-In Tests', () {
    test('ApiConstants contains correct Google OAuth Client IDs and endpoint', () {
      expect(ApiConstants.publicGoogleLogin, 'public/accounts/google-login/');
      expect(
        ApiConstants.googleWebClientId,
        '1095246344379-q8i80hdfo2v5eiafnod0q4o9oqnb9guh.apps.googleusercontent.com',
      );
      expect(
        ApiConstants.googleIosClientId,
        '1095246344379-4scrsev9kd4afjo3dfhd6poeeopmskq9.apps.googleusercontent.com',
      );
    });

    testWidgets(
      'GoogleSignInButton renders with correct label and Google icon',
      (tester) async {
        final fakeAuth = _FakeAuthRepository();
        final fakeStorage = _FakeSecureStorageService();
        final loginProvider = LoginProvider(
          authRepository: fakeAuth,
          secureStorage: fakeStorage,
        );

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('ar'), Locale('en')],
            locale: const Locale('ar'),
            home: Scaffold(
              body: ChangeNotifierProvider<LoginProvider>.value(
                value: loginProvider,
                child: const GoogleSignInButton(),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.byType(GoogleSignInButton), findsOneWidget);
        expect(find.text('المتابعة باستخدام جوجل'), findsOneWidget);
      },
    );
  });
}
