import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_navigation_constants.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/navigation_provider.dart';
import 'more_menu_bottom_sheet.dart';

/// Premium Frosted Glass Custom Bottom Navigation Bar.
///
/// Features:
/// - Real-time frosted glass blur (`BackdropFilter` with sigma 24).
/// - Brand tokens: `colors.navGlass` and `colors.navGlassBorder`.
/// - Scrim gradient at the top so scrolled content smoothly melts into the bar.
/// - Extended glass tint below the pill to cover the bottom safe area strip.
/// - Accessibility fallback: solid surface when `MediaQuery.highContrast == true`.
/// - Wrapped in `RepaintBoundary` for high-performance isolated rendering.
/// - Dynamic height adaptation under large text scaling.
class CustomBottomNavBar extends StatefulWidget {
  final ValueChanged<double>? onHeightMeasured;

  const CustomBottomNavBar({super.key, this.onHeightMeasured});

  @override
  State<CustomBottomNavBar> createState() => _CustomBottomNavBarState();
}

class _CustomBottomNavBarState extends State<CustomBottomNavBar> {
  double _lastReportedHeight = 0.0;

  void _reportHeight(double height) {
    if ((height - _lastReportedHeight).abs() > 0.5) {
      _lastReportedHeight = height;
      widget.onHeightMeasured?.call(height);
    }
  }

  @override
  Widget build(BuildContext context) {
    final navProvider = context.watch<NavigationProvider>();
    final authProvider = context.watch<AuthProvider>();
    final isStaff = authProvider.isStaff;

    final currentIndex = navProvider.currentIndex;
    final items = isStaff
        ? AppNavigationConstants.primaryItems
              .where((i) => i.id != 'guests')
              .toList()
        : AppNavigationConstants.primaryItems;

    final colors = context.colors;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final isHighContrast = MediaQuery.highContrastOf(context);
    final textScaler = MediaQuery.textScalerOf(context);

    // Adapt bar height gracefully when text scale is increased up to 200%
    final baseHeight = AppNavigationConstants.barHeight;
    final scaleFactor = textScaler.scale(1.0).clamp(1.0, 1.35);
    final effectiveBarHeight = (baseHeight * scaleFactor).roundToDouble();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _reportHeight(effectiveBarHeight);
      }
    });

    final activeColor = colors.accent;
    final inactiveColor = colors.textSecondary;

    return RepaintBoundary(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. Soft Scrim Gradient: melts scrolled content into the bar
          IgnorePointer(
            child: Container(
              height: 20.0,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    colors.background.withValues(alpha: 0.0),
                    colors.background.withValues(alpha: 0.70),
                  ],
                ),
              ),
            ),
          ),

          // 2. Frosted Glass Floating Nav Pill
          Padding(
            padding: const EdgeInsets.only(
              left: AppNavigationConstants.horizontalMargin,
              right: AppNavigationConstants.horizontalMargin,
              bottom: AppNavigationConstants.bottomMargin,
            ),
            child: Container(
              height: effectiveBarHeight,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(
                  AppNavigationConstants.barRadius,
                ),
                boxShadow: [
                  BoxShadow(
                    color: colors.scrim.withValues(alpha: 0.18),
                    blurRadius: 18,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(
                  AppNavigationConstants.barRadius,
                ),
                child: isHighContrast
                    ? Container(
                        decoration: BoxDecoration(
                          color: colors.surface.withValues(alpha: 0.96),
                          borderRadius: BorderRadius.circular(
                            AppNavigationConstants.barRadius,
                          ),
                          border: Border.all(
                            color: colors.borderStrong,
                            width: 1.5,
                          ),
                        ),
                        child: _buildNavRow(
                          context,
                          items,
                          currentIndex,
                          activeColor,
                          inactiveColor,
                          navProvider,
                        ),
                      )
                    : BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 24.0, sigmaY: 24.0),
                        child: Container(
                          decoration: BoxDecoration(
                            color: colors.navGlass,
                            borderRadius: BorderRadius.circular(
                              AppNavigationConstants.barRadius,
                            ),
                            border: Border.all(
                              color: colors.navGlassBorder,
                              width: 1.0,
                            ),
                          ),
                          child: _buildNavRow(
                            context,
                            items,
                            currentIndex,
                            activeColor,
                            inactiveColor,
                            navProvider,
                          ),
                        ),
                      ),
              ),
            ),
          ),

          // 3. Extended Glass Strip below pill to cover system safe area seamlessly
          if (safeBottom > 0)
            Container(height: safeBottom, color: colors.navGlass),
        ],
      ),
    );
  }

  Widget _buildNavRow(
    BuildContext context,
    List<NavigationItem> items,
    int currentIndex,
    Color activeColor,
    Color inactiveColor,
    NavigationProvider navProvider,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: List.generate(items.length, (index) {
        final item = items[index];
        final isMore = item.id == 'more';
        final isSelected = !isMore && currentIndex == index;

        final color = isSelected ? activeColor : inactiveColor;

        return Expanded(
          child: InkWell(
            onTap: () {
              if (isMore) {
                MoreMenuBottomSheet.show(context);
              } else {
                navProvider.setIndex(index);
              }
            },
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            child: Semantics(
              selected: isSelected,
              label: item.getLocalizedLabel(context),
              button: true,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isSelected ? item.activeIcon : item.icon,
                    size: AppNavigationConstants.iconSize,
                    color: color,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.getLocalizedLabel(context),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: AppNavigationConstants.labelSize,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}
