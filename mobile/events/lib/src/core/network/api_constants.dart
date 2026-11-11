class ApiConstants {
  // Base URLs with fallback for Android Emulator vs Physical Device
  static String get apiBaseUrl {
    const envUrl = String.fromEnvironment('API_URL');
    if (envUrl.isNotEmpty) return envUrl;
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
  static const String onboardingStatus = 'accounts/onboarding-status/';
  static const String users = 'accounts/users/';

  // Events & Venues
  static const String checkIn = 'events/check-in/';
  static const String checkInSync = 'events/check-in/sync/';
  static const String eventsDashboard = 'events/dashboard/';
  static const String events = 'events/events/';
  static String eventDetail(int id) => 'events/events/$id/';
  static String eventCancel(int id) => 'events/events/$id/cancel/';
  static String eventDuplicate(int id) => 'events/events/$id/duplicate/';
  static String eventAssignStaff(int id) => 'events/events/$id/assign-staff/';
  static const String venues = 'events/venues/';
  static String venueDetail(int id) => 'events/venues/$id/';
  static const String venuesResolveMapLink = 'events/venues/resolve-map-link/';
  static const String venuesMap = 'events/venues/map/';
  static const String geoSearch = 'geo/search/';
  static const String tasks = 'events/tasks/';
  static String taskDetail(int id) => 'events/tasks/$id/';
  static const String staffMyShift = 'events/shifts/my-shift/';

  // Tables
  static const String tables = 'events/tables/';
  static String tableDetail(int id) => 'events/tables/$id/';
  static String eventGenerateTables(int eventId) => 'events/events/$eventId/generate-tables/';

  // Guests (Event Attendee Operations)
  static const String guests = 'events/guests/';
  static String guestDetail(int id) => 'events/guests/$id/';
  static const String guestLookup = 'guests/lookup/';
  static const String guestsBulkCreate = 'guests/bulk-create/';
  static const String guestsBulkAction = 'events/guests/bulk-action/';
  static const String guestsCopyFromEvent = 'guests/copy-from-event/';
  static const String guestsExport = 'events/guests/export/';
  static String eventAddGuests(int eventId) => 'events/events/$eventId/guests/add/';

  // Global Directory Guests & Groups
  static const String directoryGuests = 'guests/guests/';
  static String directoryGuestDetail(int id) => 'guests/guests/$id/';
  static const String guestGroups = 'guests/groups/';
  static String guestGroupDetail(int id) => 'guests/groups/$id/';
  static String guestGroupAddMembers(int id) => 'guests/groups/$id/add-members/';
  static String guestGroupRemoveMembers(int id) => 'guests/groups/$id/remove-members/';
  static String guestGroupSetMembers(int id) => 'guests/groups/$id/set-members/';
  static const String directoryGuestsBulkCreate = 'guests/bulk-create/';
  static const String directoryGuestsExport = 'guests/export/';

  // Local-First Sync Endpoints
  static const String syncBootstrap = 'sync/bootstrap/';
  static String syncChanges(int since, {int limit = 500}) =>
      'sync/changes/?since=$since&limit=$limit';

  // Staff Management Endpoints
  static const String staff = 'accounts/staff/';
  static String staffDetail(int id) => 'accounts/staff/$id/';
  static String staffDeactivate(int id) => 'accounts/staff/$id/deactivate/';
  static String staffActivate(int id) => 'accounts/staff/$id/activate/';
  static String staffResetPassword(int id) => 'accounts/staff/$id/reset-password/';
  static String staffAssignEvents(int id) => 'accounts/staff/$id/assign-events/';
  static const String changePassword = 'accounts/change-password/';
}

