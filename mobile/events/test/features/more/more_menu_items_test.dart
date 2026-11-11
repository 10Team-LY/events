import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/constants/app_support_constants.dart';
import 'package:events/src/core/providers/auth_provider.dart';
import 'package:events/src/features/analytics/presentation/screens/analytics_screen.dart';
import 'package:events/src/features/help/presentation/screens/help_support_screen.dart';
import 'package:events/src/features/home/data/models/dashboard_model.dart';
import 'package:events/src/features/home/data/models/event_summary_model.dart';
import 'package:events/src/features/home/data/models/venue_model.dart';
import 'package:events/src/features/home/data/repositories/dashboard_repository.dart';
import 'package:events/src/features/home/presentation/providers/dashboard_provider.dart';
import 'package:events/src/features/home/presentation/widgets/more_menu_bottom_sheet.dart';
import 'package:events/src/features/profile/presentation/screens/profile_screen.dart';

class MockDashboardRepository extends Fake implements DashboardRepository {
  @override
  Future<DashboardModel> fetchDashboard({int? eventId}) async {
    return const DashboardModel(
      hubSummary: HubSummaryModel(
        events: EventHubSummaryModel(
          upcomingCount: 3,
          totalCount: 5,
        ),
        venues: VenueHubSummaryModel(
          totalActive: 4,
          withoutLocation: 0,
        ),
      ),
      event: null,
      counts: DashboardCounts(
        totalInvited: 250,
        confirmed: 180,
        checkedIn: 120,
        declined: 20,
        awaiting: 50,
      ),
      percentages: DashboardPercentages(
        confirmedPct: 72.0,
        checkedInPct: 48.0,
      ),
      needsAttention: [],
      myTasks: [],
      myShift: null,
      quickActions: [],
    );
  }

  @override
  Future<List<EventSummaryModel>> fetchEvents() async => [];

  @override
  Future<List<VenueModel>> fetchVenues({
    bool? isActive,
    String? city,
    String? search,
  }) async => [];
}

Widget createTestApp(Widget child, {AuthProvider? auth, DashboardProvider? dashboard}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth ?? AuthProvider(),
      ),
      if (dashboard != null)
        ChangeNotifierProvider<DashboardProvider>.value(
          value: dashboard,
        ),
    ],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: child,
    ),
  );
}

void main() {
  group('AppSupportConstants Tests', () {
    test('verifies contact and policy links', () {
      expect(AppSupportConstants.supportPhone, '+218927633595');
      expect(AppSupportConstants.supportWhatsApp, '+218927633595');
      expect(AppSupportConstants.supportEmail, 'm.m.abuqamar@gmail.com');
      expect(AppSupportConstants.privacyPolicyUrl, 'https://guestflow.app/privacy');
      expect(AppSupportConstants.termsOfServiceUrl, 'https://guestflow.app/terms');
    });
  });

  group('HelpSupportScreen Widget Tests', () {
    testWidgets('renders contact options, FAQs, and legal policies', (tester) async {
      await tester.pumpWidget(createTestApp(const HelpSupportScreen()));
      await tester.pumpAndSettle();

      // Check title
      expect(find.text('Help & Support'), findsOneWidget);

      // Check contact options
      expect(find.text('Contact Support'), findsOneWidget);
      expect(find.text('+218 92 763 3595'), findsOneWidget);
      expect(find.text('WhatsApp'), findsOneWidget);
      expect(find.text('Phone Call'), findsOneWidget);
      expect(find.text('Email Support'), findsOneWidget);

      // Check FAQs
      expect(find.text('Frequently Asked Questions'), findsOneWidget);
      expect(find.text('How does offline gate check-in work?'), findsOneWidget);
      expect(find.text('How do I invite and manage gate staff?'), findsOneWidget);

      // Expand FAQ item
      await tester.tap(find.text('How does offline gate check-in work?'));
      await tester.pumpAndSettle();
      expect(find.textContaining('SQLite'), findsOneWidget);

      // Check Legal
      expect(find.text('Legal & Policies'), findsOneWidget);
      expect(find.text('Privacy Policy'), findsOneWidget);
      expect(find.text('Terms of Service'), findsOneWidget);
    });
  });

  group('ProfileScreen Widget Tests', () {
    testWidgets('renders identity card, role badge, and security tiles', (tester) async {
      final auth = AuthProvider();
      auth.setAuthenticated(
        role: 'owner',
        tenantSlug: 'test_company',
      );

      await tester.pumpWidget(createTestApp(const ProfileScreen(), auth: auth));
      await tester.pumpAndSettle();

      expect(find.text('My Profile'), findsOneWidget);
      expect(find.text('test_company'), findsWidgets);
      expect(find.text('OWNER'), findsWidgets);
      expect(find.text('SQLite Local-First Ready'), findsOneWidget);
      expect(find.text('Change Password'), findsOneWidget);
      expect(find.text('Active Session'), findsOneWidget);
      expect(find.text('Log Out'), findsOneWidget);
    });
  });

  group('AnalyticsScreen Widget Tests', () {
    testWidgets('renders KPI metrics grid and RSVP distribution', (tester) async {
      final repo = MockDashboardRepository();
      final dashboardProvider = DashboardProvider(repo);
      await dashboardProvider.loadDashboard();

      await tester.pumpWidget(
        createTestApp(
          const AnalyticsScreen(),
          dashboard: dashboardProvider,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Analytics & Reports'), findsOneWidget);
      expect(find.text('Total Events'), findsOneWidget);
      expect(find.text('Active Venues'), findsOneWidget);
      expect(find.text('Total Invited'), findsOneWidget);
      expect(find.text('Total Attended'), findsOneWidget);
      expect(find.text('RSVP Distribution'), findsOneWidget);
      expect(find.text('Confirmed'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);
      expect(find.text('Declined'), findsOneWidget);
      expect(find.text('Gate Operations'), findsOneWidget);
    });
  });

  group('MoreMenuBottomSheet Navigation Tests', () {
    testWidgets('renders all permitted destinations for owner', (tester) async {
      final auth = AuthProvider();
      auth.setAuthenticated(
        role: 'owner',
        tenantSlug: 'test_org',
      );

      await tester.pumpWidget(
        createTestApp(
          const Scaffold(body: MoreMenuBottomSheet()),
          auth: auth,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Venues & Halls'), findsOneWidget);
      expect(find.text('Staff Management'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
      expect(find.text('Help & Support'), findsOneWidget);
      expect(find.text('Analytics'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Log Out'), findsOneWidget);
    });
  });
}
