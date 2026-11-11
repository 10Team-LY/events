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
  final SecureStorageService? secureStorage;
  
  // Private constructor
  DioClient._(SecureStorageService storage, void Function() onLogout)
      : secureStorage = storage {
    dio = Dio(BaseOptions(
      baseUrl: ApiConstants.apiBaseUrl,
      contentType: 'application/json',
      connectTimeout: ApiConstants.defaultRequestTimeout,
      receiveTimeout: ApiConstants.defaultRequestTimeout,
      headers: <String, Object?>{'Accept': 'application/json'},
    ));

    dio.interceptors.addAll([
      AuthInterceptor(dio, storage, onLogout: onLogout),
      TenantInterceptor(storage),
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

  @visibleForTesting
  DioClient.withDio(this.dio, [this.secureStorage]);

  @visibleForTesting
  factory DioClient({required Dio dio, SecureStorageService? secureStorage}) =>
      DioClient.withDio(dio, secureStorage);

  static DioClient? get instance => _instance;

  static DioClient getInstance(SecureStorageService secureStorage, void Function() onLogout) {
    _instance ??= DioClient._(secureStorage, onLogout);
    return _instance!;
  }
}
