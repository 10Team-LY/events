import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/providers/auth_provider.dart';
import 'package:events/src/core/widgets/app_pull_to_refresh.dart';
import 'package:events/src/features/home/data/models/dashboard_model.dart';
import 'package:events/src/features/home/data/models/event_summary_model.dart';
import 'package:events/src/features/home/data/models/venue_model.dart';
import 'package:events/src/features/home/data/repositories/dashboard_repository.dart';
import 'package:events/src/features/home/data/services/check_in_sync_service.dart';
import 'package:events/src/features/home/presentation/providers/dashboard_provider.dart';
import 'package:events/src/features/home/presentation/providers/navigation_provider.dart';
import 'package:events/src/features/home/presentation/views/dashboard_view.dart';
import 'package:events/src/features/home/presentation/widgets/hub_tiles_grid.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class FakeDashboardRepository implements DashboardRepository {
  List<EventSummaryModel> eventsList = [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<List<EventSummaryModel>> fetchEvents() async => eventsList;

  @override
  Future<List<VenueModel>> fetchVenues({
    bool? isActive,
    String? city,
    String? search,
  }) async => [
    const VenueModel(
      id: 1,
      name: 'Grand Royal Hall',
      address: '123 King Fahd Rd',
      city: 'Riyadh',
      latitude: 24.7136,
      longitude: 46.6753,
      isActive: true,
    ),
  ];

  @override
  Future<DashboardModel> fetchDashboard({int? eventId}) async =>
      const DashboardModel(
        hubSummary: HubSummaryModel(
          events: EventHubSummaryModel(upcomingCount: 0, totalCount: 0),
          venues: VenueHubSummaryModel(totalActive: 1, withoutLocation: 0),
        ),
      );
}

class FakeCheckInSyncService extends ChangeNotifier
    implements CheckInSyncService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  bool get isOnline => true;

  @override
  Stream<int> watchPendingScansCount() => Stream.value(0);
}

class FakeAuthProvider extends ChangeNotifier implements AuthProvider {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  bool get isAuthenticated => true;

  @override
  String? get role => 'owner';

  @override
  bool get isOwner => true;

  @override
  bool get isStaff => false;

  @override
  String? get tenantSlug => 'royal_events';

  @override
  String get displayWorkspace => 'Royal Events';

  @override
  String get displayName => 'Owner';

  @override
  String get initial => 'O';

  @override
  bool hasPermission(String permission) => true;
}

class FakeStaffAuthProvider extends ChangeNotifier implements AuthProvider {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  bool get isAuthenticated => true;

  @override
  String? get role => 'staff';

  @override
  bool get isOwner => false;

  @override
  bool get isStaff => true;

  @override
  String? get tenantSlug => 'royal_events';

  @override
  String get displayWorkspace => 'Royal Events';

  @override
  String get displayName => 'Staff Member';

  @override
  String get initial => 'S';

  @override
  bool hasPermission(String permission) => true;
}

void main() {
  group('DashboardView Zero Events Unified Tests', () {
    testWidgets('renders all normal dashboard sections when events list is empty', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fakeRepo = FakeDashboardRepository();
      final dashProvider = DashboardProvider(fakeRepo);
      final fakeSync = FakeCheckInSyncService();
      final fakeAuth = FakeAuthProvider();
      final navProvider = NavigationProvider();

      // Load initial state with 0 events
      await dashProvider.loadDashboard();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: fakeAuth),
            ChangeNotifierProvider<DashboardProvider>.value(
              value: dashProvider,
            ),
            ChangeNotifierProvider<CheckInSyncService>.value(value: fakeSync),
            ChangeNotifierProvider<NavigationProvider>.value(
              value: navProvider,
            ),
          ],
          child: const MaterialApp(
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: [Locale('en'), Locale('ar')],
            locale: Locale('en'),
            home: DashboardView(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // 1. Verify Pull-To-Refresh wrapper is present
      expect(find.byType(AppPullToRefresh), findsOneWidget);

      // 2. Verify Top Hub Tiles (Events and Venues KPIs) are rendered
      expect(find.byType(HubTilesGrid), findsOneWidget);
      expect(find.text('Events'), findsOneWidget);
      expect(find.text('Venues'), findsOneWidget);

      // 3. Verify Calm Empty Active Event Card is rendered
      expect(find.text('No Events Found'), findsAtLeastNWidgets(1));

      // 4. Verify Inline Setup Stepper Card (Step 2: Create First Event) and AppBar subtitle are shown
      expect(find.text('Step 2: Create First Event'), findsNWidgets(2));
      expect(find.text('Create First Event'), findsAtLeastNWidgets(1));

      // 5. Verify Metric Tiles are shown with zero values (not hidden)
      expect(find.text('No Events Found'), findsAtLeastNWidgets(1));
      expect(find.text('0 / 0'), findsOneWidget);
      expect(find.text('All Clear'), findsOneWidget);
      expect(find.text('Team Tasks'), findsOneWidget);

      // 6. Verify Quick Actions row is visible
      expect(find.text('Quick Actions'), findsOneWidget);
      expect(find.text('Create Venue'), findsOneWidget);

      // 7. Verify Floating Action Button is hidden when there are no events (or no scan-active event)
      expect(find.byType(FloatingActionButton), findsNothing);

      await tester.pumpWidget(const SizedBox());
      dashProvider.dispose();
    });

    testWidgets(
      'Organizer accounts NEVER display FloatingActionButton on Dashboard even with live event',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final fakeRepo = FakeDashboardRepository();
        fakeRepo.eventsList = [
          EventSummaryModel(
            id: 1,
            title: 'Live Gala Night',
            date: DateTime.now(),
            status: 'live',
            venueName: 'Grand Royal Hall',
          ),
        ];
        final dashProvider = DashboardProvider(fakeRepo);
        final fakeSync = FakeCheckInSyncService();
        final fakeAuth =
            FakeAuthProvider(); // Organizer (isOwner = true, isStaff = false)
        final navProvider = NavigationProvider();

        await dashProvider.loadDashboard();

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: fakeAuth),
              ChangeNotifierProvider<DashboardProvider>.value(
                value: dashProvider,
              ),
              ChangeNotifierProvider<CheckInSyncService>.value(value: fakeSync),
              ChangeNotifierProvider<NavigationProvider>.value(
                value: navProvider,
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: [Locale('en'), Locale('ar')],
              locale: Locale('en'),
              home: DashboardView(),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Floating Action Button MUST be absent for organizer accounts
        expect(find.byType(FloatingActionButton), findsNothing);

        await tester.pumpWidget(const SizedBox());
        dashProvider.dispose();
      },
    );

    testWidgets(
      'Staff accounts DO display FloatingActionButton when assigned event exists',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final fakeRepo = FakeDashboardRepository();
        fakeRepo.eventsList = [
          EventSummaryModel(
            id: 2,
            title: 'Live Wedding',
            date: DateTime.now(),
            status: 'live',
            venueName: 'Grand Royal Hall',
          ),
        ];
        final dashProvider = DashboardProvider(fakeRepo);
        final fakeSync = FakeCheckInSyncService();
        final fakeStaffAuth = FakeStaffAuthProvider();
        final navProvider = NavigationProvider();

        await dashProvider.loadDashboard();

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: fakeStaffAuth),
              ChangeNotifierProvider<DashboardProvider>.value(
                value: dashProvider,
              ),
              ChangeNotifierProvider<CheckInSyncService>.value(value: fakeSync),
              ChangeNotifierProvider<NavigationProvider>.value(
                value: navProvider,
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: [Locale('en'), Locale('ar')],
              locale: Locale('en'),
              home: DashboardView(),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // For staff accounts with an event, the scan ticket FAB is present
        expect(find.text('Scan Ticket'), findsAtLeastNWidgets(1));

        await tester.pumpWidget(const SizedBox());
        dashProvider.dispose();
      },
    );
  });
}
