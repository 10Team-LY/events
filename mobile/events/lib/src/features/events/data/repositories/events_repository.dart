import 'package:dio/dio.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/utils/idempotency_utils.dart';
import '../../../home/data/models/event_summary_model.dart';
import '../models/guest_model.dart';

class PaginatedEventsResult {
  final List<EventSummaryModel> events;
  final int totalCount;
  final bool hasNext;

  const PaginatedEventsResult({
    required this.events,
    required this.totalCount,
    required this.hasNext,
  });
}

class PaginatedGuestsResult {
  final List<GuestItemModel> guests;
  final int totalCount;
  final bool hasNext;

  const PaginatedGuestsResult({
    required this.guests,
    required this.totalCount,
    required this.hasNext,
  });
}

class EventHasGuestsException implements Exception {
  final String message;
  final int guestsCount;
  const EventHasGuestsException(this.message, this.guestsCount);

  @override
  String toString() => message;
}

class EventsRepository {
  final Dio _dio;
  final AppDatabase? _db;

  EventsRepository(DioClient dioClient, [AppDatabase? database])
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

  /// Fetch paginated events with optional status filter, search, and ordering
  Future<PaginatedEventsResult> fetchEvents({
    String? status,
    String? search,
    int page = 1,
    int pageSize = 15,
    String? ordering,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'page_size': pageSize,
    };
    if (status != null && status.isNotEmpty) {
      queryParams['status'] = status;
    }
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }
    if (ordering != null && ordering.isNotEmpty) {
      queryParams['ordering'] = ordering;
    }

    final response = await _dio.get(
      ApiConstants.events,
      queryParameters: queryParams,
    );

    if (response.statusCode == 200 && response.data != null) {
      final dynamic raw = response.data;
      if (raw is Map<String, dynamic>) {
        final List list = raw['results'] as List? ?? [];
        final count = raw['count'] as int? ?? list.length;
        final hasNext = raw['next'] != null;
        final items = list
            .whereType<Map<String, dynamic>>()
            .map((e) => EventSummaryModel.fromJson(e))
            .toList();
        return PaginatedEventsResult(
          events: items,
          totalCount: count,
          hasNext: hasNext,
        );
      } else if (raw is List) {
        final items = raw
            .whereType<Map<String, dynamic>>()
            .map((e) => EventSummaryModel.fromJson(e))
            .toList();
        return PaginatedEventsResult(
          events: items,
          totalCount: items.length,
          hasNext: false,
        );
      }
    }
    return const PaginatedEventsResult(events: [], totalCount: 0, hasNext: false);
  }

  /// Retrieve single event with full summary
  Future<EventSummaryModel> fetchEvent(int id) async {
    final response = await _dio.get(ApiConstants.eventDetail(id));
    if (response.statusCode == 200 && response.data != null) {
      return EventSummaryModel.fromJson(response.data as Map<String, dynamic>);
    }
    throw Exception('Failed to load event details');
  }

  /// Create new event
  Future<EventSummaryModel> createEvent(Map<String, dynamic> data) async {
    final response = await _dio.post(
      ApiConstants.events,
      data: data,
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

  /// Update existing event
  Future<EventSummaryModel> updateEvent(int id, Map<String, dynamic> data) async {
    final response = await _dio.patch(
      ApiConstants.eventDetail(id),
      data: data,
      options: _idempotentOptions(),
    );
    if (response.statusCode == 200) {
      await _applyEnvelope(response.data);
      final raw = response.data is Map<String, dynamic> && response.data['data'] != null
          ? response.data['data']
          : response.data;
      return EventSummaryModel.fromJson(raw as Map<String, dynamic>);
    }
    throw Exception('Failed to update event');
  }

  /// Cancel an event with optional reason
  Future<EventSummaryModel> cancelEvent(int id, {String? reason}) async {
    final response = await _dio.post(
      ApiConstants.eventCancel(id),
      data: {if (reason != null && reason.isNotEmpty) 'reason': reason},
      options: _idempotentOptions(),
    );
    if (response.statusCode == 200) {
      await _applyEnvelope(response.data);
      final raw = response.data is Map<String, dynamic> && response.data['data'] != null
          ? response.data['data']
          : response.data;
      return EventSummaryModel.fromJson(raw as Map<String, dynamic>);
    }
    throw Exception('Failed to cancel event');
  }

  /// Duplicate an event without guests
  Future<EventSummaryModel> duplicateEvent(int id) async {
    final response = await _dio.post(
      ApiConstants.eventDuplicate(id),
      options: _idempotentOptions(),
    );
    if (response.statusCode == 201 || response.statusCode == 200) {
      await _applyEnvelope(response.data);
      final raw = response.data is Map<String, dynamic> && response.data['data'] != null
          ? response.data['data']
          : response.data;
      return EventSummaryModel.fromJson(raw as Map<String, dynamic>);
    }
    throw Exception('Failed to duplicate event');
  }

  /// Delete event; throws EventHasGuestsException if blocked with 409
  Future<void> deleteEvent(int id) async {
    try {
      final response = await _dio.delete(
        ApiConstants.eventDetail(id),
        options: _idempotentOptions(),
      );
      if (response.statusCode == 204 || response.statusCode == 200) {
        if (response.data != null) {
          await _applyEnvelope(response.data);
        } else if (_db != null) {
          await _db.applySyncChanges(
            changes: const {},
            deleted: {'events': [id]},
          );
        }
        return;
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 409) {
        final data = e.response?.data;
        if (data is Map && data['code'] == 'event_has_guests') {
          final count = data['guests_count'] as int? ?? 1;
          final msg = data['detail'] as String? ??
              'Cannot delete event because guests have already been invited.';
          throw EventHasGuestsException(msg, count);
        }
      }
      rethrow;
    }
  }

  /// Fetch paginated guests for an event
  Future<PaginatedGuestsResult> fetchGuests({
    required int eventId,
    String? rsvpStatus,
    String? search,
    int page = 1,
    int pageSize = 20,
  }) async {
    final queryParams = <String, dynamic>{
      'event': eventId,
      'page': page,
      'page_size': pageSize,
    };
    if (rsvpStatus != null && rsvpStatus.isNotEmpty && rsvpStatus != 'all') {
      queryParams['rsvp_status'] = rsvpStatus;
    }
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }

    final response = await _dio.get(
      ApiConstants.guests,
      queryParameters: queryParams,
    );

    if (response.statusCode == 200 && response.data != null) {
      final dynamic raw = response.data;
      if (raw is Map<String, dynamic>) {
        final List list = raw['results'] as List? ?? [];
        final count = raw['count'] as int? ?? list.length;
        final hasNext = raw['next'] != null;
        final items = list
            .whereType<Map<String, dynamic>>()
            .map((g) => GuestItemModel.fromJson(g))
            .toList();
        return PaginatedGuestsResult(
          guests: items,
          totalCount: count,
          hasNext: hasNext,
        );
      } else if (raw is List) {
        final items = raw
            .whereType<Map<String, dynamic>>()
            .map((g) => GuestItemModel.fromJson(g))
            .toList();
        return PaginatedGuestsResult(
          guests: items,
          totalCount: items.length,
          hasNext: false,
        );
      }
    }
    return const PaginatedGuestsResult(guests: [], totalCount: 0, hasNext: false);
  }

  /// Update guest RSVP manually
  Future<GuestItemModel> updateGuestRsvp(int guestId, String rsvpStatus) async {
    final response = await _dio.patch(
      ApiConstants.guestDetail(guestId),
      data: {'rsvp_status': rsvpStatus},
      options: _idempotentOptions(),
    );
    if (response.statusCode == 200) {
      await _applyEnvelope(response.data);
      final raw = response.data is Map<String, dynamic> && response.data['data'] != null
          ? response.data['data']
          : response.data;
      return GuestItemModel.fromJson(raw as Map<String, dynamic>);
    }
    throw Exception('Failed to update guest RSVP');
  }

  /// Delete a guest
  Future<void> deleteGuest(int guestId) async {
    final response = await _dio.delete(
      ApiConstants.guestDetail(guestId),
      options: _idempotentOptions(),
    );
    if (response.statusCode == 204 || response.statusCode == 200) {
      if (response.data != null) {
        await _applyEnvelope(response.data);
      } else if (_db != null) {
        await _db.applySyncChanges(
          changes: const {},
          deleted: {'event_guests': [guestId]},
        );
      }
      return;
    }
    throw Exception('Failed to delete guest');
  }

  /// Bulk create guests
  Future<BulkCreateResult> bulkCreateGuests({
    required int eventId,
    required List<Map<String, dynamic>> guests,
  }) async {
    final response = await _dio.post(
      ApiConstants.guestsBulkCreate,
      data: {
        'event_id': eventId,
        'guests': guests,
      },
      options: _idempotentOptions(),
    );
    if (response.statusCode == 201 || response.statusCode == 200) {
      await _applyEnvelope(response.data);
      final raw = response.data is Map<String, dynamic> && response.data['data'] != null
          ? response.data['data']
          : response.data;
      return BulkCreateResult.fromJson(raw as Map<String, dynamic>);
    }
    throw Exception('Failed to bulk create guests');
  }
}

