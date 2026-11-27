import 'package:material_ui/material_ui.dart';
import '../theme/app_radius.dart';
import '../theme/app_typography.dart';

class AppSegmentedControl extends StatelessWidget {
  final List<String> segments;
  final int selectedIndex;
  final ValueChanged<int> onValueChanged;

  const AppSegmentedControl({
    super.key,
    required this.segments,
    required this.selectedIndex,
    required this.onValueChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;

    final trackBg = isDark ? const Color(0xFF3A3B3C) : const Color(0xFFF0F2F5);
    final thumbBg = isDark ? const Color(0xFF242526) : Colors.white;
    final thumbBorder = isDark
        ? const Color(0xFF3E4042)
        : const Color(0xFFE4E6EB);
    final unselectedTextColor = isDark
        ? const Color(0xFFB0B3B8)
        : const Color(0xFF65676B);
    final selectedTextColor = isDark
        ? const Color(0xFF8B6BF7)
        : colorScheme.primary;

    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: trackBg,
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(
          color: isDark ? const Color(0xFF3E4042) : const Color(0xFFE4E6EB),
          width: 1.0,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isRtl = Directionality.of(context) == TextDirection.rtl;
          final itemWidth = (constraints.maxWidth - 8) / segments.length;
          final offsetIndex = isRtl
              ? (segments.length - 1 - selectedIndex)
              : selectedIndex;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                top: 4,
                bottom: 4,
                left: 4 + (offsetIndex * itemWidth),
                width: itemWidth,
                child: Container(
                  decoration: BoxDecoration(
                    color: thumbBg,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                    border: Border.all(color: thumbBorder, width: 1.0),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: isDark ? 0.3 : 0.06,
                        ),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: List.generate(segments.length, (index) {
                  final isSelected = index == selectedIndex;
                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onValueChanged(index),
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 200),
                          style: AppTypography.labelMd.copyWith(
                            color: isSelected
                                ? selectedTextColor
                                : unselectedTextColor,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w600,
                          ),
                          child: Text(segments[index]),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          );
        },
      ),
    );
  }
}
