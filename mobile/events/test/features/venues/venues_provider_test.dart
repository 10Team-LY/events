import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:events/src/features/home/data/models/venue_model.dart';
import 'package:events/src/features/home/data/models/event_summary_model.dart';
import 'package:events/src/features/home/data/repositories/dashboard_repository.dart';
import 'package:events/src/features/venues/presentation/providers/venues_provider.dart';
import 'package:events/src/features/venues/presentation/widgets/venue_details_sheet.dart';

class MockDashboardRepository extends Fake implements DashboardRepository {
  List<VenueModel> venuesToReturn = [];
  Map<int, List<EventSummaryModel>> venueEventsToReturn = {};

  @override
  Future<List<VenueModel>> fetchVenues({bool? isActive, String? city, String? search}) async {
    return venuesToReturn;
  }

  @override
  Future<List<EventSummaryModel>> fetchEventsForVenue({
    required int venueId,
    String? status,
    int page = 1,
    int pageSize = 20,
    String ordering = 'date',
  }) async {
    return venueEventsToReturn[venueId] ?? [];
  }
}

void main() {
  group('VenuesProvider & VenueModel Event State Tests', () {
    late MockDashboardRepository mockRepo;
    late VenuesProvider provider;

    setUp(() {
      mockRepo = MockDashboardRepository();
      provider = VenuesProvider(mockRepo);
    });

    test('VenueModel parses events_summary and event_state from JSON', () {
      final json = {
        'id': 1,
        'name': 'Royal Ballroom',
        'address': 'King Fahd Rd',
        'city': 'Riyadh',
        'latitude': 24.7136,
        'longitude': 46.6753,
        'event_state': 'live',
        'events_summary': {
          'upcoming_count': 3,
          'live_count': 1,
          'total_count': 4,
          'next_event_at': '2026-11-10T18:00:00Z',
        },
      };

      final venue = VenueModel.fromJson(json);
      expect(venue.id, equals(1));
      expect(venue.eventState, equals('live'));
      expect(venue.isLive, isTrue);
      expect(venue.hasEvents, isTrue);
      expect(venue.eventsSummary.upcomingCount, equals(3));
      expect(venue.eventsSummary.liveCount, equals(1));
      expect(venue.eventsSummary.totalCount, equals(4));
      expect(venue.eventsCount, equals(4));
      expect(venue.eventsSummary.nextEventAt, isNotNull);
    });

    test('VenueModel falls back gracefully when events_summary is absent', () {
      final json = {
        'id': 2,
        'name': 'Classic Hall',
        'address': 'Olaya',
        'city': 'Riyadh',
        'latitude': 24.7000,
        'longitude': 46.6800,
        'events_count': 2,
      };

      final venue = VenueModel.fromJson(json);
      expect(venue.eventState, equals('none'));
      expect(venue.isLive, isFalse);
      expect(venue.eventsSummary.totalCount, equals(2));
      expect(venue.hasEvents, isTrue);
    });

    test('VenuesFilter filters by withEvents and noEvents correctly', () async {
      mockRepo.venuesToReturn = [
        const VenueModel(
          id: 1,
          name: 'Venue With Events',
          address: 'A1',
          latitude: 24.1,
          longitude: 46.1,
          eventState: 'upcoming',
          eventsSummary: VenueEventsSummary(upcomingCount: 1, totalCount: 1),
        ),
        const VenueModel(
          id: 2,
          name: 'Empty Venue',
          address: 'A2',
          latitude: 24.2,
          longitude: 46.2,
          eventState: 'none',
          eventsSummary: VenueEventsSummary(totalCount: 0),
        ),
      ];

      await provider.loadVenues();
      expect(provider.allVenues.length, equals(2));

      // Filter: withEvents
      provider.setFilter(VenuesFilter.withEvents);
      expect(provider.filteredVenues.length, equals(1));
      expect(provider.filteredVenues.first.id, equals(1));

      // Filter: noEvents
      provider.setFilter(VenuesFilter.noEvents);
      expect(provider.filteredVenues.length, equals(1));
      expect(provider.filteredVenues.first.id, equals(2));

      // Filter: all
      provider.setFilter(VenuesFilter.all);
      expect(provider.filteredVenues.length, equals(2));
    });

    test('loadVenueEvents caches results and handles invalidation', () async {
      final sampleEvents = [
        EventSummaryModel(
          id: 101,
          title: 'Gala Night',
          date: DateTime(2026, 11, 15, 19, 0),
          status: 'upcoming',
        ),
      ];

      mockRepo.venueEventsToReturn[1] = sampleEvents;

      expect(provider.getEventsForVenue(1), isNull);

      await provider.loadVenueEvents(1);

      expect(provider.getEventsForVenue(1), isNotNull);
      expect(provider.getEventsForVenue(1)!.length, equals(1));
      expect(provider.getEventsForVenue(1)!.first.title, equals('Gala Night'));

      // Invalidate venue 1
      provider.invalidateVenueEvents(1);
      expect(provider.getEventsForVenue(1), isNull);
    });

    testWidgets('VenueDetailsSheet.show provides VenuesProvider and renders without exception', (tester) async {
      const venue = VenueModel(
        id: 1,
        name: 'Royal Ballroom',
        address: 'King Fahd Rd',
        city: 'Riyadh',
        capacity: 500,
        eventState: 'live',
        eventsSummary: VenueEventsSummary(liveCount: 1, totalCount: 1),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<VenuesProvider>.value(
            value: provider,
            child: Builder(
              builder: (context) {
                return Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () {
                        VenueDetailsSheet.show(
                          context,
                          venue: venue,
                          onEdit: () {},
                          onArchiveToggle: () {},
                          onDelete: () {},
                        );
                      },
                      child: const Text('Open Sheet'),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );

      // Tap open button to show the modal bottom sheet
      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      // Verify the sheet opened and found VenuesProvider with no ProviderNotFoundException
      expect(find.byType(VenueDetailsSheet), findsOneWidget);
      expect(find.text('Royal Ballroom'), findsOneWidget);
      expect(find.text('Events at this venue'), findsOneWidget);
    });
  });
}

