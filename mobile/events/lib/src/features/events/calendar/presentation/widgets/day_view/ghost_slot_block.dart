import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:events/src/features/events/calendar/domain/calendar_models.dart';
import 'package:events/src/features/events/calendar/domain/calendar_slot_math.dart';

class GhostSlotBlock extends StatelessWidget {
  final CalendarSlotSelection slot;
  final double hourHeight;
  final int startHour;
  final double laneWidth;
  final ValueChanged<Duration> onDurationChanged;
  final VoidCallback onClear;

  const GhostSlotBlock({
    super.key,
    required this.slot,
    required this.hourHeight,
    this.startHour = 0,
    required this.laneWidth,
    required this.onDurationChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final top = CalendarSlotMath.timeToOffsetY(
      slot.startTime,
      hourHeight: hourHeight,
      startHour: startHour,
    );
    final height = CalendarSlotMath.durationToHeight(
      slot.duration,
      hourHeight: hourHeight,
    );

    final timeFormat = DateFormat.jm();
    final startStr = timeFormat.format(slot.startDateTime);
    final endStr = timeFormat.format(slot.endDateTime);

    final isConflict = slot.hasConflict;
    final primaryColor = isConflict
        ? const Color(0xFFEF4444)
        : const Color(0xFF8B6BF7);

    return Positioned(
      top: top,
      left: 2,
      width: laneWidth - 4,
      height: height,
      child: Container(
        decoration: BoxDecoration(
          color: primaryColor.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: primaryColor,
            width: 1.8,
            style: BorderStyle.solid,
          ),
          boxShadow: [
            BoxShadow(
              color: primaryColor.withValues(alpha: 0.2),
              blurRadius: 6,
              spreadRadius: 1,
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(
                  isConflict
                      ? Icons.warning_amber_rounded
                      : Icons.add_circle_outline_rounded,
                  size: 14,
                  color: primaryColor,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    isConflict
                        ? 'Conflict: ${slot.conflictingEventTitle ?? ""}'
                        : '$startStr - $endStr',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                GestureDetector(
                  onTap: onClear,
                  child: Icon(
                    Icons.close_rounded,
                    size: 14,
                    color: primaryColor,
                  ),
                ),
              ],
            ),

            if (height >= 48)
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _buildQuickDurationChip(
                    '30m',
                    const Duration(minutes: 30),
                    primaryColor,
                  ),
                  const SizedBox(width: 4),
                  _buildQuickDurationChip(
                    '1h',
                    const Duration(hours: 1),
                    primaryColor,
                  ),
                  const SizedBox(width: 4),
                  _buildQuickDurationChip(
                    '2h',
                    const Duration(hours: 2),
                    primaryColor,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickDurationChip(String label, Duration dur, Color color) {
    final isSelected = slot.duration == dur;
    return GestureDetector(
      onTap: () => onDurationChanged(dur),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: isSelected ? color : color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: color, width: 0.8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.bold,
            color: isSelected ? Colors.white : color,
          ),
        ),
      ),
    );
  }
}
