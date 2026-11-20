import 'dart:async';
import 'package:dio/dio.dart';

/// Central utility to extract user-friendly error messages from API responses,
/// DRF validation errors (400 Bad Request), network timeouts, and exceptions.
class ApiErrorParser {
  ApiErrorParser._();

  /// Extracts a clean, human-readable error message from [error].
  ///
  /// - Extracts specific field errors from DRF 400 responses (e.g. `{"contact_phone": ["..."]}`)
  /// - Extracts `detail`, `error`, `message`, or `non_field_errors`
  /// - Translates HTTP status codes into friendly text
  /// - Translates Dio network/timeout issues into actionable instructions
  static String parse(dynamic error, {String? defaultMessage, String? locale}) =>
      extractMessage(error, defaultMessage: defaultMessage, locale: locale);

  static String extractMessage(
    dynamic error, {
    String? defaultMessage,
    String? locale,
  }) {
    final isArabic = locale?.toLowerCase().startsWith('ar') ?? false;

    if (error is TimeoutException) {
      return isArabic
          ? 'لا نستطيع الوصول إلى السيرفر. الرجاء إعادة المحاولة لاحقاً.'
          : 'Unable to reach the server. Please try again later.';
    }

    if (error is Map) {
      final parsed = _extractFromData(error);
      if (parsed != null && parsed.trim().isNotEmpty) {
        return parsed;
      }
    }

    if (error is DioException) {
      final response = error.response;
      if (response != null && response.data != null) {
        final parsed = _extractFromData(response.data);
        if (parsed != null && parsed.trim().isNotEmpty) {
          return parsed;
        }

        final statusCode = response.statusCode;
        if (statusCode == 400) {
          return isArabic
              ? 'البيانات المدخلة غير صحيحة. يرجى التحقق من الحقول والمحاولة مجدداً.'
              : (defaultMessage ??
                    'Invalid data provided. Please check the fields and try again.');
        } else if (statusCode == 401) {
          return isArabic
              ? 'انتهت الجلسة. يرجى تسجيل الدخول مجدداً.'
              : 'Session expired. Please log in again.';
        } else if (statusCode == 403) {
          return isArabic
              ? 'ليس لديك صلاحية لتنفيذ هذا الإجراء.'
              : 'You do not have permission to perform this action.';
        } else if (statusCode == 404) {
          return isArabic
              ? 'العنصر المطلوب غير موجود.'
              : 'The requested resource was not found.';
        } else if (statusCode != null && statusCode >= 500) {
          return isArabic
              ? 'خطأ في الخادم. يرجى المحاولة مرة أخرى لاحقاً.'
              : 'Server error. Please try again later.';
        }
      }

      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.connectionError:
          return isArabic
              ? 'لا نستطيع الوصول إلى السيرفر. الرجاء إعادة المحاولة لاحقاً.'
              : 'Unable to reach the server. Please try again later.';
        case DioExceptionType.cancel:
          return isArabic ? 'تم إلغاء العملية.' : 'Request was cancelled.';
        default:
          break;
      }
    }

    if (error != null) {
      final str = error.toString();
      if (str.contains('SocketException') || str.contains('TimeoutException')) {
        return isArabic
            ? 'لا نستطيع الوصول إلى السيرفر. الرجاء إعادة المحاولة لاحقاً.'
            : 'Unable to reach the server. Please try again later.';
      }
      if (str.startsWith('Exception: ')) {
        return str.substring('Exception: '.length);
      }
      if (!str.contains('DioException [') && !str.contains('Instance of ')) {
        return str;
      }
    }

    return defaultMessage ??
        (isArabic
            ? 'حدث خطأ غير متوقع. يرجى المحاولة مرة أخرى.'
            : 'An unexpected error occurred. Please try again.');
  }

  static String? _extractFromData(dynamic data) {
    if (data is Map<String, dynamic>) {
      // 1. Direct standard keys
      if (data['detail'] is String && (data['detail'] as String).isNotEmpty) {
        return data['detail'] as String;
      }
      if (data['error'] is String && (data['error'] as String).isNotEmpty) {
        return data['error'] as String;
      }
      if (data['message'] is String && (data['message'] as String).isNotEmpty) {
        return data['message'] as String;
      }

      // 2. Non-field errors list
      if (data['non_field_errors'] is List &&
          (data['non_field_errors'] as List).isNotEmpty) {
        return (data['non_field_errors'] as List)
            .map((e) => e.toString())
            .join('\n');
      }

      // 3. Specific DRF field errors e.g. {"contact_phone": ["Invalid phone format..."]}
      final fieldErrors = <String>[];
      for (final entry in data.entries) {
        final val = entry.value;
        if (val is List && val.isNotEmpty) {
          final joined = val.map((e) => e.toString()).join(', ');
          fieldErrors.add(joined);
        } else if (val is String && val.isNotEmpty) {
          fieldErrors.add(val);
        }
      }

      if (fieldErrors.isNotEmpty) {
        return fieldErrors.join('\n');
      }
    } else if (data is String && data.isNotEmpty) {
      if (!data.trim().startsWith('<!DOCTYPE html>') &&
          !data.trim().startsWith('<html')) {
        return data.trim();
      }
    }

    return null;
  }
}
