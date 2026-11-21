import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:events/src/features/events/calendar/domain/calendar_models.dart';
import 'package:events/src/features/events/calendar/presentation/providers/events_calendar_provider.dart';
import 'package:events/src/features/events/calendar/presentation/views/calendar_day_view.dart';
import 'package:events/src/features/events/calendar/presentation/views/calendar_month_view.dart';
import 'package:events/src/features/events/presentation/wizard/event_wizard_screen.dart';

class EventsCalendarView extends StatelessWidget {
  final bool isOwner;

  const EventsCalendarView({
    super.key,
    required this.isOwner,
  });

  void _openWizardWithSlot(BuildContext context, CalendarSlotSelection slot) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EventWizardScreen(
          initialVenueId: slot.venueId,
          initialDate: slot.date,
          initialStartTime: slot.startTime,
          initialDuration: slot.duration,
          fromCalendar: true,
        ),
      ),
    );
  }

  void _openCreateEvent(BuildContext context) {
    final provider = context.read<EventsCalendarProvider>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EventWizardScreen(
          initialVenueId: provider.selectedVenueId,
          initialDate: provider.selectedDate,
          fromCalendar: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EventsCalendarProvider>();

    if (provider.viewMode == CalendarViewMode.day) {
      return CalendarDayView(
        isOwner: isOwner,
        onOpenWizardWithSlot: (slot) => _openWizardWithSlot(context, slot),
        onOpenCreateEvent: isOwner ? () => _openCreateEvent(context) : null,
      );
    }

    return CalendarMonthView(
      isOwner: isOwner,
      onOpenCreateEvent: isOwner ? () => _openCreateEvent(context) : null,
    );
  }
}
