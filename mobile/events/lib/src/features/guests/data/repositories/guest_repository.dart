import 'package:dio/dio.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/utils/idempotency_utils.dart';
import '../models/guest_facet_counts.dart';
import '../models/guest_model.dart';
import '../models/table_model.dart';

class PaginatedGuestsResponse {
  final List<GuestItemModel> guests;
  final int totalCount;
  final bool hasNext;
  final GuestFacetCounts facets;
  final GuestPeopleTotals peopleTotals;

  const PaginatedGuestsResponse({
    required this.guests,
    required this.totalCount,
    required this.hasNext,
    this.facets = const GuestFacetCounts(),
    this.peopleTotals = const GuestPeopleTotals(),
  });
}

class BulkActionResult {
  final int done;
  final int skipped;
  final List<Map<String, dynamic>> failed;

  const BulkActionResult({
    required this.done,
    required this.skipped,
    this.failed = const [],
  });

  factory BulkActionResult.fromJson(Map<String, dynamic> json) {
    return BulkActionResult(
      done: json['done'] as int? ?? 0,
      skipped: json['skipped'] as int? ?? 0,
      failed: (json['failed'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .toList(),
    );
  }
}

class CopyGuestsResult {
  final int copiedCount;
  final int duplicatesCount;
  final int totalSource;

  const CopyGuestsResult({
    required this.copiedCount,
    required this.duplicatesCount,
    required this.totalSource,
  });

  factory CopyGuestsResult.fromJson(Map<String, dynamic> json) {
    return CopyGuestsResult(
      copiedCount: json['copied_count'] as int? ?? 0,
      duplicatesCount: json['duplicates_count'] as int? ?? 0,
      totalSource: json['total_source'] as int? ?? 0,
    );
  }
}

class TableHasGuestsException implements Exception {
  final String message;
  final int guestsCount;
  const TableHasGuestsException(this.message, this.guestsCount);

  @override
  String toString() => message;
}

class GuestRepository {
  final Dio _dio;
  final AppDatabase? _db;

  GuestRepository(DioClient dioClient, [AppDatabase? database])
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

  /// Fetch paginated guests with full filtering, facets, and people totals
  Future<PaginatedGuestsResponse> fetchGuests({
    int? eventId,
    String? rsvpStatus,
    String? inviteStatus,
    String? table,
    bool? hasCompanions,
    bool? isCheckedIn,
    bool? needsFixing,
    String? search,
    String? ordering,
    int page = 1,
    int pageSize = 20,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'page_size': pageSize,
    };
    if (eventId != null && eventId > 0) {
      queryParams['event'] = eventId;
    }
    if (rsvpStatus != null && rsvpStatus.isNotEmpty && rsvpStatus != 'all') {
      queryParams['rsvp_status'] = rsvpStatus;
    }
    if (inviteStatus != null && inviteStatus.isNotEmpty && inviteStatus != 'all') {
      queryParams['invite_status'] = inviteStatus;
    }
    if (table != null && table.isNotEmpty && table != 'all') {
      queryParams['table'] = table;
    }
    if (hasCompanions != null) {
      queryParams['has_companions'] = hasCompanions;
    }
    if (isCheckedIn != null) {
      queryParams['is_checked_in'] = isCheckedIn;
    }
    if (needsFixing != null) {
      queryParams['needs_fixing'] = needsFixing;
    }
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }
    if (ordering != null && ordering.isNotEmpty) {
      queryParams['ordering'] = ordering;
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
        final facets = GuestFacetCounts.fromJson(raw['facets'] as Map<String, dynamic>?);
        final peopleTotals = GuestPeopleTotals.fromJson(raw['people_totals'] as Map<String, dynamic>?);

        final items = list
            .whereType<Map<String, dynamic>>()
            .map((g) => GuestItemModel.fromJson(g))
            .toList();

        return PaginatedGuestsResponse(
          guests: items,
          totalCount: count,
          hasNext: hasNext,
          facets: facets,
          peopleTotals: peopleTotals,
        );
      } else if (raw is List) {
        final items = raw
            .whereType<Map<String, dynamic>>()
            .map((g) => GuestItemModel.fromJson(g))
            .toList();
        return PaginatedGuestsResponse(
          guests: items,
          totalCount: items.length,
          hasNext: false,
        );
      }
    }
    return const PaginatedGuestsResponse(
      guests: [],
      totalCount: 0,
      hasNext: false,
    );
  }

  /// Retrieve single guest details
  Future<GuestItemModel> fetchGuestDetail(int id) async {
    final response = await _dio.get(ApiConstants.guestDetail(id));
    if (response.statusCode == 200 && response.data != null) {
      return GuestItemModel.fromJson(response.data as Map<String, dynamic>);
    }
    throw Exception('Failed to load guest');
  }

  /// Update guest details
  Future<GuestItemModel> updateGuest(int id, Map<String, dynamic> data) async {
    final response = await _dio.patch(
      ApiConstants.guestDetail(id),
      data: data,
      options: _idempotentOptions(),
    );
    if (response.statusCode == 200 && response.data != null) {
      await _applyEnvelope(response.data);
      final raw = response.data is Map<String, dynamic> && response.data['data'] != null
          ? response.data['data']
          : response.data;
      return GuestItemModel.fromJson(raw as Map<String, dynamic>);
    }
    throw Exception('Failed to update guest');
  }

  /// Update RSVP manually
  Future<GuestItemModel> updateGuestRsvp(int guestId, String rsvpStatus) async {
    final response = await _dio.patch(
      ApiConstants.guestDetail(guestId),
      data: {'rsvp_status': rsvpStatus},
      options: _idempotentOptions(),
    );
    if (response.statusCode == 200 && response.data != null) {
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

  /// Bulk create guests for an event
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

  /// Perform bulk action on selected guests
  Future<BulkActionResult> bulkAction({
    required int? eventId,
    required List<int> ids,
    Map<String, dynamic>? selectAllFilter,
    required String action,
    Map<String, dynamic>? payload,
  }) async {
    final body = <String, dynamic>{
      'ids': ids,
      'action': action,
    };
    if (eventId != null) body['event'] = eventId;
    if (selectAllFilter != null) body['select_all_filter'] = selectAllFilter;
    if (payload != null) body['payload'] = payload;

    final response = await _dio.post(
      ApiConstants.guestsBulkAction,
      data: body,
      options: _idempotentOptions(),
    );

    if (response.statusCode == 200 && response.data != null) {
      await _applyEnvelope(response.data);
      final raw = response.data is Map<String, dynamic> && response.data['data'] != null
          ? response.data['data']
          : response.data;
      return BulkActionResult.fromJson(raw as Map<String, dynamic>);
    }
    throw Exception('Failed to execute bulk action');
  }

  /// Copy guests from another event
  Future<CopyGuestsResult> copyFromEvent({
    required int sourceEventId,
    required int targetEventId,
    required bool onlyConfirmed,
  }) async {
    final response = await _dio.post(
      ApiConstants.guestsCopyFromEvent,
      data: {
        'source_event': sourceEventId,
        'target_event': targetEventId,
        'only_confirmed': onlyConfirmed,
      },
      options: _idempotentOptions(),
    );

    if (response.statusCode == 200 && response.data != null) {
      await _applyEnvelope(response.data);
      final raw = response.data is Map<String, dynamic> && response.data['data'] != null
          ? response.data['data']
          : response.data;
      return CopyGuestsResult.fromJson(raw as Map<String, dynamic>);
    }
    throw Exception('Failed to copy guests');
  }

  /// Export guests CSV string
  Future<String> exportGuestsCsv({
    int? eventId,
    Map<String, dynamic>? filters,
  }) async {
    final queryParams = <String, dynamic>{};
    if (eventId != null) queryParams['event'] = eventId;
    if (filters != null) queryParams.addAll(filters);

    final response = await _dio.get(
      ApiConstants.guestsExport,
      queryParameters: queryParams,
      options: Options(responseType: ResponseType.plain),
    );

    if (response.statusCode == 200 && response.data != null) {
      return response.data.toString();
    }
    throw Exception('Failed to export CSV');
  }

  /// Add guests to event from directory guest_ids, group_ids, or source_event_id
  Future<Map<String, dynamic>> addGuestsToEvent({
    required int eventId,
    List<int>? guestIds,
    List<int>? groupIds,
    int? sourceEventId,
    bool onlyConfirmedFromSource = false,
    int? defaultAllowedCompanions,
  }) async {
    final response = await _dio.post(
      ApiConstants.eventAddGuests(eventId),
      data: {
        if (guestIds != null && guestIds.isNotEmpty) 'guest_ids': guestIds,
        if (groupIds != null && groupIds.isNotEmpty) 'group_ids': groupIds,
        'source_event_id': ?sourceEventId,
        'only_confirmed_from_source': onlyConfirmedFromSource,
        'default_allowed_companions': ?defaultAllowedCompanions,
      },
      options: _idempotentOptions(),
    );
    await _applyEnvelope(response.data);
    return response.data as Map<String, dynamic>;
  }

  // ----------------- Tables -----------------

  /// Fetch tables for an event
  Future<List<TableModel>> fetchTables({required int eventId}) async {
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

  /// Create single table
  Future<TableModel> createTable({
    required int eventId,
    required String tableNumber,
    required int capacity,
  }) async {
    final response = await _dio.post(
      ApiConstants.tables,
      data: {
        'event': eventId,
        'table_number': tableNumber,
        'capacity': capacity,
      },
      options: _idempotentOptions(),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      await _applyEnvelope(response.data);
      final raw = response.data is Map<String, dynamic> && response.data['data'] != null
          ? response.data['data']
          : response.data;
      return TableModel.fromJson(raw as Map<String, dynamic>);
    }
    throw Exception('Failed to create table');
  }

  /// Update table
  Future<TableModel> updateTable(
    int tableId, {
    String? tableNumber,
    int? capacity,
  }) async {
    final data = <String, dynamic>{};
    if (tableNumber != null) data['table_number'] = tableNumber;
    if (capacity != null) data['capacity'] = capacity;

    final response = await _dio.patch(
      ApiConstants.tableDetail(tableId),
      data: data,
      options: _idempotentOptions(),
    );

    if (response.statusCode == 200 && response.data != null) {
      await _applyEnvelope(response.data);
      final raw = response.data is Map<String, dynamic> && response.data['data'] != null
          ? response.data['data']
          : response.data;
      return TableModel.fromJson(raw as Map<String, dynamic>);
    }
    throw Exception('Failed to update table');
  }

  /// Delete table with 409 protection
  Future<void> deleteTable(int tableId) async {
    try {
      final response = await _dio.delete(
        ApiConstants.tableDetail(tableId),
        options: _idempotentOptions(),
      );
      if (response.statusCode == 204 || response.statusCode == 200) {
        if (response.data != null) {
          await _applyEnvelope(response.data);
        } else if (_db != null) {
          await _db.applySyncChanges(
            changes: const {},
            deleted: {'tables': [tableId]},
          );
        }
        return;
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 409) {
        final data = e.response?.data;
        if (data is Map && data['code'] == 'table_has_guests') {
          final count = data['guests_count'] as int? ?? 1;
          final msg = data['detail'] as String? ??
              'Cannot delete table because guests are assigned to it.';
          throw TableHasGuestsException(msg, count);
        }
      }
      rethrow;
    }
  }

  /// Generate batch tables for an event
  Future<List<TableModel>> generateTables({
    required int eventId,
    required int count,
    required int capacity,
    required int startNumber,
  }) async {
    final response = await _dio.post(
      ApiConstants.eventGenerateTables(eventId),
      data: {
        'count': count,
        'capacity': capacity,
        'start_number': startNumber,
      },
      options: _idempotentOptions(),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      await _applyEnvelope(response.data);
      final raw = response.data is Map<String, dynamic> && response.data['data'] != null
          ? response.data['data']
          : response.data;
      final List list = (raw is List ? raw : (raw is Map ? raw['results'] : null)) as List? ?? [];
      return list
          .whereType<Map<String, dynamic>>()
          .map((t) => TableModel.fromJson(t))
          .toList();
    }
    throw Exception('Failed to generate tables');
  }
}
