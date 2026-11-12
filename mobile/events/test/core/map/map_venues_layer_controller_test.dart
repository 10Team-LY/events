import 'package:flutter_test/flutter_test.dart';
import 'package:events/src/core/map/controllers/map_venues_layer_controller.dart';
import 'package:events/src/core/map/utils/map_pin_bitmap_generator.dart';
import 'package:events/src/features/home/data/models/venue_model.dart';

void main() {
  group('MapVenuesLayerController GeoJSON Tests', () {
    test('buildGeoJson generates valid RFC 7946 GeoJSON with flat primitive properties', () {
      final venues = [
        const VenueModel(
          id: 1,
          name: 'Al-Faisaliah Hall',
          city: 'Riyadh',
          address: 'King Fahd Rd',
          latitude: 24.6901,
          longitude: 46.6853,
          capacity: 800,
          isActive: true,
          eventState: 'none',
        ),
        const VenueModel(
          id: 2,
          name: 'Kingdom Ballroom',
          city: 'Riyadh',
          address: 'Olaya St',
          latitude: 24.7115,
          longitude: 46.6744,
          capacity: 1200,
          isActive: true,
          eventState: 'upcoming',
        ),
        const VenueModel(
          id: 3,
          name: 'Live Arena',
          city: 'Jeddah',
          address: 'Corniche Rd',
          latitude: 21.5433,
          longitude: 39.1728,
          capacity: 2500,
          isActive: true,
          eventState: 'live',
        ),
        const VenueModel(
          id: 4,
          name: 'Unlocated Venue',
          city: 'Dammam',
          address: 'Main St',
          latitude: null,
          longitude: null,
        ),
        const VenueModel(
          id: 5,
          name: 'Zero Coordinate Venue',
          city: 'Dammam',
          address: 'Main St',
          latitude: 0.0,
          longitude: 0.0,
        ),
        const VenueModel(
          id: 6,
          name: 'Archived Hall',
          city: 'Riyadh',
          address: 'Airport Rd',
          latitude: 24.7000,
          longitude: 46.7000,
          isActive: false,
        ),
      ];

      final geoJson = MapVenuesLayerController.buildGeoJson(venues, selectedVenueId: 3);

      expect(geoJson['type'], 'FeatureCollection');
      final features = geoJson['features'] as List<Map<String, dynamic>>;
      // Venues 4 and 5 must be excluded due to invalid coordinates
      expect(features.length, 4);

      // Verify coordinate order is strictly [longitude, latitude]
      final feature1 = features.firstWhere((f) => f['id'] == 1);
      final coords1 = (feature1['geometry'] as Map<String, dynamic>)['coordinates'] as List<double>;
      expect(coords1[0], 46.6853); // Longitude first
      expect(coords1[1], 24.6901); // Latitude second

      // Verify all properties are strictly flat primitives (String, num, bool)
      for (final f in features) {
        final props = f['properties'] as Map<String, dynamic>;
        for (final entry in props.entries) {
          final val = entry.value;
          final isPrimitive = val is String || val is num || val is bool || val == null;
          expect(
            isPrimitive,
            isTrue,
            reason: 'Property "${entry.key}" must be a primitive type, but got ${val.runtimeType}',
          );
        }
      }

      // Check pin icon assignment
      expect(feature1['properties']['icon'], MapPinBitmapGenerator.pinAmber);

      final feature2 = features.firstWhere((f) => f['id'] == 2);
      expect(feature2['properties']['icon'], MapPinBitmapGenerator.pinUpcoming);
      expect(feature2['properties']['event_state'], 'upcoming');
      expect(feature2['properties']['has_events'], 1);

      // Venue 3 is selected AND live
      final feature3 = features.firstWhere((f) => f['id'] == 3);
      expect(feature3['properties']['icon'], MapPinBitmapGenerator.pinLiveSelected);
      expect(feature3['properties']['is_selected'], true);
      expect(feature3['properties']['event_state'], 'live');

      // Venue 6 is archived
      final feature6 = features.firstWhere((f) => f['id'] == 6);
      expect(feature6['properties']['icon'], MapPinBitmapGenerator.pinArchived);
    });

    test('calculateBounds calculates accurate bounding box with padding', () {
      final venues = [
        const VenueModel(
          id: 1,
          name: 'Point A',
          address: 'A St',
          city: 'City A',
          latitude: 24.0,
          longitude: 46.0,
        ),
        const VenueModel(
          id: 2,
          name: 'Point B',
          address: 'B St',
          city: 'City B',
          latitude: 25.0,
          longitude: 47.0,
        ),
      ];

      final bounds = MapVenuesLayerController.calculateBounds(venues);
      expect(bounds, isNotNull);
      expect(bounds!.southwest.latitude, 24.0);
      expect(bounds.southwest.longitude, 46.0);
      expect(bounds.northeast.latitude, 25.0);
      expect(bounds.northeast.longitude, 47.0);
    });

    test('isValidCoordinate validates coordinates correctly', () {
      expect(MapVenuesLayerController.isValidCoordinate(24.7, 46.6), isTrue);
      expect(MapVenuesLayerController.isValidCoordinate(null, 46.6), isFalse);
      expect(MapVenuesLayerController.isValidCoordinate(24.7, null), isFalse);
      expect(MapVenuesLayerController.isValidCoordinate(0.0, 0.0), isFalse);
      expect(MapVenuesLayerController.isValidCoordinate(95.0, 46.6), isFalse);
      expect(MapVenuesLayerController.isValidCoordinate(24.7, 190.0), isFalse);
    });

    test('label layer filters prevent duplicate labels for selected venues', () {
      // Unclustered labels filter must explicitly exclude selected venues
      expect(
        MapVenuesLayerController.unclusteredLabelsFilter,
        contains(equals(['!=', ['get', 'is_selected'], true])),
      );

      // Selected labels filter must explicitly match selected venues
      expect(
        MapVenuesLayerController.selectedLabelsFilter,
        contains(equals(['==', ['get', 'is_selected'], true])),
      );

      // Both must filter out cluster points
      expect(
        MapVenuesLayerController.unclusteredLabelsFilter,
        contains(equals(['!', ['has', 'point_count']])),
      );
      expect(
        MapVenuesLayerController.selectedLabelsFilter,
        contains(equals(['!', ['has', 'point_count']])),
      );
    });
  });
}
