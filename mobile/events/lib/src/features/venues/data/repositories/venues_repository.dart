import 'package:dio/dio.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/utils/idempotency_utils.dart';
import '../../../home/data/models/event_summary_model.dart';
import '../../../home/data/models/venue_model.dart';

class VenuesRepository {
  final Dio _dio;
  final AppDatabase? _db;

  VenuesRepository(DioClient dioClient, [AppDatabase? database])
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

  Options _idempotentOptions() =>
      Options(headers: {'Idempotency-Key': generateIdempotencyKey()});

  Stream<List<LocalVenue>> watchVenues() {
    if (_db != null) {
      return _db.watchVenues();
    }
    return const Stream.empty();
  }

  Stream<List<LocalVenue>> watchAllVenues() {
    if (_db != null) {
      return _db.watchAllVenues();
    }
    return const Stream.empty();
  }

  Future<List<LocalVenue>> getLocalVenues() async {
    if (_db != null) {
      return _db.getVenues();
    }
    return [];
  }

  Future<List<LocalVenue>> getAllLocalVenues() async {
    if (_db != null) {
      return _db.getAllVenues();
    }
    return [];
  }

  /// List venues for current tenant with optional filters from API
  Future<List<VenueModel>> fetchVenues({
    bool? isActive,
    String? city,
    String? search,
  }) async {
    final queryParams = <String, dynamic>{};
    if (isActive != null) queryParams['is_active'] = isActive;
    if (city != null && city.isNotEmpty) queryParams['city'] = city;
    if (search != null && search.isNotEmpty) queryParams['search'] = search;

    final response = await _dio.get(
      ApiConstants.venues,
      queryParameters: queryParams,
    );
    if (response.statusCode == 200 && response.data != null) {
      final dynamic raw = response.data;
      final List list = raw is Map && raw.containsKey('results')
          ? raw['results'] as List
          : raw as List;
      return list
          .map((e) => VenueModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  /// List events for a specific venue with optional status, pagination, and ordering
  Future<List<EventSummaryModel>> fetchEventsForVenue({
    required int venueId,
    String? status,
    int page = 1,
    int pageSize = 20,
    String ordering = 'date',
  }) async {
    final queryParams = <String, dynamic>{
      'venue': venueId,
      'page': page,
      'page_size': pageSize,
      'ordering': ordering,
    };
    if (status != null && status.isNotEmpty) {
      queryParams['status'] = status;
    }

    final response = await _dio.get(
      ApiConstants.events,
      queryParameters: queryParams,
    );
    if (response.statusCode == 200 && response.data != null) {
      final dynamic raw = response.data;
      final List list = raw is Map && raw.containsKey('results')
          ? raw['results'] as List
          : raw as List;
      return list
          .map((e) => EventSummaryModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  /// Partially update venue
  Future<VenueModel> updateVenue(int id, Map<String, dynamic> data) async {
    final response = await _dio.patch(
      ApiConstants.venueDetail(id),
      data: data,
      options: _idempotentOptions(),
    );
    if (response.statusCode == 200 && response.data != null) {
      await _applyEnvelope(response.data);
      final raw =
          response.data is Map<String, dynamic> && response.data['data'] != null
          ? response.data['data']
          : response.data;
      return VenueModel.fromJson(raw as Map<String, dynamic>);
    }
    throw Exception('Failed to update venue');
  }

  /// Delete venue (returns 409 if linked to events)
  Future<void> deleteVenue(int id) async {
    final response = await _dio.delete(
      ApiConstants.venueDetail(id),
      options: _idempotentOptions(),
    );
    if (response.statusCode == 204 || response.statusCode == 200) {
      if (response.data != null) {
        await _applyEnvelope(response.data);
      } else if (_db != null) {
        await _db.applySyncChanges(
          changes: const {},
          deleted: {
            'venues': [id],
          },
        );
      }
      return;
    }
    throw Exception('Failed to delete venue');
  }

  /// Bulk deletes multiple venues in a single request.
  Future<void> bulkDeleteVenues(List<int> ids) async {
    if (ids.isEmpty) return;

    if (_db != null) {
      await _db.applySyncChanges(
        changes: const {},
        deleted: {'venues': ids},
      );
    }

    final response = await _dio.post(
      ApiConstants.venuesBulkDelete,
      data: {'ids': ids},
      options: _idempotentOptions(),
    );

    if (response.data != null) {
      await _applyEnvelope(response.data);
    }
  }

  /// Bulk archives or activates multiple venues in a single request.
  Future<void> bulkSetArchiveVenues(List<int> ids, bool isActive) async {
    if (ids.isEmpty) return;

    final response = await _dio.post(
      ApiConstants.venuesBulkArchive,
      data: {
        'ids': ids,
        'is_active': isActive,
      },
      options: _idempotentOptions(),
    );

    if (response.data != null) {
      await _applyEnvelope(response.data);
    }
  }

  /// Resolve Google Maps link server-side (SSRF safe, free)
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

  /// Create a new venue for current tenant with location coordinates
  Future<VenueModel> createVenue({
    required String name,
    required String address,
    double? latitude,
    double? longitude,
    String? city,
    int? capacity,
    String? contactPhone,
    String? mapsUrl,
    String? placeId,
    String? mapsSourceUrl,
    String? locationSource,
    List<String>? gates,
  }) async {
    final data = <String, dynamic>{
      'name': name,
      'address': address,
      'latitude': ?latitude,
      'longitude': ?longitude,
      if (city != null && city.isNotEmpty) 'city': city,
      'capacity': ?capacity,
      if (contactPhone != null && contactPhone.isNotEmpty)
        'contact_phone': contactPhone,
      if (mapsUrl != null && mapsUrl.isNotEmpty) 'maps_url': mapsUrl,
      if (placeId != null && placeId.isNotEmpty) 'place_id': placeId,
      if (mapsSourceUrl != null && mapsSourceUrl.isNotEmpty)
        'maps_source_url': mapsSourceUrl,
      if (locationSource != null && locationSource.isNotEmpty)
        'location_source': locationSource,
      if (gates != null && gates.isNotEmpty) 'gates': gates,
    };

    final response = await _dio.post(
      ApiConstants.venues,
      data: data,
      options: _idempotentOptions(),
    );
    if ((response.statusCode == 201 || response.statusCode == 200) &&
        response.data != null) {
      await _applyEnvelope(response.data);
      final raw =
          response.data is Map<String, dynamic> && response.data['data'] != null
          ? response.data['data']
          : response.data;
      return VenueModel.fromJson(raw as Map<String, dynamic>);
    }
    throw Exception('Failed to create venue');
  }
}
