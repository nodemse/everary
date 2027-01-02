import 'dart:io' hide Platform;
import 'package:everary/core/platform/platform.dart';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import 'package:everary/core/ui/everary_theme.dart';
import 'package:everary/app/services/config/app_settings_controller.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/services/system/path_service.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/features/daily_text/pages/daily_text_page.dart';
import 'package:everary/features/document/pages/document_page.dart';
import 'package:everary/features/settings/personalization.dart';
import 'package:everary/i18n/i18n.dart';

class WebViewSettingsService {
  static final WebViewSettingsService _instance = WebViewSettingsService._internal();
  factory WebViewSettingsService() => _instance;
  WebViewSettingsService._internal();

  /// Incrémenté à chaque changement de thème du document : les WebView légères (ContentView : aperçu des livres de la
  /// Bible...) l'écoutent pour se recolorer sans être rechargées.
  static final ValueNotifier<int> themeChanges = ValueNotifier<int>(0);

  late String theme;
  late String backgroundColor;
  double fontSize = AppSharedPreferences().getFontSize();
  int colorIndex = AppSharedPreferences().getColorIndex();
  int styleIndex = AppSharedPreferences().getStyleIndex();
  bool isFullScreenMode = AppSharedPreferences().getFullscreenMode();
  /// Barres système (statut / navigation) gardées au scroll, de la couleur de l'app bar / bottom nav.
  final ValueNotifier<bool> keepSystemBars = ValueNotifier<bool>(AppSharedPreferences().getKeepSystemBars());
  bool isReadingMode = AppSharedPreferences().getReadingMode();
  /// Masque tous les surlignages / soulignements et empêche d'en créer (lecture sans gêne).
  bool hideHighlights = AppSharedPreferences().getHideHighlights();
  bool isBlockingHorizontallyMode = AppSharedPreferences().getBlockingHorizontallyMode();
  bool versesInParallel = AppSharedPreferences().getVersesInParallel();

  bool isFuriganaActive = AppSharedPreferences().getFuriganaActive();
  bool isPinyinActive = AppSharedPreferences().getPinyinActive();
  bool isYaleActive = AppSharedPreferences().getYaleActive();

  late Uri webappUri;

  List<String> biblesSet = AppSharedPreferences().getBiblesSet();

  // Méthode privée pour charger le CSS
  void initialize(BuildContext context) {
    final isDark = AppSettingsController().themeMode == ThemeMode.system ? MediaQuery.of(context).platformBrightness == Brightness.dark : AppSettingsController().themeMode == ThemeMode.dark;
    theme = isDark ? 'cc-theme--dark' : 'cc-theme--light';
    backgroundColor = EveraryThemes.webBackground(isDark);
  }

  void initWebAppPath() {
    Directory filesDirectory = PathService().webAppDirectory;
    // Sur le web, le lecteur est servi avec les ressources de l'application.
    webappUri = isWeb() ? Uri.parse('assets/assets/webapp/') : Uri.directory(filesDirectory.path, windows: Platform.isWindows);
  }

  void updateTheme(bool isDark) {
    theme = isDark ? 'cc-theme--dark' : 'cc-theme--light';
    backgroundColor = EveraryThemes.webBackground(isDark);
    themeChanges.value++;

    if(GlobalKeyService.mainPageKey.currentState == null) return;

    for (var keys in GlobalKeyService.mainPageKey.currentState!.webViewPageKeys) {
      for (var key in keys) {
        final state = key.currentState;

        if (state is DocumentPageState) {
          state.changeTheme(isDark);
        }
        else if (state is DailyTextPageState) {
          state.changeTheme(isDark);
        }
      }
    }
  }

  void updateFontSize(double size) {
    fontSize = size;
    Personalization.changes.value++; // le reste de l'application suit aussi

    _forEachDocumentPage((state) => state.changeFontSize(size));
  }

  // ─── Textes affichés dans le webview ───────────────────────────────────────
  // Les clés correspondent à celles utilisées par t('clé') dans DocumentView.js.
  Map<String, String> getWebViewStrings() {
    return {
      'note': i18n().label_note,
      'noteTitlePlaceholder': i18n().label_note_title,
      'noteContentPlaceholder': i18n().label_note,
      'addCategory': i18n().action_add_a_tag,
      'noContent': i18n().message_no_study_content,
      'noContentForVerse': i18n().message_verse_not_present,
      'noContentForVerses': i18n().message_verses_not_present,
      'downloadBibleHint': i18n().message_please_select_a_bible,
      'downloadBible': i18n().action_download_bible,
      'notes': i18n().label_notes,
      'personalize': i18n().action_customize,
      'extractedContent': i18n().label_icon_extracted_content,
      'footnotes': i18n().label_icon_footnotes,
      'marginalReferences': i18n().label_icon_marginal_references,
      'marginalParallel': i18n().label_marginal_parallel_account,
      'marginalQuotation': i18n().label_marginal_quotation,
      'marginalGeneral': i18n().label_marginal_general,
      'commentary': i18n().label_icon_commentary,
      'label_commentary': i18n().label_commentary,
      'label_medias': i18n().label_medias,
      'label_guide': i18n().label_guide,
      'label_footnotes': i18n().label_footnotes,
      'label_notes': i18n().label_notes,
      'label_versions': i18n().label_versions,
      'researchGuideHint': i18n().message_whatsnew_research_guide,
      'researchGuideDownload': i18n().action_download,
      'ne_ok': i18n().action_ok,
      'ne_cancel': i18n().action_cancel_uppercase,
      'ne_search': i18n().search_hint,
      'ne_noResults': i18n().no_results,
      'ne_linkText': 'Texte à afficher',
      'ne_copy': 'Copier',
      'ne_openInWindow': 'Ouvrir dans une fenêtre',
      'ne_writeVerse': 'Écrire le verset dans la note',
      'ne_bold': i18n().note_editor_bold,
      'ne_italic': i18n().note_editor_italic,
      'ne_underline': i18n().note_editor_underline,
      'ne_spell': i18n().note_editor_spell,
      'ne_color': i18n().note_editor_color,
      'ne_defaultColor': i18n().note_editor_default_color,
      'ne_left': i18n().note_editor_left,
      'ne_center': i18n().note_editor_center,
      'ne_right': i18n().note_editor_right,
      'ne_ul': i18n().note_editor_ul,
      'ne_ol': i18n().note_editor_ol,
      'ne_checklist': i18n().note_editor_checklist,
      'ne_quote': i18n().note_editor_quote,
      'ne_undo': i18n().note_editor_undo,
      'ne_redo': i18n().note_editor_redo,
      'ne_caps': i18n().note_editor_caps,
      'ne_clear': i18n().note_editor_clear,
      'ne_outdent': i18n().note_editor_outdent,
      'ne_indent': i18n().note_editor_indent,
      'ne_link': i18n().note_editor_link,
      'ne_linkUrl': i18n().note_editor_link_url,
      'ne_removeLink': i18n().note_editor_remove_link,
      'ne_unlink': i18n().note_editor_unlink,
      'ne_article': i18n().note_editor_article,
      'ne_publication': i18n().note_editor_publication,
      'ne_media': i18n().note_editor_media,
      'ne_image': i18n().note_editor_image,
      'ne_grid': i18n().note_editor_grid,
      'ne_columns': i18n().note_editor_columns,
      'ne_rows': i18n().note_editor_rows,
      'ne_insert': i18n().note_editor_insert,
      'ne_date': i18n().note_editor_date,
      'ne_today': i18n().note_editor_today,
      'ne_icon': i18n().note_editor_icon,
      'ne_iconName': i18n().note_editor_icon_name,
      'ne_iconNone': i18n().note_editor_icon_none,
    };
  }

  // true si au moins une Bible est disponible
  bool get hasBibles => PublicationRepository().getOrderBibles().isNotEmpty;

  /// À appeler quand la langue de l'app change : renvoie les textes à tous les webviews ouverts.
  void updateStrings() {
    final strings = getWebViewStrings();
    _forEachDocumentPage((state) => state.changeStrings(strings));
  }

  /// À appeler après le téléchargement ou la suppression d'une Bible.
  void updateHasBibles() {
    final value = hasBibles;
    _forEachDocumentPage((state) => state.changeHasBibles(value));
  }

  void _forEachDocumentPage(void Function(dynamic state) action) {
    final pageState = GlobalKeyService.mainPageKey.currentState;
    if (pageState == null) return;

    for (var keys in pageState.webViewPageKeys) {
      for (var key in keys) {
        final state = key.currentState;
        if (state is DocumentPageState || state is DailyTextPageState) {
          action(state);
        }
      }
    }
  }

  void updateStyleAndColorIndex(int styleIndex, int colorIndex) {
    this.styleIndex = styleIndex;
    this.colorIndex = colorIndex;

    for (var keys in GlobalKeyService.mainPageKey.currentState!.webViewPageKeys) {
      for (var key in keys) {
        final state = key.currentState;

        if (state is DocumentPageState) {
          state.changeStyleAndColorIndex(styleIndex, colorIndex);
        }
        else if (state is DailyTextPageState) {
          state.changeStyleAndColorIndex(styleIndex, colorIndex);
        }
      }
    }
  }

  void updateFullscreen(bool value) {
    isFullScreenMode = value;

    for (var keys in GlobalKeyService.mainPageKey.currentState!.webViewPageKeys) {
      for (var key in keys) {
        final state = key.currentState;

        if (state is DocumentPageState) {
          state.changeFullScreenMode(value);
        }
        else if (state is DailyTextPageState) {
          state.changeFullScreenMode(value);
        }
      }
    }
  }

  void updateHideHighlights(bool value) {
    hideHighlights = value;
    final main = GlobalKeyService.mainPageKey.currentState;
    if (main == null) return;

    for (var keys in main.webViewPageKeys) {
      for (var key in keys) {
        final state = key.currentState;

        if (state is DocumentPageState) {
          state.changeHideHighlights(value);
        }
        else if (state is DailyTextPageState) {
          state.changeHideHighlights(value);
        }
      }
    }
  }

  void updateReadingMode(bool value) {
    isReadingMode = value;

    for (var keys in GlobalKeyService.mainPageKey.currentState!.webViewPageKeys) {
      for (var key in keys) {
        final state = key.currentState;

        if (state is DocumentPageState) {
          state.changeReadingMode(value);
        }
        else if (state is DailyTextPageState) {
          state.changeReadingMode(value);
        }
      }
    }
  }

  void updatePreparingMode(bool value) {
    isBlockingHorizontallyMode = value;

    for (var keys in GlobalKeyService.mainPageKey.currentState!.webViewPageKeys) {
      for (var key in keys) {
        final state = key.currentState;

        if (state is DocumentPageState) {
          state.changePreparingMode(value);
        }
        else if (state is DailyTextPageState) {
          state.changePreparingMode(value);
        }
      }
    }
  }

  void updatePronunciationGuide(bool value, String type) {
    if(type == 'furigana') {
      isFuriganaActive = value;
    }
    else if(type == 'pinyin') {
      isPinyinActive = value;
    }
    else {
      isYaleActive = value;
    }

    for (var keys in GlobalKeyService.mainPageKey.currentState!.webViewPageKeys) {
      for (var key in keys) {
        final state = key.currentState;

        if (state is DocumentPageState) {
          state.changePronunciationGuideMode(value);
        }
        else if (state is DailyTextPageState) {
          state.changePronunciationGuideMode(value);
        }
      }
    }
  }

  void addBibleToBibleSet(Publication bible) {
    biblesSet.add(bible.getKey());
    AppSharedPreferences().addBibleSet(bible.getKey());
    updateHasBibles();
  }

  void removeBibleFromBibleSet(Publication bible) {
    biblesSet.remove(bible.getKey());
    AppSharedPreferences().removeBibleFromSet(bible.getKey());
    updateHasBibles();
  }

  void updateBiblesSet(List<Publication> newBiblesList) async {
    final newKeysList = newBiblesList.map((bible) => bible.getKey()).toList();
    biblesSet = newKeysList;
    await AppSharedPreferences().setBiblesSet(biblesSet);
  }

  Future<void> updateVersesInParallel(bool finalVersesInParallel) async {
    versesInParallel = finalVersesInParallel;
    await AppSharedPreferences().setVersesInParallel(finalVersesInParallel);
  }

  String getDocumentViewFilePath() {
    return p.join(webappUri.toString(), 'DocumentView.html');
  }

  String getContentViewFilePath() {
    return p.join(webappUri.toString(), 'ContentView.html');
  }

  String getPdfViewFilePath() {
    return p.join(webappUri.toString(), 'PdfView.html');
  }
}