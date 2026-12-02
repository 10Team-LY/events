import 'package:events/l10n/app_localizations.dart';

/// Defines the policy governing an application action when network connectivity is absent.
enum ActionPolicy {
  /// The action writes directly to the local SQLite (Drift) database and outbox.
  /// Proceeds immediately with zero network latency, zero blocking, and optimistic UI updates.
  offlineCapable,

  /// The action strictly requires active backend reachability (e.g. server deduplication,
  /// token revocation, credential generation, or destructive operations).
  onlineOnly,

  /// The action prompts the user with an explicit decision dialog (proceed offline vs wait).
  promptOffline,
}

/// Registry of user and system actions with their assigned network policy and localized presentation.
enum AppAction {
  // --- Offline Capable Actions (Local-first & Outbox) ---
  completeTask,
  reopenTask,
  editTask,
  changeRsvp,
  assignTable,
  editCompanions,
  editGuest,
  groupMembership,
  editEvent,
  checkInScan,

  // --- Online Only Actions (Strict Server Reachability) ---
  createEvent,
  createVenue,
  createStaff,
  createTask,
  createGuest,
  deleteItem,
  sendInvitations,
  designInvitation,
  copyFromEvent,
  exportData,
  changePassword,
  logoutAll,
  deleteAccount,
  resetPassword,
  manualSync,

  // --- Prompt Offline Actions (User Choice) ---
  bulkImport;

  /// Returns the network policy governing this action.
  ActionPolicy get policy {
    switch (this) {
      case AppAction.completeTask:
      case AppAction.reopenTask:
      case AppAction.editTask:
      case AppAction.changeRsvp:
      case AppAction.assignTable:
      case AppAction.editCompanions:
      case AppAction.editGuest:
      case AppAction.groupMembership:
      case AppAction.editEvent:
      case AppAction.checkInScan:
        return ActionPolicy.offlineCapable;

      case AppAction.createEvent:
      case AppAction.createVenue:
      case AppAction.createStaff:
      case AppAction.createTask:
      case AppAction.createGuest:
      case AppAction.deleteItem:
      case AppAction.sendInvitations:
      case AppAction.designInvitation:
      case AppAction.copyFromEvent:
      case AppAction.exportData:
      case AppAction.changePassword:
      case AppAction.logoutAll:
      case AppAction.deleteAccount:
      case AppAction.resetPassword:
      case AppAction.manualSync:
        return ActionPolicy.onlineOnly;

      case AppAction.bulkImport:
        return ActionPolicy.promptOffline;
    }
  }

  /// Returns the human-readable, localized name of this action.
  String localizedLabel(AppLocalizations l10n) {
    switch (this) {
      case AppAction.completeTask:
        return l10n.actionCompleteTask;
      case AppAction.reopenTask:
        return l10n.actionReopenTask;
      case AppAction.editTask:
        return l10n.actionEditTask;
      case AppAction.changeRsvp:
        return l10n.actionChangeRsvp;
      case AppAction.assignTable:
        return l10n.actionAssignTable;
      case AppAction.editCompanions:
        return l10n.actionEditCompanions;
      case AppAction.editGuest:
        return l10n.actionEditGuest;
      case AppAction.groupMembership:
        return l10n.actionGroupMembership;
      case AppAction.editEvent:
        return l10n.actionEditEvent;
      case AppAction.checkInScan:
        return l10n.actionCheckInScan;

      case AppAction.createEvent:
        return l10n.actionCreateEvent;
      case AppAction.createVenue:
        return l10n.actionCreateVenue;
      case AppAction.createStaff:
        return l10n.actionCreateStaff;
      case AppAction.createTask:
        return l10n.actionCreateTask;
      case AppAction.createGuest:
        return l10n.actionCreateGuest;
      case AppAction.deleteItem:
        return l10n.actionDelete;
      case AppAction.sendInvitations:
        return l10n.actionSendInvitations;
      case AppAction.designInvitation:
        return l10n.actionDesignInvitation;
      case AppAction.copyFromEvent:
        return l10n.actionCopyFromEvent;
      case AppAction.exportData:
        return l10n.actionExportData;
      case AppAction.changePassword:
        return l10n.actionChangePassword;
      case AppAction.logoutAll:
        return l10n.actionLogoutAll;
      case AppAction.deleteAccount:
        return l10n.actionDeleteAccount;
      case AppAction.resetPassword:
        return l10n.actionResetPassword;
      case AppAction.manualSync:
        return l10n.actionManualSync;

      case AppAction.bulkImport:
        return l10n.actionBulkImport;
    }
  }
}

