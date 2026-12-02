import 'package:adaptive_theme/adaptive_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Centralized controller that encapsulates [AdaptiveTheme].
///
/// Rules:
/// - No screen, widget, or provider outside this controller and the app root
///   may import `package:adaptive_theme/adaptive_theme.dart`.
/// - All theme mode switching (Light, Dark, System) and queries MUST go through
///   this controller.
class ThemeModeController {
  ThemeModeController._();

  static const String _legacyThemeKey = 'app_theme_mode';

  /// One-time migration from the legacy SharedPreferences `app_theme_mode` key
  /// to ensure existing users preserve their chosen preference.
  static Future<AdaptiveThemeMode?> migrateAndGetInitialMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.containsKey(_legacyThemeKey)) {
        final legacyValue = prefs.getString(_legacyThemeKey);
        await prefs.remove(_legacyThemeKey);

        if (legacyValue == 'light') {
          return AdaptiveThemeMode.light;
        } else if (legacyValue == 'dark') {
          return AdaptiveThemeMode.dark;
        } else if (legacyValue == 'system') {
          return AdaptiveThemeMode.system;
        }
      }
    } catch (_) {
      // Non-blocking fallback
    }

    // Default to stored AdaptiveTheme mode, or system default for new installs
    final savedMode = await AdaptiveTheme.getThemeMode();
    return savedMode ?? AdaptiveThemeMode.system;
  }

  /// Returns the current active [AdaptiveThemeMode] for the given [context].
  static AdaptiveThemeMode currentMode(BuildContext context) {
    return AdaptiveTheme.of(context).mode;
  }

  /// Returns true if the active theme mode resolves to Dark.
  static bool isDarkMode(BuildContext context) {
    return resolvedBrightness(context) == Brightness.dark;
  }

  /// Returns the actual resolved [Brightness] (Light or Dark),
  /// resolving [AdaptiveThemeMode.system] against the platform brightness.
  static Brightness resolvedBrightness(BuildContext context) {
    final mode = currentMode(context);
    if (mode.isLight) return Brightness.light;
    if (mode.isDark) return Brightness.dark;
    return MediaQuery.platformBrightnessOf(context);
  }

  /// Switches the theme mode to Light.
  static void setLight(BuildContext context) {
    AdaptiveTheme.of(context).setLight();
  }

  /// Switches the theme mode to Dark.
  static void setDark(BuildContext context) {
    AdaptiveTheme.of(context).setDark();
  }

  /// Switches the theme mode to follow System preferences.
  static void setSystem(BuildContext context) {
    AdaptiveTheme.of(context).setSystem();
  }

  /// Toggles between Light and Dark mode.
  static void toggleTheme(BuildContext context) {
    if (isDarkMode(context)) {
      setLight(context);
    } else {
      setDark(context);
    }
  }
}
