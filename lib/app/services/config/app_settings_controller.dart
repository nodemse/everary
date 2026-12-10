import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/data/databases/meps_unit_database.dart';
import 'package:everary/i18n/i18n.dart';

class AppSettingsController extends ChangeNotifier {
  ThemeMode _themeMode = EverarySettings().themeMode;
  Locale _locale = Locale(AppSharedPreferences().getLocale());

  ThemeMode get themeMode => _themeMode;
  Locale get locale => _locale;

  void toggleTheme(ThemeMode mode, Brightness platformBrightness) {
    _themeMode = mode;
    EverarySettings().themeMode = mode;

    final bool isDark = mode == ThemeMode.system
        ? platformBrightness == Brightness.dark
        : mode == ThemeMode.dark;

    WebViewSettingsService().updateTheme(isDark);
    AppSharedPreferences().setTheme(
      mode == ThemeMode.dark
          ? 'dark'
          : mode == ThemeMode.light
              ? 'light'
              : 'system',
    );

    notifyListeners();
  }

  Future<void> changeLocale(Locale newLocale) async {
    _locale = newLocale;
    EverarySettings().locale = newLocale;

    AppSharedPreferences().setLocale(newLocale.languageCode);

    notifyListeners();

    // i18n() ne renvoie les nouveaux textes qu'après la reconstruction de l'app :
    // on charge les données et on envoie les textes au webview une fois la frame terminée.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await MepsunitDatabase.loadBibleCluesInfo(i18n().meps_language);
      } catch (_) {
        // l'erreur est déjà loguée dans MepsunitDatabase
      }
      WebViewSettingsService().updateStrings();
    });
  }
}