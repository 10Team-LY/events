import 'package:events/src/core/database/app_database.dart';

/// Available non-conflicting time slot candidate.
class AvailableSlot {
  final DateTime startsAt;
  final DateTime endsAt;

  const AvailableSlot({required this.startsAt, required this.endsAt});

  Duration get duration => endsAt.difference(startsAt);
}

/// Pure Dart conflict prevention engine operating entirely on Drift's local `events` table.
class VenueConflictEngine {
  /// Checks if a venue has conflicting events within the half-open range `[start, end)`.
  /// An event ending exactly when another starts (`endsAt == start`) is NOT a conflict.
  /// Only 'upcoming' and 'live' events create conflicts; draft, cancelled, and finished events do not.
  static List<LocalEvent> findConflicts({
    required int venueId,
    required DateTime start,
    required DateTime end,
    required List<LocalEvent> events,
    int? excludeEventId,
  }) {
    final conflicts = events.where((e) {
      if (e.venueId != venueId) return false;
      if (!e.isActive) return false;
      final s = e.status.toLowerCase();
      if (s != 'upcoming' && s != 'live') return false;
      if (excludeEventId != null && e.id == excludeEventId) return false;

      final eventStart = e.date;
      final eventEnd = e.endsAt ?? e.date.add(const Duration(hours: 4));

      // Half-open interval intersection [date, endsAt) & [start, end)
      return eventStart.isBefore(end) && eventEnd.isAfter(start);
    }).toList();

    conflicts.sort((a, b) => a.date.compareTo(b.date));
    return conflicts;
  }

  /// Suggests up to [limit] non-overlapping time windows of length [duration]
  /// at the specified venue, starting from [preferredStart] across today and subsequent days.
  static List<AvailableSlot> findNextAvailableSlots({
    required int venueId,
    required Duration duration,
    required DateTime preferredStart,
    required List<LocalEvent> events,
    int limit = 3,
    int? excludeEventId,
  }) {
    final slots = <AvailableSlot>[];
    final now = DateTime.now();
    var currentSearchStart = preferredStart.isBefore(now)
        ? now.add(const Duration(minutes: 30))
        : preferredStart;

    // 1. First check immediately after existing conflicts on the same day
    final conflicts = findConflicts(
      venueId: venueId,
      start: currentSearchStart,
      end: currentSearchStart.add(duration),
      events: events,
      excludeEventId: excludeEventId,
    );

    if (conflicts.isEmpty) {
      slots.add(AvailableSlot(
        startsAt: currentSearchStart,
        endsAt: currentSearchStart.add(duration),
      ));
    } else {
      // Check right after the latest conflicting event on that day
      final latestConflict = conflicts.reduce((curr, next) {
        final currEnd = curr.endsAt ?? curr.date.add(const Duration(hours: 4));
        final nextEnd = next.endsAt ?? next.date.add(const Duration(hours: 4));
        return currEnd.isAfter(nextEnd) ? curr : next;
      });

      final latestEnd = latestConflict.endsAt ??
          latestConflict.date.add(const Duration(hours: 4));

      if (latestEnd.year == currentSearchStart.year &&
          latestEnd.month == currentSearchStart.month &&
          latestEnd.day == currentSearchStart.day) {
        final subsequentConflicts = findConflicts(
          venueId: venueId,
          start: latestEnd,
          end: latestEnd.add(duration),
          events: events,
          excludeEventId: excludeEventId,
        );
        if (subsequentConflicts.isEmpty) {
          slots.add(AvailableSlot(
            startsAt: latestEnd,
            endsAt: latestEnd.add(duration),
          ));
        }
      }
    }

    if (slots.length >= limit) return slots.take(limit).toList();

    // 2. Search subsequent candidate times over the next 7 days
    const candidateHours = [10, 14, 18, 20];
    for (var dayOffset = 0; dayOffset <= 7; dayOffset++) {
      if (slots.length >= limit) break;

      final targetDate = currentSearchStart.add(Duration(days: dayOffset));
      for (final hour in candidateHours) {
        if (slots.length >= limit) break;

        final candidateStart = DateTime(
          targetDate.year,
          targetDate.month,
          targetDate.day,
          hour,
          0,
        );

        if (candidateStart.isBefore(currentSearchStart)) continue;

        // Skip if this slot was already added
        if (slots.any((s) => s.startsAt.isAtSameMomentAs(candidateStart))) {
          continue;
        }

        final candidateEnd = candidateStart.add(duration);
        final dayConflicts = findConflicts(
          venueId: venueId,
          start: candidateStart,
          end: candidateEnd,
          events: events,
          excludeEventId: excludeEventId,
        );

        if (dayConflicts.isEmpty) {
          slots.add(AvailableSlot(
            startsAt: candidateStart,
            endsAt: candidateEnd,
          ));
        }
      }
    }

    return slots.take(limit).toList();
  }
}
