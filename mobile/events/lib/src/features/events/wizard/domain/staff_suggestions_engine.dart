import 'package:events/src/core/database/app_database.dart';
import 'package:events/src/features/events/wizard/domain/event_draft_models.dart';

/// Pure Dart staff suggestions engine operating on local Drift data.
class StaffSuggestionsEngine {
  static const Map<String, List<String>> presetCapabilities = {
    'gate_scanner': ['scan_tickets'],
    'reception': ['manual_checkin', 'view_guests', 'edit_rsvp'],
    'usher': ['view_guests', 'seat_guests'],
    'supervisor': [
      'scan_tickets',
      'manual_checkin',
      'view_guests',
      'view_phone_numbers',
      'edit_rsvp',
      'seat_guests',
      'complete_tasks',
    ],
  };

  static List<String> getPresetCapabilities(String role) {
    return presetCapabilities[role] ?? ['scan_tickets'];
  }

  /// Proposes an assignment for each active staff member from Drift.
  /// - Distributes gate scanners across venue gates round-robin.
  /// - Detects overlapping published events in Drift and flags conflicts.
  static List<DraftStaffAssignment> computeSuggestions({
    required List<LocalStaff> staffList,
    required List<LocalEvent> allEvents,
    required List<LocalEventAssignment> existingAssignments,
    required DateTime eventStart,
    required DateTime eventEnd,
    int? currentEventId,
    List<String> venueGates = const [],
  }) {
    final activeStaff = staffList.where((s) => s.isActive).toList()
      ..sort((a, b) => a.fullName.compareTo(b.fullName));

    final gates = venueGates.isNotEmpty
        ? venueGates
        : const ['Gate 1', 'Gate 2', 'VIP Gate'];

    final suggestions = <DraftStaffAssignment>[];
    var scannerIndex = 0;

    final shiftStart = eventStart.subtract(const Duration(minutes: 60));
    final shiftEnd = eventEnd.add(const Duration(minutes: 30));

    // Map published events by ID for quick overlap check
    final activeEventsMap = <int, LocalEvent>{};
    for (final e in allEvents) {
      if (!e.isActive) continue;
      final s = e.status.toLowerCase();
      if (s == 'upcoming' || s == 'live') {
        final eEnd = e.endsAt ?? e.date.add(const Duration(hours: 4));
        if (e.date.isBefore(eventEnd) && eEnd.isAfter(eventStart)) {
          activeEventsMap[e.id] = e;
        }
      }
    }

    for (final staff in activeStaff) {
      final role = staff.role == 'staff' ? 'gate_scanner' : staff.role;
      final capabilities = getPresetCapabilities(role);

      var assignedGate = '';
      if (capabilities.contains('scan_tickets') || role == 'gate_scanner') {
        assignedGate = gates[scannerIndex % gates.length];
        scannerIndex++;
      }

      // Check conflict: is staff assigned to any overlapping event?
      LocalEvent? conflictingEvent;
      for (final assignment in existingAssignments) {
        if (assignment.staffId == staff.id &&
            assignment.responseStatus != 'declined' &&
            assignment.eventId != currentEventId) {
          final overlap = activeEventsMap[assignment.eventId];
          if (overlap != null) {
            conflictingEvent = overlap;
            break;
          }
        }
      }

      final hasConflict = conflictingEvent != null;
      Map<String, dynamic>? conflictDetails;
      String reason;

      if (hasConflict) {
        conflictDetails = {
          'event_id': conflictingEvent.id,
          'event_title': conflictingEvent.title,
          'starts_at': conflictingEvent.date.toIso8601String(),
          'ends_at': conflictingEvent.endsAt?.toIso8601String(),
        };
        reason = "Already assigned to '${conflictingEvent.title}' during this time window.";
      } else {
        reason = "Suggested based on active staff profile.";
      }

      suggestions.add(DraftStaffAssignment(
        staffId: staff.id,
        staffName: staff.fullName.isNotEmpty ? staff.fullName : staff.username,
        staffPhone: staff.phoneNumber,
        role: role,
        capabilities: capabilities,
        gateName: assignedGate,
        shiftStart: shiftStart,
        shiftEnd: shiftEnd,
        instructions: '',
        included: !hasConflict,
        reason: reason,
        hasConflict: hasConflict,
        conflictDetails: conflictDetails,
      ));
    }

    return suggestions;
  }
}
