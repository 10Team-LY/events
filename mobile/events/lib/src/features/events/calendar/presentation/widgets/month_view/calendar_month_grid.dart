import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/features/events/calendar/domain/calendar_models.dart';
import 'package:events/src/features/events/calendar/domain/workspace_timezone.dart';
import 'package:events/src/features/events/calendar/presentation/providers/events_calendar_provider.dart';

class CalendarMonthGrid extends StatefulWidget {
  const CalendarMonthGrid({super.key});

  @override
  State<CalendarMonthGrid> createState() => _CalendarMonthGridState();
}

class _CalendarMonthGridState extends State<CalendarMonthGrid> {
  static final DateTime _baseDate = DateTime(2026, 1, 1);
  static const int _kInitialPage = 1200;

  late final PageController _pageController;
  int _lastSyncedPage = _kInitialPage;

  int _monthToPage(DateTime date) {
    return _kInitialPage +
        (date.year - _baseDate.year) * 12 +
        (date.month - _baseDate.month);
  }

  DateTime _pageToMonth(int page) {
    final offset = page - _kInitialPage;
    return DateTime(_baseDate.year, _baseDate.month + offset, 1);
  }

  @override
  void initState() {
    super.initState();
    final provider = context.read<EventsCalendarProvider>();
    _lastSyncedPage = _monthToPage(provider.focusedDate);
    _pageController = PageController(initialPage: _lastSyncedPage);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _syncControllerWithProvider(EventsCalendarProvider provider) {
    final targetPage = _monthToPage(provider.focusedDate);
    if (_lastSyncedPage != targetPage) {
      _lastSyncedPage = targetPage;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_pageController.hasClients &&
            (_pageController.page?.round() != targetPage)) {
          _pageController.animateToPage(
            targetPage,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EventsCalendarProvider>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final locale = Localizations.localeOf(context).toString();
    final isArabic = locale.startsWith('ar');

    // Middle Eastern Arabic calendars start on Saturday (6), English/International starts on Monday (1)
    final firstDayOfWeek = isArabic ? DateTime.saturday : DateTime.monday;

    _syncControllerWithProvider(provider);

    return LayoutBuilder(
      builder: (context, constraints) {
        // Calculate cell width to allocate exact height for 6 rows
        // Padding: 12 on each side = 24. 6 gaps of 4 = 24. Total subtracted = 48.
        final cellWidth = ((constraints.maxWidth - 48) / 7).clamp(36.0, 60.0);
        final gridHeight = (cellWidth * 6) + (5 * 4);

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Weekday Column Headers (Fixed at top)
            _buildWeekdayHeaders(context, firstDayOfWeek, isDark),
            const SizedBox(height: 4),

            // Horizontal Swipe PageView for Month Grids
            SizedBox(
              height: gridHeight,
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (page) {
                  _lastSyncedPage = page;
                  final targetMonth = _pageToMonth(page);
                  if (targetMonth.year != provider.focusedDate.year ||
                      targetMonth.month != provider.focusedDate.month) {
                    provider.setFocusedDate(targetMonth);
                  }
                },
                itemBuilder: (context, page) {
                  final pageMonth = _pageToMonth(page);
                  final days = WorkspaceTimezone.generateMonthGridDays(
                    pageMonth.year,
                    pageMonth.month,
                    firstDayOfWeek: firstDayOfWeek,
                  );

                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 7,
                          childAspectRatio: 1.0,
                          crossAxisSpacing: 4,
                          mainAxisSpacing: 4,
                        ),
                    itemCount: days.length,
                    itemBuilder: (ctx, index) {
                      final day = days[index];
                      return _buildDayCell(
                        context,
                        provider,
                        day,
                        pageMonth,
                        isDark,
                      );
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildWeekdayHeaders(
    BuildContext context,
    int firstDayOfWeek,
    bool isDark,
  ) {
    final locale = Localizations.localeOf(context).toString();

    // Generate 7 sample dates for weekday names
    final baseDate = DateTime(2026, 11, 1);
    var startWeekday = baseDate;
    while (startWeekday.weekday != firstDayOfWeek) {
      startWeekday = startWeekday.add(const Duration(days: 1));
    }

    final headers = List.generate(7, (i) {
      final d = startWeekday.add(Duration(days: i));
      return DateFormat.E(locale).format(d);
    });

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: headers.map((header) {
          return Expanded(
            child: Text(
              header,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? const Color(0xFFB0B3B8)
                    : const Color(0xFF65676B),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDayCell(
    BuildContext context,
    EventsCalendarProvider provider,
    DateTime day,
    DateTime pageMonth,
    bool isDark,
  ) {
    final isCurrentMonth = day.month == pageMonth.month;
    final isToday = WorkspaceTimezone.isSameDay(day, DateTime.now());
    final isSelected = WorkspaceTimezone.isSameDay(day, provider.selectedDate);

    final events = provider.eventsForDay(day);

    final primaryAccent = isDark
        ? const Color(0xFF8B6BF7)
        : const Color(0xFF6C4CE8);
    final textNormal = isDark
        ? const Color(0xFFE4E6EB)
        : const Color(0xFF050505);
    final textMuted = isDark
        ? const Color(0xFF65676B)
        : const Color(0xFFB0B3B8);

    return InkWell(
      onTap: () => provider.setSelectedDate(day),
      onDoubleTap: () {
        provider.setSelectedDate(day);
        provider.setViewMode(CalendarViewMode.day);
      },
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: isSelected
              ? primaryAccent
              : (isToday
                    ? primaryAccent.withValues(alpha: 0.12)
                    : Colors.transparent),
          borderRadius: BorderRadius.circular(10),
          border: isToday && !isSelected
              ? Border.all(color: primaryAccent, width: 1.5)
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Day Number
            Text(
              '${day.day}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected || isToday
                    ? FontWeight.bold
                    : FontWeight.w500,
                color: isSelected
                    ? Colors.white
                    : (!isCurrentMonth ? textMuted : textNormal),
              ),
            ),

            const SizedBox(height: 2),

            // Event Micro-Dots Row
            if (events.isNotEmpty)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ...events.take(3).map((e) {
                    final dotColor = isSelected
                        ? Colors.white
                        : context.venueColor(e.effectiveVenueId);
                    return Container(
                      width: 5,
                      height: 5,
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      decoration: BoxDecoration(
                        color: dotColor,
                        shape: BoxShape.circle,
                      ),
                    );
                  }),
                  if (events.length > 3)
                    Padding(
                      padding: const EdgeInsets.only(left: 1),
                      child: Text(
                        '+',
                        style: TextStyle(
                          fontSize: 8,
                          fontWeight: FontWeight.bold,
                          color: isSelected ? Colors.white : primaryAccent,
                          height: 1,
                        ),
                      ),
                    ),
                ],
              )
            else
              const SizedBox(height: 5),
          ],
        ),
      ),
    );
  }
}
