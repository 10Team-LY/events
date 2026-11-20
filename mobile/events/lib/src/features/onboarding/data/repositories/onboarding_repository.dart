import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../home/data/models/event_summary_model.dart';
import '../../../home/data/models/venue_model.dart';
import '../models/onboarding_models.dart';

class OnboardingRepository {
  final Dio _dio;
  final AppDatabase? _db;

  OnboardingRepository(DioClient dioClient, [AppDatabase? database])
      : _dio = dioClient.dio,
        _db = database;

  Future<void> _applyEnvelope(dynamic data) async {
    if (_db == null || data is! Map<String, dynamic>) return;
    final changes = data['changes'];
    final deleted = data['deleted'];
    final cursor = data['cursor'] is int ? data['cursor'] as int : null;
    if (changes is Map<String, dynamic> || deleted is Map<String, dynamic>) {
      await _db.applySyncChanges(
        changes: changes is Map<String, dynamic> ? changes : const {},
        deleted: deleted is Map<String, dynamic> ? deleted : const {},
        cursor: cursor,
      );
    }
  }

  /// Fetch onboarding status for the current tenant
  Future<OnboardingStatusModel> fetchOnboardingStatus() async {
    final response = await _dio.get(ApiConstants.onboardingStatus);
    if (response.statusCode == 200 && response.data != null) {
      return OnboardingStatusModel.fromJson(
        response.data as Map<String, dynamic>,
      );
    }
    throw Exception('Failed to load onboarding status');
  }

  /// Resolve a Google Maps URL server-side (SSRF safe, free)
  Future<Map<String, dynamic>> resolveMapLink(String url) async {
    final response = await _dio.post(
      ApiConstants.venuesResolveMapLink,
      data: {'url': url},
    );
    if (response.statusCode == 200 && response.data != null) {
      return response.data as Map<String, dynamic>;
    }
    throw Exception('Failed to resolve map link');
  }

  /// Create a new venue with mandatory location coordinates
  Future<VenueModel> createVenue({
    required String name,
    required String address,
    required double latitude,
    required double longitude,
    String? city,
    int? capacity,
    String? contactPhone,
    String? placeId,
    String? mapsSourceUrl,
    String locationSource = 'pin',
    String? description,
  }) async {
    final response = await _dio.post(
      ApiConstants.venues,
      data: {
        'name': name,
        'address': address,
        'latitude': latitude,
        'longitude': longitude,
        if (city != null && city.isNotEmpty) 'city': city,
        'capacity': ?capacity,
        if (contactPhone != null && contactPhone.isNotEmpty)
          'contact_phone': contactPhone,
        if (placeId != null && placeId.isNotEmpty) 'place_id': placeId,
        if (mapsSourceUrl != null && mapsSourceUrl.isNotEmpty)
          'maps_source_url': mapsSourceUrl,
        'location_source': locationSource,
        if (description != null && description.isNotEmpty)
          'description': description,
      },
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      await _applyEnvelope(response.data);
      final raw = response.data is Map<String, dynamic> && response.data['data'] != null
          ? response.data['data']
          : response.data;
      final venue = VenueModel.fromJson(raw as Map<String, dynamic>);
      if (_db != null && (response.data is! Map || response.data['changes'] == null)) {
        await _db.upsertVenue(VenuesTableCompanion(
          id: Value(venue.id),
          name: Value(venue.name),
          description: Value(venue.description),
          address: Value(venue.address),
          city: Value(venue.city),
          latitude: Value(venue.latitude),
          longitude: Value(venue.longitude),
          mapsUrl: Value(venue.mapsUrl),
          capacity: Value(venue.capacity),
          contactPhone: Value(venue.contactPhone),
          isActive: Value(venue.isActive),
        ));
      }
      return venue;
    }
    throw Exception('Failed to create venue');
  }

  /// Create an event pre-linked to the chosen venue
  Future<EventSummaryModel> createEvent({
    required String title,
    required DateTime date,
    required int venueId,
    String? description,
  }) async {
    final response = await _dio.post(
      ApiConstants.events,
      data: {
        'title': title,
        'date': date.toIso8601String(),
        'venue': venueId,
        if (description != null && description.isNotEmpty)
          'description': description,
      },
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      await _applyEnvelope(response.data);
      final raw = response.data is Map<String, dynamic> && response.data['data'] != null
          ? response.data['data']
          : response.data;
      return EventSummaryModel.fromJson(raw as Map<String, dynamic>);
    }
    throw Exception('Failed to create event');
  }

  /// Bulk create guests for an event
  Future<BulkGuestResult> bulkCreateGuests({
    required int eventId,
    required List<BulkGuestInput> guests,
  }) async {
    final response = await _dio.post(
      ApiConstants.guestsBulkCreate,
      data: {
        'event_id': eventId,
        'guests': guests.map((g) => g.toJson()).toList(),
      },
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      await _applyEnvelope(response.data);
      return BulkGuestResult.fromJson(response.data as Map<String, dynamic>);
    }
    throw Exception('Failed to create guests');
  }

  /// Create a staff account in the organizer's tenant using the dedicated staff management endpoint
  Future<Map<String, dynamic>> createStaff({
    required String emailOrPhone,
    required String firstName,
    required String lastName,
    String? password,
    List<int>? eventIds,
  }) async {
    final bool isEmail = emailOrPhone.contains('@');
    final fullName = '$firstName $lastName'.trim();
    final response = await _dio.post(
      ApiConstants.staff,
      data: {
        'full_name': fullName,
        if (!isEmail) 'phone_number': emailOrPhone,
        if (isEmail) 'email': emailOrPhone,
        if (eventIds != null && eventIds.isNotEmpty) 'event_ids': eventIds,
      },
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      await _applyEnvelope(response.data);
      return response.data as Map<String, dynamic>;
    }
    throw Exception('Failed to create staff account');
  }

  /// Assign staff user to an event
  Future<void> assignStaffToEvent({
    required int eventId,
    required int staffId,
  }) async {
    final response = await _dio.post(
      ApiConstants.eventAssignStaff(eventId),
      data: {'staff_id': staffId},
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to assign staff to event');
    }
  }
}
