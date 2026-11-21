import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/routing/app_router.dart';
import 'package:events/src/features/home/data/models/event_summary_model.dart';
import 'package:events/src/features/events/presentation/screens/event_details_screen.dart';
import 'package:events/src/features/events/calendar/domain/calendar_models.dart';
import 'package:events/src/features/events/calendar/presentation/providers/events_calendar_provider.dart';

class CalendarDayAgenda extends StatelessWidget {
  final bool isOwner;
  final VoidCallback? onScheduleEvent;

  const CalendarDayAgenda({
    super.key,
    required this.isOwner,
    this.onScheduleEvent,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toString();
    final provider = context.watch<EventsCalendarProvider>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final events = provider.eventsForSelectedDay;
    final dateFormatted = DateFormat.yMMMMEEEEd(locale).format(provider.selectedDate);

    final cardBg = isDark ? const Color(0xFF242526) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF3E4042) : const Color(0xFFE4E6EB);
    final textPrimary = isDark ? const Color(0xFFE4E6EB) : const Color(0xFF050505);
    final textSecondary = isDark ? const Color(0xFFB0B3B8) : const Color(0xFF65676B);
    final primaryAccent = isDark ? const Color(0xFF8B6BF7) : const Color(0xFF6C4CE8);

    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Agenda Header
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dateFormatted,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      events.isEmpty
                          ? l10n.noEventsOnDay
                          : '${events.length} ${events.length == 1 ? "event" : "events"}',
                      style: TextStyle(fontSize: 12, color: textSecondary),
                    ),
                  ],
                ),
              ),

              // Button to open Day Timeline
              TextButton.icon(
                icon: const Icon(Icons.view_timeline_outlined, size: 18),
                label: Text(
                  l10n.openDayTimeline,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: primaryAccent,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                ),
                onPressed: () {
                  provider.setViewMode(CalendarViewMode.day);
                },
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Events List or Empty State
          if (events.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: cardBorder),
              ),
              child: Column(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF18191A)
                          : const Color(0xFFF0F2F5),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.event_available_rounded,
                      size: 22,
                      color: textSecondary.withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.noEventsOnDay,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isOwner
                        ? l10n.tapFabToCreateEventOnDay
                        : l10n.noEventsOnDay,
                    style: TextStyle(fontSize: 12, color: textSecondary),
                    textAlign: TextAlign.center,
                  ),
                  if (isOwner) ...[
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF8B6BF7),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () {
                        if (onScheduleEvent != null) {
                          onScheduleEvent!();
                        } else {
                          context.pushNewEvent(
                            initialDate: provider.selectedDate,
                            fromCalendar: true,
                          );
                        }
                      },
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(
                        l10n.actionCreateEvent,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ),
                  ],
                ],
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: events.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (ctx, idx) {
                final event = events[idx];
                return _buildEventItem(context, event, cardBg, cardBorder, textPrimary, textSecondary);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildEventItem(
    BuildContext context,
    EventSummaryModel event,
    Color cardBg,
    Color cardBorder,
    Color textPrimary,
    Color textSecondary,
  ) {
    final venueColor = context.venueColor(event.effectiveVenueId);
    final timeFormat = DateFormat.jm();
    final startTimeStr = timeFormat.format(event.date);
    final endTimeStr = event.endsAt != null ? timeFormat.format(event.endsAt!) : '';

    return InkWell(
      onTap: () {
        if (event.isDraft) {
          context.pushEventSetup(event.id);
        } else {
          EventDetailsScreen.push(
            context,
            eventId: event.id,
            initialEvent: event,
          );
        }
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: event.isDraft ? cardBorder.withValues(alpha: 0.8) : cardBorder,
            style: event.isDraft ? BorderStyle.solid : BorderStyle.solid,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Venue Color indicator bar
              Container(width: 5, color: venueColor),

              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              event.title,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          _buildStatusBadge(event),
                        ],
                      ),
                      const SizedBox(height: 4),

                      Row(
                        children: [
                          Icon(Icons.access_time_rounded, size: 13, color: textSecondary),
                          const SizedBox(width: 4),
                          Text(
                            endTimeStr.isNotEmpty ? '$startTimeStr - $endTimeStr' : startTimeStr,
                            style: TextStyle(fontSize: 12, color: textSecondary),
                          ),
                          if (event.effectiveVenueName.isNotEmpty) ...[
                            const SizedBox(width: 10),
                            Icon(Icons.location_on_outlined, size: 13, color: venueColor),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                event.effectiveVenueName,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: textSecondary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      ),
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

  Widget _buildStatusBadge(EventSummaryModel event) {
    if (event.isDraft) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: const Color(0xFF64748B).withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: const Color(0xFF64748B), width: 0.8),
        ),
        child: const Text(
          'DRAFT',
          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
        ),
      );
    }
    if (event.isLive) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: const Color(0xFF45BD62).withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(4),
        ),
        child: const Text(
          'LIVE',
          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF45BD62)),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}
