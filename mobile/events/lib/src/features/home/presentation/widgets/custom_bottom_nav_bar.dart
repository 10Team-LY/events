import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_navigation_constants.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/navigation_provider.dart';
import 'more_menu_bottom_sheet.dart';

class CustomBottomNavBar extends StatelessWidget {
  const CustomBottomNavBar({super.key});

  @override
  Widget build(BuildContext context) {
    final navProvider = context.watch<NavigationProvider>();
    final authProvider = context.watch<AuthProvider>();
    final isStaff = authProvider.isStaff;

    final currentIndex = navProvider.currentIndex;
    final items = isStaff
        ? AppNavigationConstants.primaryItems.where((i) => i.id != 'guests').toList()
        : AppNavigationConstants.primaryItems;

    final colors = context.colors;

    final bgColor = colors.surface;
    final borderColor = colors.border;
    final activeColor = colors.accent;
    final inactiveColor = colors.textSecondary;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.only(
          left: AppNavigationConstants.horizontalMargin,
          right: AppNavigationConstants.horizontalMargin,
          bottom: AppNavigationConstants.bottomMargin,
        ),
        child: Container(
          height: AppNavigationConstants.barHeight,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(AppNavigationConstants.barRadius),
            border: Border.all(color: borderColor, width: 1.0),
            boxShadow: [
              BoxShadow(
                color: colors.scrim.withValues(alpha: 0.15),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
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
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.w500,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
