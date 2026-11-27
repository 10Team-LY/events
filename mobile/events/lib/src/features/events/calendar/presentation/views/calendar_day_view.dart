import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:events/src/features/events/calendar/domain/calendar_models.dart';
import 'package:events/src/features/events/calendar/domain/workspace_timezone.dart';
import 'package:events/src/features/events/calendar/presentation/providers/events_calendar_provider.dart';
import 'package:events/src/features/events/calendar/presentation/widgets/calendar_header.dart';
import 'package:events/src/features/events/calendar/presentation/widgets/day_view/calendar_day_timeline.dart';
import 'package:events/src/features/events/calendar/presentation/widgets/day_view/slot_action_bar.dart';

class CalendarDayView extends StatelessWidget {
  final bool isOwner;
  final ValueChanged<CalendarSlotSelection>? onOpenWizardWithSlot;
  final VoidCallback? onOpenCreateEvent;

  const CalendarDayView({
    super.key,
    required this.isOwner,
    this.onOpenWizardWithSlot,
    this.onOpenCreateEvent,
  });

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EventsCalendarProvider>();
    final activeSlot = provider.activeSlot;

    return Stack(
      children: [
        Column(
          children: [
            // Calendar Header
            CalendarHeader(onOpenCreateEvent: onOpenCreateEvent),

            // Horizontal Weekday Strip for Quick Day Switching
            _buildDayStrip(context, provider),

            // 2D Timeline with venue lanes
            Expanded(child: CalendarDayTimeline(isOwner: isOwner)),
          ],
        ),

        // Bottom floating slot action bar
        if (activeSlot != null)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SlotActionBar(
              slot: activeSlot,
              onDurationChanged: (dur) => provider.updateSlotDuration(dur),
              onProceed: (s) {
                if (onOpenWizardWithSlot != null) {
                  onOpenWizardWithSlot!(s);
                }
              },
              onDismiss: () => provider.clearSlot(),
            ),
          ),
      ],
    );
  }

  Widget _buildDayStrip(BuildContext context, EventsCalendarProvider provider) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final locale = Localizations.localeOf(context).toString();

    final stripBg = isDark ? const Color(0xFF18191A) : const Color(0xFFF0F2F5);
    final borderCol = isDark
        ? const Color(0xFF3E4042)
        : const Color(0xFFE4E6EB);
    final primaryAccent = isDark
        ? const Color(0xFF8B6BF7)
        : const Color(0xFF6C4CE8);

    // Show 7 days centered on selectedDate: -3 to +3
    final days = List.generate(7, (i) {
      return provider.selectedDate.add(Duration(days: i - 3));
    });

    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      decoration: BoxDecoration(
        color: stripBg,
        border: Border(bottom: BorderSide(color: borderCol, width: 1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: days.map((day) {
          final isSelected = WorkspaceTimezone.isSameDay(
            day,
            provider.selectedDate,
          );
          final isToday = WorkspaceTimezone.isSameDay(day, DateTime.now());
          final weekdayStr = DateFormat.E(locale).format(day);

          return InkWell(
            onTap: () => provider.setSelectedDate(day),
            borderRadius: BorderRadius.circular(8),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 44,
              decoration: BoxDecoration(
                color: isSelected ? primaryAccent : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                border: isToday && !isSelected
                    ? Border.all(color: primaryAccent, width: 1.2)
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    weekdayStr,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? Colors.white
                          : (isDark
                                ? const Color(0xFFB0B3B8)
                                : const Color(0xFF65676B)),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${day.day}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isSelected || isToday
                          ? FontWeight.bold
                          : FontWeight.w500,
                      color: isSelected
                          ? Colors.white
                          : (isDark
                                ? const Color(0xFFE4E6EB)
                                : const Color(0xFF050505)),
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
