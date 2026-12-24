import 'package:material_ui/material_ui.dart';

import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/i18n/i18n.dart';

/// Réglages de confort choisis par l'utilisateur.
class Personalization {
  Personalization._();

  /// Incrémenté à chaque modification.
  static final ValueNotifier<int> changes = ValueNotifier<int>(0);

  static int _get(String key, int fallback) {
    try {
      return AppSharedPreferences().sharedPreferences.getInt('everary_$key') ?? fallback;
    } catch (_) {
      return fallback;
    }
  }

  static Future<void> _set(String key, int value) async {
    await AppSharedPreferences().sharedPreferences.setInt('everary_$key', value);
    changes.value++;
  }

  /// Onglet ouvert au démarrage (index de la barre de navigation).
  static int get startTab => _get('start_tab', 0);
  static Future<void> setStartTab(int value) => _set('start_tab', value);

  /// Taille du texte de l'application, en pourcentage.
  static int get textScale => _get('text_scale', 100);
  static Future<void> setTextScale(int value) => _set('text_scale', value);

  /// Taille des vignettes carrées, en pourcentage.
  static int get thumbnailScale => _get('thumbnail_scale', 100);
  static Future<void> setThumbnailScale(int value) => _set('thumbnail_scale', value);

  /// Nombre de notes et de catégories montrées sur la page Personnel.
  static int get personalNotes => _get('personal_notes', 4);
  static Future<void> setPersonalNotes(int value) => _set('personal_notes', value);
  static int get personalTags => _get('personal_tags', 10);
  static Future<void> setPersonalTags(int value) => _set('personal_tags', value);

  static String startTabLabel(int index) => switch (index) {
    1 => i18n().navigation_bible,
    2 => i18n().navigation_library,
    3 => i18n().navigation_workship,
    4 => i18n().navigation_predication,
    5 => i18n().navigation_personal,
    _ => i18n().navigation_home,
  };
}
