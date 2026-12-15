import 'dart:convert';
import 'dart:ui';
import 'dart:ui' as ui;

import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/constants/constants.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/shared_preferences_keys.dart';
import 'package:everary/core/utils/color_extensions.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/i18n/localization.dart';

class AppSharedPreferences {
  static final AppSharedPreferences _instance = AppSharedPreferences._();
  factory AppSharedPreferences() => _instance;
  AppSharedPreferences._();

  late SharedPreferences sharedPreferences;

  /// 5. Méthode d'initialisation asynchrone.
  /// Doit être appelée au démarrage de l'application (ex: dans main()).
  Future<void> initialize() async {
    sharedPreferences = await SharedPreferences.getInstance();
  }

  // --- USERNAME ---

  String? getUserId() {
    return sharedPreferences.getString(SharedPreferencesKeys.userId.key);
  }

  Future<void> setUserId(String userId) async {
    await sharedPreferences.setString(SharedPreferencesKeys.userId.key, userId);
  }

  // --- THÈME ---

  String getTheme() {
    return sharedPreferences.getString(SharedPreferencesKeys.theme.key) ??
        SharedPreferencesKeys.theme.defaultValue;
  }

  Future<void> setTheme(String theme) async {
    await sharedPreferences.setString(SharedPreferencesKeys.theme.key, theme);
  }

  // -- DISPLAY SECONDARY SCREEN --
  bool getShowDisplaySecondaryScreen() {
    return sharedPreferences.getBool(
          SharedPreferencesKeys.showDisplaySecondaryScreen.key,
        ) ??
        SharedPreferencesKeys.showDisplaySecondaryScreen.defaultValue;
  }

  Future<void> setShowDisplaySecondaryScreen(bool value) async {
    await sharedPreferences.setBool(
      SharedPreferencesKeys.showDisplaySecondaryScreen.key,
      value,
    );
  }

  // -- DISPLAY SECONDARY SCREEN INDEX --
  String getSecondaryDisplayId() {
    return sharedPreferences.getString(
          SharedPreferencesKeys.secondaryDisplayId.key,
        ) ??
        SharedPreferencesKeys.secondaryDisplayId.defaultValue;
  }

  Future<void> setSecondaryDisplayId(String? value) async {
    await sharedPreferences.setString(
      SharedPreferencesKeys.secondaryDisplayId.key,
      value ?? '1',
    );
  }

  bool getTransparentSystemBars() {
    return sharedPreferences.getBool(
          SharedPreferencesKeys.transparentSystemBars.key,
        ) ??
        SharedPreferencesKeys.transparentSystemBars.defaultValue;
  }

  Future<void> setTransparentSystemBars(bool value) async {
    await sharedPreferences.setBool(
      SharedPreferencesKeys.transparentSystemBars.key,
      value,
    );
  }

  // --- PAGE TRANSITION ----

  String getPageTransition() {
    return sharedPreferences.getString(
          SharedPreferencesKeys.pageTransition.key,
        ) ??
        SharedPreferencesKeys.pageTransition.defaultValue;
  }

  Future<void> setPageTransition(String pageTransition) async {
    await sharedPreferences.setString(
      SharedPreferencesKeys.pageTransition.key,
      pageTransition,
    );
  }
  
  // --- FREQUENTLY USED PUBLICATIONS ---

  bool hasFrequentlyUsedPublications() {
    return sharedPreferences.getBool(
          SharedPreferencesKeys.hasFrequentlyUsedPublications.key,
        ) ??
        SharedPreferencesKeys.hasFrequentlyUsedPublications.defaultValue;
  }

  Future<void> setHasFrequentlyUsedPublications(bool value) async {
    await sharedPreferences.setBool(
      SharedPreferencesKeys.hasFrequentlyUsedPublications.key,
      value,
    );
  }

  // --- COULEUR PRIMAIRE ---

  Color getPrimaryColor(ThemeMode theme) {
    // Détermine si on cherche pour le mode sombre ou clair
    final bool isDark =
        theme == ThemeMode.dark ||
        (theme == ThemeMode.system &&
            PlatformDispatcher.instance.platformBrightness == Brightness.dark);

    final index = isDark ? ThemeMode.dark.index : ThemeMode.light.index;

    final colors = sharedPreferences.getStringList(
      SharedPreferencesKeys.primaryColor.key,
    );
    if (colors != null && colors.length > index) {
      try {
        return colors[index].fromHex();
      } catch (e) {
        AppLogger.logger.e('Erreur conversion couleur primaire', error: e);
      }
    }
    return isDark
        ? Constants.defaultDarkPrimaryColor
        : Constants.defaultLightPrimaryColor;
  }

  Future<void> setPrimaryColor(ThemeMode theme, Color color) async {
    final bool isDark =
        theme == ThemeMode.dark ||
        (theme == ThemeMode.system &&
            PlatformDispatcher.instance.platformBrightness == Brightness.dark);

    final index = isDark ? ThemeMode.dark.index : ThemeMode.light.index;

    List<String> colors =
        sharedPreferences.getStringList(
          SharedPreferencesKeys.primaryColor.key,
        ) ??
        [
          Constants.defaultLightPrimaryColor.toHex(),
          Constants.defaultDarkPrimaryColor.toHex(),
          '#FF646496',
        ];

    while (colors.length <= index) {
      colors.add('#FF646496');
    }

    // Met à jour uniquement la couleur correspondant au mode actif
    colors[index] = color.toHex();
    await sharedPreferences.setStringList(
      SharedPreferencesKeys.primaryColor.key,
      colors,
    );
  }

  // --- COULEUR BIBLE ---

  Color getBibleColor() {
    final color = sharedPreferences.getString(
      SharedPreferencesKeys.bibleColor.key,
    );
    if (color != null) {
      try {
        return color.fromHex();
      } catch (e) {
        debugPrint('Erreur conversion couleur : $e');
      }
    }
    return Constants.defaultBibleColor;
  }

  Future<void> setBibleColor(Color color) async {
    await sharedPreferences.setString(
      SharedPreferencesKeys.bibleColor.key,
      color.toHex(),
    );
  }

  // --- LOCALE ---

  String getLocale() {
    // Priorité aux préférences sauvegardées
    final savedLocale = sharedPreferences.getString(
      SharedPreferencesKeys.locale.key,
    );
    if (savedLocale != null) return savedLocale;

    // Récupérer la locale du device (méthode moderne)
    final deviceLocale = PlatformDispatcher.instance.locale;

    bool isSupported = AppLocalizations.supportedLocales.any(
      (locale) => locale.languageCode == deviceLocale.languageCode,
    );

    if (isSupported) {
      return deviceLocale.languageCode;
    }

    // Fallback par défaut
    return SharedPreferencesKeys.locale.defaultValue;
  }

  Future<void> setLocale(String locale) async {
    await sharedPreferences.setString(SharedPreferencesKeys.locale.key, locale);
  }

  // --- CATALOG REVISION ---

  int getLastCatalogRevision() {
    return sharedPreferences.getInt(
          SharedPreferencesKeys.lastCatalogRevision.key,
        ) ??
        SharedPreferencesKeys.lastCatalogRevision.defaultValue;
  }

  Future<void> setNewCatalogRevision(int catalogRevision) async {
    await sharedPreferences.setInt(
      SharedPreferencesKeys.lastCatalogRevision.key,
      catalogRevision,
    );
  }

  String getLastMepsTimestamp() {
    return sharedPreferences.getString(
          SharedPreferencesKeys.lastMepsTimestamp.key,
        ) ??
        SharedPreferencesKeys.lastMepsTimestamp.defaultValue;
  }

  Future<void> setNewMepsTimestamp(String lastMepsTimestamp) async {
    await sharedPreferences.setString(
      SharedPreferencesKeys.lastMepsTimestamp.key,
      lastMepsTimestamp,
    );
  }

  // Récupère n'importe quelle langue (Library, Meetings, etc.)
  Future<MepsLanguage> _getLanguageByKey(PrefKey pref) async {
    final storedValue = sharedPreferences.get(pref.key);
    MepsLanguage? language;

    if (storedValue is String) {
      language = MepsLanguages.fromSymbol(storedValue);
    } else if (storedValue is List) {
      final symbol = storedValue.length > 1
          ? storedValue[1].toString()
          : storedValue.firstOrNull?.toString();
      language = MepsLanguages.fromSymbol(symbol);
    }

    language ??= isWeb()
        ? MepsLanguages.fromSymbol(pref.defaultValue as String)
        : await _fetchMepsLanguageFromStaticData();
    language ??= MepsLanguages.fromId(0)!;

    if (storedValue is! String || storedValue != language.symbol) {
      await _setLanguageByKey(pref, language);
    }
    return language;
  }

  // Sauvegarde n'importe quelle langue
  Future<void> _setLanguageByKey(PrefKey pref, dynamic selectedLanguage) async {
    MepsLanguage lang;
    if (selectedLanguage is Map<String, dynamic>) {
      final resolved = MepsLanguages.fromJson(selectedLanguage)
          ?? MepsLanguages.resolve(selectedLanguage['LanguageId'] ?? selectedLanguage['Symbol']);
      if (resolved == null) return;
      lang = resolved;
    } else if (selectedLanguage is MepsLanguage) {
      lang = selectedLanguage;
    } else {
      return;
    }

    if (pref.key == SharedPreferencesKeys.libraryLanguage.key) {
      EverarySettings().libraryLanguage.value = lang;
    } else if (pref.key == SharedPreferencesKeys.dailyTextLanguage.key) {
      EverarySettings().dailyTextLanguage.value = lang;
    } else if (pref.key == SharedPreferencesKeys.articlesLanguage.key) {
      EverarySettings().articlesLanguage.value = lang;
    } else if (pref.key == SharedPreferencesKeys.workshipLanguage.key) {
      EverarySettings().workshipLanguage.value = lang;
    } else if (pref.key == SharedPreferencesKeys.teachingToolboxLanguage.key) {
      EverarySettings().teachingToolboxLanguage.value = lang;
    } else if (pref.key == SharedPreferencesKeys.latestLanguage.key) {
      EverarySettings().latestLanguage.value = lang;
    } else if (pref.key == SharedPreferencesKeys.yearTextLanguage.key) {
      EverarySettings().yearTextLanguage.value = lang;
    }

    await sharedPreferences.setString(pref.key, lang.symbol);
  }

  Future<MepsLanguage?> _fetchMepsLanguageFromStaticData() async {
    Locale systemLocale = ui.PlatformDispatcher.instance.locale;
    return MepsLanguages.all.firstWhereOrNull(
          (language) => language.primaryIetfCode == systemLocale.languageCode,
        ) ??
        MepsLanguages.fromId(0);
  }

  // Pour la bibliothèque
  Future<MepsLanguage> getLibraryLanguage() =>
      _getLanguageByKey(SharedPreferencesKeys.libraryLanguage);
  Future<void> setLibraryLanguage(dynamic language) =>
      _setLanguageByKey(SharedPreferencesKeys.libraryLanguage, language);

  // Pour le texte du jour
  Future<MepsLanguage> getDailyTextLanguage() =>
      _getLanguageByKey(SharedPreferencesKeys.dailyTextLanguage);
  Future<void> setDailyTextLanguage(dynamic language) =>
      _setLanguageByKey(SharedPreferencesKeys.dailyTextLanguage, language);

  // Pour les articles
  Future<MepsLanguage> getArticlesLanguage() =>
      _getLanguageByKey(SharedPreferencesKeys.articlesLanguage);
  Future<void> setArticlesLanguage(dynamic language) =>
      _setLanguageByKey(SharedPreferencesKeys.articlesLanguage, language);

  // Pour les réunions et les assemblées
  Future<MepsLanguage> getWorkshipLanguage() =>
      _getLanguageByKey(SharedPreferencesKeys.workshipLanguage);
  Future<void> setWorkshipLanguage(dynamic language) => _setLanguageByKey(SharedPreferencesKeys.workshipLanguage, language);

  // Pour la boîte à outils d'enseignement
  Future<MepsLanguage> getTeachingToolboxLanguage() =>
      _getLanguageByKey(SharedPreferencesKeys.teachingToolboxLanguage);
  Future<void> setTeachingToolboxLanguage(dynamic language) =>
      _setLanguageByKey(
        SharedPreferencesKeys.teachingToolboxLanguage,
        language,
      );

  // Nouveautés : plusieurs langues, chacune stockée par symbole.
  static const String _latestLanguagesKey = 'latestLanguages';

  /// Les langues enregistrées. Vide tant que l'utilisateur n'en a pas choisi plusieurs.
  Future<List<MepsLanguage>> getLatestLanguageLists() async {
    final raw = sharedPreferences.getStringList(_latestLanguagesKey) ?? const <String>[];
    final result = <MepsLanguage>[];
    var isLegacyValue = false;

    for (final entry in raw) {
      String symbol = entry;
      try {
        final decoded = jsonDecode(entry);
        if (decoded is List) {
          isLegacyValue = true;
          if (decoded.length > 1) symbol = decoded[1].toString();
        }
      } catch (_) {}
      final language = MepsLanguages.fromSymbol(symbol);
      if (language != null) result.add(language);
    }

    if (isLegacyValue) {
      await sharedPreferences.setStringList(
        _latestLanguagesKey,
        result.map((language) => language.symbol).toList(),
      );
    }
    return result;
  }

  /// Enregistre les langues des nouveautés ([languages] : dictionnaires ou MepsLanguage, au moins une).
  Future<void> setLatestLanguages(List<dynamic> languages) async {
    final langs = <MepsLanguage>[
      for (final l in languages)
        if (l is MepsLanguage) l else if (l is Map<String, dynamic>)
          MepsLanguages.fromJson(l) ??
              MepsLanguages.resolve(l['LanguageId'] ?? l['Symbol']) ??
              MepsLanguages.fromId(0)!,
    ];
    if (langs.isEmpty) return;

    await _storeLatestLanguages(langs);

    // La première reste la langue « principale » des nouveautés pour le reste de l'application.
    await _setLanguageByKey(SharedPreferencesKeys.latestLanguage, langs.first);
  }

  Future<void> _storeLatestLanguages(List<MepsLanguage> langs) async {
    EverarySettings().latestLanguages.value = langs;

    await sharedPreferences.setStringList(
      _latestLanguagesKey,
      langs.map((language) => language.symbol).toList(),
    );
  }

  // Pour les derniers publications/médias
  Future<MepsLanguage> getLatestLanguage() =>
      _getLanguageByKey(SharedPreferencesKeys.latestLanguage);
  /// Choix d'UNE seule langue (ex. changement de langue global) : la liste des langues des nouveautés
  /// se réduit à celle-ci.
  Future<void> setLatestLanguage(dynamic language) async {
    await _setLanguageByKey(SharedPreferencesKeys.latestLanguage, language);
    await _storeLatestLanguages([EverarySettings().latestLanguage.value]);
  }

  // Pour les années de texte
  Future<MepsLanguage> getYearTextLanguage() =>
      _getLanguageByKey(SharedPreferencesKeys.yearTextLanguage);
  Future<void> setYearTextLanguage(dynamic language) =>
      _setLanguageByKey(SharedPreferencesKeys.yearTextLanguage, language);
  // -- MENU --
  bool getShowPublicationDescription() =>
      sharedPreferences.getBool(
        SharedPreferencesKeys.showPublicationDescription.key,
      ) ??
      SharedPreferencesKeys.showPublicationDescription.defaultValue;
  void setShowPublicationDescription(bool value) => sharedPreferences.setBool(
    SharedPreferencesKeys.showPublicationDescription.key,
    value,
  );

  bool getShowDocumentDescription() =>
      sharedPreferences.getBool(
        SharedPreferencesKeys.showDocumentDescription.key,
      ) ??
      SharedPreferencesKeys.showDocumentDescription.defaultValue;
  void setShowDocumentDescription(bool value) => sharedPreferences.setBool(
    SharedPreferencesKeys.showDocumentDescription.key,
    value,
  );

  bool getAutoOpenSingleDocument() =>
      sharedPreferences.getBool(
        SharedPreferencesKeys.autoOpenSingleDocument.key,
      ) ??
      SharedPreferencesKeys.autoOpenSingleDocument.defaultValue;
  void setAutoOpenSingleDocument(bool value) => sharedPreferences.setBool(
    SharedPreferencesKeys.autoOpenSingleDocument.key,
    value,
  );

  // -- AFFICHAGE --
  bool getShowPreachingTab() =>
      sharedPreferences.getBool(SharedPreferencesKeys.showPreachingTab.key) ??
      SharedPreferencesKeys.showPreachingTab.defaultValue;
  Future<bool> setShowPreachingTab(bool value) => sharedPreferences.setBool(
    SharedPreferencesKeys.showPreachingTab.key,
    value,
  );

  bool getNewDesign() =>
      sharedPreferences.getBool(SharedPreferencesKeys.newDesign.key) ??
      SharedPreferencesKeys.newDesign.defaultValue;
  Future<bool> setNewDesign(bool value) =>
      sharedPreferences.setBool(SharedPreferencesKeys.newDesign.key, value);

  bool getFirstDialogDocked() =>
      sharedPreferences.getBool(SharedPreferencesKeys.firstDialogDocked.key) ??
      SharedPreferencesKeys.firstDialogDocked.defaultValue;
  Future<bool> setFirstDialogDocked(bool value) =>
      sharedPreferences.setBool(SharedPreferencesKeys.firstDialogDocked.key, value);

  // --- JW FONTS ---
  String getJwFontsVersion() {
    return sharedPreferences.getString(
          SharedPreferencesKeys.jwFontsVersion.key,
        ) ??
        SharedPreferencesKeys.jwFontsVersion.defaultValue;
  }

  Future<void> setJwFontsVersion(String webappVersion) async {
    await sharedPreferences.setString(
      SharedPreferencesKeys.jwFontsVersion.key,
      webappVersion,
    );
  }

  // --- APP CONFIG (cache de l'API unique) ---
  String getAppConfigCache() {
    return sharedPreferences.getString(
          SharedPreferencesKeys.appConfigCache.key,
        ) ??
        SharedPreferencesKeys.appConfigCache.defaultValue;
  }

  Future<void> setAppConfigCache(String json) async {
    await sharedPreferences.setString(
      SharedPreferencesKeys.appConfigCache.key,
      json,
    );
  }

  String getLastSeenMessageDialogId() {
    return sharedPreferences.getString(
          SharedPreferencesKeys.lastSeenMessageDialogId.key,
        ) ??
        SharedPreferencesKeys.lastSeenMessageDialogId.defaultValue;
  }

  Future<void> setLastSeenMessageDialogId(String id) async {
    await sharedPreferences.setString(
      SharedPreferencesKeys.lastSeenMessageDialogId.key,
      id,
    );
  }

  // --- WHAT'S NEW ---

  String getLastSeenWhatsNewVersion() {
    return sharedPreferences.getString(
          SharedPreferencesKeys.lastSeenWhatsNewVersion.key,
        ) ??
        SharedPreferencesKeys.lastSeenWhatsNewVersion.defaultValue;
  }

  Future<void> setLastSeenWhatsNewVersion(String version) async {
    await sharedPreferences.setString(
      SharedPreferencesKeys.lastSeenWhatsNewVersion.key,
      version,
    );
  }

  // --- FONT SIZE PUBLICATION ---

  double getFontSize() {
    return sharedPreferences.getDouble(SharedPreferencesKeys.fontSize.key) ??
        SharedPreferencesKeys.fontSize.defaultValue;
  }

  Future<void> setFontSize(double fontSize) async {
    await sharedPreferences.setDouble(
      SharedPreferencesKeys.fontSize.key,
      fontSize,
    );
  }

  // --- FULLSCREEN PUBLICATION ---

  bool getFullscreenMode() {
    return sharedPreferences.getBool(
          SharedPreferencesKeys.fullscreenMode.key,
        ) ??
        SharedPreferencesKeys.fullscreenMode.defaultValue;
  }

  Future<void> setFullscreenMode(bool fullscreen) async {
    await sharedPreferences.setBool(
      SharedPreferencesKeys.fullscreenMode.key,
      fullscreen,
    );
  }

  // --- BARRES SYSTÈME CONSERVÉES (document / texte du jour) ---

  bool getKeepSystemBars() {
    return sharedPreferences.getBool(SharedPreferencesKeys.keepSystemBars.key) ??
        SharedPreferencesKeys.keepSystemBars.defaultValue;
  }

  Future<void> setKeepSystemBars(bool value) async {
    await sharedPreferences.setBool(SharedPreferencesKeys.keepSystemBars.key, value);
  }

  // --- MASQUER LES SURLIGNAGES ---

  bool getHideHighlights() {
    return sharedPreferences.getBool(SharedPreferencesKeys.hideHighlights.key) ??
        SharedPreferencesKeys.hideHighlights.defaultValue;
  }

  Future<void> setHideHighlights(bool value) async {
    await sharedPreferences.setBool(SharedPreferencesKeys.hideHighlights.key, value);
  }

  // --- READING MODE PUBLICATION ---

  bool getReadingMode() {
    return sharedPreferences.getBool(SharedPreferencesKeys.readingMode.key) ??
        SharedPreferencesKeys.readingMode.defaultValue;
  }

  Future<void> setReadingMode(bool reading) async {
    await sharedPreferences.setBool(
      SharedPreferencesKeys.readingMode.key,
      reading,
    );
  }

  // --- BLOCKING HORIZONTALLY MODE PUBLICATION ---

  bool getBlockingHorizontallyMode() {
    return sharedPreferences.getBool(
          SharedPreferencesKeys.blockingHorizontallyMode.key,
        ) ??
        SharedPreferencesKeys.blockingHorizontallyMode.defaultValue;
  }

  Future<void> setBlockingHorizontallyMode(bool blocking) async {
    await sharedPreferences.setBool(
      SharedPreferencesKeys.blockingHorizontallyMode.key,
      blocking,
    );
  }

  bool getVersesInParallel() {
    return sharedPreferences.getBool(
          SharedPreferencesKeys.versesInParallel.key,
        ) ??
        SharedPreferencesKeys.versesInParallel.defaultValue;
  }

  Future<void> setVersesInParallel(bool versesInParallel) async {
    await sharedPreferences.setBool(
      SharedPreferencesKeys.versesInParallel.key,
      versesInParallel,
    );
  }

  // --- PRONUNCIATION GUIDE ---

  bool getFuriganaActive() {
    return sharedPreferences.getBool(
          SharedPreferencesKeys.furiganaActive.key,
        ) ??
        SharedPreferencesKeys.furiganaActive.defaultValue;
  }

  Future<void> setFuriganaActive(bool furigana) async {
    await sharedPreferences.setBool(
      SharedPreferencesKeys.furiganaActive.key,
      furigana,
    );
  }

  bool getPinyinActive() {
    return sharedPreferences.getBool(SharedPreferencesKeys.pinyinActive.key) ??
        SharedPreferencesKeys.pinyinActive.defaultValue;
  }

  Future<void> setPinyinActive(bool pinyin) async {
    await sharedPreferences.setBool(
      SharedPreferencesKeys.pinyinActive.key,
      pinyin,
    );
  }

  bool getYaleActive() {
    return sharedPreferences.getBool(SharedPreferencesKeys.yaleActive.key) ??
        SharedPreferencesKeys.yaleActive.defaultValue;
  }

  Future<void> setYaleActive(bool yale) async {
    await sharedPreferences.setBool(SharedPreferencesKeys.yaleActive.key, yale);
  }

  // --- WEBVIEW STYLE ---

  int getStyleIndex() {
    return sharedPreferences.getInt(SharedPreferencesKeys.styleIndex.key) ??
        SharedPreferencesKeys.styleIndex.defaultValue;
  }

  Future<void> setStyleIndex(int styleIndex) async {
    await sharedPreferences.setInt(
      SharedPreferencesKeys.styleIndex.key,
      styleIndex,
    );
  }

  int getColorIndex() {
    return sharedPreferences.getInt(SharedPreferencesKeys.colorIndex.key) ??
        SharedPreferencesKeys.colorIndex.defaultValue;
  }

  Future<void> setColorIndex(int colorIndex) async {
    await sharedPreferences.setInt(
      SharedPreferencesKeys.colorIndex.key,
      colorIndex,
    );
  }

  String getLookUpBible() {
    return sharedPreferences.getString(SharedPreferencesKeys.lookupBible.key) ??
        SharedPreferencesKeys.lookupBible.defaultValue;
  }

  Future<void> setLookUpBible(String lookupBible) async {
    await sharedPreferences.setString(
      SharedPreferencesKeys.lookupBible.key,
      lookupBible,
    );
  }

  List<String> getBiblesSet() {
    return sharedPreferences.getStringList(
          SharedPreferencesKeys.biblesSet.key,
        ) ??
        List<String>.from(SharedPreferencesKeys.biblesSet.defaultValue);
  }

  Future<void> addBibleSet(String bible) async {
    final existingBibles =
        sharedPreferences.getStringList(SharedPreferencesKeys.biblesSet.key) ??
        [];

    if (!existingBibles.contains(bible)) {
      existingBibles.add(bible);
      await sharedPreferences.setStringList(
        SharedPreferencesKeys.biblesSet.key,
        existingBibles,
      );
    }
  }

  Future<void> removeBibleFromSet(String bible) async {
    final existingBibles =
        sharedPreferences.getStringList(SharedPreferencesKeys.biblesSet.key) ??
        [];

    if (existingBibles.remove(bible)) {
      await sharedPreferences.setStringList(
        SharedPreferencesKeys.biblesSet.key,
        existingBibles,
      );
    }
  }

  Future<void> setBiblesSet(List<String> biblesSet) async {
    await sharedPreferences.setStringList(
      SharedPreferencesKeys.biblesSet.key,
      biblesSet,
    );
  }

  // --- PRÉSENTATION IMAGE / TEXTE PAR PUBLICATION ---
  // Clé = symbole de la publication, valeur = 'image' ou 'text'.
  // Absent = l'utilisateur n'a jamais changé : on suit le preferredPresentation du document.

  Map<String, String>? _presentationCache;

  Map<String, String> _loadPresentations() {
    final cached = _presentationCache;
    if (cached != null) return cached;

    try {
      final raw = sharedPreferences.getString(
        SharedPreferencesKeys.publicationPresentations.key,
      );
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        return _presentationCache = decoded.map(
          (k, v) => MapEntry(k, v.toString()),
        );
      }
    } catch (e) {
      AppLogger.logger.e(
        'Erreur lors de la lecture des présentations par publication',
        error: e,
      );
    }
    return _presentationCache = <String, String>{};
  }

  /// 'image', 'text' ou null (aucun choix de l'utilisateur pour ce symbole).
  String? getPublicationPresentation(String symbol) {
    return _loadPresentations()[symbol];
  }

  Future<void> setPublicationPresentation(
    String symbol,
    String presentation,
  ) async {
    final map = _loadPresentations();
    map[symbol] = presentation; // lecture synchrone immédiatement à jour
    await sharedPreferences.setString(
      SharedPreferencesKeys.publicationPresentations.key,
      jsonEncode(map),
    );
  }

  Future<void> removePublicationPresentation(String symbol) async {
    final map = _loadPresentations();
    if (map.remove(symbol) != null) {
      await sharedPreferences.setString(
        SharedPreferencesKeys.publicationPresentations.key,
        jsonEncode(map),
      );
    }
  }

  // --- Rappels et notifications ---

  bool getDailyTextNotification() {
    return sharedPreferences.getBool(
          SharedPreferencesKeys.dailyTextNotification.key,
        ) ??
        SharedPreferencesKeys.dailyTextNotification.defaultValue;
  }

  Future<void> setDailyTextNotification(bool active) async {
    await sharedPreferences.setBool(
      SharedPreferencesKeys.dailyTextNotification.key,
      active,
    );
  }

  DateTime getDailyTextNotificationTime() {
    String timeString =
        sharedPreferences.getString(
          SharedPreferencesKeys.dailyTextNotificationTime.key,
        ) ??
        SharedPreferencesKeys.dailyTextNotificationTime.defaultValue;

    // Sépare la chaîne en heures et minutes
    List<String> parts = timeString.split(':');
    int hour = int.parse(parts[0]);
    int minute = int.parse(parts[1]);

    // Crée un nouvel objet DateTime avec la date d'aujourd'hui et l'heure stockée
    return DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
      hour,
      minute,
    );
  }

  Future<void> setDailyTextNotificationTime(DateTime time) async {
    String formattedTime =
        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    await sharedPreferences.setString(
      SharedPreferencesKeys.dailyTextNotificationTime.key,
      formattedTime,
    );
  }

  bool getBibleReadingNotification() {
    return sharedPreferences.getBool(
          SharedPreferencesKeys.bibleReadingNotification.key,
        ) ??
        SharedPreferencesKeys.bibleReadingNotification.defaultValue;
  }

  Future<void> setBibleReadingNotification(bool active) async {
    await sharedPreferences.setBool(
      SharedPreferencesKeys.bibleReadingNotification.key,
      active,
    );
  }

  DateTime getBibleReadingNotificationTime() {
    String timeString =
        sharedPreferences.getString(
          SharedPreferencesKeys.bibleReadingNotificationTime.key,
        ) ??
        SharedPreferencesKeys.bibleReadingNotificationTime.defaultValue;

    // Sépare la chaîne en heures et minutes
    List<String> parts = timeString.split(':');
    int hour = int.parse(parts[0]);
    int minute = int.parse(parts[1]);

    // Crée un nouvel objet DateTime avec la date d'aujourd'hui et l'heure stockée
    return DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
      hour,
      minute,
    );
  }

  Future<void> setBibleReadingNotificationTime(DateTime time) async {
    String formattedTime =
        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    await sharedPreferences.setString(
      SharedPreferencesKeys.bibleReadingNotificationTime.key,
      formattedTime,
    );
  }

  bool getPreachingReportNotification() {
    return sharedPreferences.getBool(
          SharedPreferencesKeys.preachingReportNotification.key,
        ) ??
        SharedPreferencesKeys.preachingReportNotification.defaultValue;
  }

  Future<void> setPreachingReportNotification(bool active) async {
    await sharedPreferences.setBool(
      SharedPreferencesKeys.preachingReportNotification.key,
      active,
    );
  }

  DateTime getPreachingReportNotificationTime() {
    String timeString =
        sharedPreferences.getString(
          SharedPreferencesKeys.preachingReportNotificationTime.key,
        ) ??
        SharedPreferencesKeys.preachingReportNotificationTime.defaultValue;

    List<String> parts = timeString.split(':');
    int hour = int.parse(parts[0]);
    int minute = int.parse(parts[1]);

    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, hour, minute);
  }

  Future<void> setPreachingReportNotificationTime(DateTime time) async {
    String formattedTime =
        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    await sharedPreferences.setString(
      SharedPreferencesKeys.preachingReportNotificationTime.key,
      formattedTime,
    );
  }

  bool getDownloadNotification() {
    return sharedPreferences.getBool(
          SharedPreferencesKeys.downloadNotification.key,
        ) ??
        SharedPreferencesKeys.downloadNotification.defaultValue;
  }

  Future<void> setDownloadNotification(bool active) async {
    await sharedPreferences.setBool(
      SharedPreferencesKeys.downloadNotification.key,
      active,
    );
  }

  // --- Play and download ---
  bool getStreamUsingCellularData() {
    return sharedPreferences.getBool(
          SharedPreferencesKeys.streamUsingCellularData.key,
        ) ??
        SharedPreferencesKeys.streamUsingCellularData.defaultValue;
  }

  Future<void> setStreamUsingCellularData(bool active) async {
    await sharedPreferences.setBool(
      SharedPreferencesKeys.streamUsingCellularData.key,
      active,
    );
  }

  bool getDownloadUsingCellularData() {
    return sharedPreferences.getBool(
          SharedPreferencesKeys.downloadUsingCellularData.key,
        ) ??
        SharedPreferencesKeys.downloadUsingCellularData.defaultValue;
  }

  Future<void> setDownloadUsingCellularData(bool active) async {
    await sharedPreferences.setBool(
      SharedPreferencesKeys.downloadUsingCellularData.key,
      active,
    );
  }

  bool getOfflineMode() {
    return sharedPreferences.getBool(SharedPreferencesKeys.offlineMode.key) ??
        SharedPreferencesKeys.offlineMode.defaultValue;
  }

  Future<void> setOfflineMode(bool active) async {
    await sharedPreferences.setBool(
      SharedPreferencesKeys.offlineMode.key,
      active,
    );
  }

  // --- Résolution vidéo favorite ---

  /// Ex. '360p'. null = Auto (résolution choisie selon le débit réseau).
  String? getPreferredVideoResolution() {
    return sharedPreferences.getString(
      SharedPreferencesKeys.preferredVideoResolution.key,
    );
  }

  Future<void> setPreferredVideoResolution(String? resolution) async {
    if (resolution == null || resolution.isEmpty) {
      await sharedPreferences.remove(
        SharedPreferencesKeys.preferredVideoResolution.key,
      );
    } else {
      await sharedPreferences.setString(
        SharedPreferencesKeys.preferredVideoResolution.key,
        resolution,
      );
    }
  }

  // --- Lecteur vidéo ---

  double getVideoPlaybackSpeed() {
    return sharedPreferences.getDouble(
          SharedPreferencesKeys.videoPlaybackSpeed.key,
        ) ??
        SharedPreferencesKeys.videoPlaybackSpeed.defaultValue;
  }

  Future<void> setVideoPlaybackSpeed(double speed) async {
    await sharedPreferences.setDouble(
      SharedPreferencesKeys.videoPlaybackSpeed.key,
      speed,
    );
  }

  bool getVideoSubtitlesEnabled() {
    return sharedPreferences.getBool(
          SharedPreferencesKeys.videoSubtitlesEnabled.key,
        ) ??
        SharedPreferencesKeys.videoSubtitlesEnabled.defaultValue;
  }

  Future<void> setVideoSubtitlesEnabled(bool enabled) async {
    await sharedPreferences.setBool(
      SharedPreferencesKeys.videoSubtitlesEnabled.key,
      enabled,
    );
  }

  /// Volume du lecteur vidéo (0-100). Le mode muet n'est jamais mémorisé.
  double getVideoVolume() {
    final double v =
        sharedPreferences.getDouble(SharedPreferencesKeys.videoVolume.key) ??
        SharedPreferencesKeys.videoVolume.defaultValue;
    return v <= 0 ? 100.0 : v;
  }

  Future<void> setVideoVolume(double volume) async {
    if (volume <= 0) return;
    await sharedPreferences.setDouble(
      SharedPreferencesKeys.videoVolume.key,
      volume,
    );
  }

  /// 0 = off, 1 = répéter une vidéo, 2 = tout répéter
  int getVideoLoopMode() {
    return sharedPreferences.getInt(SharedPreferencesKeys.videoLoopMode.key) ??
        SharedPreferencesKeys.videoLoopMode.defaultValue;
  }

  Future<void> setVideoLoopMode(int mode) async {
    await sharedPreferences.setInt(
      SharedPreferencesKeys.videoLoopMode.key,
      mode,
    );
  }

  // --- Lecteur audio (distinct de la vidéo) ---

  double getAudioPlaybackSpeed() {
    return sharedPreferences.getDouble(
          SharedPreferencesKeys.audioPlaybackSpeed.key,
        ) ??
        SharedPreferencesKeys.audioPlaybackSpeed.defaultValue;
  }

  Future<void> setAudioPlaybackSpeed(double speed) async {
    await sharedPreferences.setDouble(
      SharedPreferencesKeys.audioPlaybackSpeed.key,
      speed,
    );
  }

  int getAudioPitchSemitones() {
    return sharedPreferences.getInt(
          SharedPreferencesKeys.audioPitchSemitones.key,
        ) ??
        SharedPreferencesKeys.audioPitchSemitones.defaultValue;
  }

  Future<void> setAudioPitchSemitones(int semitones) async {
    await sharedPreferences.setInt(
      SharedPreferencesKeys.audioPitchSemitones.key,
      semitones,
    );
  }

  double getAudioVolume() {
    return sharedPreferences.getDouble(SharedPreferencesKeys.audioVolume.key) ??
        SharedPreferencesKeys.audioVolume.defaultValue;
  }

  Future<void> setAudioVolume(double volume) async {
    await sharedPreferences.setDouble(
      SharedPreferencesKeys.audioVolume.key,
      volume,
    );
  }

  /// Index de PlaylistMode : 0 = none, 1 = single, 2 = loop
  int getAudioLoopMode() {
    return sharedPreferences.getInt(SharedPreferencesKeys.audioLoopMode.key) ??
        SharedPreferencesKeys.audioLoopMode.defaultValue;
  }

  Future<void> setAudioLoopMode(int mode) async {
    await sharedPreferences.setInt(
      SharedPreferencesKeys.audioLoopMode.key,
      mode,
    );
  }

  // --- Playlists ---

  int getPlaylistStartupAction() {
    return sharedPreferences.getInt(
          SharedPreferencesKeys.playlistStartupAction.key,
        ) ??
        SharedPreferencesKeys.playlistStartupAction.defaultValue;
  }

  Future<void> setPlaylistStartupAction(int action) async {
    await sharedPreferences.setInt(
      SharedPreferencesKeys.playlistStartupAction.key,
      action,
    );
  }

  int getPlaylistEndAction() {
    return sharedPreferences.getInt(
          SharedPreferencesKeys.playlistEndAction.key,
        ) ??
        SharedPreferencesKeys.playlistEndAction.defaultValue;
  }

  Future<void> setPlaylistEndAction(int action) async {
    await sharedPreferences.setInt(
      SharedPreferencesKeys.playlistEndAction.key,
      action,
    );
  }
}
