import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:events/src/features/events/calendar/domain/calendar_models.dart';
import 'package:events/src/features/events/calendar/domain/calendar_slot_math.dart';
import 'package:events/src/features/events/calendar/domain/workspace_timezone.dart';
import 'package:events/src/features/home/data/models/event_summary_model.dart';

void main() {
  group('WorkspaceTimezone Tests', () {
    test('generateMonthGridDays generates exactly 35 or 42 days', () {
      // February 2024 (Leap year)
      final feb2024 = WorkspaceTimezone.generateMonthGridDays(
        2024,
        2,
        firstDayOfWeek: DateTime.monday,
      );
      expect(feb2024.length, anyOf(35, 42));
      expect(feb2024.any((d) => d.day == 29 && d.month == 2), isTrue);

      // November 2026 starting Saturday (Middle East)
      final nov2026Sat = WorkspaceTimezone.generateMonthGridDays(
        2026,
        11,
        firstDayOfWeek: DateTime.saturday,
      );
      expect(nov2026Sat.length, anyOf(35, 42));
      expect(nov2026Sat.first.weekday, DateTime.saturday);

      // October 2026 starting Monday
      final oct2026 = WorkspaceTimezone.generateMonthGridDays(
        2026,
        10,
        firstDayOfWeek: DateTime.monday,
      );
      expect(oct2026.first.weekday, DateTime.monday);
    });

    test('isSameDay correctly identifies dates', () {
      final d1 = DateTime(2026, 11, 20, 10, 30);
      final d2 = DateTime(2026, 11, 20, 23, 59);
      final d3 = DateTime(2026, 11, 21, 0, 1);

      expect(WorkspaceTimezone.isSameDay(d1, d2), isTrue);
      expect(WorkspaceTimezone.isSameDay(d1, d3), isFalse);
    });

    test('sliceEventByDays splits events across midnight', () {
      // Event from 2026-11-20 21:00 to 2026-11-21 02:00
      final crossMidnightEvent = EventSummaryModel(
        id: 101,
        title: 'Gala Night',
        date: DateTime(2026, 11, 20, 21, 0),
        endsAt: DateTime(2026, 11, 21, 2, 0),
        venueId: 1,
      );

      final slices = WorkspaceTimezone.sliceEventByDays(crossMidnightEvent);
      expect(slices.length, 2);

      // Slice 1: Day 1 (21:00 to 23:59)
      expect(slices[0].day, DateTime(2026, 11, 20));
      expect(slices[0].startTime, const TimeOfDay(hour: 21, minute: 0));
      expect(slices[0].endTime, const TimeOfDay(hour: 23, minute: 59));
      expect(slices[0].continuesNextDay, isTrue);
      expect(slices[0].isContinuation, isFalse);

      // Slice 2: Day 2 (00:00 to 02:00)
      expect(slices[1].day, DateTime(2026, 11, 21));
      expect(slices[1].startTime, const TimeOfDay(hour: 0, minute: 0));
      expect(slices[1].endTime, const TimeOfDay(hour: 2, minute: 0));
      expect(slices[1].continuesNextDay, isFalse);
      expect(slices[1].isContinuation, isTrue);
    });
  });

  group('CalendarSlotMath Tests', () {
    test('snapMinutes rounds to 15-minute intervals', () {
      expect(CalendarSlotMath.snapMinutes(0), 0);
      expect(CalendarSlotMath.snapMinutes(7), 0);
      expect(CalendarSlotMath.snapMinutes(8), 15);
      expect(CalendarSlotMath.snapMinutes(14), 15);
      expect(CalendarSlotMath.snapMinutes(22), 15);
      expect(CalendarSlotMath.snapMinutes(23), 30);
      expect(CalendarSlotMath.snapMinutes(53), 60);
    });

    test('timeToOffsetY and offsetYToTime are inverse', () {
      const hourHeight = 60.0;
      final time = const TimeOfDay(hour: 14, minute: 30);
      final offset = CalendarSlotMath.timeToOffsetY(
        time,
        hourHeight: hourHeight,
      );
      expect(offset, 14.5 * 60.0);

      final recovered = CalendarSlotMath.offsetYToTime(
        offset,
        hourHeight: hourHeight,
      );
      expect(recovered.hour, 14);
      expect(recovered.minute, 30);
    });

    test('calculateLaneEventLayout splits overlapping slices into columns', () {
      const hourHeight = 60.0;
      final ev1 = EventSummaryModel(
        id: 1,
        title: 'Meeting 1',
        date: DateTime(2026, 11, 20, 10, 0),
        endsAt: DateTime(2026, 11, 20, 11, 30),
        venueId: 1,
      );
      final ev2 = EventSummaryModel(
        id: 2,
        title: 'Meeting 2 (Overlap)',
        date: DateTime(2026, 11, 20, 10, 30),
        endsAt: DateTime(2026, 11, 20, 12, 0),
        venueId: 1,
      );

      final slices = [
        ...WorkspaceTimezone.sliceEventByDays(ev1),
        ...WorkspaceTimezone.sliceEventByDays(ev2),
      ];

      final layout = CalendarSlotMath.calculateLaneEventLayout(
        slices,
        hourHeight: hourHeight,
      );
      expect(layout.length, 2);

      // Both should have widthPercent = 0.5
      expect(layout[1]!.widthPercent, 0.5);
      expect(layout[2]!.widthPercent, 0.5);
      // One is at leftPercent = 0.0, the other at 0.5
      expect(layout[1]!.leftPercent, 0.0);
      expect(layout[2]!.leftPercent, 0.5);
    });

    test('findSlotConflict detects overlapping slots', () {
      final existingEvent = EventSummaryModel(
        id: 10,
        title: 'Dinner Banquet',
        date: DateTime(2026, 11, 20, 18, 0),
        endsAt: DateTime(2026, 11, 20, 22, 0),
        venueId: 5,
        status: 'upcoming',
      );

      final conflictingSlot = CalendarSlotSelection(
        venueId: 5,
        venueName: 'Grand Ballroom',
        date: DateTime(2026, 11, 20),
        startTime: const TimeOfDay(hour: 19, minute: 0),
        duration: const Duration(hours: 1),
      );

      final freeSlot = CalendarSlotSelection(
        venueId: 5,
        venueName: 'Grand Ballroom',
        date: DateTime(2026, 11, 20),
        startTime: const TimeOfDay(hour: 14, minute: 0),
        duration: const Duration(hours: 2),
      );

      final differentVenueSlot = CalendarSlotSelection(
        venueId: 6,
        venueName: 'Garden Pavilion',
        date: DateTime(2026, 11, 20),
        startTime: const TimeOfDay(hour: 19, minute: 0),
        duration: const Duration(hours: 1),
      );

      expect(
        CalendarSlotMath.findSlotConflict(conflictingSlot, [existingEvent]),
        isNotNull,
      );
      expect(
        CalendarSlotMath.findSlotConflict(freeSlot, [existingEvent]),
        isNull,
      );
      expect(
        CalendarSlotMath.findSlotConflict(differentVenueSlot, [existingEvent]),
        isNull,
      );
    });
  });
}
