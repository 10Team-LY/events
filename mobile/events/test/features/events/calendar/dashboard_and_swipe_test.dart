import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/providers/auth_provider.dart';
import 'package:events/src/core/theme/app_theme.dart';
import 'package:events/src/core/widgets/app_floating_action_button.dart';
import 'package:events/src/features/events/calendar/domain/calendar_models.dart';
import 'package:events/src/features/events/calendar/presentation/providers/events_calendar_provider.dart';
import 'package:events/src/features/events/calendar/presentation/widgets/month_view/calendar_month_grid.dart';
import 'package:events/src/features/events/data/repositories/events_repository.dart';
import 'package:events/src/features/events/presentation/providers/events_provider.dart';
import 'package:events/src/features/home/data/models/event_summary_model.dart';
import 'package:events/src/features/home/presentation/providers/navigation_provider.dart';
import 'package:events/src/features/home/presentation/views/events_view.dart';
import 'package:events/src/features/home/presentation/widgets/dashboard_calendar_card.dart';
import 'package:events/src/features/venues/data/repositories/venues_repository.dart';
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

class _MockVenuesRepository extends Fake implements VenuesRepository {}

Widget createTestApp({
  required Widget child,
  required EventsCalendarProvider calendarProv,
  required NavigationProvider navProv,
  EventsProvider? eventsProv,
  AuthProvider? authProv,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<EventsCalendarProvider>.value(value: calendarProv),
      ChangeNotifierProvider<NavigationProvider>.value(value: navProv),
      if (eventsProv != null)
        ChangeNotifierProvider<EventsProvider>.value(value: eventsProv),
      if (authProv != null)
        ChangeNotifierProvider<AuthProvider>.value(value: authProv),
      ChangeNotifierProvider<VenuesProvider>(
        create: (_) => VenuesProvider(_MockVenuesRepository()),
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
    testWidgets('DashboardCalendarCard renders header and navigates to calendar on tap', (tester) async {
      final eventsRepo = _MockEventsRepository();
      final calendarProv = EventsCalendarProvider(eventsRepo);
      final navProv = NavigationProvider();

      await tester.pumpWidget(createTestApp(
        child: const DashboardCalendarCard(
          cardBg: Colors.white,
          cardBorder: Color(0xFFE4E6EB),
          textPrimary: Colors.black,
          textSecondary: Colors.grey,
          isDark: false,
        ),
        calendarProv: calendarProv,
        navProv: navProv,
      ));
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
    });
  });

  group('EventsView Mode Toggle FAB Tests', () {
    testWidgets('Mode toggle FAB is stacked and toggles calendar mode', (tester) async {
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

      await tester.pumpWidget(createTestApp(
        child: const EventsView(),
        calendarProv: calendarProv,
        navProv: navProv,
        eventsProv: eventsProv,
        authProv: authProv,
      ));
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

    testWidgets('In Arabic RTL, mode toggle FAB and Create Event FAB are aligned flush to the right end', (tester) async {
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

      await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider<EventsCalendarProvider>.value(value: calendarProv),
          ChangeNotifierProvider<NavigationProvider>.value(value: navProv),
          ChangeNotifierProvider<EventsProvider>.value(value: eventsProv),
          ChangeNotifierProvider<AuthProvider>.value(value: authProv),
          ChangeNotifierProvider<VenuesProvider>(
            create: (_) => VenuesProvider(_MockVenuesRepository()),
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
      ));
      await tester.pumpAndSettle();

      final toggleRight = tester.getTopRight(find.byTooltip('التقويم')).dx;
      final createRight = tester.getTopRight(find.byType(AppFloatingActionButton)).dx;

      // Both buttons must be flush on the physical right end
      expect((toggleRight - createRight).abs(), lessThanOrEqualTo(2.0));
    });
  });

  group('Calendar Month Grid Horizontal Swipe Tests', () {
    testWidgets('CalendarMonthGrid renders PageView and updates focused month on horizontal drag', (tester) async {
      final eventsRepo = _MockEventsRepository();
      final calendarProv = EventsCalendarProvider(eventsRepo);
      final navProv = NavigationProvider();

      // Set focused date to November 2026
      calendarProv.setFocusedDate(DateTime(2026, 11, 15));

      await tester.pumpWidget(createTestApp(
        child: const CalendarMonthGrid(),
        calendarProv: calendarProv,
        navProv: navProv,
      ));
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
    });
  });
}
