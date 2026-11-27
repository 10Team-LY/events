import 'package:material_ui/material_ui.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/role_gate.dart';
import '../../../../routing/app_router.dart';
import '../../data/models/event_summary_model.dart';

class EventSelectorDialog extends StatelessWidget {
  final List<EventSummaryModel> events;
  final EventSummaryModel? selectedEvent;
  final ValueChanged<EventSummaryModel> onSelect;
  final VoidCallback? onCreateEvent;

  const EventSelectorDialog({
    super.key,
    required this.events,
    this.selectedEvent,
    required this.onSelect,
    this.onCreateEvent,
  });

  static Future<void> show(
    BuildContext context, {
    required List<EventSummaryModel> events,
    EventSummaryModel? selectedEvent,
    required ValueChanged<EventSummaryModel> onSelect,
    VoidCallback? onCreateEvent,
  }) {
    return showDialog(
      context: context,
      builder: (ctx) => EventSelectorDialog(
        events: events,
        selectedEvent: selectedEvent,
        onSelect: onSelect,
        onCreateEvent: onCreateEvent,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF242526) : Colors.white;
    final textPrimary = isDark
        ? const Color(0xFFE4E6EB)
        : const Color(0xFF050505);
    final textSecondary = isDark
        ? const Color(0xFFB0B3B8)
        : const Color(0xFF65676B);
    final borderCol = isDark
        ? const Color(0xFF3E4042)
        : const Color(0xFFE4E6EB);

    return Dialog(
      backgroundColor: cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.swap_horiz_rounded,
                      color: Color(0xFF8B6BF7),
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Select Active Event',
                      style: TextStyle(
                        color: textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: Icon(Icons.close_rounded, color: textSecondary),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Divider(color: borderCol, height: 1),
            const SizedBox(height: 12),
            if (events.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'No events available.',
                    style: TextStyle(color: textSecondary, fontSize: 13),
                  ),
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 300),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: events.length,
                  separatorBuilder: (_, _) =>
                      Divider(color: borderCol, height: 12),
                  itemBuilder: (ctx, index) {
                    final event = events[index];
                    final isCurrent = selectedEvent?.id == event.id;

                    Color statusCol;
                    switch (event.status.toLowerCase()) {
                      case 'live':
                        statusCol = const Color(0xFF00B894);
                        break;
                      case 'upcoming':
                        statusCol = const Color(0xFF8B6BF7);
                        break;
                      default:
                        statusCol = textSecondary;
                        break;
                    }

                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        Navigator.pop(context);
                        onSelect(event);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isCurrent
                              ? (isDark
                                    ? const Color(0xFF3A3B3C)
                                    : const Color(0xFFF0F2F5))
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          border: isCurrent
                              ? Border.all(color: const Color(0xFF8B6BF7))
                              : null,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          event.title,
                                          style: TextStyle(
                                            color: textPrimary,
                                            fontSize: 14,
                                            fontWeight: isCurrent
                                                ? FontWeight.bold
                                                : FontWeight.w600,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: statusCol.withValues(
                                            alpha: 0.15,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                        child: Text(
                                          event.status.toUpperCase(),
                                          style: TextStyle(
                                            color: statusCol,
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${event.date.year}-${event.date.month.toString().padLeft(2, '0')}-${event.date.day.toString().padLeft(2, '0')} • ${event.venueName.isNotEmpty ? event.venueName : "No Venue"}',
                                    style: TextStyle(
                                      color: textSecondary,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isCurrent)
                              const Padding(
                                padding: EdgeInsets.only(left: 8),
                                child: Icon(
                                  Icons.check_circle_rounded,
                                  color: Color(0xFF8B6BF7),
                                  size: 20,
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            RoleGate(
              requireOwner: true,
              child: Padding(
                padding: const EdgeInsets.only(top: 16),
                child: AppButton(
                  label: 'Create New Event',
                  icon: Icons.add_rounded,
                  onPressed: () {
                    Navigator.pop(context);
                    if (onCreateEvent != null) {
                      onCreateEvent!();
                    } else {
                      context.pushNewEvent();
                    }
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
