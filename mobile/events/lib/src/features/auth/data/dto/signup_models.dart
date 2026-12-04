class SendOtpRequest {
  final String identifier;
  final String purpose;

  SendOtpRequest({
    required this.identifier,
    this.purpose = 'EMAIL_VERIFY',
  });

  Map<String, dynamic> toJson() => {
        'identifier': identifier,
        'purpose': purpose,
      };
}

class CheckAvailabilityRequest {
  final String identifier;
  final String type;

  CheckAvailabilityRequest({
    required this.identifier,
    required this.type,
  });

  Map<String, dynamic> toJson() => {
        'identifier': identifier,
        'type': type,
      };
}

class CheckAvailabilityResponse {
  final bool available;
  final String message;

  CheckAvailabilityResponse({
    required this.available,
    required this.message,
  });

  factory CheckAvailabilityResponse.fromJson(Map<String, dynamic> json) {
    return CheckAvailabilityResponse(
      available: json['available'] ?? false,
      message: json['message'] ?? '',
    );
  }
}

class SendOtpResponse {
  final bool success;
  final String message;
  final String? expiresAt;

  SendOtpResponse({
    required this.success,
    required this.message,
    this.expiresAt,
  });

  factory SendOtpResponse.fromJson(Map<String, dynamic> json) {
    return SendOtpResponse(
      success: json['success'] ?? false,
      message: json['message'] ?? '',
      expiresAt: json['expires_at'],
    );
  }
}

class VerifyOtpRequest {
  final String identifier;
  final String otpCode;
  final String purpose;

  VerifyOtpRequest({
    required this.identifier,
    required this.otpCode,
    this.purpose = 'EMAIL_VERIFY',
  });

  Map<String, dynamic> toJson() => {
        'identifier': identifier,
        'otp_code': otpCode,
        'purpose': purpose,
      };
}

class VerifyOtpResponse {
  final bool success;
  final bool valid;
  final String message;

  VerifyOtpResponse({
    required this.success,
    required this.valid,
    required this.message,
  });

  factory VerifyOtpResponse.fromJson(Map<String, dynamic> json) {
    return VerifyOtpResponse(
      success: json['success'] ?? false,
      valid: json['valid'] ?? false,
      message: json['message'] ?? '',
    );
  }
}

class RegisterTenantRequest {
  final String firstName;
  final String lastName;
  final String contactEmail;
  final String contactPhone;
  final String organizerPassword;

  RegisterTenantRequest({
    required this.firstName,
    required this.lastName,
    required this.contactEmail,
    required this.contactPhone,
    required this.organizerPassword,
  });

  Map<String, dynamic> toJson() => {
        'first_name': firstName,
        'last_name': lastName,
        'contact_email': contactEmail,
        'contact_phone': contactPhone,
        'organizer_password': organizerPassword,
      };
}

class RegisterTenantResponse {
  final String message;
  final String schemaName;
  final String provisioningStatus;
  final String statusCheckUrl;

  RegisterTenantResponse({
    required this.message,
    required this.schemaName,
    required this.provisioningStatus,
    required this.statusCheckUrl,
  });

  factory RegisterTenantResponse.fromJson(Map<String, dynamic> json) {
    return RegisterTenantResponse(
      message: json['message'] ?? '',
      schemaName: json['schema_name'] ?? '',
      provisioningStatus: json['provisioning_status'] ?? '',
      statusCheckUrl: json['status_check_url'] ?? '',
    );
  }
}

class TenantStatusResponse {
  final String provisioningStatus;

  TenantStatusResponse({
    required this.provisioningStatus,
  });

  factory TenantStatusResponse.fromJson(Map<String, dynamic> json) {
    return TenantStatusResponse(
      provisioningStatus: json['provisioning_status'] ?? '',
    );
  }
}

class UnifiedLoginRequest {
  final String username;
  final String password;

  UnifiedLoginRequest({
    required this.username,
    required this.password,
  });

  Map<String, dynamic> toJson() => {
        'username': username,
        'password': password,
      };
}

class UnifiedLoginResponse {
  final String access;
  final String refresh;
  final String tenantSlug;
  final String role;
  final String? defaultRole;
  final List<String> permissions;
  final bool mustChangePassword;
  final String? fullName;
  final String? username;
  final String? organizationName;
  final bool hasUsablePassword;
  final int deletionGraceDays;

  UnifiedLoginResponse({
    required this.access,
    required this.refresh,
    required this.tenantSlug,
    required this.role,
    this.defaultRole,
    this.permissions = const [],
    this.mustChangePassword = false,
    this.fullName,
    this.username,
    this.organizationName,
    this.hasUsablePassword = true,
    this.deletionGraceDays = 7,
  });

  factory UnifiedLoginResponse.fromJson(Map<String, dynamic> json) {
    List<String> parsedPermissions = [];
    if (json['permissions'] is List) {
      parsedPermissions = (json['permissions'] as List)
          .map((e) => e.toString())
          .toList();
    } else if (json['user'] is Map && json['user']['permissions'] is List) {
      parsedPermissions = (json['user']['permissions'] as List)
          .map((e) => e.toString())
          .toList();
    }

    final defRole = (json['default_role'] ??
        (json['user'] is Map ? json['user']['default_role'] : null)) as String?;

    return UnifiedLoginResponse(
      access: json['access'] ?? '',
      refresh: json['refresh'] ?? '',
      tenantSlug: json['tenant_slug'] ?? '',
      role: json['role'] ?? '',
      defaultRole: defRole,
      permissions: parsedPermissions,
      mustChangePassword: json['must_change_password'] as bool? ?? false,
      fullName: json['full_name'] as String?,
      username: json['username'] as String?,
      organizationName: (json['organization_name'] ?? json['tenant_name']) as String?,
      hasUsablePassword: json['has_usable_password'] as bool? ?? true,
      deletionGraceDays: (json['deletion_grace_days'] as num?)?.toInt() ?? 7,
    );
  }
}

