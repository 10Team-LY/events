import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../utils/secure_storage_service.dart';
import 'api_constants.dart';
import 'auth_interceptor.dart';
import 'tenant_interceptor.dart';
import 'error_interceptor.dart';

class DioClient {
  static DioClient? _instance;
  late final Dio dio;
  late final SecureStorageService secureStorage;
  
  // Private constructor
  DioClient._(this.secureStorage, void Function() onLogout) {
    dio = Dio(BaseOptions(
      baseUrl: ApiConstants.apiBaseUrl,
      contentType: 'application/json',
      connectTimeout: ApiConstants.defaultRequestTimeout,
      receiveTimeout: ApiConstants.defaultRequestTimeout,
      headers: <String, Object?>{'Accept': 'application/json'},
    ));

    dio.interceptors.addAll([
      AuthInterceptor(dio, secureStorage, onLogout: onLogout),
      TenantInterceptor(secureStorage),
      ErrorInterceptor(),
      if (kDebugMode)
        LogInterceptor(
          requestBody: true,
          responseBody: true,
          requestHeader: true,
          responseHeader: true,
          error: true,
        ),
    ]);
  }

  static DioClient getInstance(SecureStorageService secureStorage, void Function() onLogout) {
    _instance ??= DioClient._(secureStorage, onLogout);
    return _instance!;
  }
}
