import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:events/l10n/app_localizations_ar.dart';
import 'package:events/l10n/app_localizations_en.dart';
import 'package:events/src/features/home/data/models/venue_model.dart';
import 'package:events/src/features/home/data/models/event_summary_model.dart';
import 'package:events/src/features/venues/data/repositories/venues_repository.dart';
import 'package:events/src/features/venues/presentation/providers/venues_provider.dart';
import 'package:events/src/features/venues/presentation/widgets/venue_details_sheet.dart';
import 'package:events/src/features/venues/presentation/widgets/venue_list_item.dart';

class MockVenuesRepository extends Fake implements VenuesRepository {
  List<VenueModel> venuesToReturn = [];
  Map<int, List<EventSummaryModel>> venueEventsToReturn = {};

  @override
  Future<List<VenueModel>> fetchVenues({
    bool? isActive,
    String? city,
    String? search,
  }) async {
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

  @override
  Future<void> deleteVenue(int id) async {
    venuesToReturn.removeWhere((v) => v.id == id);
  }

  @override
  Future<void> bulkDeleteVenues(List<int> ids) async {
    venuesToReturn.removeWhere((v) => ids.contains(v.id));
  }

  @override
  Future<void> bulkSetArchiveVenues(List<int> ids, bool isActive) async {
    for (final id in ids) {
      final idx = venuesToReturn.indexWhere((v) => v.id == id);
      if (idx != -1) {
        venuesToReturn[idx] = venuesToReturn[idx].copyWith(isActive: isActive);
      }
    }
  }

  @override
  Future<VenueModel> updateVenue(int id, Map<String, dynamic> data) async {
    final idx = venuesToReturn.indexWhere((v) => v.id == id);
    if (idx != -1) {
      final existing = venuesToReturn[idx];
      final updated = existing.copyWith(
        isActive: data['is_active'] as bool? ?? existing.isActive,
      );
      venuesToReturn[idx] = updated;
      return updated;
    }
    throw Exception('Venue not found');
  }
}

void main() {
  group('VenuesProvider & VenueModel Event State Tests', () {
    late MockVenuesRepository mockRepo;
    late VenuesProvider provider;

    setUp(() {
      VenueDetailsSheet.resetShowingState();
      mockRepo = MockVenuesRepository();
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

    testWidgets(
      'VenueDetailsSheet.show provides VenuesProvider and renders without exception',
      (tester) async {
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

        Navigator.of(tester.element(find.byType(VenueDetailsSheet))).pop();
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'VenueDetailsSheet renders direct Directions and Google Maps when venue has location',
      (tester) async {
        const venueWithGps = VenueModel(
          id: 2,
          name: 'Grand Hyatt Hall',
          address: 'King Fahd Rd',
          city: 'Riyadh',
          latitude: 24.7136,
          longitude: 46.6753,
          capacity: 1000,
          eventState: 'upcoming',
          eventsSummary: VenueEventsSummary(upcomingCount: 1, totalCount: 1),
        );

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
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
                            venue: venueWithGps,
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

        await tester.tap(find.text('Open Sheet'));
        await tester.pumpAndSettle();

        expect(find.byType(VenueDetailsSheet), findsOneWidget);
        expect(find.text('Grand Hyatt Hall'), findsOneWidget);

        // Verify direct Directions section in sheet body
        expect(find.text('Google Maps'), findsOneWidget);
        expect(find.text('Apple'), findsOneWidget);
        expect(find.text('Waze'), findsOneWidget);
        expect(find.text('GPS'), findsOneWidget);

        // Verify bottom Directions button exists
        expect(
          find.widgetWithText(ElevatedButton, 'Directions'),
          findsOneWidget,
        );

        Navigator.of(tester.element(find.byType(VenueDetailsSheet))).pop();
        await tester.pumpAndSettle();
      },
    );

    test('App title in English and Arabic resolves to MARASEM and مراسم', () {
      final l10nEn = AppLocalizationsEn();
      final l10nAr = AppLocalizationsAr();

      expect(l10nEn.appTitle, equals('MARASEM'));
      expect(l10nAr.appTitle, equals('مراسم'));
    });

    test('VenuesProvider supports multi-select and deleteSelected', () async {
      mockRepo.venuesToReturn = [
        VenueModel(
          id: 1,
          name: 'Venue Alpha',
          address: 'Tripoli',
          city: 'Tripoli',
          isActive: true,
        ),
        VenueModel(
          id: 2,
          name: 'Venue Beta',
          address: 'Benghazi',
          city: 'Benghazi',
          isActive: true,
        ),
        VenueModel(
          id: 3,
          name: 'Venue Gamma',
          address: 'Misrata',
          city: 'Misrata',
          isActive: true,
        ),
      ];
      await provider.loadVenues();

      expect(provider.isMultiSelectMode, isFalse);
      expect(provider.selectedCount, 0);

      provider.startSelection(1);
      expect(provider.isMultiSelectMode, isTrue);
      expect(provider.isVenueSelected(1), isTrue);

      provider.toggleSelection(2);
      expect(provider.selectedCount, 2);

      provider.selectAll();
      expect(provider.selectedCount, 3);

      provider.clearSelection();
      expect(provider.isMultiSelectMode, isFalse);
      expect(provider.selectedCount, 0);

      provider.toggleSelection(1);
      provider.toggleSelection(3);
      expect(provider.selectedCount, 2);

      final success = await provider.deleteSelected();
      expect(success, isTrue);
      expect(provider.isMultiSelectMode, isFalse);
      expect(provider.selectedCount, 0);
      expect(provider.allVenues.length, 1);
      expect(provider.allVenues.first.id, 2);
    });

    testWidgets(
      'VenueListItem renders checkbox in multi-select mode and triggers onLongPress',
      (tester) async {
        bool longPressed = false;
        bool tapped = false;
        const testVenue = VenueModel(
          id: 42,
          name: 'Al-Naseem Hall',
          address: 'Airport Road',
          city: 'Tripoli',
          capacity: 450,
        );

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: Scaffold(
              body: VenueListItem(
                venue: testVenue,
                isSelected: false,
                isMultiSelectMode: false,
                onTap: () => tapped = true,
                onLongPress: () => longPressed = true,
                onEdit: () {},
                onArchiveToggle: () {},
                onDelete: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Al-Naseem Hall'), findsOneWidget);
        expect(find.byType(Checkbox), findsNothing);
        expect(find.byIcon(Icons.more_vert_rounded), findsOneWidget);

        // Long press triggers onLongPress
        await tester.longPress(find.text('Al-Naseem Hall'));
        await tester.pumpAndSettle();
        expect(longPressed, isTrue);

        // Re-pump in multi-select mode
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: Scaffold(
              body: VenueListItem(
                venue: testVenue,
                isSelected: true,
                isMultiSelectMode: true,
                onTap: () => tapped = true,
                onLongPress: () => longPressed = true,
                onEdit: () {},
                onArchiveToggle: () {},
                onDelete: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Checkbox is now visible, trailing 3 dots popup is hidden
        expect(find.byType(Checkbox), findsOneWidget);
        expect(find.byIcon(Icons.more_vert_rounded), findsNothing);

        // Tap triggers onTap in multi-select mode
        await tester.tap(find.text('Al-Naseem Hall'));
        await tester.pumpAndSettle();
        expect(tapped, isTrue);
      },
    );
  });
}
