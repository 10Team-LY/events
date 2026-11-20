import 'package:flutter/material.dart';
import '../../../home/data/models/event_summary_model.dart';

/// Available modes for the Events Calendar
enum CalendarViewMode {
  month,
  day,
}

/// A slice of an event occurring on a specific calendar day.
/// Supports events that cross midnight.
class CalendarEventSlice {
  final EventSummaryModel event;
  final DateTime day;
  final TimeOfDay startTime;
  final TimeOfDay endTime;
  final bool isContinuation;
  final bool continuesNextDay;

  const CalendarEventSlice({
    required this.event,
    required this.day,
    required this.startTime,
    required this.endTime,
    this.isContinuation = false,
    this.continuesNextDay = false,
  });

  int get startMinutes => startTime.hour * 60 + startTime.minute;
  int get endMinutes => endTime.hour * 60 + endTime.minute;
  int get durationMinutes => endMinutes - startMinutes;
}

/// Calculated visual geometry of an event block inside a venue lane.
class LayoutSlotPosition {
  final double top;
  final double height;
  final double leftPercent;
  final double widthPercent;

  const LayoutSlotPosition({
    required this.top,
    required this.height,
    required this.leftPercent,
    required this.widthPercent,
  });
}

/// Represents an active slot selection (Ghost Block) on a venue lane.
class CalendarSlotSelection {
  final int venueId;
  final String venueName;
  final DateTime date;
  final TimeOfDay startTime;
  final Duration duration;
  final bool hasConflict;
  final String? conflictingEventTitle;

  const CalendarSlotSelection({
    required this.venueId,
    required this.venueName,
    required this.date,
    required this.startTime,
    this.duration = const Duration(hours: 1),
    this.hasConflict = false,
    this.conflictingEventTitle,
  });

  DateTime get startDateTime => DateTime(
        date.year,
        date.month,
        date.day,
        startTime.hour,
        startTime.minute,
      );

  DateTime get endDateTime => startDateTime.add(duration);

  TimeOfDay get endTime {
    final end = endDateTime;
    return TimeOfDay(hour: end.hour, minute: end.minute);
  }

  CalendarSlotSelection copyWith({
    int? venueId,
    String? venueName,
    DateTime? date,
    TimeOfDay? startTime,
    Duration? duration,
    bool? hasConflict,
    String? conflictingEventTitle,
  }) {
    return CalendarSlotSelection(
      venueId: venueId ?? this.venueId,
      venueName: venueName ?? this.venueName,
      date: date ?? this.date,
      startTime: startTime ?? this.startTime,
      duration: duration ?? this.duration,
      hasConflict: hasConflict ?? this.hasConflict,
      conflictingEventTitle: conflictingEventTitle ?? this.conflictingEventTitle,
    );
  }
}
