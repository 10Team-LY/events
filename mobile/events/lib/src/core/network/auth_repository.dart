import 'package:dio/dio.dart';
import '../../features/auth/data/dto/signup_models.dart';
import 'api_constants.dart';

class AuthException implements Exception {
  final String message;
  AuthException(this.message);

  @override
  String toString() => message;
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
          
          if (statusCode == 400 || statusCode == 401 || statusCode == 403) {
            // Attempt to extract specific error message from the backend if available
            if (responseData is Map<String, dynamic>) {
               if (responseData.containsKey('detail')) {
                 return AuthException(responseData['detail'].toString());
               } else if (responseData.containsKey('message')) {
                 return AuthException(responseData['message'].toString());
               } else if (responseData.containsKey('error')) {
                 return AuthException(responseData['error'].toString());
               }
            }
            if (statusCode == 403) {
              return AuthException("تسجيل الدخول متاح للمنظمين فقط.");
            }
            return AuthException("Invalid request. Please check your inputs.");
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
