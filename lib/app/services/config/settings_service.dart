import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:everary/core/ui/everary_theme.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_theme.dart';
import 'package:everary/core/ui/jw_design_theme.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/meps_language.dart';

class EverarySettings {
  static final EverarySettings _instance = EverarySettings._internal();
  factory EverarySettings() => _instance;
  EverarySettings._internal();

  static const String _adminUserId = '071977c8-d529-4440-9ea9-c82efdc539a1';

  String? userId = AppSharedPreferences().getUserId();
  bool get isAdmin => userId == _adminUserId;

  final ValueNotifier<bool> transparentSystemBarsNotifier = ValueNotifier<bool>(
    AppSharedPreferences().getTransparentSystemBars(),
  );
  bool get areSystemBarsTransparent =>
      isAdmin && transparentSystemBarsNotifier.value;

  ThemeMode themeMode = AppSharedPreferences().getTheme() == 'dark'
      ? ThemeMode.dark
      : AppSharedPreferences().getTheme() == 'light'
      ? ThemeMode.light
      : ThemeMode.system;
  bool showDisplaySecondaryScreen = AppSharedPreferences()
      .getShowDisplaySecondaryScreen();
  String secondaryDisplayScreenId = AppSharedPreferences()
      .getSecondaryDisplayId();
  String pageTransition = AppSharedPreferences().getPageTransition();
  ThemeData lightData = AppTheme.getLightTheme(
    AppSharedPreferences().getPrimaryColor(ThemeMode.light),
  );
  ThemeData darkData = AppTheme.getDarkTheme(
    AppSharedPreferences().getPrimaryColor(ThemeMode.dark),
  );
  List<MapEntry<Locale, String>> appLocalesMeps = [];
  Locale locale = Locale(AppSharedPreferences().getLocale());

  /// Couleur du thème, sinon le bleu « lien » commun à toute l'app (thème, pages web, widgets Android).
  Color get lightPrimaryColor => EveraryThemes.current.light.accent ?? JwDesignColors.light.link;
  Color get darkPrimaryColor => EveraryThemes.current.dark.accent ?? JwDesignColors.dark.link;
  Color bibleColor = AppSharedPreferences().getBibleColor();

  bool showPublicationDescription = AppSharedPreferences()
      .getShowPublicationDescription();
  bool showDocumentDescription = AppSharedPreferences()
      .getShowDocumentDescription();
  bool autoOpenSingleDocument = AppSharedPreferences()
      .getAutoOpenSingleDocument();

  /// Affiche ou non l'onglet « Prédication » dans la barre de navigation.
  final ValueNotifier<bool> showPreachingTab = ValueNotifier<bool>(
    AppSharedPreferences().getShowPreachingTab(),
  );

  /// Affiche ou non l'onglet « Culte » (sinon on y accède depuis l'accueil).
  final ValueNotifier<bool> showWorshipTab = ValueNotifier<bool>(
    AppSharedPreferences().getShowWorshipTab(),
  );

  /// Affiche ou non l'onglet « Recherche » (après « Personnel »).

  /// Première fenêtre du document ancrée en bas (portrait) plutôt que flottante.
  /// Le premier dialog est toujours ancré (en bas) : la préférence a été retirée des réglages.
  bool firstDialogDocked = true;

  bool notificationDownload = AppSharedPreferences().getDownloadNotification();

  bool streamUsingCellularData = AppSharedPreferences()
      .getStreamUsingCellularData();
  bool downloadUsingCellularData = AppSharedPreferences()
      .getDownloadUsingCellularData();
  bool offlineMode = AppSharedPreferences().getOfflineMode();

  int playlistStartupAction = AppSharedPreferences().getPlaylistStartupAction();
  int playlistEndAction = AppSharedPreferences().getPlaylistEndAction();

  // --- NOTIFIERS DE LANGUES ---
  final libraryLanguage = ValueNotifier<MepsLanguage>(_defaultMeps());
  final dailyTextLanguage = ValueNotifier<MepsLanguage>(_defaultMeps());
  final articlesLanguage = ValueNotifier<MepsLanguage>(_defaultMeps());
  final workshipLanguage = ValueNotifier<MepsLanguage>(_defaultMeps());
  final teachingToolboxLanguage = ValueNotifier<MepsLanguage>(_defaultMeps());
  final latestLanguage = ValueNotifier<MepsLanguage>(_defaultMeps());

  /// Langues des nouveautés (une ou plusieurs). Toujours au moins une : la première est [latestLanguage].
  final latestLanguages = ValueNotifier<List<MepsLanguage>>([]);
  final yearTextLanguage = ValueNotifier<MepsLanguage>(_defaultMeps());

  final lookupBible = ValueNotifier<String>(
    AppSharedPreferences().getLookUpBible(),
  );

  Future<void> initialize() async {
    final sharedPreferences = AppSharedPreferences();
    userId = sharedPreferences.getUserId();
    transparentSystemBarsNotifier.value = sharedPreferences.getTransparentSystemBars();
    if (isMobile() && areSystemBarsTransparent) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }

    // --- INITIALISATION DES LANGUES ---
    libraryLanguage.value = await sharedPreferences.getLibraryLanguage();
    dailyTextLanguage.value = await sharedPreferences.getDailyTextLanguage();
    articlesLanguage.value = await sharedPreferences.getArticlesLanguage();
    workshipLanguage.value = await sharedPreferences.getWorkshipLanguage();
    teachingToolboxLanguage.value = await sharedPreferences.getTeachingToolboxLanguage();
    latestLanguage.value = await sharedPreferences.getLatestLanguage();
    final storedLatestLanguages = await sharedPreferences.getLatestLanguageLists();
    latestLanguages.value = storedLatestLanguages.isNotEmpty ? storedLatestLanguages : [latestLanguage.value];
    yearTextLanguage.value = await sharedPreferences.getYearTextLanguage();

    WebViewSettingsService().initWebAppPath();
  }

  Future<void> setSystemBarsTransparent(bool value) async {
    if (!isAdmin) {
      throw StateError('Cette option est réservée à l’administrateur.');
    }

    await AppSharedPreferences().setTransparentSystemBars(value);
    transparentSystemBarsNotifier.value = value;
  }

  /// Valeur par défaut (English) pour éviter les erreurs d'initialisation
  static MepsLanguage _defaultMeps() => MepsLanguages.fromId(0)!;
}
