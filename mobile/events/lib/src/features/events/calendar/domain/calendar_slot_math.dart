import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../../home/data/models/event_summary_model.dart';
import 'calendar_models.dart';

/// Pure Dart layout and coordinate math for calendar day timelines.
class CalendarSlotMath {
  const CalendarSlotMath._();

  /// Snaps minutes to the nearest multiple of [interval] (default 15 minutes).
  static int snapMinutes(int minutes, [int interval = 15]) {
    if (interval <= 1) return minutes.clamp(0, 59);
    final remainder = minutes % interval;
    if (remainder >= interval / 2) {
      return math.min(60, minutes + (interval - remainder));
    } else {
      return minutes - remainder;
    }
  }

  /// Converts a [time] to vertical pixel offset within a lane.
  static double timeToOffsetY(
    TimeOfDay time, {
    required double hourHeight,
    int startHour = 0,
  }) {
    final totalHours = (time.hour - startHour) + (time.minute / 60.0);
    return math.max(0.0, totalHours * hourHeight);
  }

  /// Converts a vertical pixel offset to a snapped [TimeOfDay].
  static TimeOfDay offsetYToTime(
    double offsetY, {
    required double hourHeight,
    int startHour = 0,
    int snapInterval = 15,
  }) {
    if (offsetY <= 0) return TimeOfDay(hour: startHour, minute: 0);

    final totalHours = offsetY / hourHeight;
    var hour = startHour + totalHours.floor();
    var minute = ((totalHours - totalHours.floor()) * 60).round();

    minute = snapMinutes(minute, snapInterval);
    if (minute >= 60) {
      hour += 1;
      minute = 0;
    }

    if (hour > 23) {
      hour = 23;
      minute = 59;
    } else if (hour < 0) {
      hour = 0;
      minute = 0;
    }

    return TimeOfDay(hour: hour, minute: minute);
  }

  /// Converts a [duration] to vertical height in pixels.
  static double durationToHeight(
    Duration duration, {
    required double hourHeight,
  }) {
    final hours = duration.inMinutes / 60.0;
    return math.max(16.0, hours * hourHeight);
  }

  /// Calculates visual geometry for events in a single venue lane.
  /// Handles collision/overlapping by grouping intersecting slices into sub-columns.
  static Map<int, LayoutSlotPosition> calculateLaneEventLayout(
    List<CalendarEventSlice> slices, {
    required double hourHeight,
    int startHour = 0,
  }) {
    final result = <int, LayoutSlotPosition>{};
    if (slices.isEmpty) return result;

    // Sort slices by startMinutes ascending, then duration descending
    final sorted = List<CalendarEventSlice>.from(slices)
      ..sort((a, b) {
        final cmp = a.startMinutes.compareTo(b.startMinutes);
        if (cmp != 0) return cmp;
        return b.durationMinutes.compareTo(a.durationMinutes);
      });

    // Group slices into collision clusters
    final clusters = <List<CalendarEventSlice>>[];
    var currentCluster = <CalendarEventSlice>[];
    int clusterMaxEnd = -1;

    for (final slice in sorted) {
      if (currentCluster.isEmpty) {
        currentCluster.add(slice);
        clusterMaxEnd = slice.endMinutes;
      } else if (slice.startMinutes < clusterMaxEnd) {
        // Overlaps with current cluster
        currentCluster.add(slice);
        clusterMaxEnd = math.max(clusterMaxEnd, slice.endMinutes);
      } else {
        // Start new cluster
        clusters.add(currentCluster);
        currentCluster = [slice];
        clusterMaxEnd = slice.endMinutes;
      }
    }
    if (currentCluster.isNotEmpty) {
      clusters.add(currentCluster);
    }

    // For each cluster, assign sub-columns using sweep-line greedy coloring
    for (final cluster in clusters) {
      final columns = <List<CalendarEventSlice>>[];

      for (final slice in cluster) {
        bool placed = false;
        for (int col = 0; col < columns.length; col++) {
          final lastInCol = columns[col].last;
          if (lastInCol.endMinutes <= slice.startMinutes) {
            columns[col].add(slice);
            placed = true;
            break;
          }
        }
        if (!placed) {
          columns.add([slice]);
        }
      }

      final totalCols = columns.length;
      final widthPercent = 1.0 / totalCols;

      for (int colIdx = 0; colIdx < totalCols; colIdx++) {
        final leftPercent = colIdx * widthPercent;
        for (final slice in columns[colIdx]) {
          final top = timeToOffsetY(
            slice.startTime,
            hourHeight: hourHeight,
            startHour: startHour,
          );
          final duration = Duration(
            minutes: math.max(15, slice.durationMinutes),
          );
          final height = durationToHeight(duration, hourHeight: hourHeight);

          result[slice.event.id] = LayoutSlotPosition(
            top: top,
            height: height,
            leftPercent: leftPercent,
            widthPercent: widthPercent,
          );
        }
      }
    }

    return result;
  }

  /// Checks if [slot] conflicts with any existing events at that venue.
  /// Ignores cancelled or inactive events.
  /// Returns conflicting event or null if available.
  static EventSummaryModel? findSlotConflict(
    CalendarSlotSelection slot,
    List<EventSummaryModel> events,
  ) {
    final slotStart = slot.startDateTime;
    final slotEnd = slot.endDateTime;

    for (final event in events) {
      // Must match venue
      if (event.effectiveVenueId != slot.venueId) continue;
      // Skip inactive or cancelled
      if (event.isCancelled || event.status.toLowerCase() == 'cancelled') {
        continue;
      }

      final evStart = event.date;
      final evEnd = event.endsAt ?? evStart.add(const Duration(hours: 2));

      // Overlap condition: slotStart < evEnd && slotEnd > evStart
      if (slotStart.isBefore(evEnd) && slotEnd.isAfter(evStart)) {
        return event;
      }
    }

    return null;
  }
}
