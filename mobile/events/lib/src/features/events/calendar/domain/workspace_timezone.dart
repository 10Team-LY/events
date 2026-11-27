import 'package:material_ui/material_ui.dart';
import '../../../home/data/models/event_summary_model.dart';
import 'calendar_models.dart';

/// Workspace timezone and date utility functions.
/// Ensures consistent date boundary calculations, bucketing, and midnight-crossing handling.
class WorkspaceTimezone {
  const WorkspaceTimezone._();

  /// Returns the start of the day (00:00:00.000) for [date].
  static DateTime dayStart(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  /// Returns the end of the day (23:59:59.999) for [date].
  static DateTime dayEnd(DateTime date) {
    return DateTime(date.year, date.month, date.day, 23, 59, 59, 999);
  }

  /// Checks if two dates fall on the exact same calendar day.
  static bool isSameDay(DateTime? a, DateTime? b) {
    if (a == null || b == null) return false;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// Standard string key for date bucketing: YYYY-MM-DD.
  static String dayKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Generates the full 35 or 42 grid cells for a month calendar view.
  /// [firstDayOfWeek]: 1 = Monday, 6 = Saturday, 7 = Sunday.
  static List<DateTime> generateMonthGridDays(
    int year,
    int month, {
    int firstDayOfWeek = DateTime.monday,
  }) {
    final firstDayOfMonth = DateTime(year, month, 1);
    final daysInMonth = DateTime(year, month + 1, 0).day;

    // Calculate leading days from previous month
    // weekday is 1 for Mon, ..., 7 for Sun
    int leadingDays = (firstDayOfMonth.weekday - firstDayOfWeek) % 7;
    if (leadingDays < 0) leadingDays += 7;

    final days = <DateTime>[];

    // Previous month padding
    for (int i = leadingDays; i > 0; i--) {
      days.add(firstDayOfMonth.subtract(Duration(days: i)));
    }

    // Current month days
    for (int i = 1; i <= daysInMonth; i++) {
      days.add(DateTime(year, month, i));
    }

    // Trailing days to fill 5 or 6 complete weeks (35 or 42 days)
    final targetTotal = days.length <= 35 ? 35 : 42;
    final trailingDays = targetTotal - days.length;
    final lastDayOfMonth = DateTime(year, month, daysInMonth);
    for (int i = 1; i <= trailingDays; i++) {
      days.add(lastDayOfMonth.add(Duration(days: i)));
    }

    return days;
  }

  /// Slices an event across midnight boundaries if it spans multiple calendar days.
  /// Returns one slice per day.
  static List<CalendarEventSlice> sliceEventByDays(EventSummaryModel event) {
    final start = event.date;
    final end = event.endsAt ?? start.add(const Duration(hours: 2));

    // If start and end are on the same day or end <= start
    if (isSameDay(start, end) || end.isBefore(start)) {
      return [
        CalendarEventSlice(
          event: event,
          day: dayStart(start),
          startTime: TimeOfDay(hour: start.hour, minute: start.minute),
          endTime: TimeOfDay(hour: end.hour, minute: end.minute),
          isContinuation: false,
          continuesNextDay: false,
        ),
      ];
    }

    final slices = <CalendarEventSlice>[];
    var currentDayStart = dayStart(start);
    final finalDayStart = dayStart(end);

    while (!currentDayStart.isAfter(finalDayStart)) {
      final isFirstDay = isSameDay(currentDayStart, start);
      final isLastDay = isSameDay(currentDayStart, end);

      final sliceStart = isFirstDay
          ? TimeOfDay(hour: start.hour, minute: start.minute)
          : const TimeOfDay(hour: 0, minute: 0);

      final sliceEnd = isLastDay
          ? TimeOfDay(hour: end.hour, minute: end.minute)
          : const TimeOfDay(hour: 23, minute: 59);

      // Only add slice if duration > 0 minutes
      final durationMins =
          (sliceEnd.hour * 60 + sliceEnd.minute) -
          (sliceStart.hour * 60 + sliceStart.minute);
      if (durationMins > 0) {
        slices.add(
          CalendarEventSlice(
            event: event,
            day: currentDayStart,
            startTime: sliceStart,
            endTime: sliceEnd,
            isContinuation: !isFirstDay,
            continuesNextDay: !isLastDay,
          ),
        );
      }

      currentDayStart = currentDayStart.add(const Duration(days: 1));
    }

    return slices;
  }
}
