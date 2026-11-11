import 'package:flutter_test/flutter_test.dart';
import 'package:events/src/core/map/models/venue_location.dart';

void main() {
  group('VenueLocation Model', () {
    test('serializes to JSON correctly with all fields', () {
      const loc = VenueLocation(
        latitude: 24.713600,
        longitude: 46.675300,
        source: 'gps',
        address: 'King Fahd Road',
        placeId: 'ChIJ123',
        mapsSourceUrl: 'https://maps.google.com/?q=24.7136,46.6753',
      );

      final json = loc.toJson();
      expect(json['latitude'], equals(24.713600));
      expect(json['longitude'], equals(46.675300));
      expect(json['location_source'], equals('gps'));
      expect(json['address'], equals('King Fahd Road'));
      expect(json['place_id'], equals('ChIJ123'));
      expect(json['maps_source_url'], equals('https://maps.google.com/?q=24.7136,46.6753'));
    });

    test('omits null optional fields in JSON', () {
      const loc = VenueLocation(
        latitude: 21.543300,
        longitude: 39.172800,
        source: 'pin',
      );

      final json = loc.toJson();
      expect(json['latitude'], equals(21.543300));
      expect(json['longitude'], equals(39.172800));
      expect(json['location_source'], equals('pin'));
      expect(json.containsKey('address'), isFalse);
      expect(json.containsKey('place_id'), isFalse);
      expect(json.containsKey('maps_source_url'), isFalse);
    });

    test('copyWith updates specified fields only', () {
      const loc = VenueLocation(
        latitude: 24.713600,
        longitude: 46.675300,
        source: 'pin',
      );

      final updated = loc.copyWith(
        source: 'search',
        address: 'Al Olaya Street',
      );

      expect(updated.latitude, equals(24.713600));
      expect(updated.longitude, equals(46.675300));
      expect(updated.source, equals('search'));
      expect(updated.address, equals('Al Olaya Street'));
    });
  });
}

