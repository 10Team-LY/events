import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/database/app_database.dart';
import 'package:events/src/core/network/auth_repository.dart';
import 'package:events/src/core/network/connectivity/connectivity_monitor.dart';
import 'package:events/src/core/providers/auth_provider.dart';
import 'package:events/src/core/providers/locale_provider.dart';
import 'package:events/src/core/widgets/app_button.dart';
import 'package:events/src/features/auth/presentation/login_provider.dart';
import 'package:events/src/features/auth/presentation/login_screen.dart';
import 'package:events/src/features/auth/presentation/screens/account_deletion_pending_screen.dart';
import 'package:events/src/features/profile/presentation/screens/delete_account_screen.dart';
import 'package:events/src/features/profile/presentation/screens/profile_screen.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _FakeAuthProvider extends ChangeNotifier implements AuthProvider {
  bool ownerRole;
  bool hasUsablePwd;
  int graceDays;
  bool authenticated = true;
  bool logoutCalled = false;
  bool lastSkipRemoteCleanup = false;
  bool setAuthCalled = false;

  _FakeAuthProvider({
    this.ownerRole = true,
    this.hasUsablePwd = true,
    this.graceDays = 7,
  });

  @override
  bool get isCheckingAuth => false;

  @override
  bool get isAuthenticated => authenticated;

  @override
  bool get isOwner => ownerRole;

  @override
  bool get isStaff => !ownerRole;

  @override
  bool get isSupervisor => false;

  @override
  String? get role => ownerRole ? 'owner' : 'staff';

  @override
  String? get defaultRole => null;

  @override
  String? get fullName => ownerRole ? 'Owner User' : 'Gate Staff';

  @override
  String? get username => ownerRole ? 'owner@example.com' : 'staff@example.com';

  @override
  String? get organizationName => 'Test Workspace';

  @override
  String? get email => ownerRole ? 'owner@example.com' : 'staff@example.com';

  @override
  String? get phoneNumber => '+966500000001';

  @override
  String? get tenantSlug => 'tenant_1';

  @override
  bool get isOfflineSession => false;

  @override
  bool get isGracePeriodExpired => false;

  @override
  bool get mustChangePassword => false;

  @override
  bool get hasUsablePassword => hasUsablePwd;

  @override
  int get deletionGraceDays => graceDays;

  @override
  String getLocalizedDisplayName(BuildContext context) => fullName!;

  @override
  String getLocalizedRole(BuildContext context) =>
      ownerRole ? 'Organizer' : 'Gate Staff';

  @override
  String getLocalizedWorkspace(BuildContext context) => 'Test Workspace';

  @override
  String getLocalizedInitial(BuildContext context) => 'O';

  @override
  bool hasPermission(String p) => ownerRole;

  @override
  Future<void> fetchUserProfile() async {}

  @override
  Future<void> logout({
    Future<void> Function()? onBeforeReset,
    bool skipRemoteCleanup = false,
  }) async {
    logoutCalled = true;
    lastSkipRemoteCleanup = skipRemoteCleanup;
    authenticated = false;
    notifyListeners();
  }

  @override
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
    setAuthCalled = true;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeConnectivityMonitor extends ConnectivityMonitor {
  final bool _online;

  _FakeConnectivityMonitor(this._online)
      : super(autoStart: false, registerLifecycle: false);

  @override
  bool get isOnline => _online;

  @override
  bool get isOffline => !_online;
}

class _FakeAuthRepository implements AuthRepository {
  int deleteCalls = 0;
  String? lastConfirmText;
  String? lastIdempotencyKey;
  AuthException? errorToThrow;

  @override
  Future<DeleteAccountResult> deleteAccount({
    required Dio dio,
    required String confirmText,
    required String idempotencyKey,
  }) async {
    deleteCalls++;
    lastConfirmText = confirmText;
    lastIdempotencyKey = idempotencyKey;
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return DeleteAccountResult(
      scheduledFor: DateTime.utc(2026, 12, 10),
      graceDays: 7,
      completed: false,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeLoginProvider extends ChangeNotifier implements LoginProvider {
  bool cancelCalled = false;
  bool shouldSucceed = true;
  final DateTime? _scheduled;
  String? _err;
  bool _loading = false;

  _FakeLoginProvider({DateTime? scheduled}) : _scheduled = scheduled;

  @override
  bool get isLoading => _loading;

  @override
  String? get errorMessage => _err;

  @override
  DateTime? get deletionScheduledFor => _scheduled;

  @override
  String? get role => 'owner';

  @override
  String? get tenantSlug => 'tenant_1';

  @override
  String? get defaultRole => null;

  @override
  String? get fullName => 'Owner User';

  @override
  String? get username => 'owner@example.com';

  @override
  String? get organizationName => 'Test Workspace';

  @override
  bool get hasUsablePassword => true;

  @override
  int get deletionGraceDays => 7;

  @override
  LoginState get state => LoginState.failure;

  @override
  String? get errorCode => 'account_deletion_pending';

  @override
  Future<void> submitLogin(String username, String password) async {
    notifyListeners();
  }

  @override
  Future<bool> cancelPendingDeletionWithPassword({
    required String identifier,
    required String password,
  }) async {
    cancelCalled = true;
    _loading = false;
    notifyListeners();
    return shouldSucceed;
  }

  @override
  Future<bool> cancelPendingDeletionWithGoogle() async {
    cancelCalled = true;
    return shouldSucceed;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<AppDatabase> _createSeededDb() async {
  final db = AppDatabase(NativeDatabase.memory());
  await db.into(db.venuesTable).insert(
        VenuesTableCompanion.insert(
          id: const drift.Value(1),
          name: 'Grand Hall',
        ),
      );
  await db.into(db.eventsTable).insert(
        EventsTableCompanion.insert(
          id: const drift.Value(1),
          title: 'Event One',
          date: DateTime.utc(2026, 12, 20),
          status: const drift.Value('upcoming'),
        ),
      );
  await db.into(db.eventsTable).insert(
        EventsTableCompanion.insert(
          id: const drift.Value(2),
          title: 'Event Two',
          date: DateTime.utc(2026, 12, 22),
          status: const drift.Value('upcoming'),
        ),
      );
  await db.into(db.directoryGuestsTable).insert(
        DirectoryGuestsTableCompanion.insert(
          id: const drift.Value(1),
          name: 'Guest One',
        ),
      );
  await db.into(db.eventGuestsTable).insert(
        EventGuestsTableCompanion.insert(
          id: const drift.Value(1),
          eventId: 1,
          name: 'Invited A',
          snapshotName: 'Invited A',
          qrToken: 'qr-1',
        ),
      );
  await db.into(db.eventGuestsTable).insert(
        EventGuestsTableCompanion.insert(
          id: const drift.Value(2),
          eventId: 2,
          name: 'Invited B',
          snapshotName: 'Invited B',
          qrToken: 'qr-2',
        ),
      );
  await db.into(db.staffTable).insert(
        StaffTableCompanion.insert(
          id: const drift.Value(1),
          fullName: 'Gate Staff',
        ),
      );
  await db.into(db.checkInLogsTable).insert(
        CheckInLogsTableCompanion.insert(
          id: const drift.Value(1),
          timestamp: DateTime.utc(2026, 12, 2),
        ),
      );
  return db;
}

Widget _wrap({
  required Widget child,
  required AuthProvider authProvider,
  ConnectivityMonitor? connectivity,
  Locale locale = const Locale('en'),
  double textScale = 1.0,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      ChangeNotifierProvider<ConnectivityMonitor>.value(
        value: connectivity ?? _FakeConnectivityMonitor(true),
      ),
    ],
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (ctx, c) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: c!,
      ),
      home: child,
    ),
  );
}

void main() {
  group('Account deletion UI & flows', () {
    testWidgets('ProfileScreen shows Danger zone for Owner and hides it for Staff', (
      tester,
    ) async {
      final ownerAuth = _FakeAuthProvider(ownerRole: true, graceDays: 7);
      await tester.pumpWidget(
        _wrap(authProvider: ownerAuth, child: const ProfileScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Danger zone'), findsOneWidget);
      expect(find.text('Delete my account'), findsOneWidget);

      final staffAuth = _FakeAuthProvider(ownerRole: false);
      await tester.pumpWidget(
        _wrap(authProvider: staffAuth, child: const ProfileScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Danger zone'), findsNothing);
      expect(find.text('Delete my account'), findsNothing);
    });

    testWidgets(
      'DeleteAccountScreen renders real Drift counts and Arabic plurals at 320px/200%',
      (tester,
    ) async {
      final db = await _createSeededDb();
      addTearDown(db.close);

      await tester.binding.setSurfaceSize(const Size(320, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final ownerAuth = _FakeAuthProvider(ownerRole: true, graceDays: 7);
      await tester.pumpWidget(
        _wrap(
          authProvider: ownerAuth,
          locale: const Locale('en'),
          textScale: 2.0,
          child: DeleteAccountScreen(
            database: db,
            authRepository: _FakeAuthRepository(),
            dio: Dio(),
            graceDaysOverride: 7,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('2 events'), findsOneWidget);
      expect(find.text('1 saved guest'), findsOneWidget);
      expect(find.text('2 event invitations'), findsOneWidget);
      expect(find.text('1 venue'), findsOneWidget);
      expect(find.text('1 staff account'), findsOneWidget);
      expect(find.text('1 check-in log'), findsOneWidget);

      // Arabic locale with dual plurals and no overflow
      await tester.pumpWidget(
        _wrap(
          authProvider: ownerAuth,
          locale: const Locale('ar'),
          textScale: 2.0,
          child: DeleteAccountScreen(
            database: db,
            authRepository: _FakeAuthRepository(),
            dio: Dio(),
            graceDaysOverride: 7,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('فعاليتان'), findsOneWidget);
      expect(find.text('ضيف واحد محفوظ'), findsOneWidget);
      expect(find.text('دعوتان'), findsOneWidget);
    });

    testWidgets(
      'DeleteAccountScreen blocks when offline and submits with Idempotency-Key + logout when online',
      (tester,
    ) async {
      final db = await _createSeededDb();
      addTearDown(db.close);

      await tester.binding.setSurfaceSize(const Size(412, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final auth = _FakeAuthProvider(ownerRole: true);
      final repo = _FakeAuthRepository();

      // Offline attempt first
      await tester.pumpWidget(
        _wrap(
          authProvider: auth,
          connectivity: _FakeConnectivityMonitor(false),
          child: DeleteAccountScreen(
            database: db,
            authRepository: repo,
            dio: Dio(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Ensure no password or Google/Apple verification controls are rendered
      expect(find.text('Verify with Google'), findsNothing);
      expect(find.text('Current password'), findsNothing);
      expect(find.byType(FormBuilderTextField), findsOneWidget);

      final submitBtnFinder = find.widgetWithText(AppButton, 'Delete my account');
      expect(tester.widget<AppButton>(submitBtnFinder).onPressed, isNull);

      await tester.enterText(find.byType(FormBuilderTextField), 'DELETE');
      final checkboxFinder = find.byType(CheckboxListTile);
      await tester.ensureVisible(checkboxFinder);
      await tester.tap(checkboxFinder);
      await tester.pumpAndSettle();

      expect(tester.widget<AppButton>(submitBtnFinder).onPressed, isNotNull);

      await tester.ensureVisible(submitBtnFinder);
      await tester.tap(submitBtnFinder);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      // Blocked offline: no confirmation dialog, 0 repo calls
      expect(repo.deleteCalls, 0);
      expect(find.text('Confirm workspace deletion'), findsNothing);

      // Online attempt
      await tester.pumpWidget(
        _wrap(
          authProvider: auth,
          connectivity: _FakeConnectivityMonitor(true),
          child: DeleteAccountScreen(
            database: db,
            authRepository: repo,
            dio: Dio(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(submitBtnFinder);
      await tester.tap(submitBtnFinder);
      await tester.pumpAndSettle();

      // Confirmation dialog opens
      expect(find.text('Confirm workspace deletion'), findsOneWidget);
      await tester.tap(find.text('Delete my account').last);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(repo.deleteCalls, 1);
      expect(repo.lastConfirmText, 'DELETE');
      expect(repo.lastIdempotencyKey, isNotNull);
      expect(auth.logoutCalled, isTrue);
    });

    testWidgets(
      'DeleteAccountScreen shows inline error on 409 live_event_in_progress',
      (tester,
    ) async {
      final db = await _createSeededDb();
      addTearDown(db.close);

      await tester.binding.setSurfaceSize(const Size(412, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final auth = _FakeAuthProvider(ownerRole: true, hasUsablePwd: false);
      final repo = _FakeAuthRepository()
        ..errorToThrow = AuthException(
          'Live event running',
          code: 'live_event_in_progress',
        );

      await tester.pumpWidget(
        _wrap(
          authProvider: auth,
          child: DeleteAccountScreen(
            database: db,
            authRepository: repo,
            dio: Dio(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(FormBuilderTextField), 'DELETE');
      await tester.ensureVisible(find.byType(CheckboxListTile));
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();

      final submitBtn = find.widgetWithText(AppButton, 'Delete my account');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete my account').last);
      await tester.pumpAndSettle();

      expect(repo.deleteCalls, 1);
      expect(
        find.text(
          'A live event is currently in progress. End the live event before deleting your account.',
        ),
        findsOneWidget,
      );
      expect(auth.logoutCalled, isFalse);
    });

    testWidgets(
      'AccountDeletionPendingScreen renders scheduled date and triggers cancel & login',
      (tester,
    ) async {
      final auth = _FakeAuthProvider(ownerRole: true);
      final loginProv = _FakeLoginProvider(
        scheduled: DateTime.utc(2026, 12, 10, 12),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<LoginProvider>.value(value: loginProv),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: AccountDeletionPendingScreen(
              initialIdentifier: 'owner@example.com',
              scheduledFor: DateTime.utc(2026, 12, 10, 12),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Your workspace is scheduled for deletion'),
        findsOneWidget,
      );
      await tester.enterText(find.byType(FormBuilderTextField).last, 'Password123!');
      final btn = find.widgetWithText(
        AppButton,
        'Cancel deletion & restore workspace',
      );
      await tester.ensureVisible(btn);
      await tester.tap(btn);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(loginProv.cancelCalled, isTrue);
      expect(auth.setAuthCalled, isTrue);
    });

    testWidgets(
      'Confirming deletion logs out and moves directly to login route closing profile stack',
      (tester,
    ) async {
      final db = await _createSeededDb();
      addTearDown(db.close);

      await tester.binding.setSurfaceSize(const Size(412, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final auth = _FakeAuthProvider(ownerRole: true);
      final repo = _FakeAuthRepository();

      final router = GoRouter(
        initialLocation: '/profile/delete-account',
        refreshListenable: auth,
        redirect: (context, state) {
          if (!auth.isAuthenticated && state.matchedLocation != '/auth') {
            return '/auth';
          }
          return null;
        },
        routes: [
          GoRoute(
            path: '/auth',
            builder: (context, state) => const Scaffold(
              body: Center(child: Text('LOGIN_PAGE')),
            ),
          ),
          GoRoute(
            path: '/profile/delete-account',
            builder: (context, state) => DeleteAccountScreen(
              database: db,
              authRepository: repo,
              dio: Dio(),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<ConnectivityMonitor>.value(
              value: _FakeConnectivityMonitor(true),
            ),
          ],
          child: MaterialApp.router(
            locale: const Locale('en'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(FormBuilderTextField), 'DELETE');
      await tester.ensureVisible(find.byType(CheckboxListTile));
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();

      final submitBtn = find.widgetWithText(AppButton, 'Delete my account');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete my account').last);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(auth.logoutCalled, isTrue);
      expect(auth.lastSkipRemoteCleanup, isTrue);
      expect(find.text('LOGIN_PAGE'), findsOneWidget);
      expect(find.byType(DeleteAccountScreen), findsNothing);
    });

    testWidgets(
      'Pushing AccountDeletionPendingScreen from LoginScreen works without ProviderNotFoundException or DateFormat error',
      (tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(412, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final auth = _FakeAuthProvider(ownerRole: true)..authenticated = false;
      final loginProv = _FakeLoginProvider(
        scheduled: DateTime.utc(2026, 12, 10, 12),
      );
      final localeProv = LocaleProvider();

      // Mirror AuthGate: LoginProvider is scoped BELOW MaterialApp/Navigator!
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<LocaleProvider>.value(value: localeProv),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: ChangeNotifierProvider<LoginProvider>.value(
              value: loginProv,
              child: const LoginScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(FormBuilderTextField).first,
        'owner@example.com',
      );
      await tester.enterText(
        find.byType(FormBuilderTextField).last,
        'Password123!',
      );
      final loginBtn = find.byType(AppButton).first;
      await tester.ensureVisible(loginBtn);
      await tester.tap(loginBtn);
      await tester.pumpAndSettle();

      expect(find.byType(AccountDeletionPendingScreen), findsOneWidget);
      expect(find.text('حذف الحساب مجدول'), findsOneWidget);
    });
  });
}
