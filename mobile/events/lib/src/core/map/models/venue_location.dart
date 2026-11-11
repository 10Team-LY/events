/// Standard model representing a chosen venue location and its provenance.
class VenueLocation {
  final double latitude;
  final double longitude;
  final String source; // 'pin', 'gps', 'link', 'search'
  final String? address;
  final String? placeId;
  final String? mapsSourceUrl;

  const VenueLocation({
    required this.latitude,
    required this.longitude,
    required this.source,
    this.address,
    this.placeId,
    this.mapsSourceUrl,
  });

  VenueLocation copyWith({
    double? latitude,
    double? longitude,
    String? source,
    String? address,
    String? placeId,
    String? mapsSourceUrl,
  }) {
    return VenueLocation(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      source: source ?? this.source,
      address: address ?? this.address,
      placeId: placeId ?? this.placeId,
      mapsSourceUrl: mapsSourceUrl ?? this.mapsSourceUrl,
    );
  }

  Map<String, dynamic> toJson() => {
    'latitude': latitude,
    'longitude': longitude,
    'location_source': source,
    if (address != null) 'address': address,
    if (placeId != null) 'place_id': placeId,
    if (mapsSourceUrl != null) 'maps_source_url': mapsSourceUrl,
  };

  @override
  String toString() => 'VenueLocation($latitude, $longitude, source: $source)';
}

