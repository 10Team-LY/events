import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/providers/auth_provider.dart';
import 'package:events/src/core/theme/app_theme.dart';
import 'package:events/src/core/widgets/app_floating_action_button.dart';
import 'package:intl/intl.dart';
import 'package:events/src/routing/app_router.dart';
import 'package:events/src/features/events/calendar/presentation/providers/events_calendar_provider.dart';
import 'package:events/src/features/events/calendar/presentation/widgets/calendar_header.dart';
import 'package:events/src/features/events/calendar/presentation/widgets/month_view/calendar_day_agenda.dart';
import 'package:events/src/features/events/calendar/presentation/widgets/month_view/calendar_month_grid.dart';
import 'package:events/src/features/events/data/repositories/events_repository.dart';
import 'package:events/src/features/events/presentation/providers/events_provider.dart';
import 'package:events/src/features/home/data/models/event_summary_model.dart';
import 'package:events/src/features/home/data/models/venue_model.dart';
import 'package:events/src/features/home/presentation/providers/navigation_provider.dart';
import 'package:events/src/features/home/presentation/views/events_view.dart';
import 'package:events/src/features/home/presentation/widgets/dashboard_calendar_card.dart';
import 'package:events/src/features/venues/presentation/providers/venues_provider.dart';

class _MockAuthProvider extends ChangeNotifier implements AuthProvider {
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

class _MockEventsRepository extends Fake implements EventsRepository {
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

class _MockVenuesProvider extends ChangeNotifier implements VenuesProvider {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  List<VenueModel> get allVenues => [
    VenueModel(
      id: 1,
      name: 'Main Hall',
      address: 'King Fahd Rd',
      city: 'Riyadh',
      capacity: 500,
    ),
  ];

  @override
  List<VenueModel> get venues => allVenues;
}

Widget createTestApp({
  required Widget child,
  required EventsCalendarProvider calendarProv,
  NavigationProvider? navProv,
  EventsProvider? eventsProv,
  AuthProvider? authProv,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<EventsCalendarProvider>.value(value: calendarProv),
      ChangeNotifierProvider<NavigationProvider>.value(
        value: navProv ?? NavigationProvider(),
      ),
      if (eventsProv != null)
        ChangeNotifierProvider<EventsProvider>.value(value: eventsProv),
      if (authProv != null)
        ChangeNotifierProvider<AuthProvider>.value(value: authProv),
      ChangeNotifierProvider<VenuesProvider>(
        create: (_) => _MockVenuesProvider(),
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
      locale: const Locale('en'),
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  group('Dashboard Calendar Status Card Tests', () {
    testWidgets(
      'DashboardCalendarCard renders header and navigates to calendar on tap',
      (tester) async {
        final eventsRepo = _MockEventsRepository();
        final calendarProv = EventsCalendarProvider(eventsRepo);
        final navProv = NavigationProvider();

        await tester.pumpWidget(
          createTestApp(
            child: const DashboardCalendarCard(
              cardBg: Colors.white,
              cardBorder: Color(0xFFE4E6EB),
              textPrimary: Colors.black,
              textSecondary: Colors.grey,
              isDark: false,
            ),
            calendarProv: calendarProv,
            navProv: navProv,
          ),
        );
        await tester.pumpAndSettle();

        // Verify title is rendered
        expect(find.text('Calendar Overview'), findsOneWidget);
        expect(find.text('View Calendar'), findsOneWidget);

        // Tap View Calendar pill
        await tester.tap(find.text('View Calendar'));
        await tester.pumpAndSettle();

        // Verify calendar mode active is set to true and navigation index is 1 (Events tab)
        expect(calendarProv.isCalendarModeActive, isTrue);
        expect(navProv.currentIndex, 1);
      },
    );

    testWidgets(
      'DashboardCalendarCard always shows real-time current month even when focusedDate changes',
      (tester) async {
        final eventsRepo = _MockEventsRepository();
        final calendarProv = EventsCalendarProvider(eventsRepo);
        final navProv = NavigationProvider();

        final now = DateTime.now();
        final currentMonthEvent = EventSummaryModel(
          id: 1,
          title: 'Current Month Gala',
          status: 'upcoming',
          date: DateTime(now.year, now.month, 15, 18, 0),
          venueName: 'Grand Hall',
        );

        final nextYearEvent = EventSummaryModel(
          id: 2,
          title: 'Next Year Expo',
          status: 'upcoming',
          date: DateTime(now.year + 1, 5, 20, 10, 0),
          venueName: 'City Center',
        );

        calendarProv.setEventsForTesting(
          [currentMonthEvent, nextYearEvent],
          currentMonthEvents: [currentMonthEvent],
        );

        await tester.pumpWidget(
          createTestApp(
            child: const DashboardCalendarCard(
              cardBg: Colors.white,
              cardBorder: Color(0xFFE4E6EB),
              textPrimary: Colors.black,
              textSecondary: Colors.grey,
              isDark: false,
            ),
            calendarProv: calendarProv,
            navProv: navProv,
          ),
        );
        await tester.pumpAndSettle();

        final currentMonthLabel = DateFormat.yMMMM('en').format(now);
        expect(find.text(currentMonthLabel), findsOneWidget);
        expect(find.text('1 event this month'), findsOneWidget);

        // Now simulate user changing the calendar's focused month to next year
        calendarProv.setFocusedDate(DateTime(now.year + 1, 5, 1));
        await tester.pumpAndSettle();

        // Dashboard card MUST STILL show current month, NOT next year's month!
        final futureMonthLabel = DateFormat.yMMMM(
          'en',
        ).format(DateTime(now.year + 1, 5, 1));
        expect(find.text(currentMonthLabel), findsOneWidget);
        expect(find.text(futureMonthLabel), findsNothing);
        expect(find.text('1 event this month'), findsOneWidget);
      },
    );
  });

  group('Calendar Header Selected Month Status Tests', () {
    testWidgets(
      'CalendarHeader displays status of the currently selected month',
      (tester) async {
        final eventsRepo = _MockEventsRepository();
        final calendarProv = EventsCalendarProvider(eventsRepo);

        final targetMonth = DateTime(2027, 4, 1);
        final event1 = EventSummaryModel(
          id: 10,
          title: 'Spring Festival',
          status: 'upcoming',
          date: DateTime(2027, 4, 10, 14, 0),
          venueId: 1,
          venueName: 'Hall A',
        );
        final event2 = EventSummaryModel(
          id: 11,
          title: 'Spring Concert',
          status: 'upcoming',
          date: DateTime(2027, 4, 20, 19, 0),
          venueId: 2,
          venueName: 'Hall B',
        );

        calendarProv.setFocusedDate(targetMonth);
        calendarProv.setEventsForTesting([event1, event2]);

        await tester.pumpWidget(
          createTestApp(
            child: const CalendarHeader(),
            calendarProv: calendarProv,
          ),
        );
        await tester.pumpAndSettle();

        // Should show 2 events in this selected month
        expect(find.text('2 events'), findsOneWidget);
        expect(find.text('2 upcoming'), findsOneWidget);
        expect(find.text('2 venues'), findsOneWidget);

        // Switch to a month with zero events
        calendarProv.setFocusedDate(DateTime(2027, 5, 1));
        calendarProv.setEventsForTesting([]);
        await tester.pumpAndSettle();

        expect(find.text('No events'), findsOneWidget);
        expect(find.text('2 upcoming'), findsNothing);
      },
    );
  });

  group('EventsView Mode Toggle FAB Tests', () {
    testWidgets('Mode toggle FAB is stacked and toggles calendar mode', (
      tester,
    ) async {
      final eventsRepo = _MockEventsRepository();
      eventsRepo.eventsList = [
        EventSummaryModel(
          id: 1,
          title: 'Summit 2026',
          status: 'upcoming',
          date: DateTime(2026, 12, 1, 20, 0),
        ),
      ];
      final eventsProv = EventsProvider(eventsRepo);
      final calendarProv = EventsCalendarProvider(eventsRepo);
      final navProv = NavigationProvider();
      final authProv = _MockAuthProvider();

      await tester.pumpWidget(
        createTestApp(
          child: const EventsView(),
          calendarProv: calendarProv,
          navProv: navProv,
          eventsProv: eventsProv,
          authProv: authProv,
        ),
      );
      await tester.pumpAndSettle();

      // Top AppBar should NOT have the segmented mode toggle
      expect(find.byIcon(Icons.calendar_month_rounded), findsWidgets);

      // Verify Mode Toggle FAB is present with calendar icon initially in List mode
      expect(calendarProv.isCalendarModeActive, isFalse);
      final toggleFab = find.byTooltip('Calendar');
      expect(toggleFab, findsOneWidget);

      // Tap the Mode Toggle FAB
      await tester.tap(toggleFab);
      await tester.pumpAndSettle();

      // Calendar mode should now be active
      expect(calendarProv.isCalendarModeActive, isTrue);

      // Icon tooltip should now be 'List'
      expect(find.byTooltip('List'), findsOneWidget);

      // Tap again to switch back to List mode
      await tester.tap(find.byTooltip('List'));
      await tester.pumpAndSettle();

      expect(calendarProv.isCalendarModeActive, isFalse);
    });

    testWidgets(
      'In Arabic RTL, mode toggle FAB and Create Event FAB are aligned flush to the right end',
      (tester) async {
        final eventsRepo = _MockEventsRepository();
        eventsRepo.eventsList = [
          EventSummaryModel(
            id: 1,
            title: 'Summit 2026',
            status: 'upcoming',
            date: DateTime(2026, 12, 1, 20, 0),
          ),
        ];
        final eventsProv = EventsProvider(eventsRepo);
        final calendarProv = EventsCalendarProvider(eventsRepo);
        final navProv = NavigationProvider();
        final authProv = _MockAuthProvider();

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<EventsCalendarProvider>.value(
                value: calendarProv,
              ),
              ChangeNotifierProvider<NavigationProvider>.value(value: navProv),
              ChangeNotifierProvider<EventsProvider>.value(value: eventsProv),
              ChangeNotifierProvider<AuthProvider>.value(value: authProv),
              ChangeNotifierProvider<VenuesProvider>(
                create: (_) => _MockVenuesProvider(),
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
              home: const Scaffold(body: EventsView()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final toggleRight = tester.getTopRight(find.byTooltip('التقويم')).dx;
        final createRight = tester
            .getTopRight(find.byType(AppFloatingActionButton))
            .dx;

        // Both buttons must be flush on the physical right end
        expect((toggleRight - createRight).abs(), lessThanOrEqualTo(2.0));
      },
    );
  });

  group('Calendar Month Grid Horizontal Swipe Tests', () {
    testWidgets(
      'CalendarMonthGrid renders PageView and updates focused month on horizontal drag',
      (tester) async {
        final eventsRepo = _MockEventsRepository();
        final calendarProv = EventsCalendarProvider(eventsRepo);
        final navProv = NavigationProvider();

        // Set focused date to November 2026
        calendarProv.setFocusedDate(DateTime(2026, 11, 15));

        await tester.pumpWidget(
          createTestApp(
            child: const CalendarMonthGrid(),
            calendarProv: calendarProv,
            navProv: navProv,
          ),
        );
        await tester.pumpAndSettle();

        // Verify PageView is present
        expect(find.byType(PageView), findsOneWidget);

        // Fling left on PageView (advancing to December 2026 in LTR)
        await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
        await tester.pumpAndSettle();

        // Focused date month should now be December (12)
        expect(calendarProv.focusedDate.month, 12);
        expect(calendarProv.focusedDate.year, 2026);

        // Fling right on PageView (going back to November 2026)
        await tester.fling(find.byType(PageView), const Offset(400, 0), 1000);
        await tester.pumpAndSettle();

        expect(calendarProv.focusedDate.month, 11);
      },
    );

    testWidgets('CalendarDayAgenda does not show create button inside the box', (
      tester,
    ) async {
      final eventsRepo = _MockEventsRepository();
      final calendarProv = EventsCalendarProvider(eventsRepo);
      final navProv = NavigationProvider();

      calendarProv.setSelectedDate(DateTime(2026, 11, 28));

      await tester.pumpWidget(
        createTestApp(
          child: const CalendarDayAgenda(isOwner: true),
          calendarProv: calendarProv,
          navProv: navProv,
        ),
      );
      await tester.pumpAndSettle();

      // Should show 'No events on this day' in header subtitle and box
      expect(find.text('No events on this day'), findsNWidgets(2));

      // Should NOT show any ElevatedButton or 'Schedule Event' button inside the box
      expect(find.byType(ElevatedButton), findsNothing);
      expect(find.text('Schedule Event'), findsNothing);
    });

    testWidgets(
      'In Calendar mode, tapping Create Event FAB opens newEvent with selectedDate prefilled',
      (tester) async {
        final eventsRepo = _MockEventsRepository();
        eventsRepo.eventsList = [
          EventSummaryModel(
            id: 1,
            title: 'Summit 2026',
            status: 'upcoming',
            date: DateTime(2026, 11, 20),
          ),
        ];
        final eventsProv = EventsProvider(eventsRepo);
        final calendarProv = EventsCalendarProvider(eventsRepo);
        final navProv = NavigationProvider();
        final authProv = _MockAuthProvider();

        calendarProv.setCalendarModeActive(true);
        calendarProv.setSelectedDate(DateTime(2026, 11, 28));

        final router = GoRouter(
          initialLocation: '/events-test',
          routes: [
            GoRoute(
              path: '/events-test',
              builder: (_, _) => const EventsView(),
            ),
            GoRoute(
              path: RouteNames.newEvent,
              builder: (_, state) {
                final extra = state.extra as Map<String, dynamic>?;
                final d = extra?['initialDate'] as DateTime?;
                return Scaffold(
                  body: Text('WIZARD_DATE:${d?.year}-${d?.month}-${d?.day}'),
                );
              },
            ),
          ],
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<EventsCalendarProvider>.value(
                value: calendarProv,
              ),
              ChangeNotifierProvider<NavigationProvider>.value(value: navProv),
              ChangeNotifierProvider<EventsProvider>.value(value: eventsProv),
              ChangeNotifierProvider<AuthProvider>.value(value: authProv),
              ChangeNotifierProvider<VenuesProvider>(
                create: (_) => _MockVenuesProvider(),
              ),
            ],
            child: MaterialApp.router(
              theme: AppTheme.lightTheme,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [Locale('en'), Locale('ar')],
              locale: const Locale('en'),
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tap the extended Create Event FAB by its label
        await tester.tap(find.text('New Event'));
        await tester.pumpAndSettle();

        // Verify newEvent was opened with the selectedDate (2026-11-28) prefilled
        expect(find.text('WIZARD_DATE:2026-11-28'), findsOneWidget);
      },
    );
  });
}
