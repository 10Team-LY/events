import 'package:material_ui/material_ui.dart';
import '../../data/models/dashboard_model.dart';
import '../../data/models/event_summary_model.dart';

class EventSummaryDialog extends StatelessWidget {
  final EventSummaryModel event;
  final DashboardCounts counts;
  final DashboardPercentages percentages;

  const EventSummaryDialog({
    super.key,
    required this.event,
    required this.counts,
    required this.percentages,
  });

  static Future<void> show(
    BuildContext context, {
    required EventSummaryModel event,
    required DashboardCounts counts,
    required DashboardPercentages percentages,
  }) {
    return showDialog(
      context: context,
      builder: (ctx) => EventSummaryDialog(
        event: event,
        counts: counts,
        percentages: percentages,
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
                Text(
                  'Event Attendance Summary',
                  style: TextStyle(
                    color: textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close_rounded, color: textSecondary),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            Text(
              event.title,
              style: TextStyle(color: textSecondary, fontSize: 13),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 16),
            Divider(color: borderCol, height: 1),
            const SizedBox(height: 16),
            _buildStatRow(
              title: 'Total Invited',
              subtitle: 'Guests + Companions',
              count: counts.totalInvited,
              color: const Color(0xFF8B6BF7),
              textPrimary: textPrimary,
              textSecondary: textSecondary,
            ),
            Divider(color: borderCol, height: 20),
            _buildStatRow(
              title: 'Confirmed RSVP',
              percentage: percentages.confirmedPct,
              count: counts.confirmed,
              color: const Color(0xFF2ECC71),
              textPrimary: textPrimary,
              textSecondary: textSecondary,
            ),
            Divider(color: borderCol, height: 20),
            _buildStatRow(
              title: 'Awaiting Response',
              count: counts.awaiting,
              color: const Color(0xFFF1C40F),
              textPrimary: textPrimary,
              textSecondary: textSecondary,
            ),
            Divider(color: borderCol, height: 20),
            _buildStatRow(
              title: 'Declined',
              count: counts.declined,
              color: const Color(0xFFE74C3C),
              textPrimary: textPrimary,
              textSecondary: textSecondary,
            ),
            Divider(color: borderCol, height: 20),
            _buildStatRow(
              title: 'Checked-in at Gates',
              percentage: percentages.checkedInPct,
              count: counts.checkedIn,
              color: const Color(0xFF00B894),
              textPrimary: textPrimary,
              textSecondary: textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatRow({
    required String title,
    String? subtitle,
    double? percentage,
    required int count,
    required Color color,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle,
                    style: TextStyle(color: textSecondary, fontSize: 11),
                  ),
                if (percentage != null)
                  Text(
                    '${percentage.toStringAsFixed(1)}% of total',
                    style: TextStyle(color: textSecondary, fontSize: 11),
                  ),
              ],
            ),
          ],
        ),
        Text(
          '$count',
          style: TextStyle(
            color: textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
