class ApiConstants {
  // Base URLs with fallback for Android Emulator vs Physical Device
  static String get apiBaseUrl {
    const envUrl = String.fromEnvironment('API_URL');
    if (envUrl.isNotEmpty) return envUrl;
    // return 'http://192.168.43.50:8000/api/'; // Default local network IP
    // return 'http://192.168.0.111:8000/api/'; // Default local network IP
    return 'http://192.168.0.116:8000/api/'; // Default local network IP
  }

  static const String tenantHeaderKey = 'X-Tenant-ID';
  static const String authHeaderPrefix = 'Bearer';
  static const Duration defaultConnectTimeout = Duration(seconds: 8);
  static const Duration defaultReceiveTimeout = Duration(seconds: 10);
  static const Duration defaultSendTimeout = Duration(seconds: 10);
  static const Duration interactiveActionTimeout = Duration(seconds: 10);
  static const Duration backgroundSyncTimeout = Duration(seconds: 45);
  static const Duration defaultRequestTimeout = Duration(seconds: 10);

  // ---------- Endpoints ----------

  // PUBLIC ENDPOINTS (Must NEVER send X-Tenant-ID)
  static const String publicAdminLogin = 'public/accounts/login/';
  static const String publicAdminRefresh = 'public/accounts/login/refresh/';
  static const String publicTenantsRegister = 'public/tenants/register/';
  static const String publicGoogleLogin = 'public/accounts/google-login/';
  static String publicTenantStatus(String slug) =>
      'public/tenants/status/$slug/';

  // Google OAuth 2.0 Credentials (Organizers)
  static const String googleWebClientId =
      '1095246344379-q8i80hdfo2v5eiafnod0q4o9oqnb9guh.apps.googleusercontent.com';
  static const String googleIosClientId =
      '1095246344379-4scrsev9kd4afjo3dfhd6poeeopmskq9.apps.googleusercontent.com';

  // TENANT-SCOPED ENDPOINTS (Must ALWAYS send X-Tenant-ID)
  static const String tenantLogin = 'public/accounts/login/';
  static const String publicCancelDeletion = 'public/accounts/cancel-deletion/';
  static const String tenantRefresh = 'accounts/login/refresh/';
  static const String usersMe = 'accounts/users/me/';
  static const String onboardingStatus = 'accounts/onboarding-status/';
  static const String users = 'accounts/users/';

  // Events & Venues
  static const String checkIn = 'events/check-in/';
  static const String checkInSync = 'events/check-in/sync/';
  static const String checkInUndo = 'events/check-in/undo/';
  static const String eventsDashboard = 'events/dashboard/';
  static const String events = 'events/events/';
  static const String eventWizardSubmit = 'events/events/wizard-submit/';
  static const String eventsBulkDelete = 'events/events/bulk-delete/';
  static const String eventsBulkCancel = 'events/events/bulk-cancel/';
  static String eventDetail(int id) => 'events/events/$id/';
  static String eventCancel(int id) => 'events/events/$id/cancel/';
  static String eventDuplicate(int id) => 'events/events/$id/duplicate/';
  static String eventAssignStaff(int id) => 'events/events/$id/assign-staff/';
  static const String venues = 'events/venues/';
  static const String venuesAvailability = 'events/venues/availability/';
  static String venueSchedule(int id) => 'events/venues/$id/schedule/';
  static const String venuesBulkDelete = 'events/venues/bulk-delete/';
  static const String venuesBulkArchive = 'events/venues/bulk-archive/';
  static String venueDetail(int id) => 'events/venues/$id/';
  static const String venuesResolveMapLink = 'events/venues/resolve-map-link/';
  static const String venuesMap = 'events/venues/map/';
  static const String geoSearch = 'geo/search/';
  static const String tasks = 'events/tasks/';
  static const String tasksBulkUpdateStatus =
      'events/tasks/bulk-update-status/';
  static const String tasksBulkDelete = 'events/tasks/bulk-delete/';
  static String taskDetail(int id) => 'events/tasks/$id/';
  static const String staffMyShift = 'events/shifts/my-shift/';

  // Event Publishing, Staff & Seating
  static String eventPublish(int id) => 'events/events/$id/publish/';
  static String eventStaffSuggestions(int id) =>
      'events/events/$id/staff-suggestions/';
  static String eventStaff(int id) => 'events/events/$id/staff/';
  static String eventStaffRenotify(int id) =>
      'events/events/$id/staff/renotify/';
  static String eventMyAssignmentSeen(int id) =>
      'events/events/$id/my-assignment/seen/';
  static String eventMyAssignmentDecline(int id) =>
      'events/events/$id/my-assignment/decline/';
  static String eventMyAssignmentAccept(int id) =>
      'events/events/$id/my-assignment/accept/';
  static String eventCopyTables(int id) => 'events/events/$id/copy-tables/';
  static String eventAutoSeat(int id) => 'events/events/$id/auto-seat/';
  static String eventClearSeating(int id) => 'events/events/$id/clear-seating/';
  static const String eventHosts = 'events/hosts/';
  static const String eventPasses = 'events/passes/';
  static String eventPassDetail(int id) => 'events/passes/$id/';
  static String eventPassRotate(int id) => 'events/passes/$id/rotate/';
  static String eventPassRevoke(int id) => 'events/passes/$id/revoke/';
  static String eventPassMarkSent(int id) => 'events/passes/$id/mark-sent/';
  static String eventHostDetail(int id) => 'events/hosts/$id/';
  static const String invitationsTemplates = 'invitations/templates/';
  static String invitationsTemplateThumb(String id) =>
      'invitations/templates/$id/thumb/';
  static const String invitationsPreview = 'invitations/preview/';
  static const String invitationsMessagePreview =
      'invitations/message-preview/';
  static String invitationPassCard(int eventId, {int? passId}) => passId != null
      ? 'invitations/events/$eventId/pass-card/?pass_id=$passId'
      : 'invitations/events/$eventId/pass-card/';
  static String invitationGuestCard(int eventId, int eventGuestId) =>
      'invitations/events/$eventId/guest-cards/$eventGuestId/';
  static const String invitationsMessagingReadiness =
      'invitations/messaging/readiness/';
  static String invitationsCampaigns(int eventId) =>
      'invitations/events/$eventId/campaigns/';
  static String invitationsCampaignDetail(int eventId, String campaignId) =>
      'invitations/events/$eventId/campaigns/$campaignId/';
  static String invitationsCampaignAction(
    int eventId,
    String campaignId,
    String action,
  ) => 'invitations/events/$eventId/campaigns/$campaignId/$action/';
  static String invitationsSend(int eventId) =>
      'invitations/events/$eventId/send/';
  static String invitationsResendGuest(int eventId, int eventGuestId) =>
      'invitations/events/$eventId/guests/$eventGuestId/resend/';
  static String invitationsDeliveryStats(int eventId) =>
      'invitations/events/$eventId/delivery-stats/';
  static String invitationsSimulateWebhook(int eventId) =>
      'invitations/events/$eventId/simulate-webhook/';
  static const String invitationsMessagingConfig =
      'invitations/messaging-config/';
  static const String guestsMove = 'events/guests/move/';
  static String guestToggleLock(int id) => 'events/guests/$id/toggle-lock/';

  // Tables
  static const String tables = 'events/tables/';
  static String tableDetail(int id) => 'events/tables/$id/';
  static String eventGenerateTables(int eventId) =>
      'events/events/$eventId/generate-tables/';

  // Guests (Event Attendee Operations)
  static const String guests = 'events/guests/';
  static String guestDetail(int id) => 'events/guests/$id/';
  static const String guestLookup = 'guests/lookup/';
  static const String guestsBulkCreate = 'guests/bulk-create/';
  static const String guestsBulkAction = 'events/guests/bulk-action/';
  static const String guestsCopyFromEvent = 'guests/copy-from-event/';
  static const String guestsExport = 'events/guests/export/';
  static String eventAddGuests(int eventId) =>
      'events/events/$eventId/guests/add/';

  // Global Directory Guests & Groups
  static const String directoryGuests = 'guests/guests/';
  static const String directoryGuestsBulkDelete = 'guests/guests/bulk-delete/';
  static String directoryGuestDetail(int id) => 'guests/guests/$id/';
  static const String guestGroups = 'guests/groups/';
  static const String guestGroupsBulkDelete = 'guests/groups/bulk-delete/';
  static String guestGroupDetail(int id) => 'guests/groups/$id/';
  static String guestGroupAddMembers(int id) =>
      'guests/groups/$id/add-members/';
  static String guestGroupRemoveMembers(int id) =>
      'guests/groups/$id/remove-members/';
  static String guestGroupSetMembers(int id) =>
      'guests/groups/$id/set-members/';
  static const String directoryGuestsBulkCreate = 'guests/bulk-create/';
  static const String directoryGuestsExport = 'guests/export/';

  // Local-First Sync Endpoints
  static const String syncBootstrap = 'sync/bootstrap/';
  static String syncChanges(int since, {int limit = 500}) =>
      'sync/changes/?since=$since&limit=$limit';

  // Staff Management Endpoints
  static const String staff = 'accounts/staff/';
  static const String staffBulkCreate = 'accounts/staff/bulk-create/';
  static const String staffBulkDelete = 'accounts/staff/bulk-delete/';
  static String staffDetail(int id) => 'accounts/staff/$id/';
  static String staffDeactivate(int id) => 'accounts/staff/$id/deactivate/';
  static String staffActivate(int id) => 'accounts/staff/$id/activate/';
  static String staffResetPassword(int id) =>
      'accounts/staff/$id/reset-password/';
  static String staffAssignEvents(int id) =>
      'accounts/staff/$id/assign-events/';
  static const String changePassword = 'accounts/change-password/';
  static const String deleteAccount = 'accounts/delete-account/';

  // Notifications Endpoints
  static const String notifications = 'notifications/';
  static const String notificationsSummary = 'notifications/summary/';
  static const String notificationsMarkSeen = 'notifications/mark-seen/';
  static const String notificationsDevices = 'notifications/devices/';
  static const String notificationsDevicesUnregister =
      'notifications/devices/unregister/';
  static const String notificationsMarkRead = 'notifications/mark-read/';
  static const String notificationsMarkAllRead = 'notifications/mark-all-read/';
  static const String notificationsPreferences = 'notifications/preferences/';
  static const String notificationsTestSend = 'notifications/test-send/';
}
