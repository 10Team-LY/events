import 'dart:convert';
import 'package:flutter/widgets.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/providers/auth_provider.dart';

class StaffCapabilitiesProvider extends ChangeNotifier {
  final AppDatabase _db;
  final AuthProvider _authProvider;

  List<LocalEventAssignment> _assignments = [];
  List<LocalEventAssignment> _allAssignments = [];
  bool _isLoading = true;
  int? _activeEventId;

  StaffCapabilitiesProvider({
    required AppDatabase db,
    required AuthProvider authProvider,
  })  : _db = db,
        _authProvider = authProvider {
    _init();
  }

  List<LocalEventAssignment> get assignments => _assignments;
  List<LocalEventAssignment> get allAssignments => _allAssignments;
  bool get isLoading => _isLoading;
  int? get activeEventId => _activeEventId;

  void setActiveEventId(int? eventId) {
    if (_activeEventId != eventId) {
      _activeEventId = eventId;
      notifyListeners();
    }
  }

  int getEffectiveActiveEventId(List<LocalEvent> availableEvents) {
    if (_activeEventId != null && availableEvents.any((e) => e.id == _activeEventId)) {
      return _activeEventId!;
    }
    return availableEvents.firstOrNull?.id ?? 0;
  }

  void _init() {
    _db.watchMyAssignments().listen((list) {
      _allAssignments = list;
      _assignments = list.where((a) => a.responseStatus != 'declined').toList();
      _isLoading = false;
      notifyListeners();
    });
  }

  /// Whether the user has supervisor privileges overall or for a given event.
  bool isSupervisor([int? eventId]) {
    if (_authProvider.isOwner) return true;
    if (_authProvider.isSupervisor) return true;
    if (eventId != null) {
      final assignment = getAssignment(eventId);
      if (assignment != null && assignment.role.toLowerCase() == 'supervisor') {
        return true;
      }
    }
    return false;
  }

  /// Supervisors & organizers can create events via wizard.
  bool get canCreateEvents {
    if (_authProvider.isOwner) return true;
    if (_authProvider.isSupervisor) return true;
    return false;
  }

  /// Checks if the staff user has a specific capability.
  /// If [eventId] is provided, checks against that event's assignment.
  /// If [eventId] is null, returns true if capability is granted in ANY assigned event.
  bool can(String capability, [int? eventId]) {
    if (_authProvider.isOwner) return true;
    if (isSupervisor(eventId)) return true;

    if (eventId != null) {
      final assignment = getAssignment(eventId);
      if (assignment == null) return false;
      return _hasCapability(assignment, capability);
    }

    // Check across all assignments
    for (final assignment in _assignments) {
      if (_hasCapability(assignment, capability)) {
        return true;
      }
    }
    return false;
  }

  bool _hasCapability(LocalEventAssignment assignment, String capability) {
    if (assignment.role.toLowerCase() == 'supervisor') return true;
    try {
      final raw = assignment.capabilities;
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.contains(capability);
      }
    } catch (_) {}
    return false;
  }

  LocalEventAssignment? getAssignment(int eventId) {
    try {
      return _assignments.firstWhere((a) => a.eventId == eventId);
    } catch (_) {
      return null;
    }
  }

  String getRole(int? eventId) {
    if (eventId != null) {
      final assignment = getAssignment(eventId);
      if (assignment != null && assignment.role.isNotEmpty) {
        return assignment.role;
      }
    }
    return _authProvider.defaultRole ?? 'staff';
  }

  String getRoleLabel(BuildContext context, int? eventId) {
    final role = getRole(eventId).toLowerCase();
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    switch (role) {
      case 'supervisor':
        return isArabic ? 'مشرف ميداني' : 'Supervisor';
      case 'gate_scanner':
        return isArabic ? 'ماسح البوابة' : 'Gate Scanner';
      case 'reception':
        return isArabic ? 'استقبال' : 'Reception';
      case 'usher':
        return isArabic ? 'مرشد' : 'Usher';
      default:
        return isArabic ? 'موظف' : 'Staff';
    }
  }
}
