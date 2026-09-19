// import 'dart:io' show Platform;
// import 'package:flutter/foundation.dart';

class ApiConstants {
  // Base URLs with fallback for Android Emulator vs Physical Device
  static String get apiBaseUrl {
    // Use --dart-define=API_URL=http://your-lan-ip:8000/api/ when running on physical device
    const envUrl = String.fromEnvironment('API_URL');
    if (envUrl.isNotEmpty) return envUrl;

    // Fallback defaults
    // if (!kIsWeb && Platform.isAndroid) {
    //   return 'http://192.168.0.110:8000/api/';
    // }
    return 'http://192.168.0.111:8000/api/'; // Default local network IP
  }

  static const String tenantHeaderKey = 'X-Tenant-ID';
  static const String authHeaderPrefix = 'Bearer';
  static const Duration defaultRequestTimeout = Duration(seconds: 30);

  // ---------- Endpoints ----------

  // PUBLIC ENDPOINTS (Must NEVER send X-Tenant-ID)
  static const String publicAdminLogin = 'public/accounts/login/';
  static const String publicAdminRefresh = 'public/accounts/login/refresh/';
  static const String publicTenantsRegister = 'public/tenants/register/';
  static String publicTenantStatus(String slug) =>
      'public/tenants/status/$slug/';

  // TENANT-SCOPED ENDPOINTS (Must ALWAYS send X-Tenant-ID)
  static const String tenantLogin = 'public/accounts/login/';
  static const String tenantRefresh = 'accounts/login/refresh/';
  static const String usersMe = 'accounts/users/me/';
  static const String checkIn = 'events/check-in/';
}
