import 'package:dio/dio.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/utils/idempotency_utils.dart';
import '../models/dashboard_model.dart';
import '../models/event_summary_model.dart';
import '../models/venue_model.dart';
import '../models/task_model.dart';
import '../models/staff_shift_model.dart';
import '../models/sync_models.dart';

class DashboardRepository {
  final Dio _dio;
  final AppDatabase? _db;

  DashboardRepository(DioClient dioClient, [AppDatabase? database])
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

  Options _idempotentOptions() => Options(
        headers: {'Idempotency-Key': generateIdempotencyKey()},
      );

  /// Fetch dashboard metrics and status for the given event (or active event)
  Future<DashboardModel> fetchDashboard({int? eventId}) async {
    final queryParams = <String, dynamic>{};
    if (eventId != null) {
      queryParams['event'] = eventId;
    }

    final response = await _dio.get(
      ApiConstants.eventsDashboard,
      queryParameters: queryParams,
    );

    if (response.statusCode == 200 && response.data != null) {
      return DashboardModel.fromJson(response.data as Map<String, dynamic>);
    }
    throw Exception('Failed to load dashboard data');
  }

  /// List events accessible to current user (scoped by role on backend)
  Future<List<EventSummaryModel>> fetchEvents() async {
    final response = await _dio.get(ApiConstants.events);
    if (response.statusCode == 200 && response.data != null) {
      final dynamic raw = response.data;
      final List list = raw is Map && raw.containsKey('results') ? raw['results'] as List : raw as List;
      return list.map((e) => EventSummaryModel.fromJson(e as Map<String, dynamic>)).toList();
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
      final List list = raw is Map && raw.containsKey('results') ? raw['results'] as List : raw as List;
      return list.map((e) => EventSummaryModel.fromJson(e as Map<String, dynamic>)).toList();
    }
    return [];
  }

  /// List venues for current tenant with optional filters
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
      final List list = raw is Map && raw.containsKey('results') ? raw['results'] as List : raw as List;
      return list.map((e) => VenueModel.fromJson(e as Map<String, dynamic>)).toList();
    }
    return [];
  }

  /// Partially update venue (e.g. archive / restore `is_active` or details)
  Future<VenueModel> updateVenue(int id, Map<String, dynamic> data) async {
    final response = await _dio.patch(
      ApiConstants.venueDetail(id),
      data: data,
      options: _idempotentOptions(),
    );
    if (response.statusCode == 200 && response.data != null) {
      await _applyEnvelope(response.data);
      final raw = response.data is Map<String, dynamic> && response.data['data'] != null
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
          deleted: {'venues': [id]},
        );
      }
      return;
    }
    throw Exception('Failed to delete venue');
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
        'capacity': capacity,
        if (contactPhone != null && contactPhone.isNotEmpty) 'contact_phone': contactPhone,
        if (mapsUrl != null && mapsUrl.isNotEmpty) 'maps_url': mapsUrl,
        if (placeId != null && placeId.isNotEmpty) 'place_id': placeId,
        if (mapsSourceUrl != null && mapsSourceUrl.isNotEmpty) 'maps_source_url': mapsSourceUrl,
        'location_source': locationSource,
        if (description != null && description.isNotEmpty) 'description': description,
      },
      options: _idempotentOptions(),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      await _applyEnvelope(response.data);
      final raw = response.data is Map<String, dynamic> && response.data['data'] != null
          ? response.data['data']
          : response.data;
      return VenueModel.fromJson(raw as Map<String, dynamic>);
    }
    throw Exception('Failed to create venue');
  }

  /// Fetch active staff shift
  Future<StaffShiftModel?> fetchMyShift({int? eventId}) async {
    final queryParams = <String, dynamic>{};
    if (eventId != null) {
      queryParams['event'] = eventId;
    }

    try {
      final response = await _dio.get(
        ApiConstants.staffMyShift,
        queryParameters: queryParams,
      );
      if (response.statusCode == 200 && response.data != null) {
        return StaffShiftModel.fromJson(response.data as Map<String, dynamic>);
      }
    } catch (_) {
      // Staff might not have a shift assigned
    }
    return null;
  }

  /// Toggle task completion status
  Future<TaskModel> toggleTask(int taskId, bool isCompleted) async {
    final response = await _dio.patch(
      ApiConstants.taskDetail(taskId),
      data: {'is_completed': isCompleted},
      options: _idempotentOptions(),
    );
    if (response.statusCode == 200 && response.data != null) {
      await _applyEnvelope(response.data);
      final raw = response.data is Map<String, dynamic> && response.data['data'] != null
          ? response.data['data']
          : response.data;
      return TaskModel.fromJson(raw as Map<String, dynamic>);
    }
    throw Exception('Failed to update task');
  }

  /// Perform online gate check-in for a guest QR ticket
  Future<Map<String, dynamic>> checkInOnline(String qrToken, int companionsCount) async {
    final response = await _dio.post(
      ApiConstants.checkIn,
      data: {
        'qr_token': qrToken,
        'companions_count': companionsCount,
      },
      options: _idempotentOptions(),
    );
    await _applyEnvelope(response.data);
    return response.data as Map<String, dynamic>;
  }

  /// Perform online Event Pass entry recording (atomic headcount)
  Future<Map<String, dynamic>> recordPassEntryOnline({
    required String passToken,
    int partySize = 1,
    String source = 'scan',
    String gateName = '',
    String deviceInfo = 'Gate Scanner',
    bool confirmOverride = false,
    String? idempotencyKey,
  }) async {
    final response = await _dio.post(
      ApiConstants.checkIn,
      data: {
        'pass_token': passToken,
        'party_size': partySize,
        'source': source,
        'gate_name': gateName,
        'device_info': deviceInfo,
        'confirm_override': confirmOverride,
      },
      options: Options(
        headers: {
          'Idempotency-Key': idempotencyKey ?? generateIdempotencyKey(),
        },
      ),
    );
    await _applyEnvelope(response.data);
    return response.data as Map<String, dynamic>;
  }

  /// Undo a check-in
  Future<Map<String, dynamic>> undoCheckIn({int? guestId, String? qrToken}) async {
    final response = await _dio.post(
      ApiConstants.checkInUndo,
      data: {
        'guest_id': ?guestId,
        'qr_token': ?qrToken,
      },
      options: _idempotentOptions(),
    );
    await _applyEnvelope(response.data);
    return response.data as Map<String, dynamic>;
  }

  /// Batch sync offline check-ins
  Future<List<SyncResultItem>> syncOfflineScans(List<SyncItemPayload> scans) async {
    if (scans.isEmpty) return [];

    final response = await _dio.post(
      ApiConstants.checkInSync,
      data: {
        'scans': scans.map((s) => s.toJson()).toList(),
      },
      options: _idempotentOptions(),
    );

    if (response.statusCode == 200 && response.data != null) {
      await _applyEnvelope(response.data);
      final raw = response.data as Map<String, dynamic>;
      final innerData = raw['data'] is Map<String, dynamic> ? raw['data'] as Map<String, dynamic> : raw;
      final resultsList = innerData['results'] as List? ?? [];
      return resultsList.map((e) => SyncResultItem.fromJson(e as Map<String, dynamic>)).toList();
    }
    throw Exception('Failed to synchronize scans');
  }

  /// Gate staff guest lookup by name or phone
  Future<List<GuestLookupItem>> lookupGuests({required int eventId, required String query}) async {
    final response = await _dio.get(
      ApiConstants.guestLookup,
      queryParameters: {
        'event': eventId,
        'q': query,
      },
    );

    if (response.statusCode == 200 && response.data != null) {
      final List list = response.data is List ? response.data as List : (response.data['results'] as List? ?? []);
      return list.map((e) => GuestLookupItem.fromJson(e as Map<String, dynamic>)).toList();
    }
    return [];
  }

  /// Create a new event
  Future<EventSummaryModel> createEvent({
    required String title,
    required DateTime date,
    String? venueName,
    String? venueAddress,
    int? venueId,
  }) async {
    final response = await _dio.post(
      ApiConstants.events,
      data: {
        'title': title,
        'date': date.toIso8601String(),
        if (venueName != null && venueName.isNotEmpty) 'venue_name': venueName,
        if (venueAddress != null && venueAddress.isNotEmpty) 'venue_address': venueAddress,
        'venue': venueId,
      },
      options: _idempotentOptions(),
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

  /// Fetch GeoJSON FeatureCollection of tenant venues for map overlays
  Future<Map<String, dynamic>> fetchVenuesGeoJson({String? bbox}) async {
    final queryParams = <String, dynamic>{};
    if (bbox != null && bbox.isNotEmpty) {
      queryParams['bbox'] = bbox;
    }

    final response = await _dio.get(
      ApiConstants.venuesMap,
      queryParameters: queryParams,
    );

    if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
      return response.data as Map<String, dynamic>;
    }
    return {"type": "FeatureCollection", "features": []};
  }

  /// Proxy search places via Photon with cancelation token support
  Future<Map<String, dynamic>> searchPlaces(
    String query, {
    double? lat,
    double? lng,
    int limit = 5,
    CancelToken? cancelToken,
  }) async {
    final queryParams = <String, dynamic>{
      'q': query,
      'limit': limit,
    };
    if (lat != null && lng != null) {
      queryParams['lat'] = lat;
      queryParams['lng'] = lng;
    }

    try {
      final response = await _dio.get(
        ApiConstants.geoSearch,
        queryParameters: queryParams,
        cancelToken: cancelToken,
      );

      if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        rethrow;
      }
    } catch (_) {}

    return {"results": [], "degraded": true};
  }
}
