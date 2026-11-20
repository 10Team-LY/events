import 'package:dio/dio.dart';
import '../connectivity/connectivity_monitor.dart';

/// Interceptor that observes real application HTTP traffic:
/// - 2xx responses prove the backend is reachable, immediately marking state online.
/// - Network-level timeouts and socket failures inform the monitor without false-positives
///   from 400, 401, 403, 404, or other normal business responses.
class NetworkStatusInterceptor extends Interceptor {
  final ConnectivityMonitor _monitor;

  NetworkStatusInterceptor(this._monitor);

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (response.statusCode != null && response.statusCode! >= 200 && response.statusCode! < 300) {
      _monitor.onApiSuccess();
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (_isNetworkFailure(err)) {
      _monitor.onNetworkError(err);
    }
    handler.next(err);
  }

  bool _isNetworkFailure(DioException err) {
    // If the server answered with an HTTP response (400, 401, 403, etc.),
    // the backend is definitely reachable.
    if (err.response != null) {
      return false;
    }

    return err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.sendTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.connectionError;
  }
}

