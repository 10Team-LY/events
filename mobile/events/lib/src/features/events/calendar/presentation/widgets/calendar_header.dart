import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/features/events/calendar/domain/calendar_models.dart';
import 'package:events/src/features/events/calendar/presentation/providers/events_calendar_provider.dart';

class CalendarHeader extends StatelessWidget {
  final VoidCallback? onOpenCreateEvent;

  const CalendarHeader({super.key, this.onOpenCreateEvent});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toString();
    final provider = context.watch<EventsCalendarProvider>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final date = provider.viewMode == CalendarViewMode.month
        ? provider.focusedDate
        : provider.selectedDate;

    final titleFormat = provider.viewMode == CalendarViewMode.month
        ? DateFormat.yMMMM(locale)
        : DateFormat.yMMMMEEEEd(locale);

    final titleText = titleFormat.format(date);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF242526) : Colors.white,
        border: Border(
          bottom: BorderSide(
            color: isDark ? const Color(0xFF3E4042) : const Color(0xFFE4E6EB),
            width: 1,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              // Month/Day Navigation arrows & Title
              IconButton(
                icon: const Icon(Icons.chevron_left_rounded),
                iconSize: 26,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                tooltip: 'Previous',
                onPressed: () {
                  if (provider.viewMode == CalendarViewMode.month) {
                    provider.previousMonth();
                  } else {
                    provider.previousDay();
                  }
                },
              ),
              Expanded(
                child: Text(
                  titleText,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isDark
                        ? const Color(0xFFE4E6EB)
                        : const Color(0xFF050505),
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded),
                iconSize: 26,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                tooltip: 'Next',
                onPressed: () {
                  if (provider.viewMode == CalendarViewMode.month) {
                    provider.nextMonth();
                  } else {
                    provider.nextDay();
                  }
                },
              ),
              const SizedBox(width: 8),

              // "Today" jump button
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  minimumSize: const Size(0, 32),
                  side: BorderSide(
                    color: isDark
                        ? const Color(0xFF3E4042)
                        : const Color(0xFFCED0D4),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: () => provider.jumpToToday(),
                child: Text(
                  l10n.today,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? const Color(0xFFE4E6EB)
                        : const Color(0xFF050505),
                  ),
                ),
              ),
              if (onOpenCreateEvent != null) ...[
                const SizedBox(width: 6),
                IconButton(
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(
                      0xFF8B6BF7,
                    ).withValues(alpha: 0.15),
                    foregroundColor: const Color(0xFF8B6BF7),
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(32, 32),
                    fixedSize: const Size(32, 32),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  icon: const Icon(Icons.add_rounded, size: 20),
                  tooltip: l10n.actionCreateEvent,
                  onPressed: onOpenCreateEvent,
                ),
              ],
            ],
          ),

          const SizedBox(height: 8),

          // Sub-bar: View Mode Pills (Month | Day) & Venue Filter dropdown
          Row(
            children: [
              // Segmented Pill: Month | Day
              Container(
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF18191A)
                      : const Color(0xFFF0F2F5),
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.all(2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildViewPill(
                      label: l10n.monthView,
                      isSelected: provider.viewMode == CalendarViewMode.month,
                      onTap: () => provider.setViewMode(CalendarViewMode.month),
                      isDark: isDark,
                    ),
                    _buildViewPill(
                      label: l10n.dayView,
                      isSelected: provider.viewMode == CalendarViewMode.day,
                      onTap: () => provider.setViewMode(CalendarViewMode.day),
                      isDark: isDark,
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 12),

              // Venue Filter Dropdown
              Expanded(
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF18191A)
                        : const Color(0xFFF0F2F5),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFF3E4042)
                          : const Color(0xFFE4E6EB),
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int?>(
                      value: provider.selectedVenueId,
                      isDense: true,
                      isExpanded: true,
                      icon: const Icon(Icons.arrow_drop_down_rounded, size: 20),
                      dropdownColor: isDark
                          ? const Color(0xFF242526)
                          : Colors.white,
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark
                            ? const Color(0xFFE4E6EB)
                            : const Color(0xFF050505),
                      ),
                      onChanged: (val) => provider.setSelectedVenueId(val),
                      items: [
                        DropdownMenuItem<int?>(
                          value: null,
                          child: Text(
                            l10n.allVenues,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        ...provider.venues.map(
                          (v) => DropdownMenuItem<int?>(
                            value: v.id,
                            child: Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: context.venueColor(v.id),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    v.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              if (provider.isLoadingRange) ...[
                const SizedBox(width: 8),
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ],
            ],
          ),

          if (provider.viewMode == CalendarViewMode.month) ...[
            const SizedBox(height: 8),
            _buildMonthStatusBar(context, provider, isDark, l10n),
          ],

          if (provider.isRangeNotDownloaded) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.cloud_off_rounded,
                    size: 14,
                    color: Color(0xFFF59E0B),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l10n.rangeNotDownloaded,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFFD97706),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildViewPill({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? const Color(0xFF8B6BF7) : const Color(0xFF6C4CE8))
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected
                ? Colors.white
                : (isDark ? const Color(0xFFB0B3B8) : const Color(0xFF65676B)),
          ),
        ),
      ),
    );
  }

  Widget _buildMonthStatusBar(
    BuildContext context,
    EventsCalendarProvider provider,
    bool isDark,
    AppLocalizations l10n,
  ) {
    final totalEvents = provider.eventsInFocusedMonth.length;
    final upcomingCount = provider.upcomingEventsCountInFocusedMonth;
    final venuesCount = provider.activeVenuesCountInFocusedMonth;

    final bgColor = isDark ? const Color(0xFF18191A) : const Color(0xFFF7F8FA);
    final borderColor = isDark
        ? const Color(0xFF3A3B3C)
        : const Color(0xFFE4E6EB);
    final textMuted = isDark
        ? const Color(0xFFB0B3B8)
        : const Color(0xFF65676B);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor, width: 0.8),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFF8B6BF7).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.event_available_rounded,
                    size: 13,
                    color: Color(0xFF8B6BF7),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    l10n.monthStatusEvents(totalEvents),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF8B6BF7),
                    ),
                  ),
                ],
              ),
            ),
            if (upcomingCount > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF00B894).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      size: 13,
                      color: Color(0xFF00B894),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      l10n.monthStatusUpcoming(upcomingCount),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF00B894),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (venuesCount > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF242526)
                      : const Color(0xFFEDE9FE),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 13,
                      color: textMuted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      l10n.monthStatusVenues(venuesCount),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
