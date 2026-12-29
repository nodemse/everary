import 'package:everary/features/admin/app_config_page.dart';
import 'package:everary/app/services/system/desktop_update_watcher.dart';
import 'package:everary/shared/widgets/map_style.dart';
import 'package:everary/shared/widgets/color_picker_host.dart';
import 'package:everary/app/services/system/background_checks.dart';
import 'package:everary/features/settings/settings_search.dart';
import 'package:everary/features/settings/settings_options.dart';
import 'package:everary/features/settings/personalization_page.dart';
import 'package:everary/features/predication/pages/agenda_notifications.dart';
import 'package:everary/features/study/prep_reminder.dart';
import 'package:everary/features/study/read_aloud.dart';
import 'dart:io';

import 'package:everary/features/backup/auto_backup_page.dart';
import 'package:everary/features/settings/pages/lock_page.dart';
import 'package:everary/core/ui/everary_theme.dart';
import 'package:everary/features/settings/pages/themes_page.dart';
import 'package:everary/features/publication_editor/jwpub_creator_page.dart';
import 'package:everary/app/startup/copy_assets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:intl/intl.dart';
import 'package:everary/shared/dialogs/app_time_picker.dart';
import 'package:everary/shared/widgets/app_dropdown_menu.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

import 'package:everary/app/services/config/app_settings_controller.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/config/terms_service.dart';
import 'package:everary/app/services/cloud/google_drive_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/services/system/notification_service.dart';
import 'package:everary/app/services/system/path_service.dart';
import 'package:everary/app/services/system/secondary_display_service.dart';
import 'package:everary/app/services/system/rear_display_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/app/startup/auto_update.dart';
import 'package:everary/core/constants/constants.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/storage/shared_preferences_keys.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/file_utils.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/import_export/userdata_import_export.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/features/settings/pages/debug_page.dart';
import 'package:everary/features/settings/pages/releases_page.dart';
import 'package:everary/features/settings/pages/licenses_page.dart';
import 'package:everary/features/widgets/pages/widgets_page.dart';
import 'package:everary/features/widgets/services/home_widget_service.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/settings_widget.dart';
import 'package:everary/shared/widgets/state_widgets.dart';
import 'package:everary/shared/widgets/app_switch.dart';

enum SettingsCategory {
  appearance(JwIcons.image),
  navigation(JwIcons.home),
  reading(JwIcons.document),
  media(JwIcons.play_circle),
  languages(JwIcons.language),
  notifications(JwIcons.bell),
  network(JwIcons.cloud_arrow_down),
  data(JwIcons.cloud),
  tools(JwIcons.lock),
  storage(JwIcons.trash),
  about(JwIcons.information_circle);

  const SettingsCategory(this.icon);
  final IconData icon;

  String get title => switch (this) {
        appearance => i18n().set_cat_appearance,
        navigation => i18n().set_cat_navigation,
        reading => i18n().set_cat_reading,
        media => i18n().set_cat_media,
        languages => i18n().set_cat_languages,
        notifications => i18n().set_cat_notifications,
        network => i18n().set_cat_network,
        data => i18n().set_cat_data,
        tools => i18n().set_cat_tools,
        storage => i18n().set_cat_storage,
        about => i18n().set_cat_about,
      };

  String get subtitle => switch (this) {
        appearance => i18n().set_cat_appearance_sub,
        navigation => i18n().set_cat_navigation_sub,
        reading => i18n().set_cat_reading_sub,
        media => i18n().set_cat_media_sub,
        languages => i18n().set_cat_languages_sub,
        notifications => i18n().set_cat_notifications_sub,
        network => i18n().set_cat_network_sub,
        data => i18n().set_cat_data_sub,
        tools => i18n().set_cat_tools_sub,
        storage => i18n().set_cat_storage_sub,
        about => i18n().set_cat_about_sub,
      };
}

class SettingsPage extends StatefulWidget {
  final String? scrollToSection; // Paramètre optionnel pour le scroll

  /// Rubrique affichée ; sans elle, la liste des rubriques.
  final SettingsCategory? category;
  /// Titre du réglage à montrer (venu de la recherche).
  final String? highlight;
  const SettingsPage({super.key, this.scrollToSection, this.category, this.highlight});

  @override
  _SettingsPageState createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage>
    with AutomaticKeepAliveClientMixin {
  final ScrollController _scrollController = ScrollController();

  // Clés pour identifier chaque paramètre
  final GlobalKey _cellularStreamSectionKey = GlobalKey();
  final GlobalKey _cellularDownloadSectionKey = GlobalKey();
  final GlobalKey _offlineModeSectionKey = GlobalKey();

  // Les liens vers un paramètre précis visent tous la rubrique réseau
  SettingsCategory? get _category => widget.category ?? (widget.scrollToSection != null ? SettingsCategory.network : null);

  // Identifiant du paramètre actuellement mis en surbrillance
  String? _highlightedSection;

  // Cache des données pour éviter les recalculs
  ThemeMode _theme = EverarySettings().themeMode;
  String _pageTransition = 'default';
  bool _transparentSystemBars = EverarySettings().areSystemBarsTransparent;
  Locale _selectedLocale = const Locale('en');
  String _selectedLocaleVernacular = 'English';
  Color? _selectedColor = Constants.defaultDarkPrimaryColor;
  Color? _bibleSelectedColor = Constants.defaultBibleColor;

  bool _showDisplaySecondaryScreen = false;
  List<ScreenInfo> _availableDisplays = [];
  String? _selectedDisplayId;

  // -- MENU --
  bool _showPublicationDescription =
      SharedPreferencesKeys.showPublicationDescription.defaultValue;
  bool _showDocumentDescription =
      SharedPreferencesKeys.showDocumentDescription.defaultValue;
  bool _autoOpenSingleDocument =
      SharedPreferencesKeys.autoOpenSingleDocument.defaultValue;

  String catalogDate = '';
  String libraryDate = '';
  int cacheSize = 0;

  bool _dailyTextNotification = false;
  DateTime _dailyTextNotificationTime = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
    8,
    0,
  );

  bool _bibleReadingNotification = false;
  DateTime _bibleReadingNotificationTime = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
    8,
    0,
  );

  bool _preachingReportNotification = false;
  DateTime _preachingReportNotificationTime = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
    8,
    0,
  );

  bool _downloadNotification = false;

  bool _playUsingCellularData = false;
  bool _downloadUsingCellularData = false;
  bool _offlineMode = false;

  int _playlistStartupAction = 0;
  int _playlistEndAction = 0;

  String _currentVersion = '2.0.0';

  // Cache des styles pour éviter les recréations
  bool _isInitialized = false;

  @override
  bool get wantKeepAlive => true; // Garde la page en vie pour éviter les reconstructions

  @override
  void initState() {
    super.initState();

    _loadSettings().then((_) {
      if (!mounted || widget.scrollToSection == null) return;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _scrollToSection(widget.scrollToSection!);
        }
      });
    });

    SecondaryDisplayService.selectedScreenId.addListener(
      _onSecondaryScreenChanged,
    );
    SecondaryDisplayService.controllerNotifier.addListener(
      _onSecondaryWindowChanged,
    );
    SecondaryDisplayService.loadYearTextMode();
  }

  /// Fenêtre secondaire fermée (croix, Alt+F4...) : l'interrupteur repasse à
  /// « désactivé », ce qui permet de le réactiver.
  void _onSecondaryWindowChanged() {
    if (!mounted ||
        SecondaryDisplayService.isOpen ||
        !_showDisplaySecondaryScreen) {
      return;
    }
    setState(() => _showDisplaySecondaryScreen = false);
  }

  void _onSecondaryScreenChanged() {
    final id = SecondaryDisplayService.selectedScreenId.value;
    if (!mounted || id == null || id == _selectedDisplayId) return;
    setState(() => _selectedDisplayId = id);
  }

  @override
  void dispose() {
    SecondaryDisplayService.selectedScreenId.removeListener(
      _onSecondaryScreenChanged,
    );
    SecondaryDisplayService.controllerNotifier.removeListener(
      _onSecondaryWindowChanged,
    );
    _scrollController.dispose();
    super.dispose();
  }

  /// Les options « Même langue que la rubrique Réunions » et « Inactif » sont
  /// gérées par le dialogue lui-même (type yeartext).
  Future<void> _chooseYearTextLanguage(YearTextMode mode) async {
    final String currentSymbol = EverarySettings().yearTextLanguage.value.symbol;

    final language = await showLanguageDialog(
      context,
      type: 'yeartext',
      firstSelectedLanguage: currentSymbol,
    );
    if (language == null || language['isSpecial'] == true) return;
    if (mode == YearTextMode.language && language['Symbol'] == currentSymbol) {
      return;
    }

    await AppSharedPreferences().setYearTextLanguage(language);
    SecondaryDisplayService.changeYearTextLanguage(
      EverarySettings().yearTextLanguage.value.symbol,
    );
    await SecondaryDisplayService.setYearTextMode(YearTextMode.language);
  }

  Future<void> _scrollToSection(String section) async {
    // Valeurs possibles : 'stream_cellular', 'download_cellular', 'offline_mode'
    final Map<String, GlobalKey> sectionKeys = {
      'stream_cellular': _cellularStreamSectionKey,
      'download_cellular': _cellularDownloadSectionKey,
      'offline_mode': _offlineModeSectionKey,
    };

    final key = sectionKeys[section];
    if (key == null) return;

    // Attendre que Flutter termine le rendu.
    await WidgetsBinding.instance.endOfFrame;

    if (!mounted || !_scrollController.hasClients) return;

    final targetContext = key.currentContext;
    if (targetContext == null) return;

    await Scrollable.ensureVisible(
      targetContext,
      alignment: 0.5, // 0.0 = haut, 0.5 = centre, 1.0 = bas
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );

    if (!mounted) return;

    setState(() => _highlightedSection = section);

    await Future.delayed(const Duration(seconds: 2));

    if (mounted && _highlightedSection == section) {
      setState(() => _highlightedSection = null);
    }
  }

  // Enveloppe un paramètre pour pouvoir le cibler (scroll) et le surligner
  Widget _highlightable({
    required String id,
    required GlobalKey sectionKey,
    required Widget child,
  }) {
    return AnimatedContainer(
      key: sectionKey,
      duration: const Duration(milliseconds: 600),
      curve: Curves.linear,
      decoration: BoxDecoration(
        color: _highlightedSection == id
            ? Theme.of(context).primaryColor.withValues(alpha: 0.2)
            : Colors.transparent,
      ),
      child: child,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Initialise les styles une seule fois
    if (!_isInitialized) {
      _isInitialized = true;
    }
  }

  Future<void> _loadSettings() async {
    final sharedPreferences = AppSharedPreferences();

    final theme = sharedPreferences.getTheme();
    final showDisplaySecondaryScreen = sharedPreferences
        .getShowDisplaySecondaryScreen();
    final displays = isDesktop()
        ? await SecondaryDisplayService.getScreens()
        : <ScreenInfo>[];
    final secondaryDisplayId = sharedPreferences.getSecondaryDisplayId();

    final pageTransition = sharedPreferences.getPageTransition();
    final transparentSystemBars = sharedPreferences.getTransparentSystemBars();
    final selectedLanguage = sharedPreferences.getLocale();
    final primaryColor = sharedPreferences.getPrimaryColor(_theme);
    final bibleColor = sharedPreferences.getBibleColor();

    final dailyTextNotification = sharedPreferences.getDailyTextNotification();
    final dailyTextNotificationTime = sharedPreferences
        .getDailyTextNotificationTime();
    final bibleReadingNotification = sharedPreferences
        .getBibleReadingNotification();
    final bibleReadingNotificationTime = sharedPreferences
        .getBibleReadingNotificationTime();

    final showPublicationDescription = sharedPreferences
        .getShowPublicationDescription();
    final showDocumentDescription = sharedPreferences
        .getShowDocumentDescription();
    final autoOpenSingleDocument = sharedPreferences
        .getAutoOpenSingleDocument();

    final preachingReportNotification = sharedPreferences
        .getPreachingReportNotification();
    final preachingReportNotificationTime = sharedPreferences
        .getPreachingReportNotificationTime();

    final downloadNotification = sharedPreferences.getDownloadNotification();

    final playUsingCellularData = sharedPreferences
        .getStreamUsingCellularData();
    final downloadUsingCellularData = sharedPreferences
        .getDownloadUsingCellularData();
    final offlineMode = sharedPreferences.getOfflineMode();

    final playlistStartupAction = sharedPreferences.getPlaylistStartupAction();
    final playlistEndAction = sharedPreferences.getPlaylistEndAction();

    final info = await PackageInfo.fromPlatform();
    final currentVersion = info.version;

    final themeMode = theme == 'dark'
        ? ThemeMode.dark
        : theme == 'light'
        ? ThemeMode.light
        : ThemeMode.system;

    // Charge les autres données en parallèle
    final otherFutures = Future.wait([
      _getVernacularName(),
      _getCatalogDate(),
      _getLibraryDate(),
      _loadCacheSize(),
    ]);

    if (mounted) {
      setState(() {
        _theme = themeMode;
        _showDisplaySecondaryScreen = showDisplaySecondaryScreen;
        _availableDisplays = displays;
        _selectedDisplayId = secondaryDisplayId;

        _pageTransition = pageTransition;
        _transparentSystemBars = transparentSystemBars;
        _selectedLocale = Locale(selectedLanguage);
        _selectedColor = primaryColor;
        _bibleSelectedColor = bibleColor;

        _dailyTextNotification = dailyTextNotification;
        _dailyTextNotificationTime = dailyTextNotificationTime;
        _bibleReadingNotification = bibleReadingNotification;
        _bibleReadingNotificationTime = bibleReadingNotificationTime;

        _showPublicationDescription = showPublicationDescription;
        _showDocumentDescription = showDocumentDescription;
        _autoOpenSingleDocument = autoOpenSingleDocument;

        _preachingReportNotification = preachingReportNotification;
        _preachingReportNotificationTime = preachingReportNotificationTime;

        _downloadNotification = downloadNotification;

        _playUsingCellularData = playUsingCellularData;
        _downloadUsingCellularData = downloadUsingCellularData;
        _offlineMode = offlineMode;

        _playlistStartupAction = playlistStartupAction;
        _playlistEndAction = playlistEndAction;

        _currentVersion = currentVersion;
      });
    }

    // Attend les autres données et met à jour
    await otherFutures;
  }

  Future<void> _loadCacheSize() async {
    try {
      final appTempDir = PathService().tempDirectory;
      final appCacheDir = PathService().cacheDirectory;
      final appTempSizeInBytes = await getDirectorySize(appTempDir);
      final appCacheSizeInBytes = await getDirectorySize(appCacheDir);
      if (mounted) {
        setState(() {
          cacheSize = appCacheSizeInBytes + appTempSizeInBytes;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          cacheSize = 0;
        });
      }
    }
  }

  Future<void> _getVernacularName() async {
    final vernacularName =
        MepsLanguages.fromSymbol(i18n().meps_language)?.vernacularName;
    if (mounted && vernacularName != null) {
      setState(() {
        _selectedLocaleVernacular = vernacularName;
      });
    }
  }

  Future<void> _getCatalogDate() async {
    String catalogDateStr = await CatalogDatabase().getCatalogDate();
    if (catalogDateStr.isNotEmpty) {
      final parsedDate = DateTime.parse(catalogDateStr);
      if (mounted) {
        setState(() {
          catalogDate = _formatDate(parsedDate);
        });
      }
    }
  }

  Future<void> _getLibraryDate() async {
    try {
      // 1. Récupérer le symbole de la langue actuelle
      final String langSymbol = EverarySettings().libraryLanguage.value.symbol;

      // 2. Interroger la table Language via SqlDatabase.db
      // On utilise query() pour plus de simplicité ici
      final List<Map<String, dynamic>> results = await MediatorDatabase()
          .database
          .query(
            MediatorDatabase.tableLanguage,
            columns: ['LastModified'],
            where: 'Symbol = ?',
            whereArgs: [langSymbol],
            limit: 1,
          );

      // 3. Extraction de la date
      final String? dateStr = results.isNotEmpty
          ? results.first['LastModified'] as String?
          : null;

      if (dateStr != null && dateStr.isNotEmpty) {
        // Le format stocké dans LastModified (venant de l'API) est généralement le format HTTP
        final DateTime parsedDate = HttpDate.parse(dateStr);

        if (mounted) {
          setState(() {
            libraryDate = _formatDate(parsedDate);
          });
        }
      }
    } catch (e) {
      // Gestion d'erreur silencieuse comme dans l'original
      AppLogger.logger.e(
        'Erreur lors de la récupération de la date de la bibliothèque',
        error: e,
      );
    }
  }

  String _formatDate(DateTime dateTime) {
    final localDate = dateTime.toLocal();
    return DateFormat(
      'EEEE d MMMM yyyy HH:mm:ss',
      getSafeLocale(),
    ).format(localDate);
  }

  Future<void> _updateTheme(ThemeMode theme) async {
    if (_theme != theme) {
      setState(() {
        _theme = theme;
        _selectedColor = AppSharedPreferences().getPrimaryColor(theme);
      });
      Provider.of<AppSettingsController>(
        context,
        listen: false,
      ).toggleTheme(theme, MediaQuery.of(context).platformBrightness);
    }
  }

  Future<void> _updatePageTransition(String pageTransition) async {
    if (_pageTransition != pageTransition) {
      setState(() {
        _pageTransition = pageTransition;
      });

      EverarySettings().pageTransition = pageTransition;
      AppSharedPreferences().setPageTransition(pageTransition);
    }
  }

  Future<void> _updatePrimaryColor(Color color, ThemeMode targetTheme) async {
    setState(() {
      _selectedColor = color;
    });
    // Appelle la méthode globale avec le mode cible
    GlobalKeyService.everaryAppKey.currentState?.togglePrimaryColor(
      color,
      targetTheme,
    );
  }

  Color get _defaultPrimary =>
      Theme.of(context).brightness == Brightness.dark ? Constants.defaultDarkPrimaryColor : Constants.defaultLightPrimaryColor;

  Future<void> _updateBibleColor(Color color) async {
    if (_bibleSelectedColor != color) {
      setState(() {
        _bibleSelectedColor = color;
      });
      GlobalKeyService.everaryAppKey.currentState?.toggleBibleColor(color);
    }
  }

  Future<void> _updateLocale(Locale? locale, String vernacular) async {
    if (_selectedLocale != locale && locale != null) {
      setState(() {
        _selectedLocale = locale;
        _selectedLocaleVernacular = vernacular;
      });
      Provider.of<AppSettingsController>(
        context,
        listen: false,
      ).changeLocale(locale);
    }
  }

  String getThemeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.system:
        return i18n().settings_appearance_system;
      case ThemeMode.light:
        return i18n().settings_appearance_light;
      case ThemeMode.dark:
        return i18n().settings_appearance_dark;
    }
  }

  void showThemeSelectionDialog() {
    showAppDialog(
      context: context,
      titleText: i18n().settings_appearance,
      content: RadioGroup<ThemeMode>(
        groupValue: _theme,
        onChanged: (ThemeMode? value) {
          if (value != null) {
            _updateTheme(value);
            Navigator.of(context, rootNavigator: true).pop();
          }
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: ThemeMode.values.map((mode) {
            return Material(
              color: Colors.transparent,
              child: RadioListTile<ThemeMode>(
                title: Text(getThemeLabel(mode)),
                value: mode,
              ),
            );
          }).toList(),
        ),
      ),
      buttons: [AppDialogButton(label: i18n().action_cancel.toUpperCase())],
    );
  }

  String getPageTransitionLabel(String mode) {
    switch (mode) {
      case 'default':
        return i18n().settings_appearance_system;
      case 'right':
        return i18n().settings_page_transition_right;
      case 'bottom':
        return i18n().settings_page_transition_bottom;
      default:
        return i18n().settings_appearance_system;
    }
  }

  void showPageTransitionSelectionDialog() {
    showAppDialog(
      context: context,
      titleText: i18n().settings_page_transition,
      buttonAxisAlignment: MainAxisAlignment.end,
      content: RadioGroup<String>(
        groupValue: _pageTransition,
        onChanged: (String? value) {
          if (value != null) {
            _updatePageTransition(value);
            Navigator.of(context, rootNavigator: true).pop();
          }
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: ['default', 'right', 'bottom'].map((mode) {
            return Material(
              color: Colors.transparent,
              child: RadioListTile<String>(
                title: Text(getPageTransitionLabel(mode)),
                value: mode,
              ),
            );
          }).toList(),
        ),
      ),
      buttons: [AppDialogButton(label: i18n().action_cancel.toUpperCase())],
    );
  }

  void showPlaylistStartActionSelectionDialog() {
    showAppDialog(
      context: context,
      titleText: i18n().settings_start_action,
      buttonAxisAlignment: MainAxisAlignment.end,
      content: RadioGroup<int>(
        groupValue: _playlistStartupAction,
        onChanged: (int? value) {
          if (value != null) {
            setState(() {
              _playlistStartupAction = value;
            });
            AppSharedPreferences().setPlaylistStartupAction(value);
            EverarySettings().playlistStartupAction = value;
            Navigator.of(context, rootNavigator: true).pop();
          }
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [0, 1].map((mode) {
            return Material(
              color: Colors.transparent,
              child: RadioListTile<int>(
                title: Text(
                  mode == 0 ? i18n().action_play : i18n().action_pause,
                ),
                value: mode,
              ),
            );
          }).toList(),
        ),
      ),
      buttons: [AppDialogButton(label: i18n().action_cancel.toUpperCase())],
    );
  }

  void showPlaylistEndActionSelectionDialog() {
    showAppDialog(
      context: context,
      titleText: i18n().settings_default_end_action,
      buttonAxisAlignment: MainAxisAlignment.end,
      content: RadioGroup<int>(
        groupValue: _playlistEndAction,
        onChanged: (int? value) {
          if (value != null) {
            setState(() {
              _playlistEndAction = value;
            });
            AppSharedPreferences().setPlaylistEndAction(value);
            EverarySettings().playlistEndAction = value;
            Navigator.of(context, rootNavigator: true).pop();
          }
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [0, 1, 2, 3].map((mode) {
            return Material(
              color: Colors.transparent,
              child: RadioListTile<int>(
                title: Text(switch (mode) {
                  0 => i18n().action_continue,
                  1 => i18n().action_playlist_end_stop,
                  2 => i18n().action_playlist_end_freeze,
                  3 => i18n().label_repeat,
                  _ => i18n().action_continue,
                }),
                value: mode,
              ),
            );
          }).toList(),
        ),
      ),
      buttons: [AppDialogButton(label: i18n().action_cancel.toUpperCase())],
    );
  }

  void showColorSelectionDialog(bool isPrimaryColor) {
    Color tempColor = isPrimaryColor ? _selectedColor! : _bibleSelectedColor!;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showAppDialog(
      context: context,
      titleText: isPrimaryColor
          ? i18n().settings_main_color
          : i18n().settings_main_books_color,
      content: StatefulBuilder(
        builder: (context, setDialogState) {
          final screenWidth = MediaQuery.of(context).size.width;
          final pickerWidth = (screenWidth * 0.8).clamp(200.0, 300.0);

          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ColorPickerHost(child: ColorPicker(
                  pickerColor: tempColor,
                  labelTypes: const [],
                  onColorChanged: (Color color) {
                    tempColor = color;
                  },
                  enableAlpha: false,
                  // 💡 FORCE LA DISPOSITION VERTICALE (Palette en haut, sliders en bas)
                  portraitOnly: true,
                  // Facultatif : tu peux aussi ajuster la largeur max si besoin ici
                  colorPickerWidth: pickerWidth,
                )),
              ],
            ),
          );
        },
      ),
      leftButtons: [
        AppDialogButton(
          label: i18n().action_default_uppercase,
          closeDialog: false, // Mettre à true si vous souhaitez fermer le dialogue lors du clic sur Par défaut
          onPressed: (context) {
            tempColor = switch (isPrimaryColor) {
              true =>
                isDark
                    ? Constants.defaultDarkPrimaryColor
                    : Constants.defaultLightPrimaryColor,
              false => Constants.defaultBibleColor,
            };

            if (isPrimaryColor) {
              _updatePrimaryColor(
                tempColor,
                isDark ? ThemeMode.dark : ThemeMode.light,
              );
            } else {
              _updateBibleColor(tempColor);
            }
          },
        ),
      ],
      buttons: [
        AppDialogButton(
          label: i18n().action_cancel_uppercase,
          closeDialog: true,
          result: null,
        ),
        AppDialogButton(
          label: i18n().action_ok,
          closeDialog: true,
          onPressed: (context) {
            if (isPrimaryColor) {
              _updatePrimaryColor(
                tempColor,
                isDark ? ThemeMode.dark : ThemeMode.light,
              );
            } else {
              _updateBibleColor(tempColor);
            }
          },
        ),
      ],
      buttonAxisAlignment: MainAxisAlignment.spaceBetween,
    );
  }

  Future<void> showLanguageSelectionDialog() async {
    Map<String, dynamic>? languageData = await showLanguagesAppDialog(context);
    if (languageData != null) {
      _updateLocale(languageData['Locale'], languageData['VernacularName']);
    }
  }

  Future<void> _showTimeSelector(
    BuildContext context,
    DateTime initialTime,
    Function(DateTime) onTimeSelected,
  ) async {
    final TimeOfDay? newTime = await showAppTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initialTime),
    );

    if (newTime != null) {
      final DateTime updatedDateTime = DateTime(
        initialTime.year,
        initialTime.month,
        initialTime.day,
        newTime.hour,
        newTime.minute,
      );
      onTimeSelected(updatedDateTime);
    }
  }

  /// Change de compte Google Drive (déconnexion puis choix du compte).
  Future<void> _switchGoogleAccount() async {
    if (!await hasInternetConnection(context: context)) return;

    try {
      await GoogleDriveService.switchAccount();
      showBottomMessage('Compte Google changé');
    } on GoogleDriveException catch (e) {
      showBottomMessage(e.message);
    } catch (e) {
      AppLogger.logger.e('Erreur changement de compte Google', error: e);
      if (!mounted) return;
      await showErrorDialog(context, 'Erreur', 'Impossible de changer de compte Google.');
    }
  }

  /// Vide le cache et le dossier temporaire en affichant un loader.
  /// Le dialog est fermé via le Navigator capturé au départ (et non via le
  /// context d'un Builder qui peut ne pas encore exister si la suppression
  /// est très rapide -> loader infini).
  Future<void> _clearCache() async {
    final navigator = Navigator.of(context, rootNavigator: true);
    final loaderColor = Theme.of(context).primaryColor;
    bool dialogOpen = false;

    void closeDialog() {
      if (!dialogOpen) return; // évite un double pop (qui fermerait la page)
      dialogOpen = false;
      navigator.pop();
    }

    try {
      final appCacheDir = PathService().cacheDirectory;
      final appTempDir = PathService().tempDirectory;

      final appCacheSizeInBytes = await getDirectorySize(appCacheDir);
      final appTempSizeInBytes = await getDirectorySize(appTempDir);

      if (appCacheSizeInBytes != 0 || appTempSizeInBytes != 0) {
        if (!mounted) return;

        showAppDialog(
          context: context,
          adaptHeightToContent: true,
          useHorizontalPadding: true,
          titleText: i18n().message_clear_cache,
          content: getLoadingWidget(size: kDialogContentHeight, loaderColor),
        );
        dialogOpen = true;

        // Laisse le dialog s'afficher avant de lancer la suppression
        await WidgetsBinding.instance.endOfFrame;

        if (await appCacheDir.exists()) {
          await appCacheDir.delete(recursive: true);
        }
        if (await appTempDir.exists()) {
          await appTempDir.delete(recursive: true);
        }
      }

      closeDialog();
      await _loadCacheSize();
    } catch (e) {
      closeDialog();
      if (!mounted) return;
      await showErrorDialog(
        context,
        'Erreur',
        'Erreur lors de la suppression du cache.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // <-- Remis correctement
    final double contentpadding = AppDimensions.getContentPadding();

    return AppPage(
      appBar: MainAppBar(
        title: _category?.title ?? i18n().navigation_settings,
        actions: [
          if (_category == null)
            IconTextButton(
              text: i18n().set_search,
              icon: const Icon(JwIcons.magnifying_glass),
              onPressed: (_) => showPage(const SettingsSearchPage()),
            ),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: kMaxMenuItemWidth),
          child: RepaintBoundary(
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: EdgeInsets.all(contentpadding),
              physics: const ClampingScrollPhysics(),
              child: SettingsHighlight(
                title: widget.highlight,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _buildItems(_category),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _setMapPreference(Future<void> change) async {
    await change;
    if (mounted) setState(() {});
  }

  List<Widget> _colorsItems() => [
      SettingsSectionHeader(i18n().settings_appearance_display_upper),
      SettingsTile(
        title: i18n().settings_appearance,
        onReset: _theme == ThemeMode.system ? null : () => _updateTheme(ThemeMode.system),
        subtitle: _theme == ThemeMode.system
            ? i18n().settings_appearance_system
            : _theme == ThemeMode.light
            ? i18n().settings_appearance_light
            : i18n().settings_appearance_dark,
        onTap: showThemeSelectionDialog,
      ),
      SettingsTile(
        title: i18n().settings_page_transition,
        onReset: _pageTransition == 'default' ? null : () => _updatePageTransition('default'),
        subtitle: _pageTransition == 'default'
            ? i18n().settings_appearance_system
            : _pageTransition == 'right'
            ? i18n().settings_page_transition_right
            : i18n().settings_page_transition_bottom,
        onTap: showPageTransitionSelectionDialog,
      ),
      SettingsTile(
        title: i18n().map_style_title,
        onReset: MapPreferences.instance.style == MapStyle.standard ? null : () => _setMapPreference(MapPreferences.instance.setStyle(MapStyle.standard)),
        subtitle: MapPreferences.instance.style.label,
        onTap: () => _setMapPreference(showMapStyleDialog(context)),
      ),
      SettingsTile(
        title: i18n().map_dark_title,
        onReset: MapPreferences.instance.darkMode == MapDarkMode.auto ? null : () => _setMapPreference(MapPreferences.instance.setDarkMode(MapDarkMode.auto)),
        subtitle: MapPreferences.instance.darkMode.label,
        onTap: () => _setMapPreference(showMapDarkDialog(context)),
      ),
      if (EverarySettings().isAdmin)
        SettingsTile(
          title: i18n().settings_transparent_system_bars,
          subtitle: i18n().settings_transparent_system_bars_subtitle,
          trailing: AppSwitch(
            value: _transparentSystemBars,
            onChanged: (bool value) async {
              await EverarySettings().setSystemBarsTransparent(value);

              if (value) {
                await SystemChrome.setEnabledSystemUIMode(
                  SystemUiMode.immersiveSticky,
                );
              } else {
                await SystemChrome.setEnabledSystemUIMode(
                  SystemUiMode.edgeToEdge,
                );
              }

              if (mounted) {
                setState(() {
                  _transparentSystemBars = value;
                });
              }
            },
          ),
        ),
      // La couleur principale n'est réglable ici que si le thème ne l'impose pas
      ValueListenableBuilder<int>(
        valueListenable: EveraryThemes.changes,
        builder: (context, _, _) => EveraryThemes.current.newDesign || EveraryThemes.current.light.accent != null
            ? const SizedBox.shrink()
            : SettingsColorTile(
                title: i18n().settings_main_color,
                color: _selectedColor!,
                onTap: () => showColorSelectionDialog(true),
                onReset: _selectedColor!.toARGB32() == _defaultPrimary.toARGB32() ? null : () => _updatePrimaryColor(_defaultPrimary, _theme),
              ),
      ),
      // Un thème coloré teinte aussi les livres de la Bible : le choix ne sert que sans thème
      ValueListenableBuilder<int>(
        valueListenable: EveraryThemes.changes,
        builder: (context, _, _) => EveraryThemes.current.light.accent != null
            ? const SizedBox.shrink()
            : SettingsColorTile(
        title: i18n().settings_main_books_color,
        color: _bibleSelectedColor!,
        onTap: () => showColorSelectionDialog(false),
        onReset: _bibleSelectedColor!.toARGB32() == Constants.defaultBibleColor.toARGB32() ? null : () => _updateBibleColor(Constants.defaultBibleColor),
      ),
      ),
      ];

  List<Widget> _themeItems() => [
      SettingsTile(
        title: i18n().perso_title,
        subtitle: i18n().perso_subtitle,
        onTap: () => showPage(const PersonalizationPage()),
      ),
      SettingsTile(
        title: i18n().theme_label,
        subtitle: i18n().theme_subtitle,
        onTap: () => showThemeDialog(context),
        trailing: ValueListenableBuilder<int>(
          valueListenable: EveraryThemes.changes,
          builder: (context, _, _) => Text(EveraryThemes.current.label, style: TextStyle(color: Theme.of(context).primaryColor)),
        ),
      ),
      ];

  List<Widget> _lockItems() => [
      SettingsTile(
        title: i18n().lock_title,
        subtitle: i18n().lock_subtitle,
        onTap: () => showPage(const LockPage()),
      ),
      ];

  List<Widget> _backupItems() => [
      SettingsTile(
        title: i18n().bk_title,
        subtitle: i18n().bk_subtitle,
        onTap: () => showPage(const AutoBackupPage()),
      ),
      ];

  List<Widget> _widgetsItems() => [
      // Widgets de l'écran d'accueil (mobile uniquement) : rangés avec l'apparence
      if (HomeWidgetService().isSupported)
        SettingsTile(
          title: i18n().widget_add_to_home,
          subtitle: i18n().widget_settings_subtitle,
          onTap: () => showPage(const WidgetsPage()),
        ),

      // Éditeur de publications .jwpub (écriture visuelle + génération du fichier) : réservé aux administrateurs
      if (EverarySettings().isAdmin)
      SettingsTile(
        title: 'Créer une publication',
        subtitle: 'Écrire une publication avec le JWPub Creator et générer un fichier .jwpub',
        onTap: () => showPage(const JwpubCreatorPage()),
      ),
      ];

  List<Widget> _videoItems() => [
      if (isDesktop() || _availableDisplays.isNotEmpty) ...[
        SettingsSectionHeader(i18n().settings_video_display_uppercase),
        SettingsTile(
          title: i18n().settings_play_video_second_display,
          trailing: AppSwitch(
            value: _showDisplaySecondaryScreen,
            onChanged: (bool value) {
              setState(() {
                _showDisplaySecondaryScreen = value;
              });
              AppSharedPreferences().setShowDisplaySecondaryScreen(value);
              EverarySettings().showDisplaySecondaryScreen = value;

              if (value) {
                SecondaryDisplayService.openSecondaryDisplay(
                  EverarySettings().yearTextLanguage.value.symbol,
                  screenId: _selectedDisplayId,
                );
              } else {
                SecondaryDisplayService.closeSecondaryDisplay();
              }
            },
          ),
        ),
        if (_showDisplaySecondaryScreen)
          ValueListenableBuilder<YearTextMode>(
            valueListenable: SecondaryDisplayService.yearTextModeNotifier,
            builder: (context, mode, _) {
              return ValueListenableBuilder(
                valueListenable: EverarySettings().yearTextLanguage,
                builder: (context, value, child) {
                  return SettingsTile(
                    title: i18n().label_yeartext_language,
                    subtitle: switch (mode) {
                      YearTextMode.language => value.vernacularName,
                      YearTextMode.meetings =>
                        i18n().label_yeartext_meetings_tab,
                      YearTextMode.none => i18n().label_off,
                    },
                    onTap: () => _chooseYearTextLanguage(mode),
                  );
                },
              );
            },
          ),
        if (_showDisplaySecondaryScreen)
          ValueListenableBuilder<bool>(
            valueListenable: SecondaryDisplayService.autoVerseNotifier,
            builder: (context, auto, _) => SettingsTile(
              title: i18n().settings_auto_verse_display,
              trailing: AppSwitch(value: auto, onChanged: SecondaryDisplayService.setAutoVerse),
            ),
          ),
        // Affichage du choix de l'écran uniquement si l'option est activée et qu'il y a des écrans disponibles
        if (_showDisplaySecondaryScreen && _availableDisplays.isNotEmpty)
          SettingsTile(
            title: i18n().settings_choose_display,
            trailing: AppDropdownMenu<int>(
              key: ValueKey('secondary-screen-$_selectedDisplayId'),
              enableSearch: false,
              selectOnly: true,
              initialSelection: (() {
                if (_selectedDisplayId != null) {
                  final index = _availableDisplays.indexWhere(
                    (d) => d.id.toString() == _selectedDisplayId.toString(),
                  );
                  return index != -1 ? index : 0;
                }
                return 0;
              })(),
              dropdownMenuEntries: _availableDisplays.asMap().entries.map((
                entry,
              ) {
                int index = entry.key;
                ScreenInfo display = entry.value;

                final isSelected =
                    display.id.toString() == _selectedDisplayId.toString();

                return DropdownMenuEntry<int>(
                  value: index,
                  label:
                      "${display.name ?? i18n().settings_display_default_name} (${display.width.toInt()}x${display.height.toInt()}) ${isSelected ? '(${i18n().settings_display_selected})' : ''}",
                  style: MenuItemButton.styleFrom(
                    textStyle: const TextStyle(fontFamily: 'NotoSans', fontSize: 14),
                  ),
                );
              }).toList(),
              onSelected: (int? newIndex) async {
                if (newIndex != null &&
                    newIndex >= 0 &&
                    newIndex < _availableDisplays.length) {
                  // Conversion explicite en chaîne de caractères pour éviter les incohérences de types (int/string d'id d'écrans)
                  final String trueDisplayId = _availableDisplays[newIndex].id
                      .toString();

                  setState(() {
                    _selectedDisplayId = trueDisplayId;
                  });

                  AppSharedPreferences().setSecondaryDisplayId(trueDisplayId);

                  if (SecondaryDisplayService.isOpen) {
                    final ScreenInfo targetDisplay =
                        _availableDisplays[newIndex];
                    await SecondaryDisplayService.moveToDisplay(targetDisplay);
                  }
                }
              },
            ),
          ),
      ],

      // Écran arrière mobile (Xiaomi 18 Pro, etc.) - masqué si non détecté
      if (isMobile()) ...[
        ListenableBuilder(
          listenable: RearDisplayService.instance,
          builder: (context, _) {
            final rearDisplay = RearDisplayService.instance;
            // Ne rien afficher si pas d'écran arrière détecté
            if (!rearDisplay.isAvailable) return const SizedBox.shrink();

            final displayName = rearDisplay.rearDisplay?.name ?? 'Écran arrière';

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SettingsSectionHeader('ÉCRAN ARRIÈRE'),
                SettingsTile(
                  title: displayName,
                  subtitle: 'Connecté',
                  trailing: const Icon(JwIcons.check_circle, color: Colors.green, size: 24),
                ),
                /*
                SettingsTile(
                  title: i18n().rear_display_test_title,
                  subtitle: i18n().rear_display_test_subtitle,
                  trailing: const Icon(JwIcons.screen_square_top),
                  onTap: () async {
                    await RearDisplayService.instance.showClock();
                    showBottomMessage(i18n().rear_display_clock_shown);
                  },
                ),
                */
                const Divider(),
              ],
            );
          },
        ),
      ],
      ];

  List<Widget> _menuItems() => [
      SettingsTile(
        title: i18n().settings_show_publication_description,
        subtitle: i18n().settings_show_publication_description_subtitle,
        trailing: AppSwitch(
          value: _showPublicationDescription,
          onChanged: (bool value) {
            setState(() {
              _showPublicationDescription = value;
            });
            AppSharedPreferences().setShowPublicationDescription(value);
            EverarySettings().showPublicationDescription = value;
          },
        ),
      ),
      SettingsTile(
        title: i18n().settings_show_document_description,
        subtitle: i18n().settings_show_document_description_subtitle,
        trailing: AppSwitch(
          value: _showDocumentDescription,
          onChanged: (bool value) {
            setState(() {
              _showDocumentDescription = value;
            });
            AppSharedPreferences().setShowDocumentDescription(value);
            EverarySettings().showDocumentDescription = value;
          },
        ),
      ),
      SettingsTile(
        title: i18n().settings_menu_auto_open_single_document,
        subtitle: i18n().settings_menu_auto_open_single_document_subtitle,
        trailing: AppSwitch(
          value: _autoOpenSingleDocument,
          onChanged: (bool value) {
            setState(() {
              _autoOpenSingleDocument = value;
            });
            AppSharedPreferences().setAutoOpenSingleDocument(value);
            EverarySettings().autoOpenSingleDocument = value;
          },
        ),
      ),

      if (ReadAloud.supported)
        SettingsTile(
          title: i18n().tts_voice,
          subtitle: i18n().tts_voice_subtitle,
          onTap: () => showPage(VoicePage(language: EverarySettings().libraryLanguage.value.primaryIetfCode ?? '')),
        ),
      ];

  List<Widget> _langItems() => [
      SettingsTile(
        title: i18n().settings_language_app,
        subtitle: _selectedLocaleVernacular,
        onTap: showLanguageSelectionDialog,
      ),
      ValueListenableBuilder(
        valueListenable: EverarySettings().libraryLanguage,
        builder: (context, value, child) {
          return SettingsTile(
            title: i18n().settings_language_library,
            subtitle: value.vernacularName,
            onTap: () {
              showLanguageDialog(context).then((language) async {
                if (language != null &&
                    language['Symbol'] !=
                        EverarySettings().libraryLanguage.value.symbol) {
                  await AppSharedPreferences().setLibraryLanguage(language);
                  AppDataService().changeLibraryLanguageAndRefresh();
                }
              });
            },
          );
        },
      ),
      ];

  List<Widget> _cloudItems() => [
      SettingsSectionHeader(i18n().settings_cloud_userdata_upper),
      SettingsTile(
        title: i18n().settings_cloud_userdata_import,
        trailing: const Icon(JwIcons.cloud_arrow_down),
        onTap: () => handleReceivedOnCloud(context),
      ),
      SettingsTile(
        title: i18n().settings_cloud_userdata_export,
        trailing: const Icon(JwIcons.cloud_arrow_up),
        onTap: () => handleSyncOnCloud(context),
      ),
      SettingsTile(
        title: 'Changer de compte Google',
        trailing: const Icon(JwIcons.cloud_gear),
        onTap: _switchGoogleAccount,
      ),
      /*
      SettingsTile(
        title: i18n().settings_cloud_send_delta,
        trailing: const Icon(JwIcons.cloud_arrow_up),
        onTap: () => handleSendDelta(context),
      ),
      SettingsTile(
        title: i18n().settings_cloud_receive_deltas,
        trailing: const Icon(JwIcons.cloud_arrow_down),
        onTap: () => handleReceiveDeltas(context),
      ),
      SettingsTile(
        title: i18n().settings_import_delta_file,
        trailing: const Icon(JwIcons.cloud_arrow_down),
        onTap: () => handleImportDeltaFile(context),
      ),
      SettingsTile(
        title: i18n().settings_export_delta_file,
        trailing: const Icon(JwIcons.cloud_arrow_up),
        onTap: () => handleExportDeltaFile(context),
      ),
      */

      const Divider(),

      SettingsSectionHeader(i18n().settings_userdata_upper),
      SettingsTile(
        title: i18n().settings_userdata_import,
        trailing: const Icon(JwIcons.device_arrow_left),
        onTap: () => handleImport(context),
      ),
      SettingsTile(
        title: i18n().settings_userdata_export,
        trailing: const Icon(JwIcons.device_arrow_right),
        onTap: () => handleExport(context),
      ),
      SettingsTile(
        title: i18n().settings_userdata_export_to_jw_library,
        trailing: const Icon(JwIcons.jwlibrary),
        onTap: () => handleExport(context, isJwLibrary: true),
      ),
      SettingsTile(
        title: i18n().settings_userdata_reset,
        trailing: const Icon(JwIcons.trash),
        onTap: () => handleResetUserdata(context),
      ),
      ];

  List<Widget> _notifItems() => [
      SettingsTile(
        title: i18n().settings_notifications_daily_text,
        subtitle: i18n().settings_notifications_hour(
          '${_dailyTextNotificationTime.hour}:${_dailyTextNotificationTime.minute.toString().padLeft(2, '0')}',
        ),
        trailing: AppSwitch(
          value: _dailyTextNotification, // Remplacez 'true' par la variable d'état qui contrôle le switch (e.g., _rappelTexteJourActive)
          onChanged: (bool value) async {
            setState(() {
              _dailyTextNotification = value;
            });
            await AppSharedPreferences().setDailyTextNotification(value);
            if (_dailyTextNotification) {
              await NotificationService().scheduleDailyTextReminder(
                hour: _dailyTextNotificationTime.hour,
                minute: _dailyTextNotificationTime.minute,
              );
            } else {
              await NotificationService().cancelDailyTextReminder();
            }
          },
        ),
        onTap: () {
          _showTimeSelector(context, _dailyTextNotificationTime, (time) async {
            setState(() {
              _dailyTextNotificationTime = time;
            });
            await AppSharedPreferences().setDailyTextNotificationTime(time);
            if (_dailyTextNotification) {
              await NotificationService().scheduleDailyTextReminder(
                hour: _dailyTextNotificationTime.hour,
                minute: _dailyTextNotificationTime.minute,
              );
            }
          });
        },
      ),
      SettingsTile(
        title: i18n().settings_notifications_bible_reading,
        subtitle: i18n().settings_notifications_hour(
          '${_bibleReadingNotificationTime.hour}:${_bibleReadingNotificationTime.minute.toString().padLeft(2, '0')}',
        ),
        trailing: AppSwitch(
          value: _bibleReadingNotification, // Remplacez 'false' par la variable d'état qui contrôle le switch (e.g., _rappelLectureBibleActive)
          onChanged: (bool value) async {
            setState(() {
              _bibleReadingNotification = value;
            });
            await AppSharedPreferences().setBibleReadingNotification(value);
            if (_bibleReadingNotification) {
              await NotificationService().scheduleBibleReadingReminder(
                hour: _bibleReadingNotificationTime.hour,
                minute: _bibleReadingNotificationTime.minute,
              );
            } else {
              await NotificationService().cancelBibleReadingReminder();
            }
          },
        ),
        onTap: () {
          _showTimeSelector(context, _bibleReadingNotificationTime, (
            time,
          ) async {
            setState(() {
              _bibleReadingNotificationTime = time;
            });
            await AppSharedPreferences().setBibleReadingNotificationTime(time);
            if (_bibleReadingNotification) {
              await NotificationService().scheduleBibleReadingReminder(
                hour: _bibleReadingNotificationTime.hour,
                minute: _bibleReadingNotificationTime.minute,
              );
            }
          });
        },
      ),
      SettingsTile(
        title: i18n().settings_notifications_preaching_report,
        subtitle: i18n().settings_notifications_preaching_report_subtitle(
          i18n().settings_notifications_hour('${_preachingReportNotificationTime.hour}:${_preachingReportNotificationTime.minute.toString().padLeft(2, '0')}'),
        ),
        trailing: AppSwitch(
          value: _preachingReportNotification,
          onChanged: (bool value) async {
            setState(() {
              _preachingReportNotification = value;
            });
            await AppSharedPreferences().setPreachingReportNotification(value);
            if (_preachingReportNotification) {
              await NotificationService().schedulePreachingReportReminder(
                hour: _preachingReportNotificationTime.hour,
                minute: _preachingReportNotificationTime.minute,
              );
            } else {
              await NotificationService().cancelPreachingReportReminder();
            }
          },
        ),
        onTap: () {
          _showTimeSelector(context, _preachingReportNotificationTime, (
            time,
          ) async {
            setState(() {
              _preachingReportNotificationTime = time;
            });
            await AppSharedPreferences().setPreachingReportNotificationTime(
              time,
            );
            if (_preachingReportNotification) {
              await NotificationService().schedulePreachingReportReminder(
                hour: _preachingReportNotificationTime.hour,
                minute: _preachingReportNotificationTime.minute,
              );
            }
          });
        },
      ),
      SettingsTile(
        title: i18n().prep_reminder_title,
        subtitle: i18n().prep_reminder_subtitle,
        trailing: AppSwitch(
          value: PrepReminder.enabled,
          onChanged: (bool value) async {
            await PrepReminder.setEnabled(value);
            if (value && !await PrepReminder.hasMeetingDays()) showBottomMessage(i18n().prep_reminder_no_days);
            if (mounted) setState(() {});
          },
        ),
      ),
      SettingsTile(
        title: i18n().ag_notifications,
        subtitle: i18n().ag_notifications_sub,
        trailing: AppSwitch(
          value: AgendaNotifications.enabled,
          onChanged: (bool value) async {
            await AgendaNotifications.setEnabled(value);
            if (mounted) setState(() {});
          },
        ),
      ),
      if (AgendaNotifications.enabled)
        for (final (lead, label) in AgendaNotifications.leads)
          SettingsTile(
            title: '${i18n().notif_events} · $label',
            trailing: AppSwitch(
              value: AgendaNotifications.hasLead(lead),
              onChanged: (bool value) async {
                await AgendaNotifications.setLead(lead, value);
                if (mounted) setState(() {});
              },
            ),
          ),
      if (Platform.isAndroid || DesktopUpdateWatcher.supported)
        SettingsTile(
          title: i18n().notif_update_setting,
          subtitle: i18n().notif_update_setting_sub,
          trailing: AppSwitch(
            value: BackgroundChecks.enabled(BackgroundChecks.updatesKey),
            onChanged: (bool value) async {
              await BackgroundChecks.setEnabled(BackgroundChecks.updatesKey, value);
              await DesktopUpdateWatcher.sync(enabled: value);
              if (mounted) setState(() {});
            },
          ),
        ),
      for (final (key, title, subtitle) in [
        (BackgroundChecks.alertsKey, i18n().notif_alert_setting, i18n().notif_alert_setting_sub),
        (BackgroundChecks.newsKey, i18n().notif_news_setting, i18n().notif_news_setting_sub),
        (BackgroundChecks.forumKey, i18n().notif_forum_setting, i18n().notif_forum_setting_sub),
      ])
        SettingsTile(
          title: title,
          subtitle: subtitle,
          trailing: AppSwitch(
            value: BackgroundChecks.enabled(key),
            onChanged: (bool value) async {
              await BackgroundChecks.setEnabled(key, value);
              if (mounted) setState(() {});
            },
          ),
        ),
      if (Platform.isAndroid)
        SettingsTile(
          title: i18n().notif_background_title,
          subtitle: BackgroundChecks.lastRun == null
              ? i18n().notif_background_never
              : i18n().notif_background_last(DateFormat('d MMM HH:mm', getSafeLocale()).format(BackgroundChecks.lastRun!)),
          trailing: TextButton(
            onPressed: () async {
              await BackgroundChecks.allowInBackground();
              if (mounted) setState(() {});
            },
            child: Text(i18n().notif_background_allow),
          ),
        ),
      SettingsTile(
        title: i18n().settings_notifications_download_file,
        subtitle: i18n().settings_notifications_download_file_subtitle,
        trailing: AppSwitch(
          value: _downloadNotification, // Remplacez 'false' par la variable d'état qui contrôle le switch (e.g., _rappelLectureBibleActive)
          onChanged: (bool value) async {
            setState(() {
              _downloadNotification = value;
            });
            await AppSharedPreferences().setDownloadNotification(value);
            EverarySettings().notificationDownload = value;
          },
        ),
      ),
      ];

  List<Widget> _downloadItems() => [

      _highlightable(
        id: 'stream_cellular',
        sectionKey: _cellularStreamSectionKey,
        child: SettingsTile(
          title: i18n().settings_stream_over_cellular,
          subtitle: i18n().settings_download_over_cellular_subtitle,
          trailing: AppSwitch(
            value: _playUsingCellularData,
            onChanged: (bool value) async {
              setState(() {
                _playUsingCellularData = value;
              });
              await AppSharedPreferences().setStreamUsingCellularData(value);
              EverarySettings().streamUsingCellularData = value;
            },
          ),
        ),
      ),

      _highlightable(
        id: 'download_cellular',
        sectionKey: _cellularDownloadSectionKey,
        child: SettingsTile(
          title: i18n().settings_download_over_cellular,
          subtitle: i18n().settings_download_over_cellular_subtitle,
          trailing: AppSwitch(
            value: _downloadUsingCellularData,
            onChanged: (bool value) async {
              setState(() {
                _downloadUsingCellularData = value;
              });
              await AppSharedPreferences().setDownloadUsingCellularData(value);
              EverarySettings().downloadUsingCellularData = value;
            },
          ),
        ),
      ),

      _highlightable(
        id: 'offline_mode',
        sectionKey: _offlineModeSectionKey,
        child: SettingsTile(
          title: i18n().settings_offline_mode,
          subtitle: i18n().settings_offline_mode_subtitle,
          trailing: AppSwitch(
            value: _offlineMode,
            onChanged: (bool value) async {
              setState(() {
                _offlineMode = value;
              });
              await AppSharedPreferences().setOfflineMode(value);
              EverarySettings().offlineMode = value;
            },
          ),
        ),
      ),
      ];

  List<Widget> _playlistItems() => [
      SettingsSectionHeader(i18n().settings_category_playlists_uppercase),
      SettingsTile(
        title: i18n().settings_start_action,
        subtitle: _playlistStartupAction == 0
            ? i18n().action_play
            : i18n().action_pause,
        onTap: showPlaylistStartActionSelectionDialog,
      ),
      SettingsTile(
        title: i18n().settings_default_end_action,
        subtitle: _playlistEndAction == 0
            ? i18n().action_continue
            : _playlistEndAction == 1
            ? i18n().action_playlist_end_stop
            : _playlistEndAction == 2
            ? i18n().action_playlist_end_freeze
            : _playlistEndAction == 3
            ? i18n().label_repeat
            : i18n().action_continue,
        onTap: showPlaylistEndActionSelectionDialog,
      ),
      ];

  List<Widget> _legalItems() => [
      SettingsSectionHeader(i18n().settings_category_legal_uppercase),
      SettingsTile(
        title: i18n().terms_title,
        onTap: () {
          TermsService.readTermsOfUse(context);
        },
      ),
      SettingsTile(
        title: i18n().settings_open_source_licenses,
        subtitle: i18n().settings_open_source_licenses_description,
        onTap: () {
          showPage(
            LicensesPage(
              appName: Constants.appName,
              appVersion: _currentVersion,
            ),
          );
        },
      ),
      ];

  List<Widget> _cacheItems() => [
      SettingsTile(
        title: i18n().action_clear_cache,
        trailing: Text(formatFileSize(cacheSize)),
        onTap: _clearCache,
      ),
      SettingsTile(
        title: i18n().settings_log_file,
        subtitle: i18n().settings_log_file_subtitle,
        trailing: Row(
          children: [
            IconButton(
              icon: const Icon(JwIcons.share),
              onPressed: () {
                AppLogger.sendLogFile();
              },
            ),
            const SizedBox(width: AppSpacing.s10),
            IconButton(
              icon: const Icon(JwIcons.document_stack),
              onPressed: () {
                AppLogger.copyLogClipboard();
              },
            ),
          ],
        ),
      ),
      if (EverarySettings().isAdmin)
        SettingsTile(
          title: "Configuration de l'application",
          subtitle: 'Bannière, message, mises à jour, Mémorial, boîte à outils',
          trailing: const Icon(Icons.tune, color: Colors.orange),
          onTap: () => showPage(const AppConfigPage()),
        ),
      if (EverarySettings().isAdmin)
        SettingsTile(
          title: 'Debug Page',
          subtitle: 'Outils de diagnostic et de maintenance des bases',
          trailing: const Icon(Icons.bug_report, color: Colors.orange),
          onTap: () => showPage(const DebugPage()),
        ),
      if (EverarySettings().isAdmin)
        SettingsTile(
          title: 'Copier les assets',
          subtitle: 'Copie le dossier de l\'application web (admin uniquement)',
          trailing: const Icon(Icons.copy_all, color: Colors.orange),
          onTap: () async {
            try {
              await CopyAssets.copyWebAppFolder();
              showBottomMessage('Assets copiés');
            } catch (e) {
              showBottomMessage('Échec de la copie : $e');
            }
          },
        ),
      ];

  List<Widget> _aboutItems() => [
      SettingsSectionHeader(i18n().settings_about_uppercase),
      SettingsTile(
        title: i18n().settings_application_version,
        subtitle: _currentVersion,
        trailing: IconButton(
          icon: const Icon(JwIcons.arrows_circular),
          onPressed: () {
            EveraryAutoUpdater.checkAndUpdate(showBannerNoUpdate: true);
          },
        ),
        onTap: () async {
          if (await hasInternetConnection(context: context)) {
            showPage(ReleasesPage());
          }
        },
      ),
      SettingsTile(title: i18n().settings_catalog_date, subtitle: catalogDate),
      SettingsTile(title: i18n().settings_library_date, subtitle: libraryDate),

      const SizedBox(height: AppSpacing.s12),

      Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
        child: Text(
          "Copyright © 2026 ${Constants.appName} • Noam",
          style: TextStyle(
            fontSize: 15,
            color: Theme.of(context).brightness == Brightness.dark
                ? AppColors.greyC0C0C0
                : AppColors.grey5B5B5B,
          ),
        ),
      ),
      ];

  List<Widget> _buildItems(SettingsCategory? category) => switch (category) {
        null => _categoryTiles(),
        SettingsCategory.appearance => [..._themeItems(), ..._colorsItems()],
        SettingsCategory.navigation => const [NavigationOptions()],
        SettingsCategory.reading => [const ReadingOptions(), ..._menuItems()],
        SettingsCategory.media => [const MediaOptions(), ..._playlistItems(), ..._videoItems()],
        SettingsCategory.languages => _langItems(),
        SettingsCategory.notifications => _notifItems(),
        SettingsCategory.network => _downloadItems(),
        SettingsCategory.data => [..._cloudItems(), const Divider(), ..._backupItems()],
        SettingsCategory.tools => [..._lockItems(), ..._widgetsItems()],
        SettingsCategory.storage => _cacheItems(),
        SettingsCategory.about => [..._aboutItems(), const Divider(), ..._legalItems()],
      };

  List<Widget> _categoryTiles() => [
        for (final category in SettingsCategory.values)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(category.icon),
            title: Text(category.title),
            subtitle: Text(category.subtitle),
            trailing: const Icon(JwIcons.chevron_right),
            onTap: () => showPage(SettingsPage(category: category)),
          ),
      ];
}