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
    List<int>? eventIds,
  }) async {
    try {
      final payload = {
        'full_name': fullName.trim(),
        'phone_number': phoneNumber.trim(),
        if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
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

  /// Updates editable staff information (name, phone, email).
  Future<StaffMemberModel> updateStaff(
    int staffId, {
    String? fullName,
    String? phoneNumber,
    String? email,
  }) async {
    final payload = <String, dynamic>{};
    if (fullName != null) payload['full_name'] = fullName.trim();
    if (phoneNumber != null) payload['phone_number'] = phoneNumber.trim();
    if (email != null) payload['email'] = email.trim();

    final response = await _dio.patch(
      ApiConstants.staffDetail(staffId),
      data: payload,
      options: Options(
        headers: {'Idempotency-Key': generateIdempotencyKey()},
      ),
    );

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
      await _dio.delete(
        ApiConstants.staffDetail(staffId),
        options: Options(
          headers: {'Idempotency-Key': generateIdempotencyKey()},
        ),
      );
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
