import 'package:dio/dio.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/sync/outbox_service.dart';
import '../../../../core/utils/idempotency_utils.dart';
import '../../../home/data/models/event_summary_model.dart';
import '../../../guests/data/models/table_model.dart';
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

class VenueConflictException implements Exception {
  final String message;
  final Map<String, dynamic>? conflictingEvent;
  final List<Map<String, dynamic>> nextAvailableSlots;

  const VenueConflictException(
    this.message, {
    this.conflictingEvent,
    this.nextAvailableSlots = const [],
  });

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

  /// Submits the entire wizard atomically in one single request.
  Future<EventSummaryModel> submitWizardAtomic(
    Map<String, dynamic> payload, {
    required String draftId,
  }) async {
    try {
      final response = await _dio.post(
        ApiConstants.eventWizardSubmit,
        data: payload,
        options: Options(
          headers: {'Idempotency-Key': draftId},
        ),
      );
      if ((response.statusCode == 200 || response.statusCode == 201) && response.data != null) {
        await _applyEnvelope(response.data);
        final raw = response.data is Map<String, dynamic> && response.data['data'] != null
            ? response.data['data']
            : response.data;
        return EventSummaryModel.fromJson(raw as Map<String, dynamic>);
      }
      throw Exception('Failed to submit event wizard');
    } on DioException catch (e) {
      if (e.response?.statusCode == 409) {
        final data = e.response?.data;
        if (data is Map && data['code'] == 'venue_conflict') {
          final msg = data['detail']?.toString() ?? 'Venue conflict detected.';
          final nextSlots = data['next_available_slots'] is List
              ? List<Map<String, dynamic>>.from(data['next_available_slots'])
              : <Map<String, dynamic>>[];
          throw VenueConflictException(msg, nextAvailableSlots: nextSlots);
        }
      }
      rethrow;
    }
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

  /// Bulk deletes multiple events with 0 guests in a single request.
  Future<void> bulkDeleteEvents(List<int> ids) async {
    if (ids.isEmpty) return;

    if (_db != null) {
      await _db.applySyncChanges(
        changes: const {},
        deleted: {'events': ids},
      );
    }

    final response = await _dio.post(
      ApiConstants.eventsBulkDelete,
      data: {'ids': ids},
      options: _idempotentOptions(),
    );

    if (response.data != null) {
      await _applyEnvelope(response.data);
    }
  }

  /// Bulk cancels multiple events in a single request.
  Future<void> bulkCancelEvents(List<int> ids, [String? reason]) async {
    if (ids.isEmpty) return;

    final response = await _dio.post(
      ApiConstants.eventsBulkCancel,
      data: {
        'ids': ids,
        if (reason != null && reason.isNotEmpty) 'reason': reason,
      },
      options: _idempotentOptions(),
    );

    if (response.data != null) {
      await _applyEnvelope(response.data);
    }
  }

  /// Publishes a draft event with venue conflict detection.
  Future<Map<String, dynamic>> publishEvent(int id) async {
    try {
      final response = await _dio.post(
        ApiConstants.eventPublish(id),
        options: _idempotentOptions(),
      );
      if (response.statusCode == 200 && response.data != null) {
        await _applyEnvelope(response.data);
        final raw = response.data is Map<String, dynamic> && response.data['data'] != null
            ? response.data['data']
            : response.data;
        final warnings = response.data is Map<String, dynamic> && response.data['warnings'] is List
            ? List<Map<String, dynamic>>.from(response.data['warnings'])
            : <Map<String, dynamic>>[];
        return {
          'event': EventSummaryModel.fromJson(raw as Map<String, dynamic>),
          'warnings': warnings,
        };
      }
      throw Exception('Failed to publish event');
    } on DioException catch (e) {
      if (e.response?.statusCode == 409) {
        final data = e.response?.data;
        if (data is Map && data['code'] == 'venue_conflict') {
          final msg = data['detail']?.toString() ?? 'Venue conflict detected.';
          final confEv = data['conflicting_event'] as Map<String, dynamic>?;
          final nextSlots = data['next_available_slots'] is List
              ? List<Map<String, dynamic>>.from(data['next_available_slots'])
              : <Map<String, dynamic>>[];
          throw VenueConflictException(msg, conflictingEvent: confEv, nextAvailableSlots: nextSlots);
        }
      }
      rethrow;
    }
  }

  /// Batch checks venue availability for a time window.
  Future<List<Map<String, dynamic>>> fetchVenueAvailability({
    required DateTime startsAt,
    required DateTime endsAt,
  }) async {
    final response = await _dio.get(
      ApiConstants.venuesAvailability,
      queryParameters: {
        'starts_at': startsAt.toIso8601String(),
        'ends_at': endsAt.toIso8601String(),
      },
    );
    if (response.statusCode == 200 && response.data is List) {
      return List<Map<String, dynamic>>.from(response.data as List);
    }
    return [];
  }

  /// Fetches suggested staff assignments for an event.
  Future<List<Map<String, dynamic>>> fetchStaffSuggestions(int eventId) async {
    final response = await _dio.get(ApiConstants.eventStaffSuggestions(eventId));
    if (response.statusCode == 200 && response.data is List) {
      return List<Map<String, dynamic>>.from(response.data as List);
    }
    return [];
  }

  /// Atomically replaces staff assignments for an event.
  Future<List<Map<String, dynamic>>> updateEventStaff(
    int eventId,
    List<Map<String, dynamic>> staffItems,
  ) async {
    final response = await _dio.put(
      ApiConstants.eventStaff(eventId),
      data: staffItems,
      options: _idempotentOptions(),
    );
    if (response.statusCode == 200 && response.data != null) {
      await _applyEnvelope(response.data);
      if (response.data is Map && response.data['warnings'] is List) {
        return List<Map<String, dynamic>>.from(response.data['warnings']);
      }
      return [];
    }
    throw Exception('Failed to update event staff');
  }

  /// Fetches all tables for an event.
  Future<List<TableModel>> fetchTables(int eventId) async {
    final response = await _dio.get(
      ApiConstants.tables,
      queryParameters: {'event': eventId},
    );
    if (response.statusCode == 200 && response.data != null) {
      final dynamic raw = response.data;
      final List list = (raw is Map ? raw['results'] : raw) as List? ?? [];
      return list
          .whereType<Map<String, dynamic>>()
          .map((t) => TableModel.fromJson(t))
          .toList();
    }
    return [];
  }

  /// Batch generates tables for an event.
  Future<void> generateTables(
    int eventId, {
    required int count,
    required int capacity,
    int startNumber = 1,
    String shape = 'round',
    String zone = '',
  }) async {
    final response = await _dio.post(
      ApiConstants.eventGenerateTables(eventId),
      data: {
        'count': count,
        'capacity': capacity,
        'start_number': startNumber,
        'shape': shape,
        'zone': zone,
      },
      options: _idempotentOptions(),
    );
    if (response.data != null) {
      await _applyEnvelope(response.data);
    }
  }

  /// Copies table layout from source event.
  Future<void> copyTablesFromEvent(int targetEventId, int sourceEventId) async {
    final response = await _dio.post(
      ApiConstants.eventCopyTables(targetEventId),
      data: {'source_event_id': sourceEventId},
      options: _idempotentOptions(),
    );
    if (response.data != null) {
      await _applyEnvelope(response.data);
    }
  }

  /// Runs deterministic auto-seating algorithm.
  Future<Map<String, dynamic>> autoSeatGuests(
    int eventId, {
    String mode = 'balanced',
    bool keepGroups = true,
    int spareSeats = 0,
    bool onlyUnseated = true,
    bool dryRun = false,
    int? planVersion,
  }) async {
    final response = await _dio.post(
      ApiConstants.eventAutoSeat(eventId),
      data: {
        'mode': mode,
        'keep_groups': keepGroups,
        'spare_seats': spareSeats,
        'only_unseated': onlyUnseated,
        'dry_run': dryRun,
        'plan_version': ?planVersion,
      },
      options: _idempotentOptions(),
    );
    if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
      return response.data as Map<String, dynamic>;
    }
    throw Exception('Failed to run auto-seating');
  }

  /// Unseats all non-locked guests for an event.
  Future<void> clearSeating(int eventId) async {
    await _dio.post(
      ApiConstants.eventClearSeating(eventId),
      options: _idempotentOptions(),
    );
  }

  /// Atomically moves guests between tables.
  Future<Map<String, dynamic>> moveGuests(
    List<int> guestIds,
    int? tableId, {
    bool force = false,
  }) async {
    final response = await _dio.post(
      ApiConstants.guestsMove,
      data: {
        'guest_ids': guestIds,
        'table_id': tableId,
        'force': force,
      },
      options: _idempotentOptions(),
    );
    if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
      return response.data as Map<String, dynamic>;
    }
    throw Exception('Failed to move guests');
  }

  /// Toggles guest seat lock.
  Future<bool> toggleGuestLock(int guestId) async {
    final response = await _dio.post(
      ApiConstants.guestToggleLock(guestId),
      options: _idempotentOptions(),
    );
    if (response.statusCode == 200 && response.data is Map) {
      return response.data['seat_locked'] as bool? ?? false;
    }
    return false;
  }

  /// Fetches events in a specific date range outside standard sync window and upserts to Drift.
  /// Records the range in `LoadedRangesTable` so it is never fetched again.
  Future<void> fetchAndCacheRange({
    required DateTime from,
    required DateTime to,
  }) async {
    if (_db == null) return;
    final alreadyLoaded = await _db.isRangeLoaded(from, to);
    if (alreadyLoaded) return;

    try {
      final response = await _dio.get(
        ApiConstants.events,
        queryParameters: {
          'starts_after': from.toUtc().toIso8601String(),
          'starts_before': to.toUtc().toIso8601String(),
          'page_size': 100,
        },
      );

      if (response.statusCode == 200 && response.data != null) {
        final dynamic raw = response.data;
        List results = [];
        if (raw is Map<String, dynamic> && raw['results'] is List) {
          results = raw['results'] as List;
        } else if (raw is List) {
          results = raw;
        }

        if (results.isNotEmpty) {
          await _db.applySyncChanges(
            changes: {'events': results},
            deleted: const {},
          );
        }
        await _db.recordLoadedRange(from, to);
      }
    } catch (_) {
      // Offline or network error: caller will show local data + not downloaded notice
      rethrow;
    }
  }

  /// Updates Event.invitation_config on server and reconciles Drift envelope.
  Future<void> updateEventInvitationConfig(
    int eventId,
    Map<String, dynamic> config,
  ) async {
    final response = await _dio.patch(
      ApiConstants.eventDetail(eventId),
      data: {'invitation_config': config},
      options: _idempotentOptions(),
    );
    await _applyEnvelope(response.data);
  }

  /// Updates an EventPass (quota, validity window, label) and reconciles Drift.
  Future<void> updatePass(
    int passId, {
    int? quota,
    bool clearQuota = false,
    DateTime? validFrom,
    DateTime? validUntil,
    String? label,
  }) async {
    final payload = <String, dynamic>{};
    if (clearQuota) {
      payload['quota'] = null;
    } else if (quota != null) {
      payload['quota'] = quota;
    }
    if (validFrom != null) payload['valid_from'] = validFrom.toUtc().toIso8601String();
    if (validUntil != null) payload['valid_until'] = validUntil.toUtc().toIso8601String();
    if (label != null) payload['label'] = label;

    final response = await _dio.patch(
      ApiConstants.eventPassDetail(passId),
      data: payload,
      options: _idempotentOptions(),
    );
    await _applyEnvelope(response.data);
  }

  /// Rotates an EventPass token (old token saved in previous_token) and reconciles Drift.
  Future<void> rotatePass(int passId) async {
    final response = await _dio.post(
      ApiConstants.eventPassRotate(passId),
      options: _idempotentOptions(),
    );
    await _applyEnvelope(response.data);
  }

  /// Permanently revokes an EventPass and reconciles Drift.
  Future<void> revokePass(int passId) async {
    final response = await _dio.post(
      ApiConstants.eventPassRevoke(passId),
      options: _idempotentOptions(),
    );
    await _applyEnvelope(response.data);
  }

  /// Marks an EventPass card as sent; falls back to OutboxService when offline.
  Future<void> markPassSent(
    int passId, {
    OutboxService? outbox,
  }) async {
    try {
      final response = await _dio.post(
        ApiConstants.eventPassMarkSent(passId),
        options: _idempotentOptions(),
      );
      await _applyEnvelope(response.data);
    } on DioException catch (e) {
      if (outbox != null &&
          (e.type == DioExceptionType.connectionError ||
              e.type == DioExceptionType.connectionTimeout ||
              e.response == null)) {
        await outbox.enqueueMutation(
          endpoint: ApiConstants.eventPassMarkSent(passId),
          httpMethod: 'POST',
          payload: const {},
        );
        return;
      }
      rethrow;
    }
  }
}

