import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_radius.dart';
import 'app_typography.dart';

/// Central theme factory providing Material 3 [ThemeData] for Light and Dark modes.
/// All colors are derived strictly from the canonical [AppColors] design tokens.
class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme => buildLightTheme();
  static ThemeData get darkTheme => buildDarkTheme();

  /// Builds the complete Material 3 Light Theme.
  static ThemeData buildLightTheme() {
    const tokens = AppColors.light;

    final colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: tokens.accent,
      onPrimary: tokens.textOnAccent,
      primaryContainer: tokens.accentContainer,
      onPrimaryContainer: tokens.accent,
      secondary: tokens.accent,
      onSecondary: tokens.textOnAccent,
      secondaryContainer: tokens.surfaceRaised,
      onSecondaryContainer: tokens.textPrimary,
      surface: tokens.surface,
      onSurface: tokens.textPrimary,
      error: tokens.danger,
      onError: tokens.textOnAccent,
      errorContainer: tokens.dangerContainer,
      onErrorContainer: tokens.danger,
      outline: tokens.borderStrong,
      outlineVariant: tokens.border,
      scrim: tokens.scrim,
    );

    return _buildTheme(colorScheme: colorScheme, tokens: tokens, isDark: false);
  }

  /// Builds the complete Material 3 Dark Theme.
  static ThemeData buildDarkTheme() {
    const tokens = AppColors.dark;

    final colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: tokens.accent,
      onPrimary: tokens.textOnAccent,
      primaryContainer: tokens.accentContainer,
      onPrimaryContainer: tokens.accent,
      secondary: tokens.accent,
      onSecondary: tokens.textOnAccent,
      secondaryContainer: tokens.surfaceRaised,
      onSecondaryContainer: tokens.textPrimary,
      surface: tokens.surface,
      onSurface: tokens.textPrimary,
      error: tokens.danger,
      onError: tokens.textOnAccent,
      errorContainer: tokens.dangerContainer,
      onErrorContainer: tokens.danger,
      outline: tokens.borderStrong,
      outlineVariant: tokens.border,
      scrim: tokens.scrim,
    );

    return _buildTheme(colorScheme: colorScheme, tokens: tokens, isDark: true);
  }

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required AppColors tokens,
    required bool isDark,
  }) {
    return ThemeData(
      useMaterial3: true,
      fontFamily: AppTypography.fontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: tokens.background,
      canvasColor: tokens.background,
      dividerColor: tokens.divider,
      extensions: <ThemeExtension<dynamic>>[tokens],

      // 1. Text Theme
      textTheme: TextTheme(
        headlineLarge: AppTypography.headlineLg.copyWith(
          color: tokens.textPrimary,
        ),
        headlineMedium: AppTypography.headlineMd.copyWith(
          color: tokens.textPrimary,
        ),
        headlineSmall: AppTypography.headlineSm.copyWith(
          color: tokens.textPrimary,
        ),
        bodyLarge: AppTypography.bodyLg.copyWith(color: tokens.textPrimary),
        bodyMedium: AppTypography.bodyMd.copyWith(color: tokens.textPrimary),
        bodySmall: AppTypography.bodySm.copyWith(color: tokens.textSecondary),
        labelMedium: AppTypography.labelMd.copyWith(color: tokens.textPrimary),
        labelSmall: AppTypography.labelSm.copyWith(color: tokens.textSecondary),
      ),

      // 2. AppBar Theme
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.surface,
        foregroundColor: tokens.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: true,
        iconTheme: IconThemeData(color: tokens.textPrimary, size: 22),
        actionsIconTheme: IconThemeData(color: tokens.textPrimary, size: 22),
        titleTextStyle: TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: tokens.textPrimary,
        ),
      ),

      // 3. Card Theme
      cardTheme: CardThemeData(
        color: tokens.surface,
        elevation: 0,
        shadowColor: isDark
            ? Colors.transparent
            : Colors.black.withValues(alpha: 0.05),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.defaultRadius),
          side: BorderSide(color: tokens.border, width: 1),
        ),
      ),

      // 4. Dialog & BottomSheet Themes
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.surface,
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: tokens.border, width: 1),
        ),
        titleTextStyle: TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: tokens.textPrimary,
        ),
        contentTextStyle: TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: 14,
          color: tokens.textSecondary,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        dragHandleColor: tokens.borderStrong,
      ),

      // 5. Input Decoration Theme
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.surfaceRaised,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        hintStyle: TextStyle(
          color: tokens.textSecondary,
          fontSize: 14,
          fontFamily: AppTypography.fontFamily,
        ),
        labelStyle: TextStyle(
          color: tokens.textSecondary,
          fontSize: 14,
          fontFamily: AppTypography.fontFamily,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.defaultRadius),
          borderSide: BorderSide(color: tokens.border, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.defaultRadius),
          borderSide: BorderSide(color: tokens.border, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.defaultRadius),
          borderSide: BorderSide(color: tokens.accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.defaultRadius),
          borderSide: BorderSide(color: tokens.danger, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.defaultRadius),
          borderSide: BorderSide(color: tokens.danger, width: 1.5),
        ),
      ),

      // 6. Buttons
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: tokens.accent,
          foregroundColor: tokens.textOnAccent,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.defaultRadius),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: tokens.accent,
          foregroundColor: tokens.textOnAccent,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.defaultRadius),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: tokens.textPrimary,
          side: BorderSide(color: tokens.border, width: 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.defaultRadius),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: tokens.accent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.defaultRadius),
          ),
        ),
      ),

      // 7. Floating Action Button Theme
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: tokens.accent,
        foregroundColor: tokens.textOnAccent,
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),

      // 8. Chip Theme
      chipTheme: ChipThemeData(
        backgroundColor: tokens.surfaceRaised,
        disabledColor: tokens.surfaceSunken,
        selectedColor: tokens.accentContainer,
        side: BorderSide(color: tokens.border, width: 1),
        labelStyle: TextStyle(
          color: tokens.textPrimary,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),

      // 9. Controls (Switch, Checkbox, Radio)
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return tokens.accent;
          return tokens.borderStrong;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return tokens.accentContainer;
          }
          return tokens.surfaceRaised;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return tokens.accent;
          return tokens.border;
        }),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return tokens.accent;
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(tokens.textOnAccent),
        side: BorderSide(color: tokens.borderStrong, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return tokens.accent;
          return tokens.borderStrong;
        }),
      ),

      // 10. Divider & ListTile
      dividerTheme: DividerThemeData(
        color: tokens.divider,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        tileColor: Colors.transparent,
        textColor: tokens.textPrimary,
        iconColor: tokens.textSecondary,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      ),

      // 11. TabBar & NavigationBar
      tabBarTheme: TabBarThemeData(
        labelColor: tokens.accent,
        unselectedLabelColor: tokens.textSecondary,
        indicatorColor: tokens.accent,
        dividerColor: tokens.divider,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: tokens.surface,
        indicatorColor: tokens.accentContainer,
        elevation: 0,
      ),

      // 12. Miscellaneous
      snackBarTheme: SnackBarThemeData(
        backgroundColor: tokens.surfaceSunken,
        contentTextStyle: TextStyle(color: tokens.textPrimary, fontSize: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        behavior: SnackBarBehavior.floating,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: tokens.accent,
        linearTrackColor: tokens.surfaceRaised,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: tokens.surfaceSunken,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: TextStyle(color: tokens.textPrimary, fontSize: 12),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: tokens.accent,
        selectionColor: tokens.accent.withValues(alpha: 0.3),
        selectionHandleColor: tokens.accent,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: ZoomPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}
