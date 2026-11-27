import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/features/events/presentation/widgets/event_card.dart';
import 'package:events/src/features/home/data/models/event_summary_model.dart';
import 'package:events/src/features/home/data/models/venue_model.dart';
import 'package:material_ui/material_ui.dart';

Widget createTestWidget(Widget child) {
  return MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  );
}

void main() {
  group('EventCard Widget Tests', () {
    final testVenue = VenueModel(
      id: 1,
      name: 'Riyadh Grand Hall',
      city: 'Riyadh',
      address: 'King Fahd Rd',
      latitude: 24.7136,
      longitude: 46.6753,
    );

    testWidgets('renders event title, venue, status, and expected guests', (
      tester,
    ) async {
      final event = EventSummaryModel(
        id: 1,
        title: 'Tech Gala 2026',
        date: DateTime.now().add(const Duration(days: 3, hours: 2)),
        status: 'upcoming',
        venueName: 'Riyadh Grand Hall',
        venue: testVenue,
        expectedGuests: 150,
        guestCount: 20,
        guestSummary: const GuestSummaryModel(
          totalPeople: 25,
          invitedCount: 20,
          confirmed: 15,
          declined: 3,
          pending: 2,
        ),
      );

      await tester.pumpWidget(
        createTestWidget(EventCard(event: event, isOwner: true)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tech Gala 2026'), findsOneWidget);
      expect(find.textContaining('Riyadh Grand Hall'), findsOneWidget);
      expect(find.text('Upcoming'), findsOneWidget);
      expect(find.text('25 / 150 expected'), findsOneWidget);
      // Segmented bar legend counts
      expect(find.text('15'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('hides overflow menu when isOwner is false (staff mode)', (
      tester,
    ) async {
      final event = EventSummaryModel(
        id: 2,
        title: 'Staff Only View',
        date: DateTime.now().add(const Duration(hours: 4)),
        status: 'live',
        venueName: 'Riyadh Grand Hall',
        guestCount: 0,
      );

      await tester.pumpWidget(
        createTestWidget(EventCard(event: event, isOwner: false)),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.more_vert_rounded), findsNothing);
      expect(find.text('Live'), findsOneWidget);
    });

    testWidgets('displays warning tag when detailsChangedAfterInvite is true', (
      tester,
    ) async {
      final event = EventSummaryModel(
        id: 3,
        title: 'Rescheduled Gala',
        date: DateTime.now().add(const Duration(days: 5)),
        status: 'upcoming',
        venueName: 'Riyadh Grand Hall',
        guestCount: 10,
        detailsChangedAfterInvite: true,
      );

      await tester.pumpWidget(
        createTestWidget(EventCard(event: event, isOwner: true)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Guests need an update'), findsOneWidget);
    });
  });
}
