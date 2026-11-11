import 'package:dio/dio.dart';
import '../../../../core/network/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../home/data/models/event_summary_model.dart';
import '../../../home/data/models/venue_model.dart';
import '../models/onboarding_models.dart';

class OnboardingRepository {
  final Dio _dio;

  OnboardingRepository(DioClient dioClient) : _dio = dioClient.dio;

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
      return VenueModel.fromJson(response.data as Map<String, dynamic>);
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
      return EventSummaryModel.fromJson(response.data as Map<String, dynamic>);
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
