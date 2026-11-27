import 'package:material_ui/material_ui.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/core/theme/app_typography.dart';

/// Warning banner shown when a venue is unavailable during the selected time window.
/// Displays conflicting event info, suggestions for next available slots, and a switch venue action.
class VenueConflictBanner extends StatelessWidget {
  final String venueName;
  final Map<String, dynamic>? conflictingEvent;
  final List<Map<String, dynamic>> nextAvailableSlots;
  final ValueChanged<DateTime> onSelectSlot;
  final VoidCallback onSwitchVenue;

  const VenueConflictBanner({
    super.key,
    required this.venueName,
    this.conflictingEvent,
    this.nextAvailableSlots = const [],
    required this.onSelectSlot,
    required this.onSwitchVenue,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final conflictTitle =
        conflictingEvent?['title']?.toString() ??
        (isRtl ? 'حدث آخر' : 'Another event');

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.warningContainer.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.warning.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: colors.warning,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isRtl ? 'القاعة غير متاحة' : 'Venue Unavailable',
                  style: AppTypography.bodyMd.copyWith(
                    color: colors.warning,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              TextButton(
                onPressed: onSwitchVenue,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: Text(
                  isRtl ? 'تغيير القاعة' : 'Switch Venue',
                  style: TextStyle(
                    color: colors.accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            isRtl
                ? 'القاعة "$venueName" محجوزة بالفعل لحدث "$conflictTitle" خلال هذا الوقت.'
                : "'$venueName' is already booked for '$conflictTitle' during this time window.",
            style: TextStyle(fontSize: 13, color: colors.textPrimary),
          ),
          if (nextAvailableSlots.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              isRtl ? 'الأوقات المتاحة التالية:' : 'Next available slots:',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            ...nextAvailableSlots.map((slot) {
              final startsAtStr = slot['starts_at']?.toString() ?? '';
              final slotTime = DateTime.tryParse(startsAtStr);
              if (slotTime == null) return const SizedBox.shrink();

              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceRaised,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.event_available,
                      size: 16,
                      color: colors.success,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _formatSlotTime(slotTime, isRtl),
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () => onSelectSlot(slotTime),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: colors.accent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isRtl ? 'استخدام هذا الوقت' : 'Use this slot',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: colors.accent,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  String _formatSlotTime(DateTime dt, bool isRtl) {
    final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? (isRtl ? 'م' : 'PM') : (isRtl ? 'ص' : 'AM');
    final dateStr =
        '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
    return isRtl
        ? '$dateStr في $hour:$minute $period'
        : '$dateStr at $hour:$minute $period';
  }
}
