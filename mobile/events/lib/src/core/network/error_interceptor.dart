import 'package:dio/dio.dart';
import 'api_constants.dart';

class TenantNotFoundException implements Exception {
  final String detail;
  const TenantNotFoundException(this.detail);
  @override
  String toString() => 'TenantNotFoundException: $detail';
}

class UnauthorizedException implements Exception {
  const UnauthorizedException();
  @override
  String toString() => 'UnauthorizedException: Session expired or invalid credentials.';
}

class TicketAlreadyUsedException implements Exception {
  const TicketAlreadyUsedException();
  @override
  String toString() => 'TicketAlreadyUsedException: This ticket has already been used.';
}

class ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.response != null) {
      final response = err.response!;
      final data = response.data;
      
      if (response.statusCode == 400 && data is Map<String, dynamic>) {
        final detail = data['detail'] as String?;
        if (detail != null && detail.contains('No tenant found for X-Tenant-ID')) {
          return handler.next(
            err.copyWith(error: TenantNotFoundException(detail)),
          );
        }
      }
      
      if (response.statusCode == 401) {
        return handler.next(
          err.copyWith(error: const UnauthorizedException()),
        );
      }
      
      if (response.statusCode == 409 && err.requestOptions.path.contains(ApiConstants.checkIn)) {
        return handler.next(
          err.copyWith(error: const TicketAlreadyUsedException()),
        );
      }
    }
    
    handler.next(err);
  }
}
