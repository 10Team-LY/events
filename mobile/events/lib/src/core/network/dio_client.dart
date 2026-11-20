import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../utils/secure_storage_service.dart';
import 'api_constants.dart';
import 'auth_interceptor.dart';
import 'connectivity/connectivity_monitor.dart';
import 'error_interceptor.dart';
import 'interceptors/network_status_interceptor.dart';
import 'tenant_interceptor.dart';

class DioClient {
  static DioClient? _instance;
  late final Dio dio;
  final SecureStorageService? secureStorage;
  
  // Private constructor
  DioClient._(
    SecureStorageService storage,
    void Function() onLogout, {
    VoidCallback? onServerVerified,
  })  : secureStorage = storage {
    dio = Dio(BaseOptions(
      baseUrl: ApiConstants.apiBaseUrl,
      contentType: 'application/json',
      connectTimeout: ApiConstants.defaultConnectTimeout,
      receiveTimeout: ApiConstants.defaultReceiveTimeout,
      sendTimeout: ApiConstants.defaultSendTimeout,
      headers: <String, Object?>{'Accept': 'application/json'},
    ));

    dio.interceptors.addAll([
      StructuredAuditInterceptor(),
      AuthInterceptor(
        dio,
        storage,
        onLogout: onLogout,
        onServerVerified: onServerVerified,
      ),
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

  /// Attach the application's central connectivity monitor to track network health from live traffic.
  void attachConnectivityMonitor(ConnectivityMonitor monitor) {
    dio.interceptors.removeWhere((i) => i is NetworkStatusInterceptor);
    dio.interceptors.add(NetworkStatusInterceptor(monitor));
  }

  @visibleForTesting
  DioClient.withDio(this.dio, [this.secureStorage]);

  @visibleForTesting
  factory DioClient({required Dio dio, SecureStorageService? secureStorage}) =>
      DioClient.withDio(dio, secureStorage);

  static DioClient? get instance => _instance;

  static DioClient getInstance(
    SecureStorageService secureStorage,
    void Function() onLogout, {
    VoidCallback? onServerVerified,
  }) {
    _instance ??= DioClient._(
      secureStorage,
      onLogout,
      onServerVerified: onServerVerified,
    );
    return _instance!;
  }
}

/// Structured network auditing interceptor logging all outbound traffic.
class StructuredAuditInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final method = options.method.toUpperCase();
    final path = options.path;
    final idempotencyKey = options.headers['Idempotency-Key'] ?? 'none';
    debugPrint('[NETWORK] Method: $method, Endpoint: $path, IdempotencyKey: $idempotencyKey');
    handler.next(options);
  }
}
