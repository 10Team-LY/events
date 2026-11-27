import 'package:material_ui/material_ui.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/core/theme/app_typography.dart';

/// Reusable Duration Picker Chips with cross-midnight indicator.
/// Supports standard preset hours (2h, 3h, 4h default, 6h, 8h) and custom duration.
class DurationPickerChips extends StatelessWidget {
  final Duration selectedDuration;
  final DateTime? startDate;
  final TimeOfDay? startTime;
  final ValueChanged<Duration> onDurationChanged;
  final VoidCallback onCustomDurationPressed;
  final bool isCustom;

  static const List<int> presetHours = [2, 3, 4, 6, 8];

  const DurationPickerChips({
    super.key,
    required this.selectedDuration,
    required this.startDate,
    required this.startTime,
    required this.onDurationChanged,
    required this.onCustomDurationPressed,
    this.isCustom = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final currentHours = selectedDuration.inHours;

    DateTime? computedEnd;
    bool isNextDay = false;
    if (startDate != null && startTime != null) {
      final start = DateTime(
        startDate!.year,
        startDate!.month,
        startDate!.day,
        startTime!.hour,
        startTime!.minute,
      );
      computedEnd = start.add(selectedDuration);
      isNextDay = computedEnd.day != start.day;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isRtl ? 'المدة' : 'Duration',
          style: AppTypography.labelMd.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ...presetHours.map((hours) {
              final isSelected =
                  !isCustom &&
                  currentHours == hours &&
                  selectedDuration.inMinutes % 60 == 0;
              final hourLabel = isRtl ? '$hours ساعات' : '${hours}h';
              return ChoiceChip(
                label: Text(hourLabel),
                selected: isSelected,
                onSelected: (selected) {
                  if (selected) {
                    onDurationChanged(Duration(hours: hours));
                  }
                },
                selectedColor: colors.accent,
                backgroundColor: colors.surfaceRaised,
                labelStyle: TextStyle(
                  color: isSelected ? colors.textOnAccent : colors.textPrimary,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
                side: BorderSide(
                  color: isSelected ? colors.accent : colors.border,
                  width: 1,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              );
            }),
            ChoiceChip(
              label: Text(
                isCustom
                    ? (isRtl
                          ? '${selectedDuration.inHours}س ${selectedDuration.inMinutes % 60}د (مخصص)'
                          : '${selectedDuration.inHours}h ${selectedDuration.inMinutes % 60}m (Custom)')
                    : (isRtl ? 'مخصص' : 'Custom'),
              ),
              selected: isCustom,
              onSelected: (_) => onCustomDurationPressed(),
              selectedColor: colors.accent,
              backgroundColor: colors.surfaceRaised,
              labelStyle: TextStyle(
                color: isCustom ? colors.textOnAccent : colors.textPrimary,
                fontWeight: isCustom ? FontWeight.bold : FontWeight.normal,
              ),
              side: BorderSide(
                color: isCustom ? colors.accent : colors.border,
                width: 1,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ],
        ),
        if (computedEnd != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: colors.surfaceRaised,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: colors.border),
            ),
            child: Row(
              children: [
                Icon(Icons.schedule, size: 16, color: colors.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _formatEndTime(computedEnd, isNextDay, isRtl),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                if (isNextDay)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: colors.warning.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      isRtl ? 'اليوم التالي' : 'Next Day',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: colors.warning,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  String _formatEndTime(DateTime end, bool isNextDay, bool isRtl) {
    final hour = end.hour == 0
        ? 12
        : (end.hour > 12 ? end.hour - 12 : end.hour);
    final minute = end.minute.toString().padLeft(2, '0');
    final period = end.hour >= 12 ? (isRtl ? 'م' : 'PM') : (isRtl ? 'ص' : 'AM');
    final timeStr = isRtl
        ? 'ينتهي في $hour:$minute $period'
        : 'Ends at $hour:$minute $period';
    if (isNextDay) {
      return isRtl ? '$timeStr (اليوم التالي)' : '$timeStr (next day)';
    }
    return timeStr;
  }
}
