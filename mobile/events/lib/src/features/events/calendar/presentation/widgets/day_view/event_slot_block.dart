import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/routing/app_router.dart';
import 'package:events/src/features/events/presentation/screens/event_details_screen.dart';
import 'package:events/src/features/events/calendar/domain/calendar_models.dart';

class EventSlotBlock extends StatelessWidget {
  final CalendarEventSlice slice;
  final LayoutSlotPosition position;
  final double laneWidth;

  const EventSlotBlock({
    super.key,
    required this.slice,
    required this.position,
    required this.laneWidth,
  });

  @override
  Widget build(BuildContext context) {
    final event = slice.event;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final venueColor = context.venueColor(event.effectiveVenueId);
    final isDraft = event.isDraft;

    final cardBg = isDark ? const Color(0xFF242526) : Colors.white;
    final textPrimary = isDark
        ? const Color(0xFFE4E6EB)
        : const Color(0xFF050505);
    final textSecondary = isDark
        ? const Color(0xFFB0B3B8)
        : const Color(0xFF65676B);

    final leftPx = position.leftPercent * laneWidth;
    final widthPx =
        (position.widthPercent * laneWidth) - 4; // 4px margin between columns

    final timeFormat = DateFormat.jm();
    final startTimeStr = timeFormat.format(event.date);
    final endTimeStr = event.endsAt != null
        ? timeFormat.format(event.endsAt!)
        : '';

    return Positioned(
      top: position.top,
      left: leftPx + 2,
      width: widthPx,
      height: position.height,
      child: GestureDetector(
        onTap: () {
          if (isDraft) {
            if (event.draftId != null) {
              context.pushNewEvent(draftId: event.draftId);
            } else {
              context.pushEventSetup(event.id);
            }
          } else {
            EventDetailsScreen.push(
              context,
              eventId: event.id,
              initialEvent: event,
            );
          }
        },
        child: Container(
          decoration: BoxDecoration(
            color: isDraft ? cardBg.withValues(alpha: 0.85) : cardBg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isDraft ? const Color(0xFF64748B) : venueColor,
              width: isDraft ? 1.0 : 1.5,
              style: isDraft ? BorderStyle.solid : BorderStyle.solid,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Venue accent vertical strip
              Container(
                width: 4,
                color: isDraft ? const Color(0xFF64748B) : venueColor,
              ),

              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              event.title,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isDraft)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFF64748B,
                                ).withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: const Text(
                                'DRAFT',
                                style: TextStyle(
                                  fontSize: 8,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (position.height >= 36) ...[
                        const SizedBox(height: 2),
                        Text(
                          endTimeStr.isNotEmpty
                              ? '$startTimeStr - $endTimeStr'
                              : startTimeStr,
                          style: TextStyle(fontSize: 10, color: textSecondary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      if (position.height >= 56 && event.guestCount > 0) ...[
                        const SizedBox(height: 2),
                        Text(
                          '${event.confirmedCount}/${event.guestCount} guests',
                          style: TextStyle(fontSize: 9, color: textSecondary),
                          maxLines: 1,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
