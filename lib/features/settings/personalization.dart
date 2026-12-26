import 'package:everary/core/ui/everary_theme.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/i18n/i18n.dart';

/// Réglages de confort choisis par l'utilisateur.
class Personalization {
  Personalization._();

  /// Incrémenté à chaque modification.
  static final ValueNotifier<int> changes = ValueNotifier<int>(0);

  /// Le réglage [key] a-t-il été changé par l'utilisateur ?
  static bool isChanged(String key) => _stored(key) != null && _stored(key) != _defaults[key];

  static int? _stored(String key) {
    try {
      return AppSharedPreferences().sharedPreferences.getInt('everary_$key');
    } catch (_) {
      return null;
    }
  }

  static const Map<String, int> _defaults = {
    'start_tab': 0, 'text_scale': 100, 'thumbnail_scale': 100, 'personal_notes': 4, 'personal_tags': 10,
    'reduce_motion': 0, 'show_file_size': 1, 'show_year_symbol': 1, 'tile_scale': 100, 'tile_title_lines': 3,
    'home_dividers': 1, 'resume_count': 1, 'nav_labels': 1, 'keep_screen_on': 0, 'orientation': 0,
    'confirm_quit': 1, 'seek_back': 5, 'seek_forward': 15, 'greeting': 0, 'accent': 0,
    'hide_par_numbers': 0, 'hide_images': 0, 'dim_images': 0, 'meeting_times': 1,
  };

  /// Remet les réglages [keys] à leur valeur d'origine.
  static Future<void> resetKeys(List<String> keys) async {
    for (final key in keys) {
      await AppSharedPreferences().sharedPreferences.remove('everary_$key');
    }
    applyDeviceSettings();
    _apply();
    EveraryThemes.changes.value++;
  }

  static int _get(String key, int fallback) {
    try {
      return AppSharedPreferences().sharedPreferences.getInt('everary_$key') ?? fallback;
    } catch (_) {
      return fallback;
    }
  }

  static Future<void> _set(String key, int value) async {
    await AppSharedPreferences().sharedPreferences.setInt('everary_$key', value);
    _apply();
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

  // ── Apparence ──
  static bool get reduceMotion => _get('reduce_motion', 0) == 1;
  static Future<void> setReduceMotion(bool value) => _set('reduce_motion', value ? 1 : 0);

  // ── Listes ──
  static bool get showFileSize => _get('show_file_size', 1) == 1;
  static Future<void> setShowFileSize(bool value) => _set('show_file_size', value ? 1 : 0);
  static bool get showYearSymbol => _get('show_year_symbol', 1) == 1;
  static Future<void> setShowYearSymbol(bool value) => _set('show_year_symbol', value ? 1 : 0);

  // ── Accueil ──
  /// Largeur des tuiles de l'accueil (nouveau design), en pourcentage.
  static int get tileScale => _get('tile_scale', 100);
  static Future<void> setTileScale(int value) => _set('tile_scale', value);
  static int get tileTitleLines => _get('tile_title_lines', 3);
  static Future<void> setTileTitleLines(int value) => _set('tile_title_lines', value);
  static bool get homeDividers => _get('home_dividers', 1) == 1;
  static Future<void> setHomeDividers(bool value) => _set('home_dividers', value ? 1 : 0);

  /// Nombre de lectures proposées dans « Reprendre la lecture ».
  static int get resumeCount => _get('resume_count', 1);
  static Future<void> setResumeCount(int value) => _set('resume_count', value);

  // ── Navigation ──
  static bool get navLabels => _get('nav_labels', 1) == 1;
  static Future<void> setNavLabels(bool value) => _set('nav_labels', value ? 1 : 0);

  // ── Appareil ──
  static bool get keepScreenOn => _get('keep_screen_on', 0) == 1;
  static Future<void> setKeepScreenOn(bool value) async {
    await _set('keep_screen_on', value ? 1 : 0);
    applyDeviceSettings();
  }

  /// 0 : automatique, 1 : portrait, 2 : paysage.
  static int get orientation => _get('orientation', 0);
  static Future<void> setOrientation(int value) async {
    await _set('orientation', value);
    applyDeviceSettings();
  }

  static List<DeviceOrientation> get preferredOrientations => switch (orientation) {
    1 => const [DeviceOrientation.portraitUp],
    2 => const [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight],
    _ => const [],
  };

  static bool get confirmQuit => _get('confirm_quit', 1) == 1;
  static Future<void> setConfirmQuit(bool value) => _set('confirm_quit', value ? 1 : 0);

  /// Rotation et veille de l'écran : au démarrage, après un changement et à la sortie d'une vidéo.
  static Future<void> applyDeviceSettings() async {
    try {
      await SystemChrome.setPreferredOrientations(preferredOrientations);
      await WakelockPlus.toggle(enable: keepScreenOn);
    } catch (_) {
      // Plateforme sans rotation ou sans gestion de la veille
    }
  }

  // ── Lecteurs et confort ──
  /// Secondes sautées par les boutons retour et avance des lecteurs.
  static int get seekBack => _get('seek_back', 5);
  static Future<void> setSeekBack(int value) => _set('seek_back', value);
  static int get seekForward => _get('seek_forward', 15);
  static Future<void> setSeekForward(int value) => _set('seek_forward', value);

  /// Salutation en haut de l'accueil.
  static bool get greeting => _get('greeting', 0) == 1;
  static Future<void> setGreeting(bool value) => _set('greeting', value ? 1 : 0);

  // ── Couleurs et polices ──
  /// Couleur d'accent imposée à tous les thèmes (ARGB) ; 0 : celle du thème.
  static int get accent => _get('accent', 0);
  static Color? get accentColor => accent == 0 ? null : Color(accent);
  static Future<void> setAccent(int value) => _setThemed('accent', value);

  // ── Mise en page des documents ──
  /// Heures de passage dans le cahier « Vie chrétienne et ministère ».
  static bool get meetingTimes => _get('meeting_times', 1) == 1;
  static Future<void> setMeetingTimes(bool value) => _set('meeting_times', value ? 1 : 0);

  static bool get hideParagraphNumbers => _get('hide_par_numbers', 0) == 1;
  static Future<void> setHideParagraphNumbers(bool value) => _setThemed('hide_par_numbers', value ? 1 : 0);
  static bool get hideIllustrations => _get('hide_images', 0) == 1;
  static Future<void> setHideIllustrations(bool value) => _setThemed('hide_images', value ? 1 : 0);
  static bool get dimImages => _get('dim_images', 0) == 1;
  static Future<void> setDimImages(bool value) => _setThemed('dim_images', value ? 1 : 0);

  /// Règles ajoutées au thème envoyé aux pages de lecture.
  static String readerCss() {
    const scope = ':is(#article-center,#article-left,#article-right,#verse-dialog,.article-dialog)';
    final css = StringBuffer();
    if (hideParagraphNumbers) css.write('$scope .parNum{display:none !important;}');
    if (hideIllustrations) css.write('$scope figure{display:none !important;}');
    if (dimImages) css.write('body.cc-theme--dark img{filter:brightness(.75);}');
    return css.toString();
  }

  /// Réglage visible dans le thème ou les documents : les thèmes et les pages ouvertes sont mis à jour.
  static Future<void> _setThemed(String key, int value) async {
    await _set(key, value);
    EveraryThemes.changes.value++;
  }

  /// Revient aux réglages d'origine (l'ordre des sections des pages est conservé).
  static Future<void> reset() => resetKeys(_defaults.keys.toList());

  /// Les dimensions sont lues pendant la construction des widgets : tout l'arbre est reconstruit.
  static void _apply() {
    changes.value++;
    void rebuild(Element element) {
      element.markNeedsBuild();
      element.visitChildren(rebuild);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => WidgetsBinding.instance.rootElement?.visitChildren(rebuild));
    WidgetsBinding.instance.scheduleFrame();
  }

  static String startTabLabel(int index) => switch (index) {
    1 => i18n().navigation_bible,
    2 => i18n().navigation_library,
    3 => i18n().navigation_workship,
    4 => i18n().navigation_predication,
    5 => i18n().navigation_personal,
    _ => i18n().navigation_home,
  };
}
