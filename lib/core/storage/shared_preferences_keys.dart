import 'dart:io';

/// Centralise les clés et valeurs par défaut de SharedPreferences
class SharedPreferencesKeys {
  const SharedPreferencesKeys._(); // empêche l'instanciation

  // User
  static const userId = PrefKey('userId', null);

  // Apparence
  static const theme = PrefKey('theme', 'system');
  static const showDisplaySecondaryScreen = PrefKey(
    'show_display_secondary_screen',
    false,
  );
  static const secondaryDisplayId = PrefKey('secondary_display_id', '');
  static const transparentSystemBars = PrefKey(
    'transparent_system_bars',
    false,
  );

  static final pageTransition = PrefKey(
    'page_transition',
    (Platform.isIOS || Platform.isMacOS ? 'right' : 'default'),
  );
  static const hasFrequentlyUsedPublications = PrefKey(
    'has_frequently_used_publications',
    false,
  );
  static const primaryColor = PrefKey('primary_color', null);
  static const bibleColor = PrefKey('bible_color', null);

  // Langue
  static const locale = PrefKey('locale', 'en');
  static const String languageDefault = 'E';
  static const libraryLanguage = PrefKey('library_language', languageDefault);
  static const dailyTextLanguage = PrefKey(
    'daily_text_language',
    languageDefault,
  );
  static const articlesLanguage = PrefKey('articles_language', languageDefault);
  static const workshipLanguage = PrefKey('workship_language', languageDefault);
  static const teachingToolboxLanguage = PrefKey(
    'teaching_toolbox_language',
    languageDefault,
  );
  static const latestLanguage = PrefKey('latest_language', languageDefault);
  static const yearTextLanguage = PrefKey(
    'year_text_language',
    languageDefault,
  );

  // Version
  static const lastCatalogRevision = PrefKey('last_catalog_revision', 0);
  static const lastMepsTimestamp = PrefKey('last_meps_timestamp', '');

  // Jw Fonts Version
  static const jwFontsVersion = PrefKey('jw_fonts_version', '');

  // API unique (app_config.json) : cache local + dernier message dialog vu
  static const appConfigCache = PrefKey('app_config_cache', '');
  static const lastSeenMessageDialogId = PrefKey(
    'last_seen_message_dialog_id',
    '',
  );

  // What's New : dernière version vue dans le dialogue des nouveautés
  static const lastSeenWhatsNewVersion = PrefKey('last_seen_whats_new_version', '');

  // Menu
  static const showPublicationDescription = PrefKey(
    'show_publication_description',
    true,
  );
  static const showDocumentDescription = PrefKey(
    'show_document_description',
    true,
  );
  static const autoOpenSingleDocument = PrefKey(
    'auto_open_single_document',
    true,
  );

  // Affichage
  static const showPreachingTab = PrefKey('show_preaching_tab', true);

  /// Nouveau design de l'application (en développement).
  /// TODO(janvier): passer la valeur par défaut à `true` pour l'activer pour tous.
  static const newDesign = PrefKey('new_design', false);
  /// Première fenêtre (barre latérale) ancrée en bas en portrait, façon bottom sheet.
  static const firstDialogDocked = PrefKey('first_dialog_docked', true);

  // Document
  static const fontSize = PrefKey('font_size', 18.0);
  static const fullscreenMode = PrefKey('fullscreen', true);
  /// Garde les barres système (statut / navigation) visibles au scroll ; seules l'app bar et la bottom nav se masquent.
  static const keepSystemBars = PrefKey('keep_system_bars', true);
  static const readingMode = PrefKey('reading', false);
  static const hideHighlights = PrefKey('hide_highlights', false);
  static const blockingHorizontallyMode = PrefKey(
    'blocking_horizontally',
    false,
  );
  static const versesInParallel = PrefKey('verses_in_parallel', false);

  // Présentation image (SVG) / texte choisie par l'utilisateur, par publication
  // (JSON : { "symbole": "image" | "text" })
  static const publicationPresentations = PrefKey(
    'publication_presentations',
    '{}',
  );

  // Prononciation guide
  static const furiganaActive = PrefKey('furigana_active', false);
  static const pinyinActive = PrefKey('pinyin_active', false);
  static const yaleActive = PrefKey('yale_active', false);

  // Style dans le webview
  static const styleIndex = PrefKey('style_index', 0);
  static const colorIndex = PrefKey('color_index', 1);

  static const lookupBible = PrefKey('lookup_bible', '');
  static final biblesSet = PrefKey('bibles_set', []);

  // Notifications
  static const dailyTextNotification = PrefKey(
    'daily_text_notification',
    false,
  );
  static final dailyTextNotificationTime = PrefKey(
    'daily_text_notification_time',
    '08:00',
  ); // Format: HH:mm

  static const bibleReadingNotification = PrefKey(
    'bible_reading_notification',
    false,
  );
  static final bibleReadingNotificationTime = PrefKey(
    'bible_reading_notification_time',
    '08:00',
  ); // Format: HH:mm

  // Rapport du mois de prédication (rappel le 1er de chaque mois, jour non modifiable)
  static const preachingReportNotification = PrefKey(
    'preaching_report_notification',
    false,
  );
  static final preachingReportNotificationTime = PrefKey(
    'preaching_report_notification_time',
    '08:00',
  ); // Format: HH:mm

  static final downloadNotification = PrefKey('download_notification', false);

  // Play and download
  static const streamUsingCellularData = PrefKey(
    'stream_using_cellular_data',
    false,
  );
  static const downloadUsingCellularData = PrefKey(
    'download_using_cellular_data',
    false,
  );
  static const offlineMode = PrefKey('offline_mode', false);

  // Résolution vidéo favorite ('360p'...) ; absente = Auto (choix selon le débit)
  static const preferredVideoResolution = PrefKey(
    'preferred_video_resolution',
    null,
  );

  // Lecteur VIDEO (réglages propres à la vidéo)
  static const videoPlaybackSpeed = PrefKey('video_playback_speed', 1.0);
  static const videoSubtitlesEnabled = PrefKey('video_subtitles_enabled', true);
  static const videoVolume = PrefKey('video_volume', 100.0);
  static const videoLoopMode = PrefKey(
    'video_loop_mode',
    0,
  ); // 0 = off, 1 = un seul, 2 = tous

  // Lecteur AUDIO (réglages DISTINCTS de ceux de la vidéo)
  static const audioPlaybackSpeed = PrefKey('audio_playback_speed', 1.0);
  static const audioPitchSemitones = PrefKey('audio_pitch_semitones', 0);
  static const audioVolume = PrefKey('audio_volume', 100.0);
  static const audioLoopMode = PrefKey(
    'audio_loop_mode',
    0,
  ); // index de PlaylistMode : none, single, loop

  // PLaylists
  static const playlistStartupAction = PrefKey('playlist_startup_action', 0);
  static const playlistEndAction = PrefKey('playlist_end_action', 0);
}

/// Modèle interne pour associer une clé à une valeur par défaut
class PrefKey {
  final String key;
  final dynamic defaultValue;
  const PrefKey(this.key, this.defaultValue);
}
