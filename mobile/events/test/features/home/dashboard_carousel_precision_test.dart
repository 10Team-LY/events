import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/providers/auth_provider.dart';
import 'package:events/src/features/home/data/models/dashboard_model.dart';
import 'package:events/src/features/home/data/models/event_summary_model.dart';
import 'package:events/src/features/home/data/models/venue_model.dart';
import 'package:events/src/features/home/data/repositories/dashboard_repository.dart';
import 'package:events/src/features/home/data/services/check_in_sync_service.dart';
import 'package:events/src/features/home/presentation/providers/dashboard_provider.dart';
import 'package:events/src/features/home/presentation/providers/navigation_provider.dart';
import 'package:events/src/features/home/presentation/views/dashboard_view.dart';
import 'package:events/src/features/home/presentation/widgets/dashboard_calendar_card.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _FakeDashboardRepository implements DashboardRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<List<EventSummaryModel>> fetchEvents() async => [];

  @override
  Future<List<VenueModel>> fetchVenues({
    bool? isActive,
    String? city,
    String? search,
  }) async => [];

  @override
  Future<DashboardModel> fetchDashboard({int? eventId}) async =>
      const DashboardModel(
        hubSummary: HubSummaryModel(
          events: EventHubSummaryModel(upcomingCount: 0, totalCount: 0),
          venues: VenueHubSummaryModel(totalActive: 0, withoutLocation: 0),
        ),
      );
}

class _FakeCheckInSyncService extends ChangeNotifier
    implements CheckInSyncService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  bool get isOnline => true;

  @override
  Stream<int> watchPendingScansCount() => Stream.value(0);
}

class _FakeAuthProvider extends ChangeNotifier implements AuthProvider {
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
  String? get tenantSlug => 'precision_test';

  @override
  String get displayWorkspace => 'Precision Workspace';

  @override
  String get displayName => 'Owner';

  @override
  String get initial => 'O';

  @override
  bool hasPermission(String permission) => true;
}

void main() {
  testWidgets(
    'DashboardView PageView avoids computeMaxScrollOffset precision failure on fractional DPR RTL width',
    (tester) async {
      // Logical width = 1440 / 3.5 = 411.42857142857144 -> carousel width 379.42857142857144
      tester.view.physicalSize = const Size(1440, 2960);
      tester.view.devicePixelRatio = 3.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final dashProvider = DashboardProvider(_FakeDashboardRepository());
      await dashProvider.loadDashboard();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(
              value: _FakeAuthProvider(),
            ),
            ChangeNotifierProvider<DashboardProvider>.value(
              value: dashProvider,
            ),
            ChangeNotifierProvider<CheckInSyncService>.value(
              value: _FakeCheckInSyncService(),
            ),
            ChangeNotifierProvider<NavigationProvider>.value(
              value: NavigationProvider(),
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
            locale: Locale('ar'),
            home: DashboardView(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Auto-advance from page 0 -> page 1 (calendar card) -> wraps back to page 0
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.byType(DashboardCalendarCard), findsOneWidget);

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
