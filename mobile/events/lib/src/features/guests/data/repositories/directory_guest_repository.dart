import 'package:dio/dio.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/utils/idempotency_utils.dart';
import '../models/directory_guest_model.dart';

class PaginatedDirectoryGuestsResponse {
  final List<DirectoryGuestModel> guests;
  final int totalCount;
  final bool hasNext;

  const PaginatedDirectoryGuestsResponse({
    required this.guests,
    required this.totalCount,
    required this.hasNext,
  });
}

class DirectoryGuestRepository {
  final Dio _dio;
  final AppDatabase? _db;

  DirectoryGuestRepository(DioClient dioClient, [AppDatabase? database])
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

  Future<PaginatedDirectoryGuestsResponse> fetchGuests({
    String? search,
    int? groupId,
    bool? isActive,
    String? ordering,
    int page = 1,
    int pageSize = 50,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'page_size': pageSize,
    };
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }
    if (groupId != null && groupId > 0) {
      queryParams['group'] = groupId;
    }
    if (isActive != null) {
      queryParams['is_active'] = isActive;
    }
    if (ordering != null && ordering.isNotEmpty) {
      queryParams['ordering'] = ordering;
    }

    final response = await _dio.get(
      ApiConstants.directoryGuests,
      queryParameters: queryParams,
    );

    final data = response.data as Map<String, dynamic>;
    final results = data['results'] as List? ?? [];
    final guests = results
        .whereType<Map<String, dynamic>>()
        .map((g) => DirectoryGuestModel.fromJson(g))
        .toList();
    final count = data['count'] as int? ?? guests.length;
    final next = data['next'] != null;

    return PaginatedDirectoryGuestsResponse(
      guests: guests,
      totalCount: count,
      hasNext: next,
    );
  }

  Future<DirectoryGuestModel> createGuest({
    required String name,
    required String phone,
    int defaultCompanions = 0,
    String notes = '',
    List<int>? groupIds,
  }) async {
    final response = await _dio.post(
      ApiConstants.directoryGuests,
      data: {
        'name': name.trim(),
        'phone': phone.trim(),
        'default_companions': defaultCompanions,
        'notes': notes.trim(),
        if (groupIds != null && groupIds.isNotEmpty) 'group_ids': groupIds,
      },
      options: _idempotentOptions(),
    );
    await _applyEnvelope(response.data);
    final raw = response.data is Map<String, dynamic> && response.data['data'] != null
        ? response.data['data']
        : response.data;
    return DirectoryGuestModel.fromJson(raw as Map<String, dynamic>);
  }

  Future<DirectoryGuestModel> updateGuest(
    int id, {
    String? name,
    String? phone,
    int? defaultCompanions,
    String? notes,
    bool? doNotMessage,
    bool? isActive,
    List<int>? groupIds,
  }) async {
    final payload = <String, dynamic>{};
    if (name != null) payload['name'] = name.trim();
    if (phone != null) payload['phone'] = phone.trim();
    if (defaultCompanions != null) payload['default_companions'] = defaultCompanions;
    if (notes != null) payload['notes'] = notes.trim();
    if (doNotMessage != null) payload['do_not_message'] = doNotMessage;
    if (isActive != null) payload['is_active'] = isActive;
    if (groupIds != null) payload['group_ids'] = groupIds;

    final response = await _dio.patch(
      ApiConstants.directoryGuestDetail(id),
      data: payload,
      options: _idempotentOptions(),
    );
    await _applyEnvelope(response.data);
    final raw = response.data is Map<String, dynamic> && response.data['data'] != null
        ? response.data['data']
        : response.data;
    return DirectoryGuestModel.fromJson(raw as Map<String, dynamic>);
  }

  Future<void> deleteGuest(int id) async {
    final response = await _dio.delete(
      ApiConstants.directoryGuestDetail(id),
      options: _idempotentOptions(),
    );
    if (response.data != null) {
      await _applyEnvelope(response.data);
    } else if (_db != null) {
      await _db.applySyncChanges(
        changes: const {},
        deleted: {'guests': [id]},
      );
    }
  }

  /// Bulk deletes multiple directory guests in a single request.
  Future<void> bulkDeleteGuests(List<int> ids) async {
    if (ids.isEmpty) return;

    if (_db != null) {
      await _db.applySyncChanges(
        changes: const {},
        deleted: {'guests': ids},
      );
    }

    final response = await _dio.post(
      ApiConstants.directoryGuestsBulkDelete,
      data: {'ids': ids},
      options: _idempotentOptions(),
    );

    if (response.data != null) {
      await _applyEnvelope(response.data);
    }
  }

  /// Bulk deletes multiple guest groups in a single request.
  Future<void> bulkDeleteGroups(List<int> ids) async {
    if (ids.isEmpty) return;

    if (_db != null) {
      await _db.applySyncChanges(
        changes: const {},
        deleted: {'guest_groups': ids},
      );
    }

    final response = await _dio.post(
      ApiConstants.guestGroupsBulkDelete,
      data: {'ids': ids},
      options: _idempotentOptions(),
    );

    if (response.data != null) {
      await _applyEnvelope(response.data);
    }
  }

  Future<List<GuestGroupModel>> fetchGroups() async {
    final response = await _dio.get(ApiConstants.guestGroups);
    final data = response.data;
    List results = [];
    if (data is Map<String, dynamic> && data['results'] != null) {
      results = data['results'] as List;
    } else if (data is List) {
      results = data;
    }
    return results
        .whereType<Map<String, dynamic>>()
        .map((g) => GuestGroupModel.fromJson(g))
        .toList();
  }

  Future<GuestGroupModel> createGroup(String name, String color, [String? description]) async {
    final response = await _dio.post(
      ApiConstants.guestGroups,
      data: {
        'name': name.trim(),
        'color': color.trim(),
        if (description != null && description.isNotEmpty)
          'description': description.trim(),
      },
      options: _idempotentOptions(),
    );
    await _applyEnvelope(response.data);
    final raw = response.data is Map<String, dynamic> && response.data['data'] != null
        ? response.data['data']
        : response.data;
    return GuestGroupModel.fromJson(raw as Map<String, dynamic>);
  }

  Future<GuestGroupModel> updateGroup(int id, String name, String color, [String? description]) async {
    final response = await _dio.patch(
      ApiConstants.guestGroupDetail(id),
      data: {
        'name': name.trim(),
        'color': color.trim(),
        if (description != null) 'description': description.trim(),
      },
      options: _idempotentOptions(),
    );
    await _applyEnvelope(response.data);
    final raw = response.data is Map<String, dynamic> && response.data['data'] != null
        ? response.data['data']
        : response.data;
    return GuestGroupModel.fromJson(raw as Map<String, dynamic>);
  }

  Future<void> deleteGroup(int id) async {
    final response = await _dio.delete(
      ApiConstants.guestGroupDetail(id),
      options: _idempotentOptions(),
    );
    if (response.data != null) {
      await _applyEnvelope(response.data);
    } else if (_db != null) {
      await _db.applySyncChanges(
        changes: const {},
        deleted: {'guest_groups': [id]},
      );
    }
  }

  Future<void> addMembersToGroup(int groupId, List<int> guestIds) async {
    final response = await _dio.post(
      ApiConstants.guestGroupAddMembers(groupId),
      data: {'guest_ids': guestIds},
      options: _idempotentOptions(),
    );
    await _applyEnvelope(response.data);
  }

  Future<void> removeMembersFromGroup(int groupId, List<int> guestIds) async {
    final response = await _dio.post(
      ApiConstants.guestGroupRemoveMembers(groupId),
      data: {'guest_ids': guestIds},
      options: _idempotentOptions(),
    );
    await _applyEnvelope(response.data);
  }

  Future<void> setGroupMembers(int groupId, List<int> guestIds) async {
    final response = await _dio.post(
      ApiConstants.guestGroupSetMembers(groupId),
      data: {'guest_ids': guestIds},
      options: _idempotentOptions(),
    );
    await _applyEnvelope(response.data);
  }

  Future<Map<String, dynamic>> bulkCreate({
    required List<Map<String, dynamic>> guests,
    int? eventId,
    List<int>? groupIds,
    String onDuplicate = 'skip',
  }) async {
    final response = await _dio.post(
      ApiConstants.directoryGuestsBulkCreate,
      data: {
        'guests': guests,
        'event_id': ?eventId,
        if (groupIds != null && groupIds.isNotEmpty) 'group_ids': groupIds,
        'on_duplicate': onDuplicate,
      },
      options: _idempotentOptions(),
    );
    await _applyEnvelope(response.data);
    return response.data as Map<String, dynamic>;
  }

  Future<String> exportCsv({String? search, int? groupId}) async {
    final response = await _dio.get(
      ApiConstants.directoryGuestsExport,
      queryParameters: {
        if (search != null && search.isNotEmpty) 'search': search,
        'group': ?groupId,
      },
      options: Options(responseType: ResponseType.plain),
    );
    return response.data.toString();
  }
}

