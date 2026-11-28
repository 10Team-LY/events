import 'dart:convert';
import 'package:dio/dio.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/utils/idempotency_utils.dart';
import '../models/staff_member_model.dart';

class StaffHasHistoryException implements Exception {
  final String message;
  const StaffHasHistoryException([
    this.message = 'Cannot delete staff with history or assigned events. Please deactivate instead.',
  ]);

  @override
  String toString() => message;
}

class StaffLimitReachedException implements Exception {
  final String message;
  const StaffLimitReachedException([
    this.message = 'Maximum staff member limit reached for this workspace.',
  ]);

  @override
  String toString() => message;
}

class StaffRepository {
  final DioClient _client;
  final AppDatabase? _database;

  StaffRepository(this._client, {AppDatabase? database}) : _database = database;

  Dio get _dio => _client.dio;

  Future<void> _applyEnvelope(dynamic data) async {
    if (_database == null || data is! Map<String, dynamic>) return;
    final changes = data['changes'];
    final deleted = data['deleted'];
    final cursor = data['cursor'] is int ? data['cursor'] as int : null;
    if (changes is Map<String, dynamic> || deleted is Map<String, dynamic>) {
      await _database.applySyncChanges(
        changes: changes is Map<String, dynamic> ? changes : const {},
        deleted: deleted is Map<String, dynamic> ? deleted : const {},
        cursor: cursor,
      );
    }
  }

  Stream<List<LocalStaff>> watchStaff() {
    if (_database != null) {
      return _database.watchStaff();
    }
    return const Stream.empty();
  }

  Future<List<LocalStaff>> getLocalStaff() async {
    if (_database != null) {
      return _database.getStaffList();
    }
    return [];
  }

  /// Fetches staff list with optional status, active, or event filtering.
  Future<List<StaffMemberModel>> getStaffList({
    bool? isActive,
    String? status,
    int? assignedEvent,
    String? search,
  }) async {
    final queryParams = <String, dynamic>{};
    if (isActive != null) queryParams['is_active'] = isActive;
    if (status != null && status.isNotEmpty) queryParams['status'] = status;
    if (assignedEvent != null) queryParams['assigned_event'] = assignedEvent;
    if (search != null && search.trim().isNotEmpty) queryParams['search'] = search.trim();

    final response = await _dio.get(
      ApiConstants.staff,
      queryParameters: queryParams,
    );

    final raw = response.data;
    final List<dynamic> list;
    if (raw is List) {
      list = raw;
    } else if (raw is Map && raw['results'] is List) {
      list = raw['results'] as List;
    } else if (raw is Map && raw['data'] is List) {
      list = raw['data'] as List;
    } else {
      list = [];
    }

    return list
        .whereType<Map<String, dynamic>>()
        .map(StaffMemberModel.fromJson)
        .toList();
  }

  /// Retrieves detailed information for a single staff member, including assigned events.
  Future<StaffMemberModel> getStaffDetail(int staffId) async {
    final response = await _dio.get(ApiConstants.staffDetail(staffId));
    final data = response.data is Map<String, dynamic>
        ? (response.data['data'] as Map<String, dynamic>? ?? response.data as Map<String, dynamic>)
        : <String, dynamic>{};
    return StaffMemberModel.fromJson(data);
  }

  /// Creates a new Gate Staff account and returns credentials.
  Future<CreateStaffResponse> createStaff({
    required String fullName,
    required String phoneNumber,
    String? email,
    String? defaultRole,
    List<int>? eventIds,
  }) async {
    try {
      final payload = {
        'full_name': fullName.trim(),
        'phone_number': phoneNumber.trim(),
        if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
        if (defaultRole != null && defaultRole.trim().isNotEmpty) 'default_role': defaultRole.trim(),
        if (eventIds != null && eventIds.isNotEmpty) 'event_ids': eventIds,
      };

      final response = await _dio.post(
        ApiConstants.staff,
        data: payload,
        options: Options(
          headers: {'Idempotency-Key': generateIdempotencyKey()},
        ),
      );

      final data = response.data as Map<String, dynamic>;
      final result = CreateStaffResponse.fromJson(data);

      // Reconcile sync changes if envelope returned
      if (_database != null && data.containsKey('changes')) {
        await _database.applySyncChanges(
          changes: (data['changes'] as Map?)?.cast<String, dynamic>() ?? {},
          deleted: (data['deleted'] as Map?)?.cast<String, dynamic>() ?? {},
          cursor: data['cursor'] as int?,
        );
      }

      return result;
    } on DioException catch (e) {
      final respData = e.response?.data;
      if (respData is Map && respData['code'] == 'staff_limit_reached') {
        throw StaffLimitReachedException(respData['detail']?.toString() ?? 'Staff limit reached.');
      }
      rethrow;
    }
  }

  /// Bulk creates staff accounts.
  Future<BulkCreateStaffResponse> bulkCreateStaff({
    required List<Map<String, dynamic>> staff,
    List<int>? eventIds,
  }) async {
    try {
      final payload = {
        'staff': staff,
        if (eventIds != null && eventIds.isNotEmpty) 'event_ids': eventIds,
      };

      final response = await _dio.post(
        ApiConstants.staffBulkCreate,
        data: payload,
        options: Options(
          headers: {'Idempotency-Key': generateIdempotencyKey()},
        ),
      );

      final data = response.data as Map<String, dynamic>;
      final result = BulkCreateStaffResponse.fromJson(data);

      await _applyEnvelope(data);

      return result;
    } on DioException catch (e) {
      final respData = e.response?.data;
      if (respData is Map && respData['code'] == 'staff_limit_reached') {
        throw StaffLimitReachedException(respData['detail']?.toString() ?? 'Staff limit reached.');
      }
      rethrow;
    }
  }

  /// Updates editable staff information (name, phone, email).
  Future<StaffMemberModel> updateStaff(
    int staffId, {
    String? fullName,
    String? phoneNumber,
    String? email,
    String? defaultRole,
  }) async {
    final payload = <String, dynamic>{};
    if (fullName != null) payload['full_name'] = fullName.trim();
    if (phoneNumber != null) payload['phone_number'] = phoneNumber.trim();
    if (email != null) payload['email'] = email.trim();
    if (defaultRole != null) payload['default_role'] = defaultRole.trim();

    final response = await _dio.patch(
      ApiConstants.staffDetail(staffId),
      data: payload,
      options: Options(
        headers: {'Idempotency-Key': generateIdempotencyKey()},
      ),
    );

    await _applyEnvelope(response.data);

    final data = response.data is Map<String, dynamic>
        ? (response.data['data'] as Map<String, dynamic>? ?? response.data as Map<String, dynamic>)
        : <String, dynamic>{};
    return StaffMemberModel.fromJson(data);
  }

  /// Deactivates a staff member and revokes their active sessions.
  Future<StaffMemberModel> deactivateStaff(int staffId) async {
    final response = await _dio.post(
      ApiConstants.staffDeactivate(staffId),
      options: Options(
        headers: {'Idempotency-Key': generateIdempotencyKey()},
      ),
    );

    await _applyEnvelope(response.data);

    final data = response.data is Map<String, dynamic>
        ? (response.data['data'] as Map<String, dynamic>? ?? response.data as Map<String, dynamic>)
        : <String, dynamic>{};
    return StaffMemberModel.fromJson(data);
  }

  /// Reactivates a deactivated staff member.
  Future<StaffMemberModel> activateStaff(int staffId) async {
    final response = await _dio.post(
      ApiConstants.staffActivate(staffId),
      options: Options(
        headers: {'Idempotency-Key': generateIdempotencyKey()},
      ),
    );

    await _applyEnvelope(response.data);

    final data = response.data is Map<String, dynamic>
        ? (response.data['data'] as Map<String, dynamic>? ?? response.data as Map<String, dynamic>)
        : <String, dynamic>{};
    return StaffMemberModel.fromJson(data);
  }

  /// Resets a staff member's password and returns a new temporary password once.
  Future<String> resetPassword(int staffId) async {
    final response = await _dio.post(
      ApiConstants.staffResetPassword(staffId),
      options: Options(
        headers: {'Idempotency-Key': generateIdempotencyKey()},
      ),
    );

    final data = response.data as Map<String, dynamic>;
    return (data['temporary_password'] as String?) ?? '';
  }

  /// Atomically replaces staff assignments for an event via PUT /events/{id}/staff/.
  Future<void> replaceEventStaff(
    int eventId,
    List<Map<String, dynamic>> staffItems,
  ) async {
    final response = await _dio.put(
      ApiConstants.eventStaff(eventId),
      data: {'staff': staffItems},
      options: Options(
        headers: {'Idempotency-Key': generateIdempotencyKey()},
      ),
    );
    await _applyEnvelope(response.data);
  }

  /// Re-notifies (and optionally re-adds declined) staff assigned to [eventId] via POST /events/{id}/staff/renotify/.
  Future<({int renotifiedCount, List<int> skippedRateLimited})> renotifyEventStaff(
    int eventId,
    List<int> staffIds, {
    bool readd = false,
  }) async {
    final response = await _dio.post(
      ApiConstants.eventStaffRenotify(eventId),
      data: {
        'staff_ids': staffIds,
        if (readd) 'readd': true,
      },
      options: Options(
        headers: {'Idempotency-Key': generateIdempotencyKey()},
      ),
    );
    await _applyEnvelope(response.data);

    final raw = response.data is Map ? response.data as Map : const {};
    final data = raw['data'] is Map ? raw['data'] as Map : raw;
    final count = (data['renotified_count'] as num?)?.toInt() ??
        (raw['renotified_count'] as num?)?.toInt() ??
        0;
    final skippedRaw = data['skipped_rate_limited'] ?? raw['skipped_rate_limited'];
    final skipped = skippedRaw is List
        ? skippedRaw.map((e) => (e as num).toInt()).toList()
        : <int>[];
    return (renotifiedCount: count, skippedRateLimited: skipped);
  }

  /// Assigns staff members to a specific event using the event endpoint.
  Future<void> assignStaffToEvent(int eventId, List<int> staffIds) async {
    final response = await _dio.post(
      ApiConstants.eventAssignStaff(eventId),
      data: {'staff_ids': staffIds},
      options: Options(
        headers: {'Idempotency-Key': generateIdempotencyKey()},
      ),
    );

    final data = response.data is Map<String, dynamic> ? response.data as Map<String, dynamic> : null;
    if (_database != null && data != null && data.containsKey('changes')) {
      await _database.applySyncChanges(
        changes: (data['changes'] as Map?)?.cast<String, dynamic>() ?? {},
        deleted: (data['deleted'] as Map?)?.cast<String, dynamic>() ?? {},
        cursor: data['cursor'] as int?,
      );
    } else if (_database != null) {
      // Local fallback: update StaffTable companions directly
      final allLocalStaff = await _database.getStaffList();
      for (final staff in allLocalStaff) {
        List<int> eventIds = [];
        try {
          final decoded = jsonDecode(staff.assignedEventIds);
          if (decoded is List) {
            eventIds = decoded
                .map((e) => (e is num) ? e.toInt() : int.tryParse(e.toString()) ?? 0)
                .where((e) => e > 0)
                .toList();
          }
        } catch (_) {}

        final shouldHave = staffIds.contains(staff.id);
        final had = eventIds.contains(eventId);

        if (shouldHave && !had) {
          eventIds.add(eventId);
          await _database.upsertStaff(StaffMemberModel.fromLocal(staff).copyWith(
            assignedEvents: eventIds.map((id) => StaffAssignedEventModel(id: id, title: '')).toList(),
            assignedEventsCount: eventIds.length,
          ).toCompanion());
        } else if (!shouldHave && had) {
          eventIds.remove(eventId);
          await _database.upsertStaff(StaffMemberModel.fromLocal(staff).copyWith(
            assignedEvents: eventIds.map((id) => StaffAssignedEventModel(id: id, title: '')).toList(),
            assignedEventsCount: eventIds.length,
          ).toCompanion());
        }
      }
    }
  }

  /// Updates event assignments for a staff member.
  Future<StaffMemberModel> assignEvents(int staffId, List<int> eventIds) async {
    final response = await _dio.post(
      ApiConstants.staffAssignEvents(staffId),
      data: {'event_ids': eventIds},
      options: Options(
        headers: {'Idempotency-Key': generateIdempotencyKey()},
      ),
    );

    final data = response.data as Map<String, dynamic>;
    final rawStaff = data['data'] is Map<String, dynamic> ? data['data'] as Map<String, dynamic> : data;

    if (_database != null && data.containsKey('changes')) {
      await _database.applySyncChanges(
        changes: (data['changes'] as Map?)?.cast<String, dynamic>() ?? {},
        deleted: (data['deleted'] as Map?)?.cast<String, dynamic>() ?? {},
        cursor: data['cursor'] as int?,
      );
    }

    return StaffMemberModel.fromJson(rawStaff);
  }

  /// Deletes a staff member without activity or event history.
  Future<void> deleteStaff(int staffId) async {
    try {
      final response = await _dio.delete(
        ApiConstants.staffDetail(staffId),
        options: Options(
          headers: {'Idempotency-Key': generateIdempotencyKey()},
        ),
      );
      if (response.data != null) {
        await _applyEnvelope(response.data);
      } else if (_database != null) {
        await _database.deleteStaff(staffId);
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 409) {
        final resp = e.response?.data;
        final detail = resp is Map ? (resp['detail']?.toString() ?? '') : '';
        throw StaffHasHistoryException(
          detail.isNotEmpty
              ? detail
              : 'Cannot delete staff with history or assigned events. Please deactivate instead.',
        );
      }
      rethrow;
    }
  }

  /// Bulk deletes multiple staff members in a single request.
  Future<BulkDeleteStaffResult> bulkDeleteStaff(List<int> staffIds) async {
    if (staffIds.isEmpty) {
      return const BulkDeleteStaffResult(
        deletedCount: 0,
        deletedIds: [],
        failedCount: 0,
        failed: [],
      );
    }

    final response = await _dio.post(
      ApiConstants.staffBulkDelete,
      data: {'ids': staffIds},
      options: Options(
        headers: {'Idempotency-Key': generateIdempotencyKey()},
      ),
    );

    final data = response.data is Map<String, dynamic> ? response.data as Map<String, dynamic> : <String, dynamic>{};
    await _applyEnvelope(data);

    final inner = data['data'] is Map<String, dynamic> ? data['data'] as Map<String, dynamic> : data;
    final deletedList = (inner['deleted_ids'] as List?)?.cast<int>() ?? [];
    final failedList = (inner['failed'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];

    if (_database != null && deletedList.isNotEmpty) {
      await _database.applySyncChanges(
        changes: const {},
        deleted: {'staff': deletedList},
      );
    }

    return BulkDeleteStaffResult(
      deletedCount: inner['deleted_count'] as int? ?? deletedList.length,
      deletedIds: deletedList,
      failedCount: inner['failed_count'] as int? ?? failedList.length,
      failed: failedList,
    );
  }

  /// Changes password for the currently logged in user (e.g. staff on first login).
  Future<Map<String, dynamic>> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final response = await _dio.post(
      ApiConstants.changePassword,
      data: {
        'old_password': oldPassword,
        'new_password': newPassword,
      },
    );
    return (response.data as Map<String, dynamic>?) ?? {};
  }
}
