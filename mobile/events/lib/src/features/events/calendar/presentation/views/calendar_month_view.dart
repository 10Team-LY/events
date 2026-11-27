import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:events/src/core/layout/shell_insets.dart';
import 'package:events/src/core/widgets/app_pull_to_refresh.dart';
import 'package:events/src/features/events/presentation/providers/events_provider.dart';
import 'package:events/src/features/events/calendar/presentation/widgets/calendar_header.dart';
import 'package:events/src/features/events/calendar/presentation/widgets/month_view/calendar_day_agenda.dart';
import 'package:events/src/features/events/calendar/presentation/widgets/month_view/calendar_month_grid.dart';

class CalendarMonthView extends StatelessWidget {
  final bool isOwner;
  final VoidCallback? onOpenCreateEvent;

  const CalendarMonthView({
    super.key,
    required this.isOwner,
    this.onOpenCreateEvent,
  });

  @override
  Widget build(BuildContext context) {
    final insets = ShellInsets.of(context);
    final eventsProv = context.read<EventsProvider>();

    return AppPullToRefresh(
      onRefresh: () async {
        await eventsProv.loadEvents(refresh: true);
      },
      child: ListView(
        padding: EdgeInsets.only(bottom: insets.bottomInset + 20),
        children: [
          // Sticky/Top Header
          CalendarHeader(onOpenCreateEvent: onOpenCreateEvent),

          const SizedBox(height: 8),

          // Custom 7x5/6 Month Grid
          const CalendarMonthGrid(),

          const Divider(height: 24, indent: 16, endIndent: 16),

          // Agenda of selected day's events
          CalendarDayAgenda(
            isOwner: isOwner,
            onScheduleEvent: onOpenCreateEvent,
          ),
        ],
      ),
    );
  }
}
