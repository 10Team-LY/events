import 'package:material_ui/material_ui.dart';

class TimeAxis extends StatelessWidget {
  final double hourHeight;
  final int startHour;
  final int endHour;

  const TimeAxis({
    super.key,
    this.hourHeight = 64.0,
    this.startHour = 0,
    this.endHour = 24,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textMuted = isDark
        ? const Color(0xFFB0B3B8)
        : const Color(0xFF65676B);
    final dividerColor = isDark
        ? const Color(0xFF3E4042)
        : const Color(0xFFE4E6EB);

    final hoursCount = endHour - startHour;

    return Container(
      width: 52,
      height: hoursCount * hourHeight,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF18191A) : const Color(0xFFF0F2F5),
        border: Border(right: BorderSide(color: dividerColor, width: 1)),
      ),
      child: Stack(
        children: List.generate(hoursCount, (index) {
          final hour = startHour + index;
          final timeStr = '${hour.toString().padLeft(2, '0')}:00';
          return Positioned(
            top: index * hourHeight,
            left: 0,
            right: 4,
            child: SizedBox(
              height: hourHeight,
              child: Align(
                alignment: Alignment.topRight,
                child: Text(
                  timeStr,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: textMuted,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
