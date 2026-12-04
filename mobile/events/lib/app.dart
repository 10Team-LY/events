import 'package:adaptive_theme/adaptive_theme.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy show ThemeData;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'l10n/app_localizations.dart';
import 'src/core/providers/locale_provider.dart';
import 'src/core/theme/app_theme.dart';
import 'src/core/widgets/app_directionality.dart';
import 'src/core/providers/auth_provider.dart';
import 'src/core/database/app_database.dart';
import 'src/core/network/connectivity/connectivity_monitor.dart';
import 'src/core/network/dio_client.dart';
import 'src/core/sync/outbox_service.dart';
import 'src/core/sync/sync_service.dart';
import 'src/core/utils/secure_storage_service.dart';
import 'src/core/utils/share_service.dart';
import 'src/core/widgets/global_connectivity_banner.dart';
import 'src/core/widgets/legacy_material_bridge.dart';
import 'src/features/home/data/repositories/dashboard_repository.dart';
import 'src/features/home/data/services/check_in_sync_service.dart';
import 'src/features/home/presentation/providers/dashboard_provider.dart';
import 'src/features/home/presentation/providers/navigation_provider.dart';
import 'src/features/events/data/repositories/events_repository.dart';
import 'src/features/events/presentation/providers/events_provider.dart';
import 'src/features/events/calendar/presentation/providers/events_calendar_provider.dart';
import 'src/features/invitations/data/invitations_repository.dart';
import 'src/features/guests/data/repositories/guest_repository.dart';
import 'src/features/guests/data/repositories/directory_guest_repository.dart';
import 'src/features/guests/presentation/providers/guests_provider.dart';
import 'src/features/guests/presentation/providers/directory_guests_provider.dart';
import 'src/features/staff/data/repositories/staff_repository.dart';
import 'src/features/staff/presentation/providers/staff_provider.dart';
import 'src/features/venues/data/repositories/venues_repository.dart';
import 'src/features/venues/presentation/providers/venues_provider.dart';
import 'src/core/live_update/live_update_service.dart';
import 'src/core/notifications/notification_service.dart';
import 'src/features/notifications/data/repositories/notifications_repository.dart';
import 'src/features/notifications/presentation/providers/notifications_provider.dart';
import 'src/features/staff_shell/presentation/providers/staff_capabilities_provider.dart';
import 'src/routing/app_router.dart';

class App extends StatefulWidget {
  final AdaptiveThemeMode? initialThemeMode;

  const App({super.key, this.initialThemeMode});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final AuthProvider _authProvider;
  late final AppDatabase _database;
  late final DioClient _dioClient;
  late final ConnectivityMonitor _connectivityMonitor;
  late final SyncService _syncService;
  late final OutboxService _outboxService;
  late final DashboardRepository _dashboardRepository;
  late final CheckInSyncService _checkInSyncService;
  late final DashboardProvider _dashboardProvider;
  late final EventsRepository _eventsRepository;
  late final EventsProvider _eventsProvider;
  late final EventsCalendarProvider _eventsCalendarProvider;
  late final GuestRepository _guestRepository;
  late final GuestsProvider _guestsProvider;
  late final DirectoryGuestRepository _directoryGuestRepository;
  late final DirectoryGuestsProvider _directoryGuestsProvider;
  late final StaffRepository _staffRepository;
  late final StaffProvider _staffProvider;
  late final VenuesRepository _venuesRepository;
  late final VenuesProvider _venuesProvider;
  late final NotificationsRepository _notificationsRepository;
  late final NotificationsProvider _notificationsProvider;
  late final NavigationProvider _navigationProvider;
  late final StaffCapabilitiesProvider _staffCapabilitiesProvider;
  late final InvitationsRepository _invitationsRepository;
  late final ShareService _shareService;

  @override
  void initState() {
    super.initState();
    _navigationProvider = NavigationProvider();
    _authProvider = AuthProvider();
    _database = AppDatabase();
    _dioClient = DioClient.getInstance(
      SecureStorageService(),
      () {
        _authProvider.logout();
        _syncService.wipeAllAndReset();
      },
      onServerVerified: () {
        _authProvider.markServerVerified();
      },
    );
    _connectivityMonitor = ConnectivityMonitor();
    _dioClient.attachConnectivityMonitor(_connectivityMonitor);

    _syncService = SyncService(
      database: _database,
      dio: _dioClient.dio,
      connectivityMonitor: _connectivityMonitor,
    );
    _outboxService = OutboxService(
      database: _database,
      dio: _dioClient.dio,
      connectivityMonitor: _connectivityMonitor,
    );
    _dashboardRepository = DashboardRepository(_dioClient, _database);
    _checkInSyncService = CheckInSyncService(
      database: _database,
      repository: _dashboardRepository,
      connectivityMonitor: _connectivityMonitor,
    );
    _dashboardProvider = DashboardProvider(
      _dashboardRepository,
      database: _database,
      syncService: _syncService,
    );
    _eventsRepository = EventsRepository(_dioClient, _database);
    _eventsProvider = EventsProvider(
      _eventsRepository,
      database: _database,
      syncService: _syncService,
    );
    _eventsCalendarProvider = EventsCalendarProvider(
      _eventsRepository,
      _database,
    );
    _guestRepository = GuestRepository(_dioClient, _database);
    _guestsProvider = GuestsProvider(
      _guestRepository,
      database: _database,
      syncService: _syncService,
    );
    _directoryGuestRepository = DirectoryGuestRepository(_dioClient, _database);
    _directoryGuestsProvider = DirectoryGuestsProvider(
      _directoryGuestRepository,
      database: _database,
      syncService: _syncService,
    );
    _staffRepository = StaffRepository(_dioClient, database: _database);
    _staffProvider = StaffProvider(
      _staffRepository,
      database: _database,
      syncService: _syncService,
    );
    _venuesRepository = VenuesRepository(_dioClient, _database);
    _venuesProvider = VenuesProvider(
      _venuesRepository,
      database: _database,
      syncService: _syncService,
    );
    _notificationsRepository = NotificationsRepository(_database, _dioClient);
    _notificationsProvider = NotificationsProvider(
      repository: _notificationsRepository,
      syncService: _syncService,
    );
    _staffCapabilitiesProvider = StaffCapabilitiesProvider(
      db: _database,
      authProvider: _authProvider,
    );
    _invitationsRepository = InvitationsRepository(
      _dioClient,
      database: _database,
    );
    _shareService = ShareService(
      dioClient: _dioClient,
      eventsRepository: _eventsRepository,
      invitationsRepository: _invitationsRepository,
      outboxService: _outboxService,
    );

    // Initialize notification and live update services and wire dependencies
    final notifService = NotificationService.instance;
    notifService.attachDioClient(_dioClient);
    notifService.attachSyncService(_syncService);
    notifService.attachConnectivityMonitor(_connectivityMonitor);
    notifService.attachAuthProvider(_authProvider);
    notifService.attachStaffCapabilitiesProvider(_staffCapabilitiesProvider);
    notifService.initialize();

    final liveUpdateService = LiveUpdateService.instance;
    liveUpdateService.attachSyncService(_syncService);
    liveUpdateService.attachAuthProvider(_authProvider);
    liveUpdateService.attachConnectivityMonitor(_connectivityMonitor);

    // Check authentication status after all services, clients, and interceptors are wired
    _authProvider.checkAuthStatus();

    // Register central logout hook ensuring complete tenant isolation and cache purging
    _authProvider.registerLogoutHook(() async {
      await NotificationService.instance.unregisterDeviceToken(
        skipRemoteRequest: _authProvider.skipRemoteLogoutCleanup,
      );
      await _syncService.wipeAllAndReset();
      _navigationProvider.setIndex(0);
      _staffProvider.clear();
      _dashboardProvider.clear();
      _directoryGuestsProvider.clear();
      try {
        await GoogleSignIn().signOut();
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    _database.close();
    _connectivityMonitor.dispose();
    _syncService.dispose();
    _outboxService.dispose();
    _checkInSyncService.dispose();
    _dashboardProvider.dispose();
    _eventsProvider.dispose();
    _eventsCalendarProvider.dispose();
    _guestsProvider.dispose();
    _directoryGuestsProvider.dispose();
    _staffProvider.dispose();
    _venuesProvider.dispose();
    _notificationsProvider.dispose();
    _navigationProvider.dispose();
    _staffCapabilitiesProvider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LocaleProvider()),
        ChangeNotifierProvider.value(value: _authProvider),
        ChangeNotifierProvider<NavigationProvider>.value(
          value: _navigationProvider,
        ),
        ChangeNotifierProvider<ConnectivityMonitor>.value(
          value: _connectivityMonitor,
        ),
        Provider<AppDatabase>.value(value: _database),
        Provider<DioClient>.value(value: _dioClient),
        ChangeNotifierProvider<SyncService>.value(value: _syncService),
        ChangeNotifierProvider<OutboxService>.value(value: _outboxService),
        Provider<DashboardRepository>.value(value: _dashboardRepository),
        ChangeNotifierProvider<CheckInSyncService>.value(
          value: _checkInSyncService,
        ),
        ChangeNotifierProvider<DashboardProvider>.value(
          value: _dashboardProvider,
        ),
        Provider<EventsRepository>.value(value: _eventsRepository),
        Provider<InvitationsRepository>.value(value: _invitationsRepository),
        Provider<ShareService>.value(value: _shareService),
        ChangeNotifierProvider<EventsProvider>.value(value: _eventsProvider),
        ChangeNotifierProvider<EventsCalendarProvider>.value(
          value: _eventsCalendarProvider,
        ),
        Provider<GuestRepository>.value(value: _guestRepository),
        ChangeNotifierProvider<GuestsProvider>.value(value: _guestsProvider),
        Provider<DirectoryGuestRepository>.value(
          value: _directoryGuestRepository,
        ),
        ChangeNotifierProvider<DirectoryGuestsProvider>.value(
          value: _directoryGuestsProvider,
        ),
        Provider<StaffRepository>.value(value: _staffRepository),
        ChangeNotifierProvider<StaffProvider>.value(value: _staffProvider),
        Provider<VenuesRepository>.value(value: _venuesRepository),
        ChangeNotifierProvider<VenuesProvider>.value(value: _venuesProvider),
        Provider<NotificationsRepository>.value(
          value: _notificationsRepository,
        ),
        ChangeNotifierProvider<NotificationsProvider>.value(
          value: _notificationsProvider,
        ),
        ChangeNotifierProvider<StaffCapabilitiesProvider>.value(
          value: _staffCapabilitiesProvider,
        ),
        Provider<ILiveUpdateService>.value(value: LiveUpdateService.instance),
      ],
      child: Builder(
        builder: (context) {
          final lightTheme = AppTheme.buildLightTheme();
          final darkTheme = AppTheme.buildDarkTheme();
          return AdaptiveTheme(
            // ignore: deprecated_member_use
            light: legacy.ThemeData.light(),
            // ignore: deprecated_member_use
            dark: legacy.ThemeData.dark(),
            initial: widget.initialThemeMode ?? AdaptiveThemeMode.system,
            builder: (legacyTheme, legacyDarkTheme) {
              final isDark = legacyTheme.brightness == Brightness.dark;
              final activeTheme = isDark ? darkTheme : lightTheme;
              final activeDarkTheme =
                  legacyDarkTheme.brightness == Brightness.dark
                  ? darkTheme
                  : lightTheme;
              return AnnotatedRegion<SystemUiOverlayStyle>(
                value: SystemUiOverlayStyle(
                  statusBarColor: Colors.transparent,
                  statusBarIconBrightness: isDark
                      ? Brightness.light
                      : Brightness.dark,
                  systemNavigationBarColor: activeTheme.scaffoldBackgroundColor,
                  systemNavigationBarIconBrightness: isDark
                      ? Brightness.light
                      : Brightness.dark,
                ),
                child: Builder(
                  builder: (context) {
                    return MaterialApp.router(
                      onGenerateTitle: (context) {
                        return AppLocalizations.of(context)?.appTitle ??
                            'MARASEM';
                      },
                      debugShowCheckedModeBanner: false,
                      locale: context.watch<LocaleProvider>().locale,
                      supportedLocales: AppLocalizations.supportedLocales,
                      localizationsDelegates: const [
                        AppLocalizations.delegate,
                        GlobalMaterialLocalizations.delegate,
                        GlobalWidgetsLocalizations.delegate,
                        GlobalCupertinoLocalizations.delegate,
                      ],
                      localeResolutionCallback:
                          (deviceLocale, supportedLocales) {
                            final activeLocale = context
                                .read<LocaleProvider>()
                                .locale;
                            return activeLocale;
                          },
                      theme: activeTheme,
                      darkTheme: activeDarkTheme,
                      routerConfig: AppRouter.createRouter(_authProvider),
                      builder: (context, child) {
                        return LegacyMaterialBridge(
                          child: AppDirectionality(
                            child: GlobalConnectivityBanner(child: child),
                          ),
                        );
                      },
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
