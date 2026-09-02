import 'package:dio/dio.dart';

import '../../../../core/network/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/network/error_interceptor.dart';
import '../../../../core/network/tenant_interceptor.dart';
import '../../../../core/utils/secure_storage_service.dart';
import '../../domain/user.dart';
import '../dto/login_request_dto.dart';
import '../dto/login_response_dto.dart';

enum AuthError {
  invalidCredentials,
  serverError,
  networkError,
  endpointNotFound,
  validationError,
  tenantNotFound,
  missingTenantSlug,
}

extension AuthErrorDiagnostics on AuthError {
  String get debugLabel {
    switch (this) {
      case AuthError.invalidCredentials:
        return '401 Invalid username or password';
      case AuthError.serverError:
        return '5xx Server error';
      case AuthError.networkError:
        return 'Connection error / timeout';
      case AuthError.endpointNotFound:
        return '404 Endpoint not found';
      case AuthError.validationError:
        return '400 Validation error';
      case AuthError.tenantNotFound:
        return "400 Backend rejected X-Tenant-ID value";
      case AuthError.missingTenantSlug:
        return 'Local error: no tenant slug in SecureStorage';
    }
  }

  bool get isCredentialIssue => this == AuthError.invalidCredentials;
  bool get isTenantIssue =>
      this == AuthError.tenantNotFound || this == AuthError.missingTenantSlug;
}

AuthError _mapDioException(DioException e) {
  final innerError = e.error;

  if (innerError is TenantNotFoundException) {
    return AuthError.tenantNotFound;
  }
  if (innerError is MissingTenantSlugException) {
    return AuthError.missingTenantSlug;
  }
  if (innerError is UnauthorizedException) {
    return AuthError.invalidCredentials;
  }

  final statusCode = e.response?.statusCode;
  if (statusCode == 401) {
    return AuthError.invalidCredentials;
  }
  if (statusCode == 404) {
    return AuthError.endpointNotFound;
  }
  if (statusCode != null && statusCode >= 400 && statusCode < 500) {
    return AuthError.invalidCredentials;
  }
  if (e.type == DioExceptionType.connectionError ||
      e.type == DioExceptionType.connectionTimeout ||
      e.type == DioExceptionType.sendTimeout ||
      e.type == DioExceptionType.receiveTimeout) {
    return AuthError.networkError;
  }
  return AuthError.serverError;
}

class AuthService {
  late final DioClient _dioClient;
  final SecureStorageService _secureStorage;

  AuthService({
    DioClient? dioClient,
    SecureStorageService? secureStorage,
  })  : _secureStorage = secureStorage ?? SecureStorageService() {
    _dioClient = dioClient ?? DioClient.getInstance(_secureStorage, logout);
  }

  Future<User> login(String username, String password) async {
    try {
      final requestDto = LoginRequestDto(
        username: username.trim(),
        password: password.trim(),
      );

      final response = await _dioClient.dio.post(
        ApiConstants.tenantLogin,
        data: requestDto.toJson(),
      );

      final responseDto = LoginResponseDto.fromJson(
        response.data as Map<String, dynamic>,
      );
      final user = responseDto.toDomain();

      await _persistSession(user, responseDto);

      return user;
    } on DioException catch (e) {
      throw _mapDioException(e);
    } catch (e) {
      throw AuthError.serverError;
    }
  }

  Future<void> _persistSession(User user, LoginResponseDto responseDto) async {
    await _secureStorage.writeAccessToken(user.accessToken);
    await _secureStorage.writeRefreshToken(user.refreshToken);

    final slug = user.tenantSlug ?? responseDto.schemaName;
    if (slug != null && slug.trim().isNotEmpty) {
      await _secureStorage.writeTenantSlug(slug.trim());
    }

    await _secureStorage.writeUserId(user.id);
    await _secureStorage.writeUsername(user.username);
    await _secureStorage.writeUserRole(user.role.name);
  }

  Future<void> logout() async {
    await _secureStorage.deleteAccessToken();
    await _secureStorage.deleteRefreshToken();
    await _secureStorage.deleteUserId();
    await _secureStorage.deleteUsername();
    await _secureStorage.deleteUserRole();
  }
}

class PublicAuthService {
  late final DioClient _dioClient;
  final SecureStorageService _secureStorage;

  PublicAuthService({
    DioClient? dioClient,
    SecureStorageService? secureStorage,
  })  : _secureStorage = secureStorage ?? SecureStorageService() {
    _dioClient = dioClient ?? DioClient.getInstance(_secureStorage, logout);
  }

  Future<User> login(String username, String password) async {
    try {
      final requestDto = LoginRequestDto(
        username: username.trim(),
        password: password.trim(),
      );

      final response = await _dioClient.dio.post(
        ApiConstants.publicAdminLogin,
        data: requestDto.toJson(),
      );

      final responseDto = LoginResponseDto.fromJson(
        response.data as Map<String, dynamic>,
      );
      final user = responseDto.toDomain();

      await _secureStorage.writeAccessToken(user.accessToken);
      await _secureStorage.writeRefreshToken(user.refreshToken);
      await _secureStorage.writeUserId(user.id);
      await _secureStorage.writeUsername(user.username);
      await _secureStorage.writeUserRole(user.role.name);

      final slug = user.tenantSlug ?? responseDto.schemaName;
      if (slug != null && slug.trim().isNotEmpty) {
        await _secureStorage.writeTenantSlug(slug.trim());
      }

      return user;
    } on DioException catch (e) {
      throw _mapDioException(e);
    } catch (e) {
      throw AuthError.serverError;
    }
  }

  Future<void> logout() async {
    await _secureStorage.deleteAccessToken();
    await _secureStorage.deleteRefreshToken();
    await _secureStorage.deleteUserId();
    await _secureStorage.deleteUsername();
    await _secureStorage.deleteUserRole();
  }
}

class TenantRegistrationService {
  late final DioClient _dioClient;
  final SecureStorageService _secureStorage;

  TenantRegistrationService({
    DioClient? dioClient,
    SecureStorageService? secureStorage,
  }) : _secureStorage = secureStorage ?? SecureStorageService() {
    _dioClient = dioClient ?? DioClient.getInstance(_secureStorage, () {});
  }

  Future<Map<String, dynamic>> register(Map<String, dynamic> body) async {
    try {
      final response = await _dioClient.dio.post(
        ApiConstants.publicTenantsRegister,
        data: body,
      );
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      throw _mapDioException(e);
    } catch (e) {
      throw AuthError.serverError;
    }
  }

  Future<Map<String, dynamic>> fetchStatus(String schemaName) async {
    try {
      final response = await _dioClient.dio.get(
        ApiConstants.publicTenantStatus(schemaName),
      );
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      throw _mapDioException(e);
    } catch (e) {
      throw AuthError.serverError;
    }
  }

  Future<void> persistTenantSlug(String slug) =>
      _secureStorage.writeTenantSlug(slug.trim());
}
