import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/core/providers/auth_provider.dart';
import 'package:events/src/features/events/calendar/presentation/widgets/day_view/calendar_day_timeline.dart';
import 'package:events/src/features/home/data/models/venue_model.dart';

class VenueScheduleDialog extends StatelessWidget {
  final VenueModel venue;

  const VenueScheduleDialog({super.key, required this.venue});

  static Future<void> show(BuildContext context, VenueModel venue) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => VenueScheduleDialog(venue: venue),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isOwner = context.read<AuthProvider>().isOwner;

    final sheetBg = isDark ? const Color(0xFF242526) : Colors.white;
    final textPrimary = isDark
        ? const Color(0xFFE4E6EB)
        : const Color(0xFF050505);
    final textSecondary = isDark
        ? const Color(0xFFB0B3B8)
        : const Color(0xFF65676B);
    final venueColor = context.venueColor(venue.id);

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 10, bottom: 6),
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: textSecondary.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: venueColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        venue.name,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Day Timeline & Bookings',
                        style: TextStyle(fontSize: 12, color: textSecondary),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Timeline Body
          Expanded(
            child: CalendarDayTimeline(
              isOwner: isOwner,
              singleVenueId: venue.id,
            ),
          ),
        ],
      ),
    );
  }
}
