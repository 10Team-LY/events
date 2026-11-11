import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/theme_mode_controller.dart';

class ThemeToggle extends StatelessWidget {
  const ThemeToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = ThemeModeController.isDarkMode(context);

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        shape: BoxShape.circle,
        border: Border.all(
          color: colors.border,
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            ThemeModeController.toggleTheme(context);
          },
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              size: 20,
              color: colors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
