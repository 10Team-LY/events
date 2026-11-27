import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/theme/app_theme.dart';
import 'package:events/src/core/providers/auth_provider.dart';
import 'package:events/src/core/providers/locale_provider.dart';
import 'package:events/src/core/sync/sync_service.dart';
import 'package:events/src/core/network/dio_client.dart';
import 'package:events/src/core/network/connectivity/connectivity_monitor.dart';
import 'package:events/src/core/network/connectivity/connectivity_state.dart';
import 'package:events/src/features/auth/presentation/screens/reconnect_required_screen.dart';
import 'package:events/src/features/auth/presentation/screens/setup_required_screen.dart';
import 'package:events/src/features/home/presentation/home_screen.dart';
import 'package:events/src/features/home/presentation/providers/navigation_provider.dart';
import 'package:events/src/features/home/presentation/providers/dashboard_provider.dart';
import 'package:events/src/features/home/data/repositories/dashboard_repository.dart';
import 'package:events/src/features/home/data/services/check_in_sync_service.dart';
import 'package:events/src/features/events/presentation/providers/events_provider.dart';
import 'package:events/src/features/events/data/repositories/events_repository.dart';
import 'package:events/src/features/guests/presentation/providers/guests_provider.dart';
import 'package:events/src/features/guests/presentation/providers/directory_guests_provider.dart';
import 'package:events/src/features/guests/data/repositories/guest_repository.dart';
import 'package:events/src/features/guests/data/repositories/directory_guest_repository.dart';
import 'package:events/src/core/database/app_database.dart';
import 'package:drift/native.dart';
import 'package:dio/dio.dart';

class _FakeConnectivityMonitor extends ChangeNotifier
    implements ConnectivityMonitor {
  @override
  bool get isOnline => false;

  @override
  bool get isOffline => true;

  @override
  bool get isReconnecting => false;

  @override
  bool get isChecking => false;

  @override
  ConnectivityState get state =>
      const ConnectivityState(status: ConnectivityStatus.offline);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestSyncService extends ChangeNotifier implements SyncService {
  bool _isBootstrapIncomplete = false;
  bool bootstrapCalled = false;

  @override
  bool get isBootstrapIncomplete => _isBootstrapIncomplete;

  void setIncomplete(bool val) {
    _isBootstrapIncomplete = val;
    notifyListeners();
  }

  @override
  Future<void> bootstrap({bool force = false, String? tenantSlug}) async {
    bootstrapCalled = true;
  }

  @override
  SyncStateStatus get status => SyncStateStatus.idle;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _wrapScreen({
  required Widget child,
  required AuthProvider authProvider,
  SyncService? syncService,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<LocaleProvider>(create: (_) => LocaleProvider()),
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      ChangeNotifierProvider<ConnectivityMonitor>(
        create: (_) => _FakeConnectivityMonitor(),
      ),
      if (syncService != null)
        ChangeNotifierProvider<SyncService>.value(value: syncService),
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
      theme: AppTheme.buildLightTheme(),
      home: child,
    ),
  );
}

void main() {
  group('Offline Authentication & Setup Screens Widget Tests', () {
    testWidgets(
      'ReconnectRequiredScreen renders warning, retry button, and logout',
      (tester) async {
        final authProvider = AuthProvider();

        await tester.pumpWidget(
          _wrapScreen(
            child: const ReconnectRequiredScreen(),
            authProvider: authProvider,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.lock_clock_rounded), findsOneWidget);
        expect(find.text('Session Verification Required'), findsOneWidget);
        expect(find.text('Retry Verification'), findsOneWidget);
        expect(find.text('Log Out'), findsOneWidget);
      },
    );

    testWidgets(
      'SetupRequiredScreen renders cloud icon and Retry Setup button',
      (tester) async {
        final authProvider = AuthProvider();
        final syncService = _TestSyncService();

        await tester.pumpWidget(
          _wrapScreen(
            child: const SetupRequiredScreen(),
            authProvider: authProvider,
            syncService: syncService,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.cloud_download_rounded), findsOneWidget);
        expect(find.text('First-Time Setup Required'), findsOneWidget);
        expect(find.text('Retry Setup'), findsOneWidget);

        await tester.tap(find.text('Retry Setup'));
        await tester.pump();

        expect(syncService.bootstrapCalled, isTrue);
      },
    );

    testWidgets(
      'HomeScreen displays Initial download incomplete banner when bootstrap incomplete',
      (tester) async {
        final authProvider = AuthProvider();
        final syncService = _TestSyncService()..setIncomplete(true);
        final db = AppDatabase(NativeDatabase.memory());
        final dio = Dio();
        final dioClient = DioClient.withDio(dio);
        final dashRepo = DashboardRepository(dioClient, db);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<LocaleProvider>(
                create: (_) => LocaleProvider(),
              ),
              ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
              ChangeNotifierProvider<ConnectivityMonitor>(
                create: (_) => _FakeConnectivityMonitor(),
              ),
              ChangeNotifierProvider<SyncService>.value(value: syncService),
              Provider<AppDatabase>.value(value: db),
              ChangeNotifierProvider(create: (_) => NavigationProvider()),
              ChangeNotifierProvider(
                create: (_) =>
                    CheckInSyncService(database: db, repository: dashRepo),
              ),
              ChangeNotifierProvider(
                create: (_) => DashboardProvider(
                  dashRepo,
                  database: db,
                  syncService: syncService,
                ),
              ),
              ChangeNotifierProvider(
                create: (_) => EventsProvider(
                  EventsRepository(dioClient, db),
                  database: db,
                  syncService: syncService,
                ),
              ),
              ChangeNotifierProvider(
                create: (_) => GuestsProvider(
                  GuestRepository(dioClient, db),
                  database: db,
                  syncService: syncService,
                ),
              ),
              ChangeNotifierProvider(
                create: (_) => DirectoryGuestsProvider(
                  DirectoryGuestRepository(dioClient, db),
                  database: db,
                  syncService: syncService,
                ),
              ),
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
              theme: AppTheme.buildLightTheme(),
              home: const HomeScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Initial download incomplete. Some data may be missing.'),
          findsOneWidget,
        );
        expect(
          find.widgetWithText(TextButton, 'Retry Download'),
          findsOneWidget,
        );

        await tester.tap(find.widgetWithText(TextButton, 'Retry Download'));
        await tester.pumpAndSettle();

        expect(syncService.bootstrapCalled, isTrue);
        await db.close();
      },
    );
  });
}
