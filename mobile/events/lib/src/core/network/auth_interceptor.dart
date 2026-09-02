import 'package:dio/dio.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import '../utils/secure_storage_service.dart';
import 'api_constants.dart';
import 'error_interceptor.dart';

class AuthInterceptor extends QueuedInterceptor {
  final Dio dio;
  final SecureStorageService secureStorage;
  final void Function() onLogout;

  AuthInterceptor(this.dio, this.secureStorage, {required this.onLogout});

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    // Skip injection/refresh for login paths
    if (options.path == ApiConstants.publicAdminLogin || options.path == ApiConstants.tenantLogin) {
      return handler.next(options);
    }

    // Attempt token refresh if expired or expiring soon
    if (await _shouldRefresh()) {
      final success = await _refreshToken();
      if (!success) {
        onLogout();
        return handler.reject(
          DioException(
            requestOptions: options,
            error: const UnauthorizedException(),
            type: DioExceptionType.cancel,
          ),
        );
      }
    }

    final token = await secureStorage.readAccessToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = '${ApiConstants.authHeaderPrefix} $token';
    }

    return handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 401) {
      final success = await _refreshToken();
      if (success) {
        try {
          final options = err.requestOptions;
          final token = await secureStorage.readAccessToken();
          options.headers['Authorization'] = '${ApiConstants.authHeaderPrefix} $token';
          
          final response = await dio.fetch(options);
          return handler.resolve(response);
        } on DioException catch (retryErr) {
          return handler.next(retryErr);
        }
      } else {
        onLogout();
      }
    }
    return handler.next(err);
  }

  Future<bool> _shouldRefresh() async {
    final token = await secureStorage.readAccessToken();
    if (token == null || token.isEmpty) return false;

    try {
      if (JwtDecoder.isExpired(token)) return true;
      final expirationDate = JwtDecoder.getExpirationDate(token);
      final now = DateTime.now();
      if (expirationDate.difference(now).inMinutes <= 5) {
        return true;
      }
    } catch (_) {
      return true; // Malformed JWT
    }
    return false;
  }

  Future<bool> _refreshToken() async {
    final refreshToken = await secureStorage.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) return false;

    final role = await secureStorage.readUserRole();
    final refreshEndpoint = (role == 'admin') 
        ? ApiConstants.publicAdminRefresh 
        : ApiConstants.tenantRefresh;

    try {
      final refreshDio = Dio(BaseOptions(baseUrl: ApiConstants.apiBaseUrl));
      
      final Map<String, dynamic> headers = {
        'Content-Type': 'application/json',
      };
      
      if (role != 'admin') {
        final slug = await secureStorage.readTenantSlug();
        if (slug != null && slug.isNotEmpty) {
          headers[ApiConstants.tenantHeaderKey] = slug;
        }
      }

      final response = await refreshDio.post(
        refreshEndpoint,
        data: {'refresh': refreshToken},
        options: Options(headers: headers),
      );

      if (response.statusCode == 200) {
        final newAccess = response.data['access'];
        await secureStorage.writeAccessToken(newAccess);
        if (response.data['refresh'] != null) {
          await secureStorage.writeRefreshToken(response.data['refresh']);
        }
        return true;
      }
    } catch (_) {
      return false;
    }
    return false;
  }
}
