import '../../domain/user.dart';

class LoginResponseDto {
  final String access;
  final String refresh;
  final String role;
  final int userId;
  final String username;
  final String? schemaName;
  final String? tenantSlug;

  const LoginResponseDto({
    required this.access,
    required this.refresh,
    required this.role,
    required this.userId,
    required this.username,
    this.schemaName,
    this.tenantSlug,
  });

  factory LoginResponseDto.fromJson(Map<String, dynamic> json) {
    return LoginResponseDto(
      access: json['access'] as String? ?? '',
      refresh: json['refresh'] as String? ?? '',
      role: json['role'] as String? ?? 'organizer',
      userId: (json['user_id'] as num?)?.toInt() ?? 0,
      username: json['username'] as String? ?? '',
      schemaName: json['schema_name'] as String?,
      tenantSlug: json['tenant_slug'] as String? ?? json['schema_name'] as String?,
    );
  }

  User toDomain() {
    final UserRole userRole;
    final roleLower = role.toLowerCase();
    if (roleLower == 'admin' || roleLower == 'superuser' || roleLower == 'platform_admin') {
      userRole = UserRole.admin;
    } else if (roleLower == 'organizer') {
      userRole = UserRole.organizer;
    } else {
      userRole = UserRole.staff;
    }

    final resolvedSlug = (tenantSlug?.isNotEmpty ?? false)
        ? tenantSlug
        : (schemaName?.isNotEmpty ?? false)
            ? schemaName
            : null;

    return User(
      id: userId,
      username: username,
      role: userRole,
      accessToken: access,
      refreshToken: refresh,
      tenantSlug: resolvedSlug,
    );
  }
}

