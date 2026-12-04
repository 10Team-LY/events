import 'package:dio/dio.dart';
import '../../features/auth/data/dto/signup_models.dart';
import 'api_constants.dart';

class AuthException implements Exception {
  final String message;
  final String? code;
  final DateTime? scheduledFor;

  AuthException(
    this.message, {
    this.code,
    this.scheduledFor,
  });

  @override
  String toString() => message;
}

class DeleteAccountResult {
  final DateTime? scheduledFor;
  final int graceDays;
  final bool completed;

  const DeleteAccountResult({
    this.scheduledFor,
    this.graceDays = 7,
    this.completed = false,
  });

  factory DeleteAccountResult.fromJson(Map<String, dynamic> json) {
    final rawScheduled = json['scheduled_for']?.toString();
    return DeleteAccountResult(
      scheduledFor: rawScheduled != null ? DateTime.tryParse(rawScheduled) : null,
      graceDays: (json['grace_days'] as num?)?.toInt() ?? 7,
      completed: json['completed'] as bool? ?? false,
    );
  }
}

class AuthRepository {
  late final Dio _dio;

  AuthRepository() {
    _dio = Dio(BaseOptions(
      baseUrl: ApiConstants.apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ));

    _dio.interceptors.add(LogInterceptor(
      requestBody: true,
      responseBody: true,
      error: true,
    ));
  }

  Future<SendOtpResponse> sendOtp(SendOtpRequest request) async {
    try {
      final response = await _dio.post(
        'public/accounts/otp/send/',
        data: request.toJson(),
      );
      return SendOtpResponse.fromJson(response.data);
    } catch (e) {
      throw _handleError(e);
    }
  }

  Future<CheckAvailabilityResponse> checkAvailability(CheckAvailabilityRequest request) async {
    try {
      final response = await _dio.post(
        'public/accounts/check-availability/',
        data: request.toJson(),
      );
      return CheckAvailabilityResponse.fromJson(response.data);
    } catch (e) {
      throw _handleError(e);
    }
  }

  Future<VerifyOtpResponse> verifyOtp(VerifyOtpRequest request) async {
    try {
      final response = await _dio.post(
        'public/accounts/otp/verify/',
        data: request.toJson(),
      );
      return VerifyOtpResponse.fromJson(response.data);
    } catch (e) {
      throw _handleError(e);
    }
  }

  Future<RegisterTenantResponse> registerTenant(RegisterTenantRequest request) async {
    try {
      final response = await _dio.post(
        'public/tenants/register/',
        data: request.toJson(),
      );
      return RegisterTenantResponse.fromJson(response.data);
    } catch (e) {
      throw _handleError(e);
    }
  }

  Future<TenantStatusResponse> pollTenantStatus(String schemaName) async {
    try {
      final response = await _dio.get(
        'public/tenants/status/$schemaName/',
      );
      return TenantStatusResponse.fromJson(response.data);
    } catch (e) {
      throw _handleError(e);
    }
  }

  Future<UnifiedLoginResponse> login(UnifiedLoginRequest request) async {
    try {
      final response = await _dio.post(
        'public/accounts/login/',
        data: request.toJson(),
      );
      return UnifiedLoginResponse.fromJson(response.data);
    } catch (e) {
      throw _handleError(e);
    }
  }

  Future<UnifiedLoginResponse> googleLogin(String idToken) async {
    try {
      final response = await _dio.post(
        ApiConstants.publicGoogleLogin,
        data: {'id_token': idToken},
      );
      return UnifiedLoginResponse.fromJson(response.data);
    } catch (e) {
      throw _handleError(e);
    }
  }

  Future<DeleteAccountResult> deleteAccount({
    required Dio dio,
    required String confirmText,
    required String idempotencyKey,
  }) async {
    try {
      final response = await dio.post(
        ApiConstants.deleteAccount,
        data: {
          'confirm_text': confirmText,
        },
        options: Options(
          headers: {
            'Idempotency-Key': idempotencyKey,
          },
        ),
      );
      final data = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{};
      return DeleteAccountResult.fromJson(data);
    } catch (e) {
      throw _handleError(e);
    }
  }

  Future<void> cancelDeletion({
    String? identifier,
    String? password,
    String? googleIdToken,
  }) async {
    try {
      await _dio.post(
        ApiConstants.publicCancelDeletion,
        data: {
          if (identifier != null && identifier.isNotEmpty)
            'identifier': identifier,
          if (password != null && password.isNotEmpty) 'password': password,
          if (googleIdToken != null && googleIdToken.isNotEmpty)
            'google_id_token': googleIdToken,
        },
      );
    } catch (e) {
      throw _handleError(e);
    }
  }

  AuthException _handleError(dynamic error) {
    if (error is DioException) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return AuthException("Connection timed out. Please check your internet and try again.");
        case DioExceptionType.connectionError:
          return AuthException("No internet connection. Please try again.");
        case DioExceptionType.badResponse:
          final statusCode = error.response?.statusCode;
          final responseData = error.response?.data;

          String? errorCode;
          DateTime? scheduledFor;
          if (responseData is Map<String, dynamic>) {
            errorCode = responseData['code']?.toString();
            final rawScheduled = responseData['scheduled_for']?.toString();
            if (rawScheduled != null && rawScheduled.isNotEmpty) {
              scheduledFor = DateTime.tryParse(rawScheduled);
            }
          }

          if (statusCode == 400 || statusCode == 401 || statusCode == 403 || statusCode == 409) {
            // Attempt to extract specific error message from the backend if available
            if (responseData is Map<String, dynamic>) {
              if (responseData.containsKey('detail')) {
                return AuthException(
                  responseData['detail'].toString(),
                  code: errorCode,
                  scheduledFor: scheduledFor,
                );
              } else if (responseData.containsKey('message')) {
                return AuthException(
                  responseData['message'].toString(),
                  code: errorCode,
                  scheduledFor: scheduledFor,
                );
              } else if (responseData.containsKey('error')) {
                return AuthException(
                  responseData['error'].toString(),
                  code: errorCode,
                  scheduledFor: scheduledFor,
                );
              }
            }
            if (statusCode == 403) {
              return AuthException(
                "تسجيل الدخول متاح للمنظمين فقط.",
                code: errorCode,
                scheduledFor: scheduledFor,
              );
            }
            return AuthException(
              "Invalid request. Please check your inputs.",
              code: errorCode,
              scheduledFor: scheduledFor,
            );
          } else if (statusCode == 500) {
            return AuthException("Internal server error. Please try again later.");
          } else {
            return AuthException("An unexpected error occurred (Code: $statusCode).");
          }
        case DioExceptionType.cancel:
          return AuthException("Request was cancelled.");
        default:
          return AuthException("An unexpected network error occurred.");
      }
    }
    return AuthException("An unknown error occurred.");
  }
}
