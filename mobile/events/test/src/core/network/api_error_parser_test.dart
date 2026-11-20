import 'dart:async';
import 'package:dio/dio.dart';
import 'package:events/src/core/network/api_error_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ApiErrorParser', () {
    test('extracts DRF field error from 400 response payload', () {
      final dioException = DioException(
        requestOptions: RequestOptions(path: '/api/events/venues/'),
        response: Response(
          requestOptions: RequestOptions(path: '/api/events/venues/'),
          statusCode: 400,
          data: {
            'contact_phone': [
              'Invalid phone format. Must be a valid phone number (e.g. +966512345678 or 0512345678).',
            ],
          },
        ),
      );

      final message = ApiErrorParser.extractMessage(dioException);
      expect(
        message,
        'Invalid phone format. Must be a valid phone number (e.g. +966512345678 or 0512345678).',
      );
    });

    test('extracts detail key from DRF response', () {
      final dioException = DioException(
        requestOptions: RequestOptions(path: '/api/events/venues/'),
        response: Response(
          requestOptions: RequestOptions(path: '/api/events/venues/'),
          statusCode: 400,
          data: {
            'detail': 'Venue with this name already exists in your account.',
          },
        ),
      );

      final message = ApiErrorParser.extractMessage(dioException);
      expect(message, 'Venue with this name already exists in your account.');
    });

    test('extracts non_field_errors list from DRF response', () {
      final dioException = DioException(
        requestOptions: RequestOptions(path: '/api/events/venues/'),
        response: Response(
          requestOptions: RequestOptions(path: '/api/events/venues/'),
          statusCode: 400,
          data: {
            'non_field_errors': [
              'Coordinates are out of range for Saudi Arabia.',
            ],
          },
        ),
      );

      final message = ApiErrorParser.extractMessage(dioException);
      expect(message, 'Coordinates are out of range for Saudi Arabia.');
    });

    test(
      'falls back to localized Arabic error for HTTP 400 without specific data',
      () {
        final dioException = DioException(
          requestOptions: RequestOptions(path: '/api/events/venues/'),
          response: Response(
            requestOptions: RequestOptions(path: '/api/events/venues/'),
            statusCode: 400,
            data: {},
          ),
        );

        final messageAr = ApiErrorParser.extractMessage(
          dioException,
          locale: 'ar',
        );
        expect(messageAr, contains('البيانات المدخلة غير صحيحة'));

        final messageEn = ApiErrorParser.extractMessage(
          dioException,
          locale: 'en',
        );
        expect(messageEn, contains('Invalid data provided'));
      },
    );

    test('handles connection timeout in Arabic and English', () {
      final dioException = DioException(
        requestOptions: RequestOptions(path: '/api/events/venues/'),
        type: DioExceptionType.connectionTimeout,
      );

      final msgAr = ApiErrorParser.extractMessage(dioException, locale: 'ar');
      expect(msgAr, 'لا نستطيع الوصول إلى السيرفر. الرجاء إعادة المحاولة لاحقاً.');

      final msgEn = ApiErrorParser.extractMessage(dioException, locale: 'en');
      expect(msgEn, 'Unable to reach the server. Please try again later.');
    });

    test('handles connection error in Arabic and English', () {
      final dioException = DioException(
        requestOptions: RequestOptions(path: '/api/events/venues/'),
        type: DioExceptionType.connectionError,
      );

      final msgAr = ApiErrorParser.extractMessage(dioException, locale: 'ar');
      expect(msgAr, 'لا نستطيع الوصول إلى السيرفر. الرجاء إعادة المحاولة لاحقاً.');

      final msgEn = ApiErrorParser.extractMessage(dioException, locale: 'en');
      expect(msgEn, 'Unable to reach the server. Please try again later.');
    });

    test('handles TimeoutException in Arabic and English', () {
      final timeoutEx = TimeoutException('Operation timed out');

      final msgAr = ApiErrorParser.extractMessage(timeoutEx, locale: 'ar');
      expect(msgAr, 'لا نستطيع الوصول إلى السيرفر. الرجاء إعادة المحاولة لاحقاً.');

      final msgEn = ApiErrorParser.extractMessage(timeoutEx, locale: 'en');
      expect(msgEn, 'Unable to reach the server. Please try again later.');
    });

    test('cleans generic Exception prefix', () {
      final ex = Exception('Cannot delete venue with active bookings');
      final message = ApiErrorParser.extractMessage(ex);
      expect(message, 'Cannot delete venue with active bookings');
    });
  });
}
