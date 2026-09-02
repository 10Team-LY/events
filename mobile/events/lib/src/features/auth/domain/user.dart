enum UserRole { organizer, staff, admin }

class User {
  final int id;
  final String username;
  final UserRole role;
  final String accessToken;
  final String refreshToken;
  final String? tenantSlug;

  const User({
    required this.id,
    required this.username,
    required this.role,
    required this.accessToken,
    required this.refreshToken,
    this.tenantSlug,
  });

  User copyWith({
    int? id,
    String? username,
    UserRole? role,
    String? accessToken,
    String? refreshToken,
    String? tenantSlug,
  }) {
    return User(
      id: id ?? this.id,
      username: username ?? this.username,
      role: role ?? this.role,
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      tenantSlug: tenantSlug ?? this.tenantSlug,
    );
  }
}

