import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import '../utils/secure_storage_service.dart';
import 'api_constants.dart';
import 'error_interceptor.dart';

enum TokenRefreshResult {
  success,
  unauthorized, // 401/403: invalid_grant, token expired/revoked, account disabled
  networkError, // connection error, timeout, socket exception, 5xx, captive portal
}

class AuthInterceptor extends QueuedInterceptor {
  final Dio dio;
  final SecureStorageService secureStorage;
  final void Function() onLogout;
  final VoidCallback? onServerVerified;

  Completer<TokenRefreshResult>? _refreshCompleter;

  AuthInterceptor(
    this.dio,
    this.secureStorage, {
    required this.onLogout,
    this.onServerVerified,
  });

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    // Skip injection/refresh for login paths
    if (options.path == ApiConstants.publicAdminLogin || options.path == ApiConstants.tenantLogin) {
      return handler.next(options);
    }

    // Attempt token refresh if expired or expiring soon
    if (await _shouldRefresh()) {
      final result = await _refreshToken();
      if (result == TokenRefreshResult.unauthorized) {
        onLogout();
        return handler.reject(
          DioException(
            requestOptions: options,
            error: const UnauthorizedException(),
            type: DioExceptionType.cancel,
          ),
        );
      }
      // If networkError: do NOT logout. Keep working offline.
      // The request will either fail naturally as connection error or proceed.
    }

    final token = await secureStorage.readAccessToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = '${ApiConstants.authHeaderPrefix} $token';
    }

    return handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (response.statusCode != null && response.statusCode! >= 200 && response.statusCode! < 300) {
      if (response.requestOptions.headers.containsKey('Authorization')) {
        final now = DateTime.now();
        secureStorage.writeLastServerVerifiedAt(now);
        onServerVerified?.call();
      }
    }
    handler.next(response);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 401) {
      // Do not loop if the failing endpoint is itself a refresh call
      final isRefreshPath = err.requestOptions.path.contains('/refresh') ||
          err.requestOptions.path == ApiConstants.publicAdminRefresh ||
          err.requestOptions.path == ApiConstants.tenantRefresh;
      if (isRefreshPath) {
        onLogout();
        return handler.next(err);
      }

      final result = await _refreshToken();
      if (result == TokenRefreshResult.success) {
        try {
          final options = err.requestOptions;
          final token = await secureStorage.readAccessToken();
          options.headers['Authorization'] = '${ApiConstants.authHeaderPrefix} $token';
          
          final response = await dio.fetch(options);
          return handler.resolve(response);
        } on DioException catch (retryErr) {
          return handler.next(retryErr);
        }
      } else if (result == TokenRefreshResult.unauthorized) {
        onLogout();
      } else {
        // Network error during refresh: DO NOT LOG OUT!
        // The user is simply offline or connection timed out.
        // Keep session and pass error through.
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

  Future<TokenRefreshResult> _refreshToken() async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }

    final completer = Completer<TokenRefreshResult>();
    _refreshCompleter = completer;

    try {
      final refreshToken = await secureStorage.readRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        completer.complete(TokenRefreshResult.unauthorized);
        return TokenRefreshResult.unauthorized;
      }

      final role = await secureStorage.readUserRole();
      final refreshEndpoint = (role == 'admin') 
          ? ApiConstants.publicAdminRefresh 
          : ApiConstants.tenantRefresh;

      final refreshDio = Dio(BaseOptions(
        baseUrl: ApiConstants.apiBaseUrl,
        connectTimeout: const Duration(seconds: 4),
        receiveTimeout: const Duration(seconds: 4),
      ));
      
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

      if (response.statusCode == 200 && response.data != null) {
        final newAccess = response.data['access'];
        if (newAccess != null) {
          await secureStorage.writeAccessToken(newAccess);
        }
        if (response.data['refresh'] != null) {
          await secureStorage.writeRefreshToken(response.data['refresh']);
        }
        final now = DateTime.now();
        await secureStorage.writeLastServerVerifiedAt(now);
        onServerVerified?.call();
        completer.complete(TokenRefreshResult.success);
        return TokenRefreshResult.success;
      } else {
        completer.complete(TokenRefreshResult.unauthorized);
        return TokenRefreshResult.unauthorized;
      }
    } on DioException catch (dioErr) {
      final status = dioErr.response?.statusCode;
      if (status == 401 || status == 403) {
        completer.complete(TokenRefreshResult.unauthorized);
        return TokenRefreshResult.unauthorized;
      }
      // Connection timeout, socket error, 5xx, or captive portal: network failure
      completer.complete(TokenRefreshResult.networkError);
      return TokenRefreshResult.networkError;
    } catch (_) {
      completer.complete(TokenRefreshResult.networkError);
      return TokenRefreshResult.networkError;
    } finally {
      _refreshCompleter = null;
    }
  }
}
