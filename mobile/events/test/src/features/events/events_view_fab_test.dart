import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/providers/auth_provider.dart';
import 'package:events/src/core/theme/app_theme.dart';
import 'package:events/src/core/widgets/always_right_fab_location.dart';
import 'package:events/src/core/widgets/app_empty_state.dart';
import 'package:events/src/core/widgets/app_floating_action_button.dart';
import 'package:events/src/features/events/calendar/presentation/providers/events_calendar_provider.dart';
import 'package:events/src/features/home/data/models/event_summary_model.dart';
import 'package:events/src/features/events/data/repositories/events_repository.dart';
import 'package:events/src/features/events/presentation/providers/events_provider.dart';
import 'package:events/src/features/home/presentation/views/events_view.dart';
import 'package:events/src/features/venues/data/repositories/venues_repository.dart';
import 'package:events/src/features/venues/presentation/providers/venues_provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _FakeAuthProvider extends ChangeNotifier implements AuthProvider {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  bool get isAuthenticated => true;

  @override
  bool get isOwner => true;

  @override
  bool get isStaff => false;

  @override
  String? get role => 'owner';

  @override
  String? get tenantSlug => 'test-tenant';

  @override
  bool hasPermission(String permission) => true;
}

class _FakeEventsRepository extends Fake implements EventsRepository {
  List<EventSummaryModel> eventsList = [];

  @override
  Future<PaginatedEventsResult> fetchEvents({
    String? status,
    String? search,
    int page = 1,
    int pageSize = 15,
    String? ordering,
  }) async => PaginatedEventsResult(
    events: eventsList,
    totalCount: eventsList.length,
    hasNext: false,
  );
}

class _FakeVenuesRepository extends Fake implements VenuesRepository {}

void main() {
  group('EventsView Single CTA & FAB Positioning Tests', () {
    testWidgets(
      'Empty State displays ONLY ONE Create Event button (centered CTA), FAB is hidden',
      (tester) async {
        final authProv = _FakeAuthProvider();
        final eventsRepo = _FakeEventsRepository();
        eventsRepo.eventsList = []; // Empty events
        final eventsProv = EventsProvider(eventsRepo);
        final venuesProv = VenuesProvider(_FakeVenuesRepository());
        final calendarProv = EventsCalendarProvider(eventsRepo);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: authProv),
              ChangeNotifierProvider<EventsProvider>.value(value: eventsProv),
              ChangeNotifierProvider<VenuesProvider>.value(value: venuesProv),
              ChangeNotifierProvider<EventsCalendarProvider>.value(
                value: calendarProv,
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [Locale('en'), Locale('ar')],
              locale: const Locale('ar'),
              home: const EventsView(),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // In empty state, AppEmptyState should be present
        expect(find.byType(AppEmptyState), findsOneWidget);

        // Centered action button inside AppEmptyState should exist
        expect(find.text('فعالية جديدة'), findsOneWidget);

        // FloatingActionButton must NOT exist (eliminating duplication)
        expect(find.byType(FloatingActionButton), findsNothing);
        expect(find.byType(AppFloatingActionButton), findsNothing);
      },
    );

    testWidgets(
      'Populated State displays FAB with AlwaysRightFloatFabLocation and no empty state',
      (tester) async {
        final authProv = _FakeAuthProvider();
        final eventsRepo = _FakeEventsRepository();
        eventsRepo.eventsList = [
          EventSummaryModel(
            id: 1,
            title: 'Gala Dinner 2026',
            status: 'upcoming',
            date: DateTime(2026, 12, 1, 20, 0),
            guestCount: 150,
            confirmedCount: 120,
          ),
        ];
        final eventsProv = EventsProvider(eventsRepo);
        final venuesProv = VenuesProvider(_FakeVenuesRepository());
        final calendarProv = EventsCalendarProvider(eventsRepo);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: authProv),
              ChangeNotifierProvider<EventsProvider>.value(value: eventsProv),
              ChangeNotifierProvider<VenuesProvider>.value(value: venuesProv),
              ChangeNotifierProvider<EventsCalendarProvider>.value(
                value: calendarProv,
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [Locale('en'), Locale('ar')],
              locale: const Locale('ar'),
              home: const EventsView(),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Empty state should NOT be present
        expect(find.byType(AppEmptyState), findsNothing);

        // FAB must now be visible
        expect(find.byType(FloatingActionButton), findsOneWidget);
        expect(find.byType(AppFloatingActionButton), findsOneWidget);

        // Verify location uses AlwaysRightFloatFabLocation
        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(
          scaffold.floatingActionButtonLocation,
          isA<AlwaysRightFloatFabLocation>(),
        );
      },
    );
  });
}
