import 'package:dio/dio.dart';
import 'package:events/src/core/network/api_error_parser.dart';
import 'package:events/src/features/guests/data/models/directory_guest_model.dart';
import 'package:events/src/features/guests/data/repositories/directory_guest_repository.dart';
import 'package:events/src/features/guests/presentation/providers/directory_guests_provider.dart';
import 'package:flutter_test/flutter_test.dart';

class MockFailingDirectoryGuestRepository extends Fake implements DirectoryGuestRepository {
  final Object errorToThrow;

  MockFailingDirectoryGuestRepository(this.errorToThrow);

  @override
  Future<PaginatedDirectoryGuestsResponse> fetchGuests({
    String? search,
    int? groupId,
    bool? isActive,
    String? ordering,
    int page = 1,
    int pageSize = 20,
  }) async {
    throw errorToThrow;
  }

  @override
  Future<List<GuestGroupModel>> fetchGroups() async {
    throw errorToThrow;
  }

  @override
  Future<DirectoryGuestModel> createGuest({
    required String name,
    required String phone,
    int defaultCompanions = 0,
    String notes = '',
    List<int>? groupIds,
  }) async {
    throw errorToThrow;
  }
}

void main() {
  group('Guests Save & Error Handling', () {
    test('DirectoryGuestsProvider sanitizes Dio timeout errors to friendly messages', () async {
      final dioException = DioException(
        requestOptions: RequestOptions(path: '/api/guests/directory/'),
        type: DioExceptionType.connectionTimeout,
      );

      final repo = MockFailingDirectoryGuestRepository(dioException);
      final provider = DirectoryGuestsProvider(repo);

      await provider.loadInitialData();

      expect(provider.errorMessage, isNotNull);
      // Must not contain raw technical exception trace
      expect(provider.errorMessage, isNot(contains('DioException')));
      expect(provider.errorMessage, isNot(contains('RequestOptions')));
      expect(
        provider.errorMessage,
        anyOf(
          contains('لا نستطيع الوصول إلى السيرفر'),
          contains('Unable to reach the server'),
        ),
      );
    });

    test('DirectoryGuestsProvider sanitizes DRF 400 validation error', () async {
      final dioException = DioException(
        requestOptions: RequestOptions(path: '/api/guests/directory/'),
        response: Response(
          requestOptions: RequestOptions(path: '/api/guests/directory/'),
          statusCode: 400,
          data: {
            'phone': ['رقم الهاتف مسجل بالفعل'],
          },
        ),
      );

      final repo = MockFailingDirectoryGuestRepository(dioException);
      final provider = DirectoryGuestsProvider(repo);

      final created = await provider.createGuest(name: 'Ahmed', phone: '+218912345678');
      expect(created, isFalse);
      expect(provider.errorMessage, 'رقم الهاتف مسجل بالفعل');
    });

    test('ApiErrorParser handles duplicate phone error response structure', () {
      final errorMap = {
        'error': 'رقم الجوال مستخدم بالفعل لضيف آخر',
      };
      final parsed = ApiErrorParser.parse(errorMap);
      expect(parsed, 'رقم الجوال مستخدم بالفعل لضيف آخر');
    });
  });
}
