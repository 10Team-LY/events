import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocaleProvider extends ChangeNotifier {
  static const String _localeKey = 'app_locale_v2';
  static const Locale defaultLocale = Locale('ar');

  Locale _locale;

  Locale get locale => _locale;

  LocaleProvider({Locale initialLocale = defaultLocale})
    : _locale = initialLocale {
    _loadLocale();
  }

  Future<void> _loadLocale() async {
    final prefs = await SharedPreferences.getInstance();
    final String? languageCode = prefs.getString(_localeKey);
    if (languageCode != null) {
      _locale = Locale(languageCode);
      notifyListeners();
    } else if (_locale != defaultLocale) {
      // If initialLocale was custom (e.g. in a test), keep and save it
      await prefs.setString(_localeKey, _locale.languageCode);
    } else {
      // Clean up any legacy stale locale and enforce Arabic default
      await prefs.remove('app_locale');
      _locale = defaultLocale;
      await prefs.setString(_localeKey, defaultLocale.languageCode);
      notifyListeners();
    }
  }

  Future<void> setLocale(Locale? newLocale) async {
    final effectiveLocale = newLocale ?? defaultLocale;
    if (_locale == effectiveLocale) return;

    _locale = effectiveLocale;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localeKey, effectiveLocale.languageCode);
  }
}
