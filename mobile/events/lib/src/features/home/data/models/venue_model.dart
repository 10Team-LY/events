import '../../../../core/database/app_database.dart';

class VenueEventsSummary {
  final int upcomingCount;
  final int liveCount;
  final int totalCount;
  final DateTime? nextEventAt;

  const VenueEventsSummary({
    this.upcomingCount = 0,
    this.liveCount = 0,
    this.totalCount = 0,
    this.nextEventAt,
  });

  factory VenueEventsSummary.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      return DateTime.tryParse(val.toString());
    }

    return VenueEventsSummary(
      upcomingCount: json['upcoming_count'] as int? ?? 0,
      liveCount: json['live_count'] as int? ?? 0,
      totalCount: json['total_count'] as int? ?? 0,
      nextEventAt: parseDate(json['next_event_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'upcoming_count': upcomingCount,
      'live_count': liveCount,
      'total_count': totalCount,
      if (nextEventAt != null) 'next_event_at': nextEventAt!.toIso8601String(),
    };
  }
}

class VenueModel {
  final int id;
  final String name;
  final String description;
  final String address;
  final String city;
  final double? latitude;
  final double? longitude;
  final String mapsUrl;
  final String placeId;
  final String mapsSourceUrl;
  final String locationSource;
  final String? directionsUrlGoogle;
  final String? directionsUrlApple;
  final String? directionsUrlWaze;
  final String? viewUrlGoogle;
  final int? capacity;
  final String contactPhone;
  final List<String> gates;
  final bool isActive;
  final int eventsCount;
  final String eventState;
  final VenueEventsSummary eventsSummary;

  bool get hasLocation => latitude != null && longitude != null;
  bool get hasEvents => eventsSummary.totalCount > 0 || eventState != 'none';
  bool get isLive => eventState == 'live';
  bool get isUpcoming => eventState == 'upcoming';

  const VenueModel({
    required this.id,
    required this.name,
    this.description = '',
    required this.address,
    this.city = '',
    this.latitude,
    this.longitude,
    this.mapsUrl = '',
    this.placeId = '',
    this.mapsSourceUrl = '',
    this.locationSource = '',
    this.directionsUrlGoogle,
    this.directionsUrlApple,
    this.directionsUrlWaze,
    this.viewUrlGoogle,
    this.capacity,
    this.contactPhone = '',
    this.gates = const [],
    this.isActive = true,
    this.eventsCount = 0,
    this.eventState = 'none',
    this.eventsSummary = const VenueEventsSummary(),
  });

  factory VenueModel.fromJson(Map<String, dynamic> json) {
    double? parseCoord(dynamic val) {
      if (val == null) return null;
      if (val is num) return val.toDouble();
      return double.tryParse(val.toString());
    }

    List<String> parseGates(dynamic val) {
      if (val == null) return [];
      if (val is List) return val.map((e) => e.toString()).toList();
      return [];
    }

    final rawEventsCount = json['events_count'] as int? ?? 0;
    final parsedSummary = json['events_summary'] != null && json['events_summary'] is Map<String, dynamic>
        ? VenueEventsSummary.fromJson(json['events_summary'] as Map<String, dynamic>)
        : VenueEventsSummary(totalCount: rawEventsCount);

    return VenueModel(
      id: json['id'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      address: json['address'] as String? ?? '',
      city: json['city'] as String? ?? '',
      latitude: parseCoord(json['latitude']),
      longitude: parseCoord(json['longitude']),
      mapsUrl: json['maps_url'] as String? ?? '',
      placeId: json['place_id'] as String? ?? '',
      mapsSourceUrl: json['maps_source_url'] as String? ?? '',
      locationSource: json['location_source'] as String? ?? '',
      directionsUrlGoogle: json['directions_url_google'] as String?,
      directionsUrlApple: json['directions_url_apple'] as String?,
      directionsUrlWaze: json['directions_url_waze'] as String?,
      viewUrlGoogle: json['view_url_google'] as String?,
      capacity: json['capacity'] as int?,
      contactPhone: json['contact_phone'] as String? ?? '',
      gates: parseGates(json['gates']),
      isActive: json['is_active'] as bool? ?? true,
      eventsCount: parsedSummary.totalCount > 0 ? parsedSummary.totalCount : rawEventsCount,
      eventState: json['event_state'] as String? ?? 'none',
      eventsSummary: parsedSummary,
    );
  }

  factory VenueModel.fromLocal(LocalVenue local, [VenueEventsSummary? summary, String eventState = 'none']) {
    final s = summary ?? const VenueEventsSummary();
    return VenueModel(
      id: local.id,
      name: local.name,
      description: local.description,
      address: local.address,
      city: local.city,
      latitude: local.latitude,
      longitude: local.longitude,
      mapsUrl: local.mapsUrl,
      capacity: local.capacity,
      contactPhone: local.contactPhone,
      isActive: local.isActive,
      eventsCount: s.totalCount,
      eventState: eventState,
      eventsSummary: s,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'address': address,
      'city': city,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      'maps_url': mapsUrl,
      'place_id': placeId,
      'maps_source_url': mapsSourceUrl,
      'location_source': locationSource,
      if (directionsUrlGoogle != null) 'directions_url_google': directionsUrlGoogle,
      if (directionsUrlApple != null) 'directions_url_apple': directionsUrlApple,
      if (directionsUrlWaze != null) 'directions_url_waze': directionsUrlWaze,
      if (viewUrlGoogle != null) 'view_url_google': viewUrlGoogle,
      if (capacity != null) 'capacity': capacity,
      'contact_phone': contactPhone,
      'gates': gates,
      'is_active': isActive,
      'events_count': eventsCount,
      'event_state': eventState,
      'events_summary': eventsSummary.toJson(),
    };
  }

  VenueModel copyWith({
    int? id,
    String? name,
    String? description,
    String? address,
    String? city,
    double? latitude,
    double? longitude,
    String? mapsUrl,
    String? placeId,
    String? mapsSourceUrl,
    String? locationSource,
    String? directionsUrlGoogle,
    String? directionsUrlApple,
    String? directionsUrlWaze,
    String? viewUrlGoogle,
    int? capacity,
    String? contactPhone,
    List<String>? gates,
    bool? isActive,
    int? eventsCount,
    String? eventState,
    VenueEventsSummary? eventsSummary,
  }) {
    return VenueModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      address: address ?? this.address,
      city: city ?? this.city,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      mapsUrl: mapsUrl ?? this.mapsUrl,
      placeId: placeId ?? this.placeId,
      mapsSourceUrl: mapsSourceUrl ?? this.mapsSourceUrl,
      locationSource: locationSource ?? this.locationSource,
      directionsUrlGoogle: directionsUrlGoogle ?? this.directionsUrlGoogle,
      directionsUrlApple: directionsUrlApple ?? this.directionsUrlApple,
      directionsUrlWaze: directionsUrlWaze ?? this.directionsUrlWaze,
      viewUrlGoogle: viewUrlGoogle ?? this.viewUrlGoogle,
      capacity: capacity ?? this.capacity,
      contactPhone: contactPhone ?? this.contactPhone,
      gates: gates ?? this.gates,
      isActive: isActive ?? this.isActive,
      eventsCount: eventsCount ?? this.eventsCount,
      eventState: eventState ?? this.eventState,
      eventsSummary: eventsSummary ?? this.eventsSummary,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is VenueModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
