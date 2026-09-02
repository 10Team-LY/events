import 'package:dio/dio.dart';
import '../utils/secure_storage_service.dart';
import 'api_constants.dart';

class MissingTenantSlugException implements Exception {
  final String path;
  const MissingTenantSlugException(this.path);

  @override
  String toString() => 'MissingTenantSlugException: Request to "$path" is tenant-scoped '
      'but no tenant slug was found. Please select a tenant first.';
}

class TenantInterceptor extends Interceptor {
  final SecureStorageService secureStorage;
  const TenantInterceptor(this.secureStorage);

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final path = options.path;
    
    // Skip entirely for public endpoints and RSVP routes
    if (path.startsWith('public/') || path.startsWith('events/rsvp/')) {
      options.headers.remove(ApiConstants.tenantHeaderKey);
      return handler.next(options);
    }

    // Require for everything else
    final slug = await secureStorage.readTenantSlug();
    if (slug == null || slug.trim().isEmpty) {
      return handler.reject(
        DioException(
          requestOptions: options,
          error: MissingTenantSlugException(path),
          type: DioExceptionType.cancel,
        ),
      );
    }

    options.headers[ApiConstants.tenantHeaderKey] = slug.trim();
    return handler.next(options);
  }
}
