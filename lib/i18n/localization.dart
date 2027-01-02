import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'localization_af.dart';
import 'localization_am.dart';
import 'localization_ar.dart';
import 'localization_as.dart';
import 'localization_ay.dart';
import 'localization_az.dart';
import 'localization_bg.dart';
import 'localization_bi.dart';
import 'localization_bm.dart';
import 'localization_bn.dart';
import 'localization_ca.dart';
import 'localization_cs.dart';
import 'localization_cy.dart';
import 'localization_da.dart';
import 'localization_de.dart';
import 'localization_ee.dart';
import 'localization_el.dart';
import 'localization_en.dart';
import 'localization_es.dart';
import 'localization_et.dart';
import 'localization_eu.dart';
import 'localization_fa.dart';
import 'localization_fi.dart';
import 'localization_fj.dart';
import 'localization_fr.dart';
import 'localization_ga.dart';
import 'localization_gd.dart';
import 'localization_gl.dart';
import 'localization_gn.dart';
import 'localization_gu.dart';
import 'localization_ha.dart';
import 'localization_he.dart';
import 'localization_hi.dart';
import 'localization_ho.dart';
import 'localization_hr.dart';
import 'localization_ht.dart';
import 'localization_hu.dart';
import 'localization_hy.dart';
import 'localization_hz.dart';
import 'localization_id.dart';
import 'localization_ig.dart';
import 'localization_is.dart';
import 'localization_it.dart';
import 'localization_iu.dart';
import 'localization_ja.dart';
import 'localization_jv.dart';
import 'localization_ka.dart';
import 'localization_kg.dart';
import 'localization_ki.dart';
import 'localization_kj.dart';
import 'localization_kk.dart';
import 'localization_km.dart';
import 'localization_kn.dart';
import 'localization_ko.dart';
import 'localization_ky.dart';
import 'localization_lb.dart';
import 'localization_lg.dart';
import 'localization_ln.dart';
import 'localization_lo.dart';
import 'localization_lt.dart';
import 'localization_lu.dart';
import 'localization_lv.dart';
import 'localization_mg.dart';
import 'localization_mi.dart';
import 'localization_mk.dart';
import 'localization_ml.dart';
import 'localization_mn.dart';
import 'localization_mr.dart';
import 'localization_ms.dart';
import 'localization_mt.dart';
import 'localization_my.dart';
import 'localization_nb.dart';
import 'localization_nd.dart';
import 'localization_ne.dart';
import 'localization_nl.dart';
import 'localization_nr.dart';
import 'localization_ny.dart';
import 'localization_om.dart';
import 'localization_or.dart';
import 'localization_pa.dart';
import 'localization_pl.dart';
import 'localization_pt.dart';
import 'localization_qu.dart';
import 'localization_rn.dart';
import 'localization_ro.dart';
import 'localization_ru.dart';
import 'localization_rw.dart';
import 'localization_sg.dart';
import 'localization_si.dart';
import 'localization_sk.dart';
import 'localization_sl.dart';
import 'localization_sm.dart';
import 'localization_sn.dart';
import 'localization_so.dart';
import 'localization_sq.dart';
import 'localization_sr.dart';
import 'localization_ss.dart';
import 'localization_st.dart';
import 'localization_sv.dart';
import 'localization_sw.dart';
import 'localization_ta.dart';
import 'localization_te.dart';
import 'localization_tg.dart';
import 'localization_th.dart';
import 'localization_ti.dart';
import 'localization_tk.dart';
import 'localization_tl.dart';
import 'localization_tn.dart';
import 'localization_to.dart';
import 'localization_tr.dart';
import 'localization_ts.dart';
import 'localization_tt.dart';
import 'localization_tw.dart';
import 'localization_ty.dart';
import 'localization_ug.dart';
import 'localization_uk.dart';
import 'localization_ur.dart';
import 'localization_uz.dart';
import 'localization_ve.dart';
import 'localization_vi.dart';
import 'localization_xh.dart';
import 'localization_yo.dart';
import 'localization_yue.dart';
import 'localization_zh.dart';
import 'localization_zu.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'i18n/localization.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('af'),
    Locale('am'),
    Locale('ar'),
    Locale('as'),
    Locale('ay'),
    Locale('az'),
    Locale('bg'),
    Locale('bi'),
    Locale('bm'),
    Locale('bn'),
    Locale('ca'),
    Locale('cs'),
    Locale('cy'),
    Locale('da'),
    Locale('de'),
    Locale('ee'),
    Locale('el'),
    Locale('en'),
    Locale('es'),
    Locale('et'),
    Locale('eu'),
    Locale('fa'),
    Locale('fi'),
    Locale('fj'),
    Locale('fr'),
    Locale('ga'),
    Locale('gd'),
    Locale('gl'),
    Locale('gn'),
    Locale('gu'),
    Locale('ha'),
    Locale('he'),
    Locale('hi'),
    Locale('ho'),
    Locale('hr'),
    Locale('ht'),
    Locale('hu'),
    Locale('hy'),
    Locale('hz'),
    Locale('id'),
    Locale('ig'),
    Locale('is'),
    Locale('it'),
    Locale('iu'),
    Locale('ja'),
    Locale('jv'),
    Locale('ka'),
    Locale('kg'),
    Locale('ki'),
    Locale('kj'),
    Locale('kk'),
    Locale('km'),
    Locale('kn'),
    Locale('ko'),
    Locale('ky'),
    Locale('lb'),
    Locale('lg'),
    Locale('ln'),
    Locale('lo'),
    Locale('lt'),
    Locale('lu'),
    Locale('lv'),
    Locale('mg'),
    Locale('mi'),
    Locale('mk'),
    Locale('ml'),
    Locale('mn'),
    Locale('mr'),
    Locale('ms'),
    Locale('mt'),
    Locale('my'),
    Locale('nb'),
    Locale('nd'),
    Locale('ne'),
    Locale('nl'),
    Locale('nr'),
    Locale('ny'),
    Locale('om'),
    Locale('or'),
    Locale('pa'),
    Locale('pl'),
    Locale('pt'),
    Locale('qu'),
    Locale('rn'),
    Locale('ro'),
    Locale('ru'),
    Locale('rw'),
    Locale('sg'),
    Locale('si'),
    Locale('sk'),
    Locale('sl'),
    Locale('sm'),
    Locale('sn'),
    Locale('so'),
    Locale('sq'),
    Locale('sr'),
    Locale('ss'),
    Locale('st'),
    Locale('sv'),
    Locale('sw'),
    Locale('ta'),
    Locale('te'),
    Locale('tg'),
    Locale('th'),
    Locale('ti'),
    Locale('tk'),
    Locale('tl'),
    Locale('tn'),
    Locale('to'),
    Locale('tr'),
    Locale('ts'),
    Locale('tt'),
    Locale('tw'),
    Locale('ty'),
    Locale('ug'),
    Locale('uk'),
    Locale('ur'),
    Locale('uz'),
    Locale('ve'),
    Locale('vi'),
    Locale('xh'),
    Locale('yo'),
    Locale('yue'),
    Locale('zh'),
    Locale('zh', 'HK'),
    Locale('zh', 'TW'),
    Locale('zu'),
  ];

  /// No description provided for @search_hint.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher…'**
  String get search_hint;

  /// No description provided for @action_about.
  ///
  /// In fr, this message translates to:
  /// **'À propos'**
  String get action_about;

  /// No description provided for @action_accept.
  ///
  /// In fr, this message translates to:
  /// **'Accepter'**
  String get action_accept;

  /// No description provided for @action_accept_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'ACCEPTER'**
  String get action_accept_uppercase;

  /// No description provided for @action_add.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get action_add;

  /// No description provided for @action_add_a_note.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une note'**
  String get action_add_a_note;

  /// No description provided for @action_add_a_tag.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une catégorie'**
  String get action_add_a_tag;

  /// No description provided for @action_add_from_camera.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter depuis l\'appareil photo'**
  String get action_add_from_camera;

  /// No description provided for @action_add_from_files.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter depuis les fichiers'**
  String get action_add_from_files;

  /// No description provided for @action_add_from_photos.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter depuis la bibliothèque photos ou vidéos'**
  String get action_add_from_photos;

  /// No description provided for @action_add_playlist.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une liste de lecture'**
  String get action_add_playlist;

  /// No description provided for @action_add_to_playlist.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter à la liste de lecture'**
  String get action_add_to_playlist;

  /// No description provided for @action_add_to_playlist_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'AJOUTER À LA LISTE DE LECTURE'**
  String get action_add_to_playlist_uppercase;

  /// No description provided for @action_add_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'AJOUTER'**
  String get action_add_uppercase;

  /// No description provided for @action_allow.
  ///
  /// In fr, this message translates to:
  /// **'Autoriser'**
  String get action_allow;

  /// No description provided for @action_ask_me_again_later.
  ///
  /// In fr, this message translates to:
  /// **'Plus tard'**
  String get action_ask_me_again_later;

  /// No description provided for @action_ask_me_again_later_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'PLUS TARD'**
  String get action_ask_me_again_later_uppercase;

  /// No description provided for @action_back.
  ///
  /// In fr, this message translates to:
  /// **'Retour'**
  String get action_back;

  /// No description provided for @action_backup_and_restore.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarder et restaurer'**
  String get action_backup_and_restore;

  /// No description provided for @action_backup_create.
  ///
  /// In fr, this message translates to:
  /// **'Créer une sauvegarde'**
  String get action_backup_create;

  /// No description provided for @action_bookmark.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer un marque-page'**
  String get action_bookmark;

  /// No description provided for @action_bookmark_replace.
  ///
  /// In fr, this message translates to:
  /// **'Remplacer le marque-page'**
  String get action_bookmark_replace;

  /// No description provided for @action_bookmark_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'ENREGISTRER UN MARQUE-PAGE'**
  String get action_bookmark_uppercase;

  /// No description provided for @action_bookmarks.
  ///
  /// In fr, this message translates to:
  /// **'Marque-pages'**
  String get action_bookmarks;

  /// No description provided for @action_books.
  ///
  /// In fr, this message translates to:
  /// **'Livres'**
  String get action_books;

  /// No description provided for @action_cancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get action_cancel;

  /// No description provided for @action_cancel_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'ANNULER'**
  String get action_cancel_uppercase;

  /// No description provided for @action_change_color.
  ///
  /// In fr, this message translates to:
  /// **'Changer la couleur'**
  String get action_change_color;

  /// No description provided for @action_chapters.
  ///
  /// In fr, this message translates to:
  /// **'Chapitres'**
  String get action_chapters;

  /// No description provided for @action_chapters_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'CHAPITRES'**
  String get action_chapters_uppercase;

  /// No description provided for @action_chronometer.
  ///
  /// In fr, this message translates to:
  /// **'Chronomètre'**
  String get action_chronometer;

  /// No description provided for @action_check.
  ///
  /// In fr, this message translates to:
  /// **'Vérifier'**
  String get action_check;

  /// No description provided for @action_clear.
  ///
  /// In fr, this message translates to:
  /// **'Tout effacer'**
  String get action_clear;

  /// No description provided for @action_clear_cache.
  ///
  /// In fr, this message translates to:
  /// **'Vider le cache'**
  String get action_clear_cache;

  /// No description provided for @action_clear_selection.
  ///
  /// In fr, this message translates to:
  /// **'Tout désélectionner'**
  String get action_clear_selection;

  /// No description provided for @action_close.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get action_close;

  /// No description provided for @action_close_upper.
  ///
  /// In fr, this message translates to:
  /// **'FERMER'**
  String get action_close_upper;

  /// No description provided for @action_collapse.
  ///
  /// In fr, this message translates to:
  /// **'Réduire'**
  String get action_collapse;

  /// No description provided for @action_contents.
  ///
  /// In fr, this message translates to:
  /// **'Table des matières'**
  String get action_contents;

  /// No description provided for @action_continue.
  ///
  /// In fr, this message translates to:
  /// **'Continuer'**
  String get action_continue;

  /// No description provided for @action_continue_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'CONTINUER'**
  String get action_continue_uppercase;

  /// No description provided for @action_copy.
  ///
  /// In fr, this message translates to:
  /// **'Copier'**
  String get action_copy;

  /// No description provided for @action_copy_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'COPIER'**
  String get action_copy_uppercase;

  /// No description provided for @action_copy_lyrics.
  ///
  /// In fr, this message translates to:
  /// **'Copier les paroles'**
  String get action_copy_lyrics;

  /// No description provided for @action_copy_subtitles.
  ///
  /// In fr, this message translates to:
  /// **'Copier les sous-titres'**
  String get action_copy_subtitles;

  /// No description provided for @action_create.
  ///
  /// In fr, this message translates to:
  /// **'Créer'**
  String get action_create;

  /// No description provided for @action_create_a_playlist.
  ///
  /// In fr, this message translates to:
  /// **'Créer une liste de lecture'**
  String get action_create_a_playlist;

  /// No description provided for @action_create_a_playlist_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'CRÉER UNE LISTE DE LECTURE'**
  String get action_create_a_playlist_uppercase;

  /// No description provided for @action_customize.
  ///
  /// In fr, this message translates to:
  /// **'Personnaliser'**
  String get action_customize;

  /// No description provided for @action_customize_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'PERSONNALISER'**
  String get action_customize_uppercase;

  /// No description provided for @action_decline.
  ///
  /// In fr, this message translates to:
  /// **'Refuser'**
  String get action_decline;

  /// No description provided for @action_decline_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'REFUSER'**
  String get action_decline_uppercase;

  /// No description provided for @action_define.
  ///
  /// In fr, this message translates to:
  /// **'Définition'**
  String get action_define;

  /// No description provided for @action_define_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'DÉFINITION'**
  String get action_define_uppercase;

  /// No description provided for @action_delete.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get action_delete;

  /// No description provided for @action_delete_all.
  ///
  /// In fr, this message translates to:
  /// **'Tout supprimer'**
  String get action_delete_all;

  /// No description provided for @action_delete_all_media.
  ///
  /// In fr, this message translates to:
  /// **'Tous les médias'**
  String get action_delete_all_media;

  /// No description provided for @action_delete_all_media_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'TOUS LES MÉDIAS'**
  String get action_delete_all_media_uppercase;

  /// No description provided for @action_delete_audio.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer le fichier audio'**
  String get action_delete_audio;

  /// No description provided for @action_delete_item.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer « {name} »'**
  String action_delete_item(Object name);

  /// No description provided for @action_delete_media_from_this_publication.
  ///
  /// In fr, this message translates to:
  /// **'Les médias de cette publication'**
  String get action_delete_media_from_this_publication;

  /// No description provided for @action_delete_media_from_this_publication_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'LES MÉDIAS DE CETTE PUBLICATION'**
  String get action_delete_media_from_this_publication_uppercase;

  /// No description provided for @action_delete_note.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer la note'**
  String get action_delete_note;

  /// No description provided for @action_delete_publication.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer la publication'**
  String get action_delete_publication;

  /// No description provided for @action_delete_publication_media.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer la publication et les médias'**
  String get action_delete_publication_media;

  /// No description provided for @action_delete_publication_media_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'SUPPRIMER LA PUBLICATION ET LES MÉDIAS'**
  String get action_delete_publication_media_uppercase;

  /// No description provided for @action_delete_publication_only.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer uniquement la publication'**
  String get action_delete_publication_only;

  /// No description provided for @action_delete_publication_only_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'SUPPRIMER UNIQUEMENT LA PUBLICATION'**
  String get action_delete_publication_only_uppercase;

  /// No description provided for @action_delete_publications.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer {count} éléments'**
  String action_delete_publications(Object count);

  /// No description provided for @action_delete_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'SUPPRIMER'**
  String get action_delete_uppercase;

  /// No description provided for @action_deselect_all.
  ///
  /// In fr, this message translates to:
  /// **'Déselectionner tout'**
  String get action_deselect_all;

  /// No description provided for @action_discard.
  ///
  /// In fr, this message translates to:
  /// **'Ne pas sauvegarder'**
  String get action_discard;

  /// No description provided for @action_display_furigana.
  ///
  /// In fr, this message translates to:
  /// **'Afficher les furigana'**
  String get action_display_furigana;

  /// No description provided for @action_display_pinyin.
  ///
  /// In fr, this message translates to:
  /// **'Afficher le pinyin'**
  String get action_display_pinyin;

  /// No description provided for @action_display_menu.
  ///
  /// In fr, this message translates to:
  /// **'Afficher le menu'**
  String get action_display_menu;

  /// No description provided for @action_display_yale.
  ///
  /// In fr, this message translates to:
  /// **'Afficher la romanisation Yale'**
  String get action_display_yale;

  /// No description provided for @action_do_not_show_again.
  ///
  /// In fr, this message translates to:
  /// **'Ne plus afficher'**
  String get action_do_not_show_again;

  /// No description provided for @action_done.
  ///
  /// In fr, this message translates to:
  /// **'Terminé'**
  String get action_done;

  /// No description provided for @action_done_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'TERMINÉ'**
  String get action_done_uppercase;

  /// No description provided for @action_download.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger'**
  String get action_download;

  /// No description provided for @action_download_all.
  ///
  /// In fr, this message translates to:
  /// **'Tout télécharger'**
  String get action_download_all;

  /// No description provided for @action_download_all_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'TOUT TÉLÉCHARGER'**
  String get action_download_all_uppercase;

  /// No description provided for @action_download_audio.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger l\'audio'**
  String get action_download_audio;

  /// No description provided for @action_download_audio_size.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger l\'audio ({size})'**
  String action_download_audio_size(Object size);

  /// No description provided for @action_download_bible.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger une Bible'**
  String get action_download_bible;

  /// No description provided for @action_download_media.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger les médias'**
  String get action_download_media;

  /// No description provided for @action_download_publication.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger {title}'**
  String action_download_publication(Object title);

  /// No description provided for @action_download_supplemental_videos.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger les vidéos supplémentaires'**
  String get action_download_supplemental_videos;

  /// No description provided for @action_download_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'TÉLÉCHARGER'**
  String get action_download_uppercase;

  /// No description provided for @action_download_video.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger {option} ({size})'**
  String action_download_video(Object option, Object size);

  /// No description provided for @action_download_videos.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger les vidéos'**
  String get action_download_videos;

  /// No description provided for @action_duplicate.
  ///
  /// In fr, this message translates to:
  /// **'Dupliquer'**
  String get action_duplicate;

  /// No description provided for @action_edit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get action_edit;

  /// No description provided for @action_edit_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'MODIFIER'**
  String get action_edit_uppercase;

  /// No description provided for @action_enter.
  ///
  /// In fr, this message translates to:
  /// **'Valider'**
  String get action_enter;

  /// No description provided for @action_enter_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'VALIDER'**
  String get action_enter_uppercase;

  /// No description provided for @action_expand.
  ///
  /// In fr, this message translates to:
  /// **'Développer'**
  String get action_expand;

  /// No description provided for @action_export.
  ///
  /// In fr, this message translates to:
  /// **'Exporter'**
  String get action_export;

  /// No description provided for @action_favorites_add.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter aux favoris'**
  String get action_favorites_add;

  /// No description provided for @action_favorites_remove.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer des favoris'**
  String get action_favorites_remove;

  /// No description provided for @action_full_screen.
  ///
  /// In fr, this message translates to:
  /// **'Plein écran'**
  String get action_full_screen;

  /// No description provided for @action_full_screen_exit.
  ///
  /// In fr, this message translates to:
  /// **'Quitter le mode « plein écran »'**
  String get action_full_screen_exit;

  /// No description provided for @action_keep_system_bars.
  ///
  /// In fr, this message translates to:
  /// **'Conserver les barres système'**
  String get action_keep_system_bars;

  /// No description provided for @action_go_to_playlist.
  ///
  /// In fr, this message translates to:
  /// **'Aller dans la liste de lecture'**
  String get action_go_to_playlist;

  /// No description provided for @action_go_to_publication.
  ///
  /// In fr, this message translates to:
  /// **'Consulter la publication'**
  String get action_go_to_publication;

  /// No description provided for @action_got_it.
  ///
  /// In fr, this message translates to:
  /// **'Compris'**
  String get action_got_it;

  /// No description provided for @action_got_it_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'COMPRIS'**
  String get action_got_it_uppercase;

  /// No description provided for @action_hide.
  ///
  /// In fr, this message translates to:
  /// **'Masquer'**
  String get action_hide;

  /// No description provided for @action_highlight.
  ///
  /// In fr, this message translates to:
  /// **'Surligner'**
  String get action_highlight;

  /// No description provided for @action_history.
  ///
  /// In fr, this message translates to:
  /// **'Historique'**
  String get action_history;

  /// No description provided for @action_import_anyway.
  ///
  /// In fr, this message translates to:
  /// **'Importer quand même'**
  String get action_import_anyway;

  /// No description provided for @action_import_file.
  ///
  /// In fr, this message translates to:
  /// **'Importer un fichier'**
  String get action_import_file;

  /// No description provided for @action_import_publication.
  ///
  /// In fr, this message translates to:
  /// **'Importer une publication'**
  String get action_import_publication;

  /// No description provided for @action_import_playlist.
  ///
  /// In fr, this message translates to:
  /// **'Importer une liste de lecture'**
  String get action_import_playlist;

  /// No description provided for @action_just_once.
  ///
  /// In fr, this message translates to:
  /// **'Juste cette fois'**
  String get action_just_once;

  /// No description provided for @action_just_once_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'JUSTE CETTE FOIS'**
  String get action_just_once_uppercase;

  /// No description provided for @action_keep_editing.
  ///
  /// In fr, this message translates to:
  /// **'Revenir à la vidéo'**
  String get action_keep_editing;

  /// No description provided for @action_languages.
  ///
  /// In fr, this message translates to:
  /// **'Langues'**
  String get action_languages;

  /// No description provided for @action_later.
  ///
  /// In fr, this message translates to:
  /// **'Plus tard'**
  String get action_later;

  /// No description provided for @action_learn_more.
  ///
  /// In fr, this message translates to:
  /// **'En savoir plus'**
  String get action_learn_more;

  /// No description provided for @action_make_available_offline.
  ///
  /// In fr, this message translates to:
  /// **'Accessible hors ligne'**
  String get action_make_available_offline;

  /// No description provided for @action_media_minimize.
  ///
  /// In fr, this message translates to:
  /// **'Réduire la fenêtre'**
  String get action_media_minimize;

  /// No description provided for @action_media_restore.
  ///
  /// In fr, this message translates to:
  /// **'Revenir au mode « plein écran »'**
  String get action_media_restore;

  /// No description provided for @action_more_songs.
  ///
  /// In fr, this message translates to:
  /// **'Autres cantiques'**
  String get action_more_songs;

  /// No description provided for @action_navigation_menu_close.
  ///
  /// In fr, this message translates to:
  /// **'Fermer le menu de navigation'**
  String get action_navigation_menu_close;

  /// No description provided for @action_navigation_menu_open.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir le menu de navigation'**
  String get action_navigation_menu_open;

  /// No description provided for @action_new_note_in_this_tag.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une note'**
  String get action_new_note_in_this_tag;

  /// No description provided for @action_new_tag.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle catégorie'**
  String get action_new_tag;

  /// No description provided for @action_next.
  ///
  /// In fr, this message translates to:
  /// **'Suivant'**
  String get action_next;

  /// No description provided for @action_no.
  ///
  /// In fr, this message translates to:
  /// **'Non'**
  String get action_no;

  /// No description provided for @action_note_minimize.
  ///
  /// In fr, this message translates to:
  /// **'Réduire la note'**
  String get action_note_minimize;

  /// No description provided for @action_note_restore.
  ///
  /// In fr, this message translates to:
  /// **'Rouvrir la note'**
  String get action_note_restore;

  /// No description provided for @action_ok.
  ///
  /// In fr, this message translates to:
  /// **'OK'**
  String get action_ok;

  /// No description provided for @action_open.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir'**
  String get action_open;

  /// No description provided for @action_open_in.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir dans…'**
  String get action_open_in;

  /// No description provided for @action_open_in_jworg.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir dans JW.ORG'**
  String get action_open_in_jworg;

  /// No description provided for @action_open_in_online_library.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir dans la Bibliothèque en ligne'**
  String get action_open_in_online_library;

  /// No description provided for @action_open_in_share.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer le lien'**
  String get action_open_in_share;

  /// No description provided for @action_open_in_share_file.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer le fichier'**
  String get action_open_in_share_file;

  /// No description provided for @action_open_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'OUVRIR'**
  String get action_open_uppercase;

  /// No description provided for @action_outline_of_contents.
  ///
  /// In fr, this message translates to:
  /// **'Résumé'**
  String get action_outline_of_contents;

  /// No description provided for @action_outline_of_contents_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'RÉSUMÉ'**
  String get action_outline_of_contents_uppercase;

  /// No description provided for @action_pause.
  ///
  /// In fr, this message translates to:
  /// **'Pause'**
  String get action_pause;

  /// No description provided for @action_personal_data_backup.
  ///
  /// In fr, this message translates to:
  /// **'Créer une sauvegarde'**
  String get action_personal_data_backup;

  /// No description provided for @action_personal_data_backup_internal.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde de la dernière mise à jour'**
  String get action_personal_data_backup_internal;

  /// No description provided for @action_personal_data_backup_internal_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'SAUVEGARDE DE LA DERNIÈRE MISE À JOUR'**
  String get action_personal_data_backup_internal_uppercase;

  /// No description provided for @action_personal_data_backup_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'CRÉER UNE SAUVEGARDE'**
  String get action_personal_data_backup_uppercase;

  /// No description provided for @action_personal_data_backup_what_i_have_now.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde des données actuelles'**
  String get action_personal_data_backup_what_i_have_now;

  /// No description provided for @action_personal_data_backup_what_i_have_now_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'SAUVEGARDE DES DONNÉES ACTUELLES'**
  String get action_personal_data_backup_what_i_have_now_uppercase;

  /// No description provided for @action_personal_data_delete_backup.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer la sauvegarde'**
  String get action_personal_data_delete_backup;

  /// No description provided for @action_personal_data_delete_backup_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'SUPPRIMER LA SAUVEGARDE'**
  String get action_personal_data_delete_backup_uppercase;

  /// No description provided for @action_personal_data_do_not_backup.
  ///
  /// In fr, this message translates to:
  /// **'Ne pas créer de sauvegarde'**
  String get action_personal_data_do_not_backup;

  /// No description provided for @action_personal_data_do_not_backup_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'NE PAS CRÉER DE SAUVEGARDE'**
  String get action_personal_data_do_not_backup_uppercase;

  /// No description provided for @action_personal_data_keep_current.
  ///
  /// In fr, this message translates to:
  /// **'Conserver les données actuelles'**
  String get action_personal_data_keep_current;

  /// No description provided for @action_personal_data_keep_current_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'CONSERVER LES DONNÉES ACTUELLES'**
  String get action_personal_data_keep_current_uppercase;

  /// No description provided for @action_personal_data_restore_internal_backup.
  ///
  /// In fr, this message translates to:
  /// **'Restaurer la sauvegarde'**
  String get action_personal_data_restore_internal_backup;

  /// No description provided for @action_personal_data_restore_internal_backup_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'RESTAURER LA SAUVEGARDE'**
  String get action_personal_data_restore_internal_backup_uppercase;

  /// No description provided for @action_play.
  ///
  /// In fr, this message translates to:
  /// **'Lire'**
  String get action_play;

  /// No description provided for @action_play_all.
  ///
  /// In fr, this message translates to:
  /// **'Tout lire'**
  String get action_play_all;

  /// No description provided for @action_play_audio.
  ///
  /// In fr, this message translates to:
  /// **'Écouter l\'audio'**
  String get action_play_audio;

  /// No description provided for @action_play_downloaded.
  ///
  /// In fr, this message translates to:
  /// **'Lire les fichiers téléchargés'**
  String get action_play_downloaded;

  /// No description provided for @action_play_this_track_only.
  ///
  /// In fr, this message translates to:
  /// **'Lire cette piste uniquement'**
  String get action_play_this_track_only;

  /// No description provided for @action_playlist_end_continue.
  ///
  /// In fr, this message translates to:
  /// **'Continuer'**
  String get action_playlist_end_continue;

  /// No description provided for @action_playlist_end_freeze.
  ///
  /// In fr, this message translates to:
  /// **'Mettre en pause'**
  String get action_playlist_end_freeze;

  /// No description provided for @action_playlist_end_stop.
  ///
  /// In fr, this message translates to:
  /// **'Arrêter'**
  String get action_playlist_end_stop;

  /// No description provided for @action_previous.
  ///
  /// In fr, this message translates to:
  /// **'Précédent'**
  String get action_previous;

  /// No description provided for @action_reading_mode.
  ///
  /// In fr, this message translates to:
  /// **'Mode lecture'**
  String get action_reading_mode;

  /// No description provided for @action_hide_highlights.
  ///
  /// In fr, this message translates to:
  /// **'Masquer les surlignages'**
  String get action_hide_highlights;

  /// No description provided for @action_refresh.
  ///
  /// In fr, this message translates to:
  /// **'Actualiser'**
  String get action_refresh;

  /// No description provided for @action_refresh_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'ACTUALISER'**
  String get action_refresh_uppercase;

  /// No description provided for @action_remove.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get action_remove;

  /// No description provided for @action_remove_audio_size.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer le fichier audio ({size})'**
  String action_remove_audio_size(Object size);

  /// No description provided for @action_remove_from_device.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer de l\'appareil'**
  String get action_remove_from_device;

  /// No description provided for @action_remove_supplemental_videos.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer les vidéos supplémentaires'**
  String get action_remove_supplemental_videos;

  /// No description provided for @action_remove_tag.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer la catégorie'**
  String get action_remove_tag;

  /// No description provided for @action_remove_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'SUPPRIMER'**
  String get action_remove_uppercase;

  /// No description provided for @action_remove_video_size.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer la vidéo ({size})'**
  String action_remove_video_size(Object size);

  /// No description provided for @action_remove_videos.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer les vidéos'**
  String get action_remove_videos;

  /// No description provided for @action_rename.
  ///
  /// In fr, this message translates to:
  /// **'Renommer'**
  String get action_rename;

  /// No description provided for @action_rename_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'RENOMMER'**
  String get action_rename_uppercase;

  /// No description provided for @action_reopen_second_window.
  ///
  /// In fr, this message translates to:
  /// **'Rouvrir'**
  String get action_reopen_second_window;

  /// No description provided for @action_replace.
  ///
  /// In fr, this message translates to:
  /// **'Remplacer'**
  String get action_replace;

  /// No description provided for @action_reset.
  ///
  /// In fr, this message translates to:
  /// **'Réinitialiser'**
  String get action_reset;

  /// No description provided for @action_reset_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'RÉINITIALISER'**
  String get action_reset_uppercase;

  /// No description provided for @action_reset_today_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'AUJOURD\'HUI'**
  String get action_reset_today_uppercase;

  /// No description provided for @action_restore.
  ///
  /// In fr, this message translates to:
  /// **'Restaurer'**
  String get action_restore;

  /// No description provided for @action_restore_a_backup.
  ///
  /// In fr, this message translates to:
  /// **'Restaurer une sauvegarde'**
  String get action_restore_a_backup;

  /// No description provided for @action_restore_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'RESTAURER'**
  String get action_restore_uppercase;

  /// No description provided for @action_retry.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get action_retry;

  /// No description provided for @action_retry_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'RÉESSAYER'**
  String get action_retry_uppercase;

  /// No description provided for @action_save_image.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer l\'image'**
  String get action_save_image;

  /// No description provided for @action_search.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher'**
  String get action_search;

  /// No description provided for @action_search_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'RECHERCHER'**
  String get action_search_uppercase;

  /// No description provided for @action_see_all.
  ///
  /// In fr, this message translates to:
  /// **'Tout voir'**
  String get action_see_all;

  /// No description provided for @action_select.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionner'**
  String get action_select;

  /// No description provided for @action_select_all.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionner tout'**
  String get action_select_all;

  /// No description provided for @action_settings.
  ///
  /// In fr, this message translates to:
  /// **'Paramètres'**
  String get action_settings;

  /// No description provided for @action_settings_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'PARAMÈTRES'**
  String get action_settings_uppercase;

  /// No description provided for @action_share.
  ///
  /// In fr, this message translates to:
  /// **'Partager'**
  String get action_share;

  /// No description provided for @action_share_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'PARTAGER'**
  String get action_share_uppercase;

  /// No description provided for @action_share_image.
  ///
  /// In fr, this message translates to:
  /// **'Partager l\'image'**
  String get action_share_image;

  /// No description provided for @action_shuffle.
  ///
  /// In fr, this message translates to:
  /// **'Lecture aléatoire'**
  String get action_shuffle;

  /// No description provided for @action_show_lyrics.
  ///
  /// In fr, this message translates to:
  /// **'Voir les paroles'**
  String get action_show_lyrics;

  /// No description provided for @action_show_subtitles.
  ///
  /// In fr, this message translates to:
  /// **'Voir les sous-titres'**
  String get action_show_subtitles;

  /// No description provided for @action_sort_by.
  ///
  /// In fr, this message translates to:
  /// **'Trier par'**
  String get action_sort_by;

  /// No description provided for @action_stop_download.
  ///
  /// In fr, this message translates to:
  /// **'Arrêter le téléchargement'**
  String get action_stop_download;

  /// No description provided for @action_stop_trying.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get action_stop_trying;

  /// No description provided for @action_stop_trying_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'ANNULER'**
  String get action_stop_trying_uppercase;

  /// No description provided for @action_stream.
  ///
  /// In fr, this message translates to:
  /// **'Lire en streaming'**
  String get action_stream;

  /// No description provided for @action_text_settings.
  ///
  /// In fr, this message translates to:
  /// **'Taille de police'**
  String get action_text_settings;

  /// No description provided for @action_translations.
  ///
  /// In fr, this message translates to:
  /// **'Traductions'**
  String get action_translations;

  /// No description provided for @action_trim.
  ///
  /// In fr, this message translates to:
  /// **'Couper'**
  String get action_trim;

  /// No description provided for @action_try_again.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get action_try_again;

  /// No description provided for @action_try_again_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'RÉESSAYER'**
  String get action_try_again_uppercase;

  /// No description provided for @action_ungroup.
  ///
  /// In fr, this message translates to:
  /// **'Dissocier'**
  String get action_ungroup;

  /// No description provided for @action_update.
  ///
  /// In fr, this message translates to:
  /// **'Mettre à jour'**
  String get action_update;

  /// No description provided for @action_update_all.
  ///
  /// In fr, this message translates to:
  /// **'Tout mettre à jour'**
  String get action_update_all;

  /// No description provided for @action_update_audio_size.
  ///
  /// In fr, this message translates to:
  /// **'Mettre à jour l\'audio ({size})'**
  String action_update_audio_size(Object size);

  /// No description provided for @action_update_video_size.
  ///
  /// In fr, this message translates to:
  /// **'Mettre à jour la vidéo ({size})'**
  String action_update_video_size(Object size);

  /// No description provided for @action_view_mode_image.
  ///
  /// In fr, this message translates to:
  /// **'Mode image'**
  String get action_view_mode_image;

  /// No description provided for @action_view_mode_text.
  ///
  /// In fr, this message translates to:
  /// **'Mode texte'**
  String get action_view_mode_text;

  /// No description provided for @action_view_picture.
  ///
  /// In fr, this message translates to:
  /// **'Voir l\'image'**
  String get action_view_picture;

  /// No description provided for @action_view_source.
  ///
  /// In fr, this message translates to:
  /// **'Voir la vidéo source'**
  String get action_view_source;

  /// No description provided for @action_view_text.
  ///
  /// In fr, this message translates to:
  /// **'Voir le texte'**
  String get action_view_text;

  /// No description provided for @action_volume_adjust.
  ///
  /// In fr, this message translates to:
  /// **'Régler le volume'**
  String get action_volume_adjust;

  /// No description provided for @action_volume_mute.
  ///
  /// In fr, this message translates to:
  /// **'Désactiver le son'**
  String get action_volume_mute;

  /// No description provided for @action_volume_unmute.
  ///
  /// In fr, this message translates to:
  /// **'Activer le son'**
  String get action_volume_unmute;

  /// No description provided for @action_yes.
  ///
  /// In fr, this message translates to:
  /// **'Oui'**
  String get action_yes;

  /// No description provided for @label_additional_reading.
  ///
  /// In fr, this message translates to:
  /// **'À lire aussi'**
  String get label_additional_reading;

  /// No description provided for @label_all_notes.
  ///
  /// In fr, this message translates to:
  /// **'Mes {count} notes'**
  String label_all_notes(Object count);

  /// No description provided for @label_all_tags.
  ///
  /// In fr, this message translates to:
  /// **'Mes {count} catégories'**
  String label_all_tags(Object count);

  /// No description provided for @label_all_types.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les catégories'**
  String get label_all_types;

  /// No description provided for @label_audio_available.
  ///
  /// In fr, this message translates to:
  /// **'Fichier audio disponible'**
  String get label_audio_available;

  /// No description provided for @label_breaking_news.
  ///
  /// In fr, this message translates to:
  /// **'Alerte info'**
  String get label_breaking_news;

  /// No description provided for @label_breaking_news_count.
  ///
  /// In fr, this message translates to:
  /// **'{count} sur {total}'**
  String label_breaking_news_count(Object count, Object total);

  /// No description provided for @label_color_blue.
  ///
  /// In fr, this message translates to:
  /// **'Bleu'**
  String get label_color_blue;

  /// No description provided for @label_color_green.
  ///
  /// In fr, this message translates to:
  /// **'Vert'**
  String get label_color_green;

  /// No description provided for @label_color_orange.
  ///
  /// In fr, this message translates to:
  /// **'Orange'**
  String get label_color_orange;

  /// No description provided for @label_color_pink.
  ///
  /// In fr, this message translates to:
  /// **'Rose'**
  String get label_color_pink;

  /// No description provided for @label_color_purple.
  ///
  /// In fr, this message translates to:
  /// **'Violet'**
  String get label_color_purple;

  /// No description provided for @label_color_yellow.
  ///
  /// In fr, this message translates to:
  /// **'Jaune'**
  String get label_color_yellow;

  /// No description provided for @label_convention_day.
  ///
  /// In fr, this message translates to:
  /// **'Jour {number}'**
  String label_convention_day(Object number);

  /// No description provided for @label_convention_releases.
  ///
  /// In fr, this message translates to:
  /// **'Nouveautés (assemblée régionale)'**
  String get label_convention_releases;

  /// No description provided for @label_date_range_one_month.
  ///
  /// In fr, this message translates to:
  /// **'{day1}-{day2} {month}'**
  String label_date_range_one_month(Object day1, Object day2, Object month);

  /// No description provided for @label_date_range_two_months.
  ///
  /// In fr, this message translates to:
  /// **'{day1} {month1} - {day2} {month2}'**
  String label_date_range_two_months(
    Object day1,
    Object day2,
    Object month1,
    Object month2,
  );

  /// No description provided for @label_document_pub_title.
  ///
  /// In fr, this message translates to:
  /// **'{doc} ({pub})'**
  String label_document_pub_title(Object doc, Object pub);

  /// No description provided for @label_download_all_cloud_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'SUR LE CLOUD'**
  String get label_download_all_cloud_uppercase;

  /// No description provided for @label_download_all_device_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'SUR VOTRE APPAREIL'**
  String get label_download_all_device_uppercase;

  /// No description provided for @label_download_all_files.
  ///
  /// In fr, this message translates to:
  /// **'{count} fichiers'**
  String label_download_all_files(Object count);

  /// No description provided for @label_download_all_one_file.
  ///
  /// In fr, this message translates to:
  /// **'1 fichier'**
  String get label_download_all_one_file;

  /// No description provided for @label_download_all_up_to_date.
  ///
  /// In fr, this message translates to:
  /// **'Vous êtes à jour'**
  String get label_download_all_up_to_date;

  /// No description provided for @label_download_video.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger la vidéo'**
  String get label_download_video;

  /// No description provided for @label_downloaded.
  ///
  /// In fr, this message translates to:
  /// **'Téléchargé'**
  String get label_downloaded;

  /// No description provided for @label_downloaded_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'TÉLÉCHARGÉ'**
  String get label_downloaded_uppercase;

  /// No description provided for @label_duration.
  ///
  /// In fr, this message translates to:
  /// **'Durée {time}'**
  String label_duration(Object time);

  /// No description provided for @label_entire_video.
  ///
  /// In fr, this message translates to:
  /// **'Vidéo complète'**
  String get label_entire_video;

  /// No description provided for @label_home_frequently_used.
  ///
  /// In fr, this message translates to:
  /// **'Souvent consulté'**
  String get label_home_frequently_used;

  /// No description provided for @label_icon_bookmark.
  ///
  /// In fr, this message translates to:
  /// **'Marque-page'**
  String get label_icon_bookmark;

  /// No description provided for @label_icon_bookmark_actions.
  ///
  /// In fr, this message translates to:
  /// **'Fonctions'**
  String get label_icon_bookmark_actions;

  /// No description provided for @label_icon_bookmark_delete.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer le marque-page'**
  String get label_icon_bookmark_delete;

  /// No description provided for @label_icon_download_publication.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger la publication'**
  String get label_icon_download_publication;

  /// No description provided for @label_icon_extracted_content.
  ///
  /// In fr, this message translates to:
  /// **'Extrait de publication'**
  String get label_icon_extracted_content;

  /// No description provided for @label_icon_footnotes.
  ///
  /// In fr, this message translates to:
  /// **'Notes'**
  String get label_icon_footnotes;

  /// No description provided for @label_icon_marginal_references.
  ///
  /// In fr, this message translates to:
  /// **'Renvois'**
  String get label_icon_marginal_references;

  /// No description provided for @label_icon_parallel_translations.
  ///
  /// In fr, this message translates to:
  /// **'Différentes versions'**
  String get label_icon_parallel_translations;

  /// No description provided for @label_icon_scroll_down.
  ///
  /// In fr, this message translates to:
  /// **'Faire défiler vers le bas'**
  String get label_icon_scroll_down;

  /// No description provided for @label_icon_search_suggestion.
  ///
  /// In fr, this message translates to:
  /// **'Suggestion de recherche'**
  String get label_icon_search_suggestion;

  /// No description provided for @label_icon_supplementary_hide.
  ///
  /// In fr, this message translates to:
  /// **'Masquer le volet d\'étude'**
  String get label_icon_supplementary_hide;

  /// No description provided for @label_icon_supplementary_show.
  ///
  /// In fr, this message translates to:
  /// **'Afficher le volet d\'étude'**
  String get label_icon_supplementary_show;

  /// No description provided for @label_import.
  ///
  /// In fr, this message translates to:
  /// **'Importer'**
  String get label_import;

  /// No description provided for @label_import_jwpub.
  ///
  /// In fr, this message translates to:
  /// **'Importer JWPUB'**
  String get label_import_jwpub;

  /// No description provided for @label_import_playlists.
  ///
  /// In fr, this message translates to:
  /// **'Importer des listes de lecture'**
  String get label_import_playlists;

  /// No description provided for @label_import_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'IMPORTER'**
  String get label_import_uppercase;

  /// No description provided for @label_languages_2.
  ///
  /// In fr, this message translates to:
  /// **'{language1} et {language2}'**
  String label_languages_2(Object language1, Object language2);

  /// No description provided for @label_languages_3_or_more.
  ///
  /// In fr, this message translates to:
  /// **'{language} et {count} autre(s) langue(s)'**
  String label_languages_3_or_more(Object count, Object language);

  /// No description provided for @label_languages_more.
  ///
  /// In fr, this message translates to:
  /// **'Autres langues'**
  String get label_languages_more;

  /// No description provided for @label_languages_more_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'AUTRES LANGUES'**
  String get label_languages_more_uppercase;

  /// No description provided for @label_languages_recommended.
  ///
  /// In fr, this message translates to:
  /// **'Recommandé'**
  String get label_languages_recommended;

  /// No description provided for @label_languages_recommended_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'RECOMMANDÉ'**
  String get label_languages_recommended_uppercase;

  /// No description provided for @label_last_updated.
  ///
  /// In fr, this message translates to:
  /// **'Mise à jour : {datetime}'**
  String label_last_updated(Object datetime);

  /// No description provided for @label_marginal_general.
  ///
  /// In fr, this message translates to:
  /// **'Compléments d\'information'**
  String get label_marginal_general;

  /// No description provided for @label_marginal_parallel_account.
  ///
  /// In fr, this message translates to:
  /// **'Récits parallèles'**
  String get label_marginal_parallel_account;

  /// No description provided for @label_marginal_quotation.
  ///
  /// In fr, this message translates to:
  /// **'Citations'**
  String get label_marginal_quotation;

  /// No description provided for @label_markers.
  ///
  /// In fr, this message translates to:
  /// **'Marqueurs'**
  String get label_markers;

  /// No description provided for @label_media_gallery.
  ///
  /// In fr, this message translates to:
  /// **'Galerie multimédia'**
  String get label_media_gallery;

  /// No description provided for @label_memorial.
  ///
  /// In fr, this message translates to:
  /// **'Mémorial'**
  String get label_memorial;

  /// No description provided for @label_more.
  ///
  /// In fr, this message translates to:
  /// **'Autres fonctions'**
  String get label_more;

  /// No description provided for @label_not_included.
  ///
  /// In fr, this message translates to:
  /// **'Autres'**
  String get label_not_included;

  /// No description provided for @label_not_included_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'AUTRES'**
  String get label_not_included_uppercase;

  /// No description provided for @label_note.
  ///
  /// In fr, this message translates to:
  /// **'Note'**
  String get label_note;

  /// No description provided for @label_note_title.
  ///
  /// In fr, this message translates to:
  /// **'Titre'**
  String get label_note_title;

  /// No description provided for @label_notes.
  ///
  /// In fr, this message translates to:
  /// **'Notes'**
  String get label_notes;

  /// No description provided for @label_notes_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'NOTES'**
  String get label_notes_uppercase;

  /// No description provided for @label_off.
  ///
  /// In fr, this message translates to:
  /// **'Inactif'**
  String get label_off;

  /// No description provided for @label_on.
  ///
  /// In fr, this message translates to:
  /// **'Activé'**
  String get label_on;

  /// No description provided for @label_other_articles.
  ///
  /// In fr, this message translates to:
  /// **'Autres articles dans ce numéro'**
  String get label_other_articles;

  /// No description provided for @label_other_meeting_publications.
  ///
  /// In fr, this message translates to:
  /// **'Autres publications pour les réunions'**
  String get label_other_meeting_publications;

  /// No description provided for @label_overview.
  ///
  /// In fr, this message translates to:
  /// **'Vue d\'ensemble'**
  String get label_overview;

  /// No description provided for @label_paused.
  ///
  /// In fr, this message translates to:
  /// **'En pause'**
  String get label_paused;

  /// No description provided for @label_pending_updates.
  ///
  /// In fr, this message translates to:
  /// **'Mises à jour en attente'**
  String get label_pending_updates;

  /// No description provided for @label_pending_updates_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'MISES À JOUR EN ATTENTE'**
  String get label_pending_updates_uppercase;

  /// No description provided for @label_picture.
  ///
  /// In fr, this message translates to:
  /// **'Image'**
  String get label_picture;

  /// No description provided for @label_pictures.
  ///
  /// In fr, this message translates to:
  /// **'Images'**
  String get label_pictures;

  /// No description provided for @label_pictures_videos_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'IMAGES ET VIDÉOS'**
  String get label_pictures_videos_uppercase;

  /// No description provided for @label_playback_position.
  ///
  /// In fr, this message translates to:
  /// **'Position de lecture'**
  String get label_playback_position;

  /// No description provided for @label_playback_speed.
  ///
  /// In fr, this message translates to:
  /// **'Vitesse de lecture'**
  String get label_playback_speed;

  /// No description provided for @label_playback_speed_colon.
  ///
  /// In fr, this message translates to:
  /// **'Vitesse de lecture : {speed}'**
  String label_playback_speed_colon(Object speed);

  /// No description provided for @label_playback_speed_normal.
  ///
  /// In fr, this message translates to:
  /// **'{speed} · Normale'**
  String label_playback_speed_normal(Object speed);

  /// No description provided for @label_playing.
  ///
  /// In fr, this message translates to:
  /// **'Lecture'**
  String get label_playing;

  /// No description provided for @label_playing_pip.
  ///
  /// In fr, this message translates to:
  /// **'Lecture en mode image dans l\'image'**
  String get label_playing_pip;

  /// No description provided for @label_playlist_duration.
  ///
  /// In fr, this message translates to:
  /// **'{number} minutes'**
  String label_playlist_duration(Object number);

  /// No description provided for @label_playlist_items.
  ///
  /// In fr, this message translates to:
  /// **'{count} éléments'**
  String label_playlist_items(Object count);

  /// No description provided for @label_playlist_midweek_meeting.
  ///
  /// In fr, this message translates to:
  /// **'Vie et ministère · {date}'**
  String label_playlist_midweek_meeting(Object date);

  /// No description provided for @label_playlist_name.
  ///
  /// In fr, this message translates to:
  /// **'Nom de la liste de lecture'**
  String get label_playlist_name;

  /// No description provided for @label_playlist_watchtower_study.
  ///
  /// In fr, this message translates to:
  /// **'Tour de Garde d\'étude · {date}'**
  String label_playlist_watchtower_study(Object date);

  /// No description provided for @label_playlist_when_done.
  ///
  /// In fr, this message translates to:
  /// **'Une fois terminée...'**
  String get label_playlist_when_done;

  /// No description provided for @label_reference_works.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrages de référence'**
  String get label_reference_works;

  /// No description provided for @label_related_scriptures.
  ///
  /// In fr, this message translates to:
  /// **'Verset(s) concerné(s) :'**
  String get label_related_scriptures;

  /// No description provided for @label_repeat.
  ///
  /// In fr, this message translates to:
  /// **'Répéter'**
  String get label_repeat;

  /// No description provided for @label_repeat_all.
  ///
  /// In fr, this message translates to:
  /// **'Activer la répétition de toutes les pistes'**
  String get label_repeat_all;

  /// No description provided for @label_repeat_all_short.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les pistes'**
  String get label_repeat_all_short;

  /// No description provided for @label_repeat_off.
  ///
  /// In fr, this message translates to:
  /// **'Annuler la répétition'**
  String get label_repeat_off;

  /// No description provided for @label_repeat_one.
  ///
  /// In fr, this message translates to:
  /// **'Activer la répétition de la piste'**
  String get label_repeat_one;

  /// No description provided for @label_repeat_one_short.
  ///
  /// In fr, this message translates to:
  /// **'La piste'**
  String get label_repeat_one_short;

  /// No description provided for @label_research_guide.
  ///
  /// In fr, this message translates to:
  /// **'Guide de recherche'**
  String get label_research_guide;

  /// No description provided for @label_search_jworg.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher sur JW.ORG'**
  String get label_search_jworg;

  /// No description provided for @label_search_playlists.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher des listes de lecture'**
  String get label_search_playlists;

  /// No description provided for @label_seek_back_5.
  ///
  /// In fr, this message translates to:
  /// **'Reculer de 5 secondes'**
  String get label_seek_back_5;

  /// No description provided for @label_seek_forward_15.
  ///
  /// In fr, this message translates to:
  /// **'Avancer de 15 secondes'**
  String get label_seek_forward_15;

  /// No description provided for @label_select_a_week.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionner une semaine'**
  String get label_select_a_week;

  /// No description provided for @label_select_markers.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionner des marqueurs'**
  String get label_select_markers;

  /// No description provided for @label_settings.
  ///
  /// In fr, this message translates to:
  /// **'Paramètres'**
  String get label_settings;

  /// No description provided for @label_settings_airplay.
  ///
  /// In fr, this message translates to:
  /// **'AirPlay'**
  String get label_settings_airplay;

  /// No description provided for @label_settings_airplay_disconnect.
  ///
  /// In fr, this message translates to:
  /// **'Désactiver AirPlay'**
  String get label_settings_airplay_disconnect;

  /// No description provided for @label_settings_cast.
  ///
  /// In fr, this message translates to:
  /// **'Connexion à un appareil'**
  String get label_settings_cast;

  /// No description provided for @label_settings_cast_disconnect.
  ///
  /// In fr, this message translates to:
  /// **'Déconnexion d\'un appareil'**
  String get label_settings_cast_disconnect;

  /// No description provided for @label_share_start_at.
  ///
  /// In fr, this message translates to:
  /// **'Commencer à {marker}'**
  String label_share_start_at(Object marker);

  /// No description provided for @label_shuffle_off.
  ///
  /// In fr, this message translates to:
  /// **'Désactiver la lecture aléatoire'**
  String get label_shuffle_off;

  /// No description provided for @label_shuffle_on.
  ///
  /// In fr, this message translates to:
  /// **'Activer la lecture aléatoire'**
  String get label_shuffle_on;

  /// No description provided for @label_sort_frequently_used.
  ///
  /// In fr, this message translates to:
  /// **'Souvent consulté'**
  String get label_sort_frequently_used;

  /// No description provided for @label_sort_largest_size.
  ///
  /// In fr, this message translates to:
  /// **'Taille décroissante'**
  String get label_sort_largest_size;

  /// No description provided for @label_sort_publication_symbol.
  ///
  /// In fr, this message translates to:
  /// **'Symbole de publication'**
  String get label_sort_publication_symbol;

  /// No description provided for @label_sort_rarely_used.
  ///
  /// In fr, this message translates to:
  /// **'Rarement consulté'**
  String get label_sort_rarely_used;

  /// No description provided for @label_sort_title.
  ///
  /// In fr, this message translates to:
  /// **'Titre'**
  String get label_sort_title;

  /// No description provided for @label_sort_year.
  ///
  /// In fr, this message translates to:
  /// **'Année'**
  String get label_sort_year;

  /// No description provided for @label_streaming_media.
  ///
  /// In fr, this message translates to:
  /// **'Lecture • {title}'**
  String label_streaming_media(Object title);

  /// No description provided for @label_study_bible_content_available.
  ///
  /// In fr, this message translates to:
  /// **'Des éléments de la Bible d\'étude sont disponibles'**
  String get label_study_bible_content_available;

  /// No description provided for @label_study_content.
  ///
  /// In fr, this message translates to:
  /// **'Contenus d\'étude'**
  String get label_study_content;

  /// No description provided for @label_supplemental_videos.
  ///
  /// In fr, this message translates to:
  /// **'Vidéos supplémentaires'**
  String get label_supplemental_videos;

  /// No description provided for @label_support_code.
  ///
  /// In fr, this message translates to:
  /// **'Code'**
  String get label_support_code;

  /// No description provided for @label_support_code_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'CODE'**
  String get label_support_code_uppercase;

  /// No description provided for @label_tags.
  ///
  /// In fr, this message translates to:
  /// **'Catégories'**
  String get label_tags;

  /// No description provided for @label_tags_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'CATÉGORIES'**
  String get label_tags_uppercase;

  /// No description provided for @label_text_size_slider.
  ///
  /// In fr, this message translates to:
  /// **'Curseur pour changer la taille du texte'**
  String get label_text_size_slider;

  /// No description provided for @label_thumbnail_publication.
  ///
  /// In fr, this message translates to:
  /// **'Image miniature'**
  String get label_thumbnail_publication;

  /// No description provided for @label_topics_publications_media.
  ///
  /// In fr, this message translates to:
  /// **'Articles, publications et médias'**
  String get label_topics_publications_media;

  /// No description provided for @label_trim_current.
  ///
  /// In fr, this message translates to:
  /// **'En cours {timecode}'**
  String label_trim_current(Object timecode);

  /// No description provided for @label_trim_end.
  ///
  /// In fr, this message translates to:
  /// **'Fin {timecode}'**
  String label_trim_end(Object timecode);

  /// No description provided for @label_trim_start.
  ///
  /// In fr, this message translates to:
  /// **'Début {timecode}'**
  String label_trim_start(Object timecode);

  /// No description provided for @label_units_storage_bytes.
  ///
  /// In fr, this message translates to:
  /// **'{number} octets'**
  String label_units_storage_bytes(Object number);

  /// No description provided for @label_units_storage_gb.
  ///
  /// In fr, this message translates to:
  /// **'{number} Go'**
  String label_units_storage_gb(Object number);

  /// No description provided for @label_units_storage_kb.
  ///
  /// In fr, this message translates to:
  /// **'{number} Ko'**
  String label_units_storage_kb(Object number);

  /// No description provided for @label_units_storage_mb.
  ///
  /// In fr, this message translates to:
  /// **'{number} Mo'**
  String label_units_storage_mb(Object number);

  /// No description provided for @label_units_storage_tb.
  ///
  /// In fr, this message translates to:
  /// **'{number} To'**
  String label_units_storage_tb(Object number);

  /// No description provided for @label_untagged.
  ///
  /// In fr, this message translates to:
  /// **'Non classées'**
  String get label_untagged;

  /// No description provided for @label_unused_bookmark.
  ///
  /// In fr, this message translates to:
  /// **'Marque-page non utilisé'**
  String get label_unused_bookmark;

  /// No description provided for @label_update_available.
  ///
  /// In fr, this message translates to:
  /// **'Mise à jour disponible'**
  String get label_update_available;

  /// No description provided for @label_videos.
  ///
  /// In fr, this message translates to:
  /// **'Vidéos'**
  String get label_videos;

  /// No description provided for @label_view_original.
  ///
  /// In fr, this message translates to:
  /// **'Voir la vidéo source'**
  String get label_view_original;

  /// No description provided for @label_volume_level.
  ///
  /// In fr, this message translates to:
  /// **'Volume'**
  String get label_volume_level;

  /// No description provided for @label_volume_percent.
  ///
  /// In fr, this message translates to:
  /// **'{value} %'**
  String label_volume_percent(Object value);

  /// No description provided for @label_weeks.
  ///
  /// In fr, this message translates to:
  /// **'Semaines'**
  String get label_weeks;

  /// No description provided for @label_whats_new_1_day_ago.
  ///
  /// In fr, this message translates to:
  /// **'Hier'**
  String get label_whats_new_1_day_ago;

  /// No description provided for @label_whats_new_1_hour_ago.
  ///
  /// In fr, this message translates to:
  /// **'Il y a 1 heure'**
  String get label_whats_new_1_hour_ago;

  /// No description provided for @label_whats_new_1_minute_ago.
  ///
  /// In fr, this message translates to:
  /// **'Il y a 1 minute'**
  String get label_whats_new_1_minute_ago;

  /// No description provided for @label_whats_new_1_month_ago.
  ///
  /// In fr, this message translates to:
  /// **'Il y a 1 mois'**
  String get label_whats_new_1_month_ago;

  /// No description provided for @label_whats_new_1_year_ago.
  ///
  /// In fr, this message translates to:
  /// **'Il y a 1 an'**
  String get label_whats_new_1_year_ago;

  /// No description provided for @label_whats_new_earlier.
  ///
  /// In fr, this message translates to:
  /// **'PRÉCÉDEMMENT'**
  String get label_whats_new_earlier;

  /// No description provided for @label_whats_new_last_month.
  ///
  /// In fr, this message translates to:
  /// **'LE MOIS DERNIER'**
  String get label_whats_new_last_month;

  /// No description provided for @label_whats_new_multiple_days_ago.
  ///
  /// In fr, this message translates to:
  /// **'Il y a {count} jours'**
  String label_whats_new_multiple_days_ago(Object count);

  /// No description provided for @label_whats_new_multiple_hours_ago.
  ///
  /// In fr, this message translates to:
  /// **'Il y a {count} heures'**
  String label_whats_new_multiple_hours_ago(Object count);

  /// No description provided for @label_whats_new_multiple_minutes_ago.
  ///
  /// In fr, this message translates to:
  /// **'Il y a {count} minutes'**
  String label_whats_new_multiple_minutes_ago(Object count);

  /// No description provided for @label_whats_new_multiple_months_ago.
  ///
  /// In fr, this message translates to:
  /// **'Il y a {count} mois'**
  String label_whats_new_multiple_months_ago(Object count);

  /// No description provided for @label_whats_new_multiple_year_ago.
  ///
  /// In fr, this message translates to:
  /// **'Il y a {count} ans'**
  String label_whats_new_multiple_year_ago(Object count);

  /// No description provided for @label_whats_new_multiple_seconds_ago.
  ///
  /// In fr, this message translates to:
  /// **'Il y a quelques secondes'**
  String get label_whats_new_multiple_seconds_ago;

  /// No description provided for @label_whats_new_this_month.
  ///
  /// In fr, this message translates to:
  /// **'CE MOIS-CI'**
  String get label_whats_new_this_month;

  /// No description provided for @label_whats_new_this_week.
  ///
  /// In fr, this message translates to:
  /// **'CETTE SEMAINE'**
  String get label_whats_new_this_week;

  /// No description provided for @label_whats_new_today.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd\'hui'**
  String get label_whats_new_today;

  /// No description provided for @label_yeartext_currently.
  ///
  /// In fr, this message translates to:
  /// **'Actuellement : {language}'**
  String label_yeartext_currently(Object language);

  /// No description provided for @label_yeartext_language.
  ///
  /// In fr, this message translates to:
  /// **'Langue d\'affichage du texte de l\'année'**
  String get label_yeartext_language;

  /// No description provided for @label_yeartext_meetings_tab.
  ///
  /// In fr, this message translates to:
  /// **'Même langue que la rubrique « Réunions »'**
  String get label_yeartext_meetings_tab;

  /// No description provided for @label_yeartext_off.
  ///
  /// In fr, this message translates to:
  /// **'Le texte de l\'année ne sera pas affiché'**
  String get label_yeartext_off;

  /// No description provided for @labels_media_player_elapsed_time.
  ///
  /// In fr, this message translates to:
  /// **'{time_elapsed} écoulé de {total_duration}'**
  String labels_media_player_elapsed_time(
    Object time_elapsed,
    Object total_duration,
  );

  /// No description provided for @labels_pip_exit.
  ///
  /// In fr, this message translates to:
  /// **'Sortir du mode « image dans l\'image »'**
  String get labels_pip_exit;

  /// No description provided for @labels_pip_play.
  ///
  /// In fr, this message translates to:
  /// **'Image dans l\'image'**
  String get labels_pip_play;

  /// No description provided for @labels_this_week.
  ///
  /// In fr, this message translates to:
  /// **'Cette semaine'**
  String get labels_this_week;

  /// No description provided for @message_access_file_permission_rationale_description.
  ///
  /// In fr, this message translates to:
  /// **'Vous pourrez importer des publications, des médias et des sauvegardes dans l\'application. Touchez « Autoriser » au prochain message.'**
  String get message_access_file_permission_rationale_description;

  /// No description provided for @message_access_file_permission_rationale_title.
  ///
  /// In fr, this message translates to:
  /// **'Everary souhaite accéder à vos fichiers'**
  String get message_access_file_permission_rationale_title;

  /// No description provided for @message_accessibility_narrator_enabled.
  ///
  /// In fr, this message translates to:
  /// **'Il n\'est pas possible de surligner quand Narrateur est activé.'**
  String get message_accessibility_narrator_enabled;

  /// No description provided for @message_accessibility_talkback_enabled.
  ///
  /// In fr, this message translates to:
  /// **'Il n\'est pas possible de surligner quand TalkBack est activé.'**
  String get message_accessibility_talkback_enabled;

  /// No description provided for @message_accessibility_voiceover_enabled.
  ///
  /// In fr, this message translates to:
  /// **'Il n\'est pas possible de surligner quand VoiceOver est activé.'**
  String get message_accessibility_voiceover_enabled;

  /// No description provided for @message_added_to_playlist.
  ///
  /// In fr, this message translates to:
  /// **'Ajouté à la liste de lecture'**
  String get message_added_to_playlist;

  /// No description provided for @message_added_to_playlist_name.
  ///
  /// In fr, this message translates to:
  /// **'Ajouté à la liste de lecture « \'{playlistItem} »'**
  String message_added_to_playlist_name(Object playlistItem);

  /// No description provided for @message_auto_update_pubs.
  ///
  /// In fr, this message translates to:
  /// **'À l’avenir, souhaitez-vous mettre à jour les publications automatiquement ?'**
  String get message_auto_update_pubs;

  /// No description provided for @message_backup_create_explanation.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer vos notes, catégories, éléments surlignés, favoris et marque-pages dans un fichier de sauvegarde'**
  String get message_backup_create_explanation;

  /// No description provided for @message_clear_cache.
  ///
  /// In fr, this message translates to:
  /// **'Suppression du cache en cours...'**
  String get message_clear_cache;

  /// No description provided for @message_catalog_downloading.
  ///
  /// In fr, this message translates to:
  /// **'Recherche de nouvelles publications...'**
  String get message_catalog_downloading;

  /// No description provided for @message_catalog_fail.
  ///
  /// In fr, this message translates to:
  /// **'Échec de la mise à jour'**
  String get message_catalog_fail;

  /// No description provided for @message_catalog_new.
  ///
  /// In fr, this message translates to:
  /// **'De nouvelles publications sont disponibles'**
  String get message_catalog_new;

  /// No description provided for @message_catalog_success.
  ///
  /// In fr, this message translates to:
  /// **'Mise à jour terminée'**
  String get message_catalog_success;

  /// No description provided for @message_catalog_up_to_date.
  ///
  /// In fr, this message translates to:
  /// **'Aucune nouvelle publication n\'est disponible'**
  String get message_catalog_up_to_date;

  /// No description provided for @message_checking.
  ///
  /// In fr, this message translates to:
  /// **'Vérification en cours...'**
  String get message_checking;

  /// No description provided for @message_choose_playlist.
  ///
  /// In fr, this message translates to:
  /// **'Choisir une liste de lecture'**
  String get message_choose_playlist;

  /// No description provided for @message_coaching_change_speed.
  ///
  /// In fr, this message translates to:
  /// **'Modifier la vitesse'**
  String get message_coaching_change_speed;

  /// No description provided for @message_coaching_change_speed_description.
  ///
  /// In fr, this message translates to:
  /// **'Glissez vers le haut ou le bas'**
  String get message_coaching_change_speed_description;

  /// No description provided for @message_coaching_more_button.
  ///
  /// In fr, this message translates to:
  /// **'Autres fonctions'**
  String get message_coaching_more_button;

  /// No description provided for @message_coaching_more_button_description.
  ///
  /// In fr, this message translates to:
  /// **'Touchez pour voir d\'autres options, comme « Supprimer »'**
  String get message_coaching_more_button_description;

  /// No description provided for @message_coaching_next_prev_marker.
  ///
  /// In fr, this message translates to:
  /// **'Précédent/Suivant'**
  String get message_coaching_next_prev_marker;

  /// No description provided for @message_coaching_next_prev_marker_description.
  ///
  /// In fr, this message translates to:
  /// **'Glissez vers la gauche ou la droite.'**
  String get message_coaching_next_prev_marker_description;

  /// No description provided for @message_coaching_play_pause.
  ///
  /// In fr, this message translates to:
  /// **'Pause/Lecture'**
  String get message_coaching_play_pause;

  /// No description provided for @message_coaching_play_pause_description.
  ///
  /// In fr, this message translates to:
  /// **'Touchez avec deux doigts'**
  String get message_coaching_play_pause_description;

  /// No description provided for @message_coaching_playlists.
  ///
  /// In fr, this message translates to:
  /// **'Créez des listes de lecture de fichiers vidéos et audio et d\'images. Utilisez-les ou modifiez-les depuis l\'onglet « Étude individuelle ».'**
  String get message_coaching_playlists;

  /// No description provided for @message_coaching_publications_download.
  ///
  /// In fr, this message translates to:
  /// **'Pour voir les vidéos, téléchargez d\'abord chaque publication.'**
  String get message_coaching_publications_download;

  /// No description provided for @message_confirm_delete.
  ///
  /// In fr, this message translates to:
  /// **'Êtes-vous sûr de vouloir supprimer ?'**
  String get message_confirm_delete;

  /// No description provided for @message_confirm_stop_download.
  ///
  /// In fr, this message translates to:
  /// **'Souhaitez-vous arrêter le téléchargement ?'**
  String get message_confirm_stop_download;

  /// No description provided for @message_content_not_available.
  ///
  /// In fr, this message translates to:
  /// **'Ce contenu n’est pas disponible.'**
  String get message_content_not_available;

  /// No description provided for @message_content_not_available_in_selected_language.
  ///
  /// In fr, this message translates to:
  /// **'Certains contenus ne sont pas disponibles dans cette langue.'**
  String get message_content_not_available_in_selected_language;

  /// No description provided for @message_delete_failure_title.
  ///
  /// In fr, this message translates to:
  /// **'La suppression a échoué'**
  String get message_delete_failure_title;

  /// No description provided for @message_delete_publication_media.
  ///
  /// In fr, this message translates to:
  /// **'Cette publication contient un fichier de la rubrique « Multimédia ». Que souhaitez-vous supprimer ?'**
  String get message_delete_publication_media;

  /// No description provided for @message_delete_publication_media_multiple.
  ///
  /// In fr, this message translates to:
  /// **'Cette publication contient {count} fichiers de la rubrique « Multimédia ». Que souhaitez-vous supprimer ?'**
  String message_delete_publication_media_multiple(Object count);

  /// No description provided for @message_delete_publication_videos.
  ///
  /// In fr, this message translates to:
  /// **'Les vidéos de cette publication seront aussi supprimées.'**
  String get message_delete_publication_videos;

  /// No description provided for @message_discard_changes.
  ///
  /// In fr, this message translates to:
  /// **'Vos modifications ne sont pas sauvegardées.'**
  String get message_discard_changes;

  /// No description provided for @message_discard_changes_title.
  ///
  /// In fr, this message translates to:
  /// **'Annuler les modifications ?'**
  String get message_discard_changes_title;

  /// No description provided for @message_do_not_close_app.
  ///
  /// In fr, this message translates to:
  /// **'Ne pas fermer l\'application.'**
  String get message_do_not_close_app;

  /// No description provided for @message_download_complete.
  ///
  /// In fr, this message translates to:
  /// **'Téléchargement terminé'**
  String get message_download_complete;

  /// No description provided for @message_download_from_jworg.
  ///
  /// In fr, this message translates to:
  /// **'Allez sur la page correspondante de jw.org pour télécharger les fichiers.'**
  String get message_download_from_jworg;

  /// No description provided for @message_download_from_jworg_title.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger les fichiers depuis jw.org'**
  String get message_download_from_jworg_title;

  /// No description provided for @message_download_publications_for_meeting.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger les publications ci-dessus.'**
  String get message_download_publications_for_meeting;

  /// No description provided for @message_download_research_guide.
  ///
  /// In fr, this message translates to:
  /// **'Téléchargez la dernière version du Guide de recherche pour accéder aux références.'**
  String get message_download_research_guide;

  /// No description provided for @message_download_will_close_item.
  ///
  /// In fr, this message translates to:
  /// **'Le téléchargement fermera cette fenêtre.'**
  String get message_download_will_close_item;

  /// No description provided for @message_empty_audio.
  ///
  /// In fr, this message translates to:
  /// **'Aucun fichier audio.'**
  String get message_empty_audio;

  /// No description provided for @message_empty_pictures_videos.
  ///
  /// In fr, this message translates to:
  /// **'Pas d\'image ni de vidéo.'**
  String get message_empty_pictures_videos;

  /// No description provided for @message_file_cannot_open.
  ///
  /// In fr, this message translates to:
  /// **'Il n\'est pas possible d\'ouvrir ce fichier avec Everary.'**
  String get message_file_cannot_open;

  /// No description provided for @message_file_corrupted.
  ///
  /// In fr, this message translates to:
  /// **'« {filename} » ne peut pas être importé car il y a un problème avec le fichier. Téléchargez-le à nouveau.'**
  String message_file_corrupted(Object filename);

  /// No description provided for @message_file_corrupted_title.
  ///
  /// In fr, this message translates to:
  /// **'Fichier endommagé'**
  String get message_file_corrupted_title;

  /// No description provided for @message_file_fail_multiple.
  ///
  /// In fr, this message translates to:
  /// **'{number} fichiers n\'ont pas été importés'**
  String message_file_fail_multiple(Object number);

  /// No description provided for @message_file_failed.
  ///
  /// In fr, this message translates to:
  /// **'1 fichier n\'a pas été importé'**
  String get message_file_failed;

  /// No description provided for @message_file_found.
  ///
  /// In fr, this message translates to:
  /// **'Cet emplacement contient un autre fichier qui peut être importé dans Everary. Souhaitez-vous l\'importer maintenant ?'**
  String get message_file_found;

  /// No description provided for @message_file_found_multiple.
  ///
  /// In fr, this message translates to:
  /// **'Cet emplacement contient {number} autres fichiers qui peuvent être importés dans Everary. Souhaitez-vous les importer maintenant ?'**
  String message_file_found_multiple(Object number);

  /// No description provided for @message_file_found_title.
  ///
  /// In fr, this message translates to:
  /// **'Autres fichiers détectés'**
  String get message_file_found_title;

  /// No description provided for @message_file_import_complete.
  ///
  /// In fr, this message translates to:
  /// **'Importation terminée'**
  String get message_file_import_complete;

  /// No description provided for @message_file_import_fail.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier ne peut pas être importé'**
  String get message_file_import_fail;

  /// No description provided for @message_file_importing.
  ///
  /// In fr, this message translates to:
  /// **'1 fichier restant'**
  String get message_file_importing;

  /// No description provided for @message_file_importing_multiple.
  ///
  /// In fr, this message translates to:
  /// **'{number} fichiers restants'**
  String message_file_importing_multiple(Object number);

  /// No description provided for @message_file_importing_title.
  ///
  /// In fr, this message translates to:
  /// **'Importation des fichiers'**
  String get message_file_importing_title;

  /// No description provided for @message_file_importing_name.
  ///
  /// In fr, this message translates to:
  /// **'Importation du fichier {fileName} en cours…'**
  String message_file_importing_name(Object fileName);

  /// No description provided for @message_file_missing_pub.
  ///
  /// In fr, this message translates to:
  /// **'La publication correspondante est introuvable. Installez la publication « {symbol} » et réessayez. Si une autre publication fait référence à ce fichier, utilisez la fonction « Importer » pour sélectionner directement le fichier.'**
  String message_file_missing_pub(Object symbol);

  /// No description provided for @message_file_missing_pub_title.
  ///
  /// In fr, this message translates to:
  /// **'Publication manquante'**
  String get message_file_missing_pub_title;

  /// No description provided for @message_file_not_recognized.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier ne correspond à aucun contenu de Everary. Essayez d\'abord de télécharger une publication correspondante ou sélectionnez un autre fichier.'**
  String get message_file_not_recognized;

  /// No description provided for @message_file_not_recognized_title.
  ///
  /// In fr, this message translates to:
  /// **'Fichier non reconnu'**
  String get message_file_not_recognized_title;

  /// No description provided for @message_file_not_supported_title.
  ///
  /// In fr, this message translates to:
  /// **'Fichier non supporté'**
  String get message_file_not_supported_title;

  /// No description provided for @message_file_success.
  ///
  /// In fr, this message translates to:
  /// **'1 fichier a été vérifié et importé dans Everary'**
  String get message_file_success;

  /// No description provided for @message_file_success_multiple.
  ///
  /// In fr, this message translates to:
  /// **'{number} fichiers ont été vérifiés et importés dans Everary'**
  String message_file_success_multiple(Object number);

  /// No description provided for @message_file_unknown_type.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier n\'a pas pu être ouvert.'**
  String get message_file_unknown_type;

  /// No description provided for @message_file_wrong.
  ///
  /// In fr, this message translates to:
  /// **'Il y a un problème avec le nom du fichier'**
  String get message_file_wrong;

  /// No description provided for @message_file_wrong_title.
  ///
  /// In fr, this message translates to:
  /// **'Fichier erroné'**
  String get message_file_wrong_title;

  /// No description provided for @message_full_screen_left_swipe.
  ///
  /// In fr, this message translates to:
  /// **'Pour naviguer, glisser vers la droite.'**
  String get message_full_screen_left_swipe;

  /// No description provided for @message_full_screen_title.
  ///
  /// In fr, this message translates to:
  /// **'Mode « plein écran »'**
  String get message_full_screen_title;

  /// No description provided for @message_full_screen_top_swipe.
  ///
  /// In fr, this message translates to:
  /// **'Pour quitter le mode « plein écran », glisser vers le bas.'**
  String get message_full_screen_top_swipe;

  /// No description provided for @message_help_us_improve.
  ///
  /// In fr, this message translates to:
  /// **'Everary a rencontré un problème récemment. Souhaitez-vous nous envoyer des données de diagnostic ? Ces informations nous aident à maintenir les performances de l\'application.'**
  String get message_help_us_improve;

  /// No description provided for @message_help_us_improve_title.
  ///
  /// In fr, this message translates to:
  /// **'Aidez-nous à améliorer l\'application'**
  String get message_help_us_improve_title;

  /// No description provided for @message_import_jwlsl_playlist.
  ///
  /// In fr, this message translates to:
  /// **'Cette sauvegarde contient des listes de lecture créées dans l\'application Everary Sign Language. Importer ces listes de lecture ?'**
  String get message_import_jwlsl_playlist;

  /// No description provided for @message_install_failure.
  ///
  /// In fr, this message translates to:
  /// **'L’installation n’a pas pu se terminer.'**
  String get message_install_failure;

  /// No description provided for @message_install_failure_description.
  ///
  /// In fr, this message translates to:
  /// **'Everary ne peut pas installer cette publication. Merci de réessayer le téléchargement puis l\'installation.'**
  String get message_install_failure_description;

  /// No description provided for @message_install_failure_title.
  ///
  /// In fr, this message translates to:
  /// **'Le téléchargement a échoué'**
  String get message_install_failure_title;

  /// No description provided for @message_install_latest.
  ///
  /// In fr, this message translates to:
  /// **'Mettre à jour l\'application Everary pour installer cette publication.'**
  String get message_install_latest;

  /// No description provided for @message_install_media_extensions.
  ///
  /// In fr, this message translates to:
  /// **'Installez l\'extension d\'image HEIF et l\'extension de vidéo HEVC depuis le Microsoft Store.'**
  String get message_install_media_extensions;

  /// No description provided for @message_install_study_edition.
  ///
  /// In fr, this message translates to:
  /// **'Les marque-pages, les surlignages et les notes que vous avez dans la Traduction du monde nouveau seront déplacés dans l\'édition d\'étude.'**
  String get message_install_study_edition;

  /// No description provided for @message_install_study_edition_title.
  ///
  /// In fr, this message translates to:
  /// **'Installer l\'édition d\'étude'**
  String get message_install_study_edition_title;

  /// No description provided for @message_install_success_study_edition.
  ///
  /// In fr, this message translates to:
  /// **'Les notes et les surlignages que vous aviez dans la Traduction du monde nouveau ont été déplacés dans l\'édition d\'étude.'**
  String get message_install_success_study_edition;

  /// No description provided for @message_install_success_title.
  ///
  /// In fr, this message translates to:
  /// **'Installation réussie'**
  String get message_install_success_title;

  /// No description provided for @message_installing.
  ///
  /// In fr, this message translates to:
  /// **'Installation...'**
  String get message_installing;

  /// No description provided for @message_item_unavailable.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier n\'est pas disponible pour l\'instant. Essayez plus tard ou importez le fichier si vous l\'avez sur votre appareil.'**
  String get message_item_unavailable;

  /// No description provided for @message_item_unavailable_title.
  ///
  /// In fr, this message translates to:
  /// **'Élément non disponible'**
  String get message_item_unavailable_title;

  /// No description provided for @message_large_file_warning.
  ///
  /// In fr, this message translates to:
  /// **'La taille de ce fichier est de {size}. Il occupera beaucoup d\'espace de stockage sur votre appareil. Voulez-vous importer ce fichier ?'**
  String message_large_file_warning(Object size);

  /// No description provided for @message_large_file_warning_title.
  ///
  /// In fr, this message translates to:
  /// **'Fichier volumineux'**
  String get message_large_file_warning_title;

  /// No description provided for @message_media_starting_may_2016.
  ///
  /// In fr, this message translates to:
  /// **'Les contenus multimédias seront disponibles à partir de mai 2016.'**
  String get message_media_starting_may_2016;

  /// No description provided for @message_media_up_next.
  ///
  /// In fr, this message translates to:
  /// **'Suivant: {title}'**
  String message_media_up_next(Object title);

  /// No description provided for @message_migration_failure_study_edition.
  ///
  /// In fr, this message translates to:
  /// **'Les notes et les surlignages que vous aviez dans la Traduction du monde nouveau n\'ont pas été déplacés dans l\'édition d\'étude. Pour réessayer, supprimez l\'édition d\'étude et téléchargez-la de nouveau.'**
  String get message_migration_failure_study_edition;

  /// No description provided for @message_migration_failure_title.
  ///
  /// In fr, this message translates to:
  /// **'La migration a échoué'**
  String get message_migration_failure_title;

  /// No description provided for @message_migration_study_edition.
  ///
  /// In fr, this message translates to:
  /// **'Merci de patienter pendant le transfert de vos notes et de vos surlignages vers l\'édition d\'étude. Cela peut prendre du temps.'**
  String get message_migration_study_edition;

  /// No description provided for @message_missing_download_location.
  ///
  /// In fr, this message translates to:
  /// **'Dans les Paramètres, sélectionnez un emplacement de téléchargement.'**
  String get message_missing_download_location;

  /// No description provided for @message_missing_download_location_title.
  ///
  /// In fr, this message translates to:
  /// **'Téléchargement impossible'**
  String get message_missing_download_location_title;

  /// No description provided for @message_missing_download_location_windows_n.
  ///
  /// In fr, this message translates to:
  /// **'Aucun emplacement de téléchargement disponible.'**
  String get message_missing_download_location_windows_n;

  /// No description provided for @message_name_taken.
  ///
  /// In fr, this message translates to:
  /// **'Ce nom existe déjà.'**
  String get message_name_taken;

  /// No description provided for @message_no_audio_programs.
  ///
  /// In fr, this message translates to:
  /// **'Il n\'y a aucun contenu audio dans cette langue.'**
  String get message_no_audio_programs;

  /// No description provided for @message_no_content.
  ///
  /// In fr, this message translates to:
  /// **'Aucun contenu disponible'**
  String get message_no_content;

  /// No description provided for @message_no_lyrics.
  ///
  /// In fr, this message translates to:
  /// **'Aucune parole disponible'**
  String get message_no_lyrics;

  /// No description provided for @message_no_footnotes.
  ///
  /// In fr, this message translates to:
  /// **'Aucune note.'**
  String get message_no_footnotes;

  /// No description provided for @message_no_internet_audio.
  ///
  /// In fr, this message translates to:
  /// **'Connectez-vous à Internet pour vérifier si du contenu audio est disponible.'**
  String get message_no_internet_audio;

  /// No description provided for @message_no_internet_audio_programs.
  ///
  /// In fr, this message translates to:
  /// **'Connectez-vous à Internet pour voir les contenus audio disponibles.'**
  String get message_no_internet_audio_programs;

  /// No description provided for @message_no_internet_connection.
  ///
  /// In fr, this message translates to:
  /// **'Connectez-vous à Internet.'**
  String get message_no_internet_connection;

  /// No description provided for @message_no_internet_connection_title.
  ///
  /// In fr, this message translates to:
  /// **'Aucune connexion Internet'**
  String get message_no_internet_connection_title;

  /// No description provided for @message_no_internet_language.
  ///
  /// In fr, this message translates to:
  /// **'Connectez-vous à Internet pour voir toutes les langues disponibles.'**
  String get message_no_internet_language;

  /// No description provided for @message_no_internet_media.
  ///
  /// In fr, this message translates to:
  /// **'Connectez-vous à Internet pour voir les médias disponibles.'**
  String get message_no_internet_media;

  /// No description provided for @message_no_internet_meeting.
  ///
  /// In fr, this message translates to:
  /// **'Connectez-vous à Internet pour voir les programmes de réunions disponibles.'**
  String get message_no_internet_meeting;

  /// No description provided for @message_no_internet_publications.
  ///
  /// In fr, this message translates to:
  /// **'Connectez-vous à Internet pour voir les publications disponibles.'**
  String get message_no_internet_publications;

  /// No description provided for @message_no_internet_videos_media.
  ///
  /// In fr, this message translates to:
  /// **'Connectez-vous à Internet pour voir les vidéos disponibles.'**
  String get message_no_internet_videos_media;

  /// No description provided for @message_no_items_audios.
  ///
  /// In fr, this message translates to:
  /// **'Il n\'y a pas d\'audios disponibles dans cette langue.'**
  String get message_no_items_audios;

  /// No description provided for @message_no_items_publications.
  ///
  /// In fr, this message translates to:
  /// **'Il n\'y a pas de publications disponibles dans cette langue.'**
  String get message_no_items_publications;

  /// No description provided for @message_no_items_videos.
  ///
  /// In fr, this message translates to:
  /// **'Il n\'y a pas de vidéos disponibles dans cette langue.'**
  String get message_no_items_videos;

  /// No description provided for @message_no_marginal_references.
  ///
  /// In fr, this message translates to:
  /// **'Aucune référence marginale.'**
  String get message_no_marginal_references;

  /// No description provided for @message_no_media.
  ///
  /// In fr, this message translates to:
  /// **'Téléchargez des publications audio ou vidéo.'**
  String get message_no_media;

  /// No description provided for @message_no_media_items.
  ///
  /// In fr, this message translates to:
  /// **'Il n\'y a pas de nouveau média dans cette langue.'**
  String get message_no_media_items;

  /// No description provided for @message_no_media_title.
  ///
  /// In fr, this message translates to:
  /// **'Aucun média'**
  String get message_no_media_title;

  /// No description provided for @message_no_midweek_meeting_content.
  ///
  /// In fr, this message translates to:
  /// **'Aucun contenu pour la réunion de semaine pour cette date.'**
  String get message_no_midweek_meeting_content;

  /// No description provided for @message_no_weekend_meeting_content.
  ///
  /// In fr, this message translates to:
  /// **'Aucun contenu pour pour la réunions du weekend pour cette date.'**
  String get message_no_weekend_meeting_content;

  /// No description provided for @message_no_ministry_publications.
  ///
  /// In fr, this message translates to:
  /// **'Il n\'y a aucune publication pour la prédication dans cette langue.'**
  String get message_no_ministry_publications;

  /// No description provided for @message_no_notes.
  ///
  /// In fr, this message translates to:
  /// **'Vos notes apparaîtront ici.'**
  String get message_no_notes;

  /// No description provided for @message_no_other_bibles.
  ///
  /// In fr, this message translates to:
  /// **'Aucune autre Bible ne contient de texte à afficher pour ce chapitre.'**
  String get message_no_other_bibles;

  /// No description provided for @message_no_playlist_items.
  ///
  /// In fr, this message translates to:
  /// **'Aucun élément dans cette liste de lecture.'**
  String get message_no_playlist_items;

  /// No description provided for @message_no_playlists.
  ///
  /// In fr, this message translates to:
  /// **'Aucune liste de lecture.'**
  String get message_no_playlists;

  /// No description provided for @message_no_study_content.
  ///
  /// In fr, this message translates to:
  /// **'Aucun contenu d\'étude'**
  String get message_no_study_content;

  /// No description provided for @message_no_tags.
  ///
  /// In fr, this message translates to:
  /// **'Les éléments classés dans la catégorie « {name} » apparaîtront ici.'**
  String message_no_tags(Object name);

  /// No description provided for @message_no_topics_found.
  ///
  /// In fr, this message translates to:
  /// **'Aucun résultat.'**
  String get message_no_topics_found;

  /// No description provided for @message_no_verses_available.
  ///
  /// In fr, this message translates to:
  /// **'Aucune vidéo n\'est disponible pour ce livre de la Bible.'**
  String get message_no_verses_available;

  /// No description provided for @message_no_videos.
  ///
  /// In fr, this message translates to:
  /// **'Il n\'y a aucune vidéo dans cette langue.'**
  String get message_no_videos;

  /// No description provided for @message_no_wifi_connection.
  ///
  /// In fr, this message translates to:
  /// **'Cela peut entraîner des frais. Pour autoriser systématiquement le téléchargement en utilisant les données cellulaires allez dans les Paramètres. Souhaitez-vous quand même continuer ?'**
  String get message_no_wifi_connection;

  /// No description provided for @message_no_wifi_connection_missing_items.
  ///
  /// In fr, this message translates to:
  /// **'Certains éléments de la liste ne sont pas téléchargés et doivent être consultés en streaming. Cela peut entraîner des frais liés à la consommation de données cellulaires. Souhaitez-vous continuer ?'**
  String get message_no_wifi_connection_missing_items;

  /// No description provided for @message_not_enough_storage.
  ///
  /// In fr, this message translates to:
  /// **'La capacité de stockage est insuffisante pour télécharger la publication. Vous pouvez gérer le stockage dans les Paramètres.'**
  String get message_not_enough_storage;

  /// No description provided for @message_not_enough_storage_title.
  ///
  /// In fr, this message translates to:
  /// **'Capacité de stockage insuffisante'**
  String get message_not_enough_storage_title;

  /// No description provided for @message_offline_mode_enabled.
  ///
  /// In fr, this message translates to:
  /// **'Mode hors ligne activé'**
  String get message_offline_mode_enabled;

  /// No description provided for @message_offline_mode.
  ///
  /// In fr, this message translates to:
  /// **'L\'accès à Internet est désactivé sur Everary. Souhaitez-vous quand même continuer ?'**
  String get message_offline_mode;

  /// No description provided for @message_offline_mode_multiple_items.
  ///
  /// In fr, this message translates to:
  /// **'L\'accès à Internet est désactivé sur Everary. Certains médias ne sont pas téléchargés et devront être lus en ligne. Souhaitez-vous quand même continuer ?'**
  String get message_offline_mode_multiple_items;

  /// No description provided for @message_offline_terms.
  ///
  /// In fr, this message translates to:
  /// **'Everary n\'a pas pu charger ce document. Veuillez lire les conditions d\'utilisation à l\'adresse {url} sur un appareil disposant d\'une connexion Internet avant d\'accepter les conditions d\'utilisation.'**
  String message_offline_terms(Object url);

  /// No description provided for @message_permission_files.
  ///
  /// In fr, this message translates to:
  /// **'Pour ouvrir des fichiers à partir d\'autres applications, nous devons accéder à des répertoires de votre appareil.'**
  String get message_permission_files;

  /// No description provided for @message_permission_photos.
  ///
  /// In fr, this message translates to:
  /// **'Vous pouvez ainsi sauvegarder des images contenues dans les publications.'**
  String get message_permission_photos;

  /// No description provided for @message_permission_title.
  ///
  /// In fr, this message translates to:
  /// **'Demande d\'autorisation'**
  String get message_permission_title;

  /// No description provided for @message_personal_data_backup_confirmation.
  ///
  /// In fr, this message translates to:
  /// **'Êtes-vous sûr ? Nous vous recommandons de créer une sauvegarde pour pouvoir récupérer vos notes et surlignages plus tard.'**
  String get message_personal_data_backup_confirmation;

  /// No description provided for @message_personal_data_backup_found_description.
  ///
  /// In fr, this message translates to:
  /// **'Une sauvegarde de vos notes et surlignages perdus lors d\'une récente mise à jour a été conservée dans Everary. Que souhaitez-vous sauvegarder ?'**
  String get message_personal_data_backup_found_description;

  /// No description provided for @message_personal_data_backup_found_title.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde existante'**
  String get message_personal_data_backup_found_title;

  /// No description provided for @message_personal_data_delete_backup.
  ///
  /// In fr, this message translates to:
  /// **'Si vous avez tout ce dont vous avez besoin, vous pouvez supprimer la sauvegarde des notes et surlignages que vous aviez perdus. Vous ne pourrez plus les récupérer. Souhaitez-vous supprimer la sauvegarder ?'**
  String get message_personal_data_delete_backup;

  /// No description provided for @message_personal_data_not_enough_storage.
  ///
  /// In fr, this message translates to:
  /// **'Un problème est survenu et Everary ne peut pas s\'ouvrir. Il est possible que la capacité de stockage soit insuffisante.'**
  String get message_personal_data_not_enough_storage;

  /// No description provided for @message_personal_data_restore_internal_backup_description.
  ///
  /// In fr, this message translates to:
  /// **'Une sauvegarde de vos notes et surlignages perdus lors d\'une récente mise à jour a été conservée dans Everary. Souhaitez-vous restaurer cette sauvergarde ?'**
  String get message_personal_data_restore_internal_backup_description;

  /// No description provided for @message_personal_data_update_fail_description.
  ///
  /// In fr, this message translates to:
  /// **'Vos notes et surlignages ont été perdus au cours de la mise à jour de l\'application. Veuillez créer une sauvegarde pour que ces notes et surlignages soient conservés. Une future mise à jour de Everary devrait permettre de restaurer cette sauvegarde.'**
  String get message_personal_data_update_fail_description;

  /// No description provided for @message_personal_data_update_fail_title.
  ///
  /// In fr, this message translates to:
  /// **'Un problème est survenu...'**
  String get message_personal_data_update_fail_title;

  /// No description provided for @message_playing_pip.
  ///
  /// In fr, this message translates to:
  /// **'Lecture en mode image dans l\'image'**
  String get message_playing_pip;

  /// No description provided for @message_please_select_a_bible.
  ///
  /// In fr, this message translates to:
  /// **'Téléchargez une Bible pour commencer'**
  String get message_please_select_a_bible;

  /// No description provided for @message_privacy_settings.
  ///
  /// In fr, this message translates to:
  /// **'Afin que l\'application fonctionne sur votre appareil, certaines données essentielles doivent vous être transférées. De plus, pour vous offrir la meilleure expérience possible, nous recueillons des données sur l\'utilisation de cette application. Vous pouvez accepter ou refuser que nous recueillions ces données supplémentaires de diagnostic et d\'utilisation. En cliquant sur \"Accepter\", vous acceptez que nous utilisions ces données pour améliorer votre expérience et assurer le bon fonctionnement de l\'application. Aucune de ces données ne sera jamais vendue ou utilisée à des fins commerciales. Vous pouvez lire plus de détails sur notre utilisation des données et personnaliser vos paramètres à tout moment en cliquant sur \"Personnaliser\" ci-dessous ou en vous rendant sur la page des paramètres de cette application.'**
  String get message_privacy_settings;

  /// No description provided for @message_privacy_settings_title.
  ///
  /// In fr, this message translates to:
  /// **'Paramètres de confidentialité'**
  String get message_privacy_settings_title;

  /// No description provided for @message_publication_no_videos.
  ///
  /// In fr, this message translates to:
  /// **'Cette publication ne contient pas de vidéos. Elle peut être utilisée pour prendre en charge d\'autres fonctionnalités de l\'application.'**
  String get message_publication_no_videos;

  /// No description provided for @message_publication_unavailable.
  ///
  /// In fr, this message translates to:
  /// **'Cette publication n’est pas disponible actuellement. Merci de réessayer plus tard.'**
  String get message_publication_unavailable;

  /// No description provided for @message_publication_unavailable_title.
  ///
  /// In fr, this message translates to:
  /// **'Publication non disponible'**
  String get message_publication_unavailable_title;

  /// No description provided for @message_remove_tag.
  ///
  /// In fr, this message translates to:
  /// **'Cette action supprimera la catégorie « {name} » mais les notes ne seront pas supprimées.'**
  String message_remove_tag(Object name);

  /// No description provided for @message_request_timed_out_title.
  ///
  /// In fr, this message translates to:
  /// **'Le délai d’attente est dépassé'**
  String get message_request_timed_out_title;

  /// No description provided for @message_restore_a_backup_explanation.
  ///
  /// In fr, this message translates to:
  /// **'Les données de votre étude individuelle sur cet appareil seront écrasées'**
  String get message_restore_a_backup_explanation;

  /// No description provided for @message_restore_confirm_explanation.
  ///
  /// In fr, this message translates to:
  /// **'Les notes, catégories, éléments surlignés, favoris, marque-pages et listes de lecture sur cet appareil seront écrasés.'**
  String get message_restore_confirm_explanation;

  /// No description provided for @message_restore_confirm_explanation_playlists.
  ///
  /// In fr, this message translates to:
  /// **'Les listes de lecture sur cet appareil seront écrasées.'**
  String get message_restore_confirm_explanation_playlists;

  /// No description provided for @message_restore_confirm_explanation_updated.
  ///
  /// In fr, this message translates to:
  /// **'Les notes, catégories, éléments surlignés, favoris, marque-pages et listes de lecture sur cet appareil seront remplacés par la sauvegarde suivante :'**
  String get message_restore_confirm_explanation_updated;

  /// No description provided for @message_restore_failed.
  ///
  /// In fr, this message translates to:
  /// **'La restauration a échoué'**
  String get message_restore_failed;

  /// No description provided for @message_restore_failed_explanation.
  ///
  /// In fr, this message translates to:
  /// **'Il y a un problème avec le fichier de sauvegarde.'**
  String get message_restore_failed_explanation;

  /// No description provided for @message_restore_in_progress.
  ///
  /// In fr, this message translates to:
  /// **'Restauration en cours...'**
  String get message_restore_in_progress;

  /// No description provided for @message_restore_successful.
  ///
  /// In fr, this message translates to:
  /// **'Restauration réussie'**
  String get message_restore_successful;

  /// No description provided for @message_ruby_coaching_tip.
  ///
  /// In fr, this message translates to:
  /// **'Affichez les guides de prononciation pinyin et furigana du chinois et du japonais quand ils sont disponibles.'**
  String get message_ruby_coaching_tip;

  /// No description provided for @message_search_topics_publications.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher des sujets ou des publications'**
  String get message_search_topics_publications;

  /// No description provided for @message_second_window_closed.
  ///
  /// In fr, this message translates to:
  /// **'La fenêtre du deuxième écran a été fermée.'**
  String get message_second_window_closed;

  /// No description provided for @message_select_a_bible.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionner une Bible'**
  String get message_select_a_bible;

  /// No description provided for @message_select_video_size_title.
  ///
  /// In fr, this message translates to:
  /// **'Résolution'**
  String get message_select_video_size_title;

  /// No description provided for @message_selection_count.
  ///
  /// In fr, this message translates to:
  /// **'{count} publication(s) sélectionnée(s)'**
  String message_selection_count(Object count);

  /// No description provided for @message_setting_up.
  ///
  /// In fr, this message translates to:
  /// **'Des tâches sont en cours d\'exécution...'**
  String get message_setting_up;

  /// No description provided for @message_sideload_older_than_current.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier est plus ancien que la version actuellement téléchargée.'**
  String get message_sideload_older_than_current;

  /// No description provided for @message_sideload_overwrite.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier a mis à jour une version plus ancienne de « {title} ».'**
  String message_sideload_overwrite(Object title);

  /// No description provided for @message_sideload_unsupported_version.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier n\'est pas compatible avec cette version de Everary.'**
  String get message_sideload_unsupported_version;

  /// No description provided for @message_still_watching.
  ///
  /// In fr, this message translates to:
  /// **'Nous n’aimons pas diffuser une vidéo pour rien.'**
  String get message_still_watching;

  /// No description provided for @message_still_watching_title.
  ///
  /// In fr, this message translates to:
  /// **'Êtes-vous toujours là ?'**
  String get message_still_watching_title;

  /// No description provided for @message_support_code_invalid.
  ///
  /// In fr, this message translates to:
  /// **'Merci de vérifier votre code puis de réessayer.'**
  String get message_support_code_invalid;

  /// No description provided for @message_support_code_invalid_title.
  ///
  /// In fr, this message translates to:
  /// **'Code incorrect'**
  String get message_support_code_invalid_title;

  /// No description provided for @message_support_enter_code.
  ///
  /// In fr, this message translates to:
  /// **'Si vous avez un code de support, merci de l\'entrer pour bénéficier de l\'aide.'**
  String get message_support_enter_code;

  /// No description provided for @message_support_read_help.
  ///
  /// In fr, this message translates to:
  /// **'Trouver sur jw.org des réponses aux questions fréquentes concernant Everary.'**
  String get message_support_read_help;

  /// No description provided for @message_support_reset_confirmation.
  ///
  /// In fr, this message translates to:
  /// **'Êtes-vous sûr de vouloir désactiver la fonctionnalité d\'aide ?'**
  String get message_support_reset_confirmation;

  /// No description provided for @message_support_reset_confirmation_title.
  ///
  /// In fr, this message translates to:
  /// **'Fonctionnalité d\'aide'**
  String get message_support_reset_confirmation_title;

  /// No description provided for @message_tap_link.
  ///
  /// In fr, this message translates to:
  /// **'Touchez un lien.'**
  String get message_tap_link;

  /// No description provided for @message_tap_verse_number.
  ///
  /// In fr, this message translates to:
  /// **'Touchez un verset.'**
  String get message_tap_verse_number;

  /// No description provided for @message_terms_accept.
  ///
  /// In fr, this message translates to:
  /// **'En cliquant sur \"Accepter\", vous acceptez nos conditions d\'utilisation. Vous pouvez consulter nos conditions d\'utilisation et notre politique de confidentialité à tout moment sur la page Paramètres de cette application.'**
  String get message_terms_accept;

  /// No description provided for @message_terms_of_use.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez consulter nos conditions d\'utilisation. Vous devez les lire jusqu\'au bout avant de les accepter :'**
  String get message_terms_of_use;

  /// No description provided for @message_this_cannot_be_undone.
  ///
  /// In fr, this message translates to:
  /// **'La suppression sera définitive.'**
  String get message_this_cannot_be_undone;

  /// No description provided for @message_try_again_later.
  ///
  /// In fr, this message translates to:
  /// **'Merci de réessayer plus tard.'**
  String get message_try_again_later;

  /// No description provided for @message_unavailable_playlist_media.
  ///
  /// In fr, this message translates to:
  /// **'Téléchargez {title} et réessayez.'**
  String message_unavailable_playlist_media(Object title);

  /// No description provided for @message_uninstall_deletes_media.
  ///
  /// In fr, this message translates to:
  /// **'Si vous désinstallez l\'application, les fichiers téléchargés seront supprimés.'**
  String get message_uninstall_deletes_media;

  /// No description provided for @message_unrecognized_language_title.
  ///
  /// In fr, this message translates to:
  /// **'Langue non reconnue ({languageid})'**
  String message_unrecognized_language_title(Object languageid);

  /// No description provided for @message_update_android_webview.
  ///
  /// In fr, this message translates to:
  /// **'Pour que le contenu s\'affiche correctement, installer la dernière version d\'« Android System WebView » ou de « Google Chrome » depuis Google Play.'**
  String get message_update_android_webview;

  /// No description provided for @message_update_app.
  ///
  /// In fr, this message translates to:
  /// **'Une mise à jour de Everary est nécessaire pour recevoir de nouvelles publications.'**
  String get message_update_app;

  /// No description provided for @message_update_in_progress_title.
  ///
  /// In fr, this message translates to:
  /// **'Mise à jour en cours'**
  String get message_update_in_progress_title;

  /// No description provided for @message_update_os.
  ///
  /// In fr, this message translates to:
  /// **'La mise à jour de Everary requiert au minimum {version}.'**
  String message_update_os(Object version);

  /// No description provided for @message_update_os_description.
  ///
  /// In fr, this message translates to:
  /// **'Afin de préserver la sécurité et la fiabilité de Everary, une configuration minimale est requise pour exécuter l\'application. Si possible, mettez à jour votre appareil avec la dernière version du système d\'exploitation. Si votre appareil ne peut pas être mis à jour, vous pourrez utiliser l\'application encore un certain temps. Cependant, vous ne pourrez plus installer les dernières mises à jour de l\'application.'**
  String get message_update_os_description;

  /// No description provided for @message_update_os_title.
  ///
  /// In fr, this message translates to:
  /// **'Mise à jour système requise'**
  String get message_update_os_title;

  /// No description provided for @message_updated_item.
  ///
  /// In fr, this message translates to:
  /// **'Une mise à jour de cet élément est disponible.'**
  String get message_updated_item;

  /// No description provided for @message_updated_publication.
  ///
  /// In fr, this message translates to:
  /// **'Une mise à jour de cette publication est disponible.'**
  String get message_updated_publication;

  /// No description provided for @message_updated_video.
  ///
  /// In fr, this message translates to:
  /// **'Une mise à jour de cette vidéo est disponible.'**
  String get message_updated_video;

  /// No description provided for @message_updated_video_trim.
  ///
  /// In fr, this message translates to:
  /// **'Vous devez peut-être couper de nouveau cette vidéo.'**
  String get message_updated_video_trim;

  /// No description provided for @message_updated_video_trim_title.
  ///
  /// In fr, this message translates to:
  /// **'Vidéo mise à jour'**
  String get message_updated_video_trim_title;

  /// No description provided for @message_verse_not_present.
  ///
  /// In fr, this message translates to:
  /// **'Le verset sélectionné n’existe pas dans cette Bible.'**
  String get message_verse_not_present;

  /// No description provided for @message_verses_not_present.
  ///
  /// In fr, this message translates to:
  /// **'Les versets sélectionnés n’existent pas dans cette Bible.'**
  String get message_verses_not_present;

  /// No description provided for @message_video_import_incomplete.
  ///
  /// In fr, this message translates to:
  /// **'Vos vidéos téléchargées n\'ont pas toutes été transférées.'**
  String get message_video_import_incomplete;

  /// No description provided for @message_video_import_incomplete_titel.
  ///
  /// In fr, this message translates to:
  /// **'Importation vidéo incomplète'**
  String get message_video_import_incomplete_titel;

  /// No description provided for @message_video_playback_failed.
  ///
  /// In fr, this message translates to:
  /// **'Ce format de vidéo n’est pas compatible avec votre appareil.'**
  String get message_video_playback_failed;

  /// No description provided for @message_video_playback_failed_title.
  ///
  /// In fr, this message translates to:
  /// **'La lecture de cette vidéo a échoué'**
  String get message_video_playback_failed_title;

  /// No description provided for @message_welcome_to_everary.
  ///
  /// In fr, this message translates to:
  /// **'Bienvenue sur Everary'**
  String get message_welcome_to_everary;

  /// No description provided for @message_app_for_jehovah_witnesses.
  ///
  /// In fr, this message translates to:
  /// **'Une application pour la vie d\'un Témoin de Jéhovah'**
  String get message_app_for_jehovah_witnesses;

  /// No description provided for @message_download_daily_text.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger le Texte du jour de l\'année {year}'**
  String message_download_daily_text(Object year);

  /// No description provided for @message_whatsnew_add_favorites.
  ///
  /// In fr, this message translates to:
  /// **'Touchez le bouton « Autres fonctions » pour ajouter aux favoris'**
  String get message_whatsnew_add_favorites;

  /// No description provided for @message_whatsnew_audio_recordings.
  ///
  /// In fr, this message translates to:
  /// **'Écouter les enregistrements audio de la Bible ou d\'autres publications'**
  String get message_whatsnew_audio_recordings;

  /// No description provided for @message_whatsnew_bible_gem.
  ///
  /// In fr, this message translates to:
  /// **'Dans la Bible, utiliser l\'icône diamant dans le menu contextuel pour afficher tous les contenus d\'étude en lien avec un verset, dont les références du Guide de recherche.'**
  String get message_whatsnew_bible_gem;

  /// No description provided for @message_whatsnew_bookmarks.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrez un marque-page sur une sélection de texte.'**
  String get message_whatsnew_bookmarks;

  /// No description provided for @message_whatsnew_create_tags.
  ///
  /// In fr, this message translates to:
  /// **'Créez des catégories pour classer vos publications et vos notes.'**
  String get message_whatsnew_create_tags;

  /// No description provided for @message_whatsnew_download_media.
  ///
  /// In fr, this message translates to:
  /// **'Téléchargez des fichiers audio et vidéo associés à une publication.'**
  String get message_whatsnew_download_media;

  /// No description provided for @message_whatsnew_download_sorting.
  ///
  /// In fr, this message translates to:
  /// **'Triez les publications téléchargées de différentes manières'**
  String get message_whatsnew_download_sorting;

  /// No description provided for @message_whatsnew_highlight.
  ///
  /// In fr, this message translates to:
  /// **'Pour surligner : toucher l\'écran et glisser le doigt sur le texte.'**
  String get message_whatsnew_highlight;

  /// No description provided for @message_whatsnew_highlight_textselection.
  ///
  /// In fr, this message translates to:
  /// **'Surlignez du texte.'**
  String get message_whatsnew_highlight_textselection;

  /// No description provided for @message_whatsnew_home.
  ///
  /// In fr, this message translates to:
  /// **'La section Accueil affiche les publications que vous utilisez le plus souvent'**
  String get message_whatsnew_home;

  /// No description provided for @message_whatsnew_many_sign_languages.
  ///
  /// In fr, this message translates to:
  /// **'Vous pouvez maintenant télécharger des vidéos dans de nombreuses langues des signes !'**
  String get message_whatsnew_many_sign_languages;

  /// No description provided for @message_whatsnew_media.
  ///
  /// In fr, this message translates to:
  /// **'La section Multimédia permet d\'explorer les contenus audio et vidéo'**
  String get message_whatsnew_media;

  /// No description provided for @message_whatsnew_meetings.
  ///
  /// In fr, this message translates to:
  /// **'Voir les publications utilisées pendant les réunions'**
  String get message_whatsnew_meetings;

  /// No description provided for @message_whatsnew_noversion_title.
  ///
  /// In fr, this message translates to:
  /// **'Nouveautés de Everary'**
  String get message_whatsnew_noversion_title;

  /// No description provided for @message_whatsnew_playlists.
  ///
  /// In fr, this message translates to:
  /// **'Créez des listes de lecture contenant vos vidéos préférées.'**
  String get message_whatsnew_playlists;

  /// No description provided for @message_whatsnew_research_guide.
  ///
  /// In fr, this message translates to:
  /// **'Téléchargez le Guide de recherche pour voir apparaître des références utiles dans le volet d\'étude de la Bible.'**
  String get message_whatsnew_research_guide;

  /// No description provided for @message_whatsnew_sign_language.
  ///
  /// In fr, this message translates to:
  /// **'Des publications en langues des signes sont disponibles.'**
  String get message_whatsnew_sign_language;

  /// No description provided for @message_whatsnew_sign_language_migration.
  ///
  /// In fr, this message translates to:
  /// **'Attendez, s\'il vous plaît. Vos vidéos sont en train d\'être transférées sur la nouvelle version. Cela peut prendre du temps.'**
  String get message_whatsnew_sign_language_migration;

  /// No description provided for @message_whatsnew_stream.
  ///
  /// In fr, this message translates to:
  /// **'Possibilité de regarder en streaming ou de télécharger les vidéos ou les chansons.'**
  String get message_whatsnew_stream;

  /// No description provided for @message_whatsnew_stream_video.
  ///
  /// In fr, this message translates to:
  /// **'Regarder en streaming ou télécharger les vidéos.'**
  String get message_whatsnew_stream_video;

  /// No description provided for @message_whatsnew_study_edition.
  ///
  /// In fr, this message translates to:
  /// **'L\'édition d\'étude de la Traduction du monde nouveau est maintenant disponible !'**
  String get message_whatsnew_study_edition;

  /// No description provided for @message_whatsnew_take_notes.
  ///
  /// In fr, this message translates to:
  /// **'Créez des notes quand vous étudiez'**
  String get message_whatsnew_take_notes;

  /// No description provided for @message_whatsnew_tap_longpress.
  ///
  /// In fr, this message translates to:
  /// **'Pour regarder en streaming : touchez. Pour télécharger : appuyez longtemps ou faites un clic droit.'**
  String get message_whatsnew_tap_longpress;

  /// No description provided for @message_whatsnew_title.
  ///
  /// In fr, this message translates to:
  /// **'Quoi de neuf sur Everary {version} ?'**
  String message_whatsnew_title(Object version);

  /// No description provided for @messages_coaching_appearance_setting_description.
  ///
  /// In fr, this message translates to:
  /// **'L\'apparence claire ou sombre peut être selectionnée dans les Paramètres.'**
  String get messages_coaching_appearance_setting_description;

  /// No description provided for @messages_coaching_library_tab_description.
  ///
  /// In fr, this message translates to:
  /// **'Les onglets « Publications » et « Multimédia » ont été fusionnés en un nouvel onglet « Bibliothèque ».'**
  String get messages_coaching_library_tab_description;

  /// No description provided for @messages_convention_releases_prompt.
  ///
  /// In fr, this message translates to:
  /// **'Avez-vous déjà assisté à l\'assemblée régionale de cette année ?'**
  String get messages_convention_releases_prompt;

  /// No description provided for @messages_convention_releases_prompt_watched.
  ///
  /// In fr, this message translates to:
  /// **'As-tu déjà regardé l\'assemblée régionale de cette année?'**
  String get messages_convention_releases_prompt_watched;

  /// No description provided for @messages_convention_theme_2015.
  ///
  /// In fr, this message translates to:
  /// **'Imitons Jésus !'**
  String get messages_convention_theme_2015;

  /// No description provided for @messages_convention_theme_2016.
  ///
  /// In fr, this message translates to:
  /// **'Restons fidèles à Jéhovah !'**
  String get messages_convention_theme_2016;

  /// No description provided for @messages_convention_theme_2017.
  ///
  /// In fr, this message translates to:
  /// **'Ne renoncez pas !'**
  String get messages_convention_theme_2017;

  /// No description provided for @messages_convention_theme_2018.
  ///
  /// In fr, this message translates to:
  /// **'« Soyez courageux ! »'**
  String get messages_convention_theme_2018;

  /// No description provided for @messages_empty_downloads.
  ///
  /// In fr, this message translates to:
  /// **'Les publications que vous téléchargez s’afficheront ici.'**
  String get messages_empty_downloads;

  /// No description provided for @messages_empty_favorites.
  ///
  /// In fr, this message translates to:
  /// **'Vos favoris apparaîtront ici.'**
  String get messages_empty_favorites;

  /// No description provided for @messages_help_download_bibles.
  ///
  /// In fr, this message translates to:
  /// **'Pour télécharger d’autres traductions, allez dans la section Bible et touchez le bouton « Langues ».'**
  String get messages_help_download_bibles;

  /// No description provided for @messages_internal_publication.
  ///
  /// In fr, this message translates to:
  /// **'Il s’agit d’une publication à l’usage exclusif des assemblées des Témoins de Jéhovah, et non diffusée auprès du public.'**
  String get messages_internal_publication;

  /// No description provided for @messages_internal_publication_title.
  ///
  /// In fr, this message translates to:
  /// **'Continuer le téléchargement ?'**
  String get messages_internal_publication_title;

  /// No description provided for @messages_locked_sd_card.
  ///
  /// In fr, this message translates to:
  /// **'Votre appareil n\'autorise pas Everary à enregistrer des fichiers sur votre carte SD.'**
  String get messages_locked_sd_card;

  /// No description provided for @messages_no_new_publications.
  ///
  /// In fr, this message translates to:
  /// **'Il n’y a pas de nouvelles publications dans cette langue.'**
  String get messages_no_new_publications;

  /// No description provided for @messages_no_pending_updates.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les publications téléchargées sont à jour.'**
  String get messages_no_pending_updates;

  /// No description provided for @messages_tap_publication_type.
  ///
  /// In fr, this message translates to:
  /// **'Touchez une catégorie.'**
  String get messages_tap_publication_type;

  /// No description provided for @messages_turn_on_pip.
  ///
  /// In fr, this message translates to:
  /// **'Pour lire cette vidéo en mode « image dans l\'image », activer l\'option pour cette application.'**
  String get messages_turn_on_pip;

  /// No description provided for @navigation_home.
  ///
  /// In fr, this message translates to:
  /// **'Accueil'**
  String get navigation_home;

  /// No description provided for @navigation_bible.
  ///
  /// In fr, this message translates to:
  /// **'Bible'**
  String get navigation_bible;

  /// No description provided for @navigation_library.
  ///
  /// In fr, this message translates to:
  /// **'Bibliothèque'**
  String get navigation_library;

  /// No description provided for @navigation_workship.
  ///
  /// In fr, this message translates to:
  /// **'Culte'**
  String get navigation_workship;

  /// No description provided for @navigation_predication.
  ///
  /// In fr, this message translates to:
  /// **'Prédication'**
  String get navigation_predication;

  /// No description provided for @navigation_personal.
  ///
  /// In fr, this message translates to:
  /// **'Personnel'**
  String get navigation_personal;

  /// No description provided for @navigation_settings.
  ///
  /// In fr, this message translates to:
  /// **'Paramètres'**
  String get navigation_settings;

  /// No description provided for @navigation_favorites.
  ///
  /// In fr, this message translates to:
  /// **'Favoris'**
  String get navigation_favorites;

  /// No description provided for @navigation_frequently_used.
  ///
  /// In fr, this message translates to:
  /// **'Souvent Utilisé'**
  String get navigation_frequently_used;

  /// No description provided for @navigation_ministry.
  ///
  /// In fr, this message translates to:
  /// **'Panoplie d’enseignant'**
  String get navigation_ministry;

  /// No description provided for @navigation_whats_new.
  ///
  /// In fr, this message translates to:
  /// **'Nouveautés'**
  String get navigation_whats_new;

  /// No description provided for @navigation_online.
  ///
  /// In fr, this message translates to:
  /// **'En ligne'**
  String get navigation_online;

  /// No description provided for @navigation_official_website.
  ///
  /// In fr, this message translates to:
  /// **'Site Web Officiel'**
  String get navigation_official_website;

  /// No description provided for @navigation_online_broadcasting.
  ///
  /// In fr, this message translates to:
  /// **'JW Télédiffusion'**
  String get navigation_online_broadcasting;

  /// No description provided for @navigation_online_library.
  ///
  /// In fr, this message translates to:
  /// **'Bibliothèque en ligne'**
  String get navigation_online_library;

  /// No description provided for @navigation_online_donation.
  ///
  /// In fr, this message translates to:
  /// **'Dons'**
  String get navigation_online_donation;

  /// No description provided for @navigation_online_gitub.
  ///
  /// In fr, this message translates to:
  /// **'GitHub de Everary'**
  String get navigation_online_gitub;

  /// No description provided for @navigation_bible_reading.
  ///
  /// In fr, this message translates to:
  /// **'Ma lecture de la Bible'**
  String get navigation_bible_reading;

  /// No description provided for @navigation_workship_assembly_br.
  ///
  /// In fr, this message translates to:
  /// **'Assemblées de circonscription avec un représentant de la filiale'**
  String get navigation_workship_assembly_br;

  /// No description provided for @navigation_workship_assembly_co.
  ///
  /// In fr, this message translates to:
  /// **'Assemblées de circonscription avec le responsable de circonscription'**
  String get navigation_workship_assembly_co;

  /// No description provided for @navigation_workship_convention.
  ///
  /// In fr, this message translates to:
  /// **'Assemblée régionale'**
  String get navigation_workship_convention;

  /// No description provided for @navigation_workship_life_and_ministry.
  ///
  /// In fr, this message translates to:
  /// **'Réunion de semaine'**
  String get navigation_workship_life_and_ministry;

  /// No description provided for @navigation_workship_watchtower_study.
  ///
  /// In fr, this message translates to:
  /// **'Réunion du weekend'**
  String get navigation_workship_watchtower_study;

  /// No description provided for @navigation_workship_meetings.
  ///
  /// In fr, this message translates to:
  /// **'RÉUNIONS'**
  String get navigation_workship_meetings;

  /// No description provided for @navigation_workship_conventions.
  ///
  /// In fr, this message translates to:
  /// **'ASSEMBLÉES'**
  String get navigation_workship_conventions;

  /// No description provided for @navigation_drawer_content_description.
  ///
  /// In fr, this message translates to:
  /// **'Panneau de navigation'**
  String get navigation_drawer_content_description;

  /// No description provided for @navigation_meetings_assembly.
  ///
  /// In fr, this message translates to:
  /// **'Assemblée de circonscription'**
  String get navigation_meetings_assembly;

  /// No description provided for @navigation_meetings_assembly_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'ASSEMBLÉE DE CIRCONSCRIPTION'**
  String get navigation_meetings_assembly_uppercase;

  /// No description provided for @navigation_meetings_convention.
  ///
  /// In fr, this message translates to:
  /// **'Assemblée régionale'**
  String get navigation_meetings_convention;

  /// No description provided for @navigation_meetings_convention_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'ASSEMBLÉE RÉGIONALE'**
  String get navigation_meetings_convention_uppercase;

  /// No description provided for @navigation_meetings_life_and_ministry.
  ///
  /// In fr, this message translates to:
  /// **'Vie et ministère'**
  String get navigation_meetings_life_and_ministry;

  /// No description provided for @navigation_meetings_life_and_ministry_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'VIE ET MINISTÈRE'**
  String get navigation_meetings_life_and_ministry_uppercase;

  /// No description provided for @navigation_meetings_show_media.
  ///
  /// In fr, this message translates to:
  /// **'Voir les médias'**
  String get navigation_meetings_show_media;

  /// No description provided for @navigation_meetings_watchtower_study.
  ///
  /// In fr, this message translates to:
  /// **'Étude de La Tour de Garde'**
  String get navigation_meetings_watchtower_study;

  /// No description provided for @navigation_meetings_watchtower_study_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'ÉTUDE DE LA TOUR DE GARDE'**
  String get navigation_meetings_watchtower_study_uppercase;

  /// No description provided for @navigation_menu.
  ///
  /// In fr, this message translates to:
  /// **'Menu de navigation'**
  String get navigation_menu;

  /// No description provided for @navigation_notes_and_tag.
  ///
  /// In fr, this message translates to:
  /// **'Notes et Catégories'**
  String get navigation_notes_and_tag;

  /// No description provided for @navigation_personal_study.
  ///
  /// In fr, this message translates to:
  /// **'Étude individuelle'**
  String get navigation_personal_study;

  /// No description provided for @navigation_playlists.
  ///
  /// In fr, this message translates to:
  /// **'Listes de lecture'**
  String get navigation_playlists;

  /// No description provided for @navigation_publications.
  ///
  /// In fr, this message translates to:
  /// **'Publications'**
  String get navigation_publications;

  /// No description provided for @navigation_publications_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'PUBLICATIONS'**
  String get navigation_publications_uppercase;

  /// No description provided for @navigation_pubs_by_type.
  ///
  /// In fr, this message translates to:
  /// **'Par catégorie'**
  String get navigation_pubs_by_type;

  /// No description provided for @navigation_pubs_by_type_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'PAR CATÉGORIE'**
  String get navigation_pubs_by_type_uppercase;

  /// No description provided for @pub_attributes_archive.
  ///
  /// In fr, this message translates to:
  /// **'Publications plus anciennes'**
  String get pub_attributes_archive;

  /// No description provided for @pub_attributes_ao_form.
  ///
  /// In fr, this message translates to:
  /// **'Formulaire AO'**
  String get pub_attributes_ao_form;

  /// No description provided for @pub_attributes_assembly_hall.
  ///
  /// In fr, this message translates to:
  /// **'Salle d’assemblée'**
  String get pub_attributes_assembly_hall;

  /// No description provided for @pub_attributes_assembly_convention.
  ///
  /// In fr, this message translates to:
  /// **'Assemblée régionale et de circonscription'**
  String get pub_attributes_assembly_convention;

  /// No description provided for @pub_attributes_b_form.
  ///
  /// In fr, this message translates to:
  /// **'Formulaire B'**
  String get pub_attributes_b_form;

  /// No description provided for @pub_attributes_bethel.
  ///
  /// In fr, this message translates to:
  /// **'Béthel'**
  String get pub_attributes_bethel;

  /// No description provided for @pub_attributes_circuit_assembly.
  ///
  /// In fr, this message translates to:
  /// **'Assemblée de circonscription'**
  String get pub_attributes_circuit_assembly;

  /// No description provided for @pub_attributes_circuit_overseer.
  ///
  /// In fr, this message translates to:
  /// **'Responsable de circonscription'**
  String get pub_attributes_circuit_overseer;

  /// No description provided for @pub_attributes_congregation.
  ///
  /// In fr, this message translates to:
  /// **'Assemblée locale'**
  String get pub_attributes_congregation;

  /// No description provided for @pub_attributes_congregation_circuit_overseer.
  ///
  /// In fr, this message translates to:
  /// **'Assemblée locale et responsable de circonscription'**
  String get pub_attributes_congregation_circuit_overseer;

  /// No description provided for @pub_attributes_convention.
  ///
  /// In fr, this message translates to:
  /// **'Assemblée régionale'**
  String get pub_attributes_convention;

  /// No description provided for @pub_attributes_convention_invitation.
  ///
  /// In fr, this message translates to:
  /// **'Invitations à l\'assemblée régionale'**
  String get pub_attributes_convention_invitation;

  /// No description provided for @pub_attributes_ca_form.
  ///
  /// In fr, this message translates to:
  /// **'Formulaire CA'**
  String get pub_attributes_ca_form;

  /// No description provided for @pub_attributes_cn_form.
  ///
  /// In fr, this message translates to:
  /// **'Formulaire CN'**
  String get pub_attributes_cn_form;

  /// No description provided for @pub_attributes_co_form.
  ///
  /// In fr, this message translates to:
  /// **'Formulaire CO'**
  String get pub_attributes_co_form;

  /// No description provided for @pub_attributes_dc_form.
  ///
  /// In fr, this message translates to:
  /// **'Formulaire DC'**
  String get pub_attributes_dc_form;

  /// No description provided for @pub_attributes_design_construction.
  ///
  /// In fr, this message translates to:
  /// **'Développement-construction'**
  String get pub_attributes_design_construction;

  /// No description provided for @pub_attributes_drama.
  ///
  /// In fr, this message translates to:
  /// **'Représentations théâtrales'**
  String get pub_attributes_drama;

  /// No description provided for @pub_attributes_dramatic_bible_reading.
  ///
  /// In fr, this message translates to:
  /// **'Lectures bibliques théâtrales'**
  String get pub_attributes_dramatic_bible_reading;

  /// No description provided for @pub_attributes_envelope.
  ///
  /// In fr, this message translates to:
  /// **'Enveloppe'**
  String get pub_attributes_envelope;

  /// No description provided for @pub_attributes_examining_the_scriptures.
  ///
  /// In fr, this message translates to:
  /// **'Examinons les Écritures'**
  String get pub_attributes_examining_the_scriptures;

  /// No description provided for @pub_attributes_f_form.
  ///
  /// In fr, this message translates to:
  /// **'Formulaire F'**
  String get pub_attributes_f_form;

  /// No description provided for @pub_attributes_financial.
  ///
  /// In fr, this message translates to:
  /// **'Comptabilité'**
  String get pub_attributes_financial;

  /// No description provided for @pub_attributes_invitation.
  ///
  /// In fr, this message translates to:
  /// **'Invitations'**
  String get pub_attributes_invitation;

  /// No description provided for @pub_attributes_h_form.
  ///
  /// In fr, this message translates to:
  /// **'Formulaire H'**
  String get pub_attributes_h_form;

  /// No description provided for @pub_attributes_insert.
  ///
  /// In fr, this message translates to:
  /// **'Encart'**
  String get pub_attributes_insert;

  /// No description provided for @pub_attributes_kingdom_news.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelles du Royaume'**
  String get pub_attributes_kingdom_news;

  /// No description provided for @pub_attributes_large_print.
  ///
  /// In fr, this message translates to:
  /// **'Gros caractères'**
  String get pub_attributes_large_print;

  /// No description provided for @pub_attributes_m_form.
  ///
  /// In fr, this message translates to:
  /// **'Formulaire M'**
  String get pub_attributes_m_form;

  /// No description provided for @pub_attributes_medical.
  ///
  /// In fr, this message translates to:
  /// **'Médical'**
  String get pub_attributes_medical;

  /// No description provided for @pub_attributes_meetings.
  ///
  /// In fr, this message translates to:
  /// **'Réunions'**
  String get pub_attributes_meetings;

  /// No description provided for @pub_attributes_ministry.
  ///
  /// In fr, this message translates to:
  /// **'Ministère'**
  String get pub_attributes_ministry;

  /// No description provided for @pub_attributes_music.
  ///
  /// In fr, this message translates to:
  /// **'Musique'**
  String get pub_attributes_music;

  /// No description provided for @pub_attributes_ost.
  ///
  /// In fr, this message translates to:
  /// **'Bande originale'**
  String get pub_attributes_ost;

  /// No description provided for @pub_attributes_outline.
  ///
  /// In fr, this message translates to:
  /// **'Plan'**
  String get pub_attributes_outline;

  /// No description provided for @pub_attributes_pd_form.
  ///
  /// In fr, this message translates to:
  /// **'Formulaire PD'**
  String get pub_attributes_pd_form;

  /// No description provided for @pub_attributes_poster.
  ///
  /// In fr, this message translates to:
  /// **'Affiche'**
  String get pub_attributes_poster;

  /// No description provided for @pub_attributes_public.
  ///
  /// In fr, this message translates to:
  /// **'Édition publique'**
  String get pub_attributes_public;

  /// No description provided for @pub_attributes_reprint.
  ///
  /// In fr, this message translates to:
  /// **'Réimpression'**
  String get pub_attributes_reprint;

  /// No description provided for @pub_attributes_purchasing.
  ///
  /// In fr, this message translates to:
  /// **'Achats'**
  String get pub_attributes_purchasing;

  /// No description provided for @pub_attributes_safety.
  ///
  /// In fr, this message translates to:
  /// **'Sécurité'**
  String get pub_attributes_safety;

  /// No description provided for @pub_attributes_s_form.
  ///
  /// In fr, this message translates to:
  /// **'Formulaire S'**
  String get pub_attributes_s_form;

  /// No description provided for @pub_attributes_sad.
  ///
  /// In fr, this message translates to:
  /// **'Assemblée spéciale'**
  String get pub_attributes_sad;

  /// No description provided for @pub_attributes_script.
  ///
  /// In fr, this message translates to:
  /// **'Script'**
  String get pub_attributes_script;

  /// No description provided for @pub_attributes_schools.
  ///
  /// In fr, this message translates to:
  /// **'Écoles'**
  String get pub_attributes_schools;

  /// No description provided for @pub_attributes_sign_language.
  ///
  /// In fr, this message translates to:
  /// **'Langue des signes'**
  String get pub_attributes_sign_language;

  /// No description provided for @pub_attributes_simplified.
  ///
  /// In fr, this message translates to:
  /// **'Version facile'**
  String get pub_attributes_simplified;

  /// No description provided for @pub_attributes_study.
  ///
  /// In fr, this message translates to:
  /// **'Édition d’étude'**
  String get pub_attributes_study;

  /// No description provided for @pub_attributes_study_questions.
  ///
  /// In fr, this message translates to:
  /// **'Questions d\'étude'**
  String get pub_attributes_study_questions;

  /// No description provided for @pub_attributes_study_simplified.
  ///
  /// In fr, this message translates to:
  /// **'Édition d’étude (facile)'**
  String get pub_attributes_study_simplified;

  /// No description provided for @pub_attributes_t_form.
  ///
  /// In fr, this message translates to:
  /// **'Formulaire T'**
  String get pub_attributes_t_form;

  /// No description provided for @pub_attributes_to_form.
  ///
  /// In fr, this message translates to:
  /// **'Formulaire TO'**
  String get pub_attributes_to_form;

  /// No description provided for @pub_attributes_transcript.
  ///
  /// In fr, this message translates to:
  /// **'Transcription'**
  String get pub_attributes_transcript;

  /// No description provided for @pub_attributes_vocal_rendition.
  ///
  /// In fr, this message translates to:
  /// **'Version chantée'**
  String get pub_attributes_vocal_rendition;

  /// No description provided for @pub_attributes_web.
  ///
  /// In fr, this message translates to:
  /// **'Web'**
  String get pub_attributes_web;

  /// No description provided for @pub_attributes_writing_translation.
  ///
  /// In fr, this message translates to:
  /// **'Rédaction / traduction'**
  String get pub_attributes_writing_translation;

  /// No description provided for @pub_attributes_yearbook.
  ///
  /// In fr, this message translates to:
  /// **'Annuaires et rapports des années de service'**
  String get pub_attributes_yearbook;

  /// No description provided for @pub_type_audio_programs.
  ///
  /// In fr, this message translates to:
  /// **'Audios'**
  String get pub_type_audio_programs;

  /// No description provided for @pub_type_audio_programs_sign_language.
  ///
  /// In fr, this message translates to:
  /// **'Cantiques et films'**
  String get pub_type_audio_programs_sign_language;

  /// No description provided for @pub_type_audio_programs_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'AUDIOS'**
  String get pub_type_audio_programs_uppercase;

  /// No description provided for @pub_type_audio_programs_uppercase_sign_language.
  ///
  /// In fr, this message translates to:
  /// **'CANTIQUES ET FILMS'**
  String get pub_type_audio_programs_uppercase_sign_language;

  /// No description provided for @pub_type_awake.
  ///
  /// In fr, this message translates to:
  /// **'Réveillez-vous !'**
  String get pub_type_awake;

  /// No description provided for @pub_type_bibles.
  ///
  /// In fr, this message translates to:
  /// **'Bibles'**
  String get pub_type_bibles;

  /// No description provided for @pub_type_books.
  ///
  /// In fr, this message translates to:
  /// **'Livres'**
  String get pub_type_books;

  /// No description provided for @pub_type_broadcast_programs.
  ///
  /// In fr, this message translates to:
  /// **'Programmes de télédiffusion'**
  String get pub_type_broadcast_programs;

  /// No description provided for @pub_type_brochures_booklets.
  ///
  /// In fr, this message translates to:
  /// **'Brochures'**
  String get pub_type_brochures_booklets;

  /// No description provided for @pub_type_calendars.
  ///
  /// In fr, this message translates to:
  /// **'Calendriers'**
  String get pub_type_calendars;

  /// No description provided for @pub_type_curriculums.
  ///
  /// In fr, this message translates to:
  /// **'Écoles bibliques'**
  String get pub_type_curriculums;

  /// No description provided for @pub_type_forms.
  ///
  /// In fr, this message translates to:
  /// **'Formulaires'**
  String get pub_type_forms;

  /// No description provided for @pub_type_index.
  ///
  /// In fr, this message translates to:
  /// **'Index'**
  String get pub_type_index;

  /// No description provided for @pub_type_information_packets.
  ///
  /// In fr, this message translates to:
  /// **'Dossiers d’information'**
  String get pub_type_information_packets;

  /// No description provided for @pub_type_kingdom_ministry.
  ///
  /// In fr, this message translates to:
  /// **'Ministère du Royaume'**
  String get pub_type_kingdom_ministry;

  /// No description provided for @pub_type_letters.
  ///
  /// In fr, this message translates to:
  /// **'Courrier'**
  String get pub_type_letters;

  /// No description provided for @pub_type_manuals_guidelines.
  ///
  /// In fr, this message translates to:
  /// **'Instructions'**
  String get pub_type_manuals_guidelines;

  /// No description provided for @pub_type_meeting_workbook.
  ///
  /// In fr, this message translates to:
  /// **'Cahiers Vie et ministère'**
  String get pub_type_meeting_workbook;

  /// No description provided for @pub_type_other.
  ///
  /// In fr, this message translates to:
  /// **'Autres'**
  String get pub_type_other;

  /// No description provided for @pub_type_programs.
  ///
  /// In fr, this message translates to:
  /// **'Programmes'**
  String get pub_type_programs;

  /// No description provided for @pub_type_talks.
  ///
  /// In fr, this message translates to:
  /// **'Plans de discours'**
  String get pub_type_talks;

  /// No description provided for @pub_type_tour_items.
  ///
  /// In fr, this message translates to:
  /// **'Visite du Béthel'**
  String get pub_type_tour_items;

  /// No description provided for @pub_type_tracts.
  ///
  /// In fr, this message translates to:
  /// **'Tracts et invitations'**
  String get pub_type_tracts;

  /// No description provided for @pub_type_videos.
  ///
  /// In fr, this message translates to:
  /// **'Vidéos'**
  String get pub_type_videos;

  /// No description provided for @pub_type_videos_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'VIDÉOS'**
  String get pub_type_videos_uppercase;

  /// No description provided for @pub_type_watchtower.
  ///
  /// In fr, this message translates to:
  /// **'Tour de Garde'**
  String get pub_type_watchtower;

  /// No description provided for @pub_type_web.
  ///
  /// In fr, this message translates to:
  /// **'Rubriques'**
  String get pub_type_web;

  /// No description provided for @search_all_results.
  ///
  /// In fr, this message translates to:
  /// **'Tous les résultats'**
  String get search_all_results;

  /// No description provided for @search_bar_search.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher'**
  String get search_bar_search;

  /// No description provided for @search_commonly_used.
  ///
  /// In fr, this message translates to:
  /// **'Souvent cités'**
  String get search_commonly_used;

  /// No description provided for @search_match_exact_phrase.
  ///
  /// In fr, this message translates to:
  /// **'Expression exacte'**
  String get search_match_exact_phrase;

  /// No description provided for @search_menu_title.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher'**
  String get search_menu_title;

  /// No description provided for @search_prompt.
  ///
  /// In fr, this message translates to:
  /// **'Saisir une expression ou un numéro de page'**
  String get search_prompt;

  /// No description provided for @search_prompt_languages.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher une langue ({count})'**
  String search_prompt_languages(Object count);

  /// No description provided for @search_prompt_playlists.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher une liste de lecture ({count})'**
  String search_prompt_playlists(Object count);

  /// No description provided for @search_results_articles.
  ///
  /// In fr, this message translates to:
  /// **'Articles'**
  String get search_results_articles;

  /// No description provided for @search_results_none.
  ///
  /// In fr, this message translates to:
  /// **'Aucun résultat'**
  String get search_results_none;

  /// No description provided for @search_results_occurence.
  ///
  /// In fr, this message translates to:
  /// **'1 résultat'**
  String get search_results_occurence;

  /// No description provided for @search_results_occurences.
  ///
  /// In fr, this message translates to:
  /// **'{count} résultats'**
  String search_results_occurences(Object count);

  /// No description provided for @search_results_title.
  ///
  /// In fr, this message translates to:
  /// **'Résultats de la recherche'**
  String get search_results_title;

  /// No description provided for @search_results_title_with_query.
  ///
  /// In fr, this message translates to:
  /// **'Résultats pour « {query} »'**
  String search_results_title_with_query(Object query);

  /// No description provided for @search_suggestion_page_number_title.
  ///
  /// In fr, this message translates to:
  /// **'Page {number}, {title}'**
  String search_suggestion_page_number_title(Object number, Object title);

  /// No description provided for @search_suggestions.
  ///
  /// In fr, this message translates to:
  /// **'Suggestions'**
  String get search_suggestions;

  /// No description provided for @search_suggestions_page_number.
  ///
  /// In fr, this message translates to:
  /// **'Numéro de page'**
  String get search_suggestions_page_number;

  /// No description provided for @search_results_per_chronological.
  ///
  /// In fr, this message translates to:
  /// **'CHRONOLOGIQUE'**
  String get search_results_per_chronological;

  /// No description provided for @search_results_per_top_verses.
  ///
  /// In fr, this message translates to:
  /// **'LES PLUS CITÉS'**
  String get search_results_per_top_verses;

  /// No description provided for @search_results_per_occurences.
  ///
  /// In fr, this message translates to:
  /// **'OCCURENCES'**
  String get search_results_per_occurences;

  /// No description provided for @search_show_less.
  ///
  /// In fr, this message translates to:
  /// **'VOIR MOINS'**
  String get search_show_less;

  /// No description provided for @search_show_more.
  ///
  /// In fr, this message translates to:
  /// **'VOIR PLUS'**
  String get search_show_more;

  /// No description provided for @search_suggestions_recent.
  ///
  /// In fr, this message translates to:
  /// **'Récent'**
  String get search_suggestions_recent;

  /// No description provided for @search_suggestions_topics.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrages de référence'**
  String get search_suggestions_topics;

  /// No description provided for @search_suggestions_topics_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'OUVRAGES DE RÉFÉRENCE'**
  String get search_suggestions_topics_uppercase;

  /// No description provided for @searchview_clear_text_content_description.
  ///
  /// In fr, this message translates to:
  /// **'Effacer le texte'**
  String get searchview_clear_text_content_description;

  /// No description provided for @searchview_navigation_content_description.
  ///
  /// In fr, this message translates to:
  /// **'Retour'**
  String get searchview_navigation_content_description;

  /// No description provided for @selected.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionné'**
  String get selected;

  /// No description provided for @settings_about.
  ///
  /// In fr, this message translates to:
  /// **'À propos'**
  String get settings_about;

  /// No description provided for @settings_about_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'À PROPOS'**
  String get settings_about_uppercase;

  /// No description provided for @settings_acknowledgements.
  ///
  /// In fr, this message translates to:
  /// **'Remerciements'**
  String get settings_acknowledgements;

  /// No description provided for @settings_always.
  ///
  /// In fr, this message translates to:
  /// **'Toujours'**
  String get settings_always;

  /// No description provided for @settings_always_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'TOUJOURS'**
  String get settings_always_uppercase;

  /// No description provided for @settings_appearance.
  ///
  /// In fr, this message translates to:
  /// **'Apparence'**
  String get settings_appearance;

  /// No description provided for @settings_appearance_dark.
  ///
  /// In fr, this message translates to:
  /// **'Sombre'**
  String get settings_appearance_dark;

  /// No description provided for @settings_appearance_display.
  ///
  /// In fr, this message translates to:
  /// **'Affichage'**
  String get settings_appearance_display;

  /// No description provided for @settings_appearance_display_upper.
  ///
  /// In fr, this message translates to:
  /// **'AFFICHAGE'**
  String get settings_appearance_display_upper;

  /// No description provided for @settings_transparent_system_bars.
  ///
  /// In fr, this message translates to:
  /// **'Barres système transparentes'**
  String get settings_transparent_system_bars;

  /// No description provided for @settings_transparent_system_bars_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Rendre transparentes les barres système en haut et en bas.'**
  String get settings_transparent_system_bars_subtitle;

  /// No description provided for @settings_appearance_light.
  ///
  /// In fr, this message translates to:
  /// **'Claire'**
  String get settings_appearance_light;

  /// No description provided for @settings_appearance_system.
  ///
  /// In fr, this message translates to:
  /// **'Par défaut'**
  String get settings_appearance_system;

  /// No description provided for @settings_application_version.
  ///
  /// In fr, this message translates to:
  /// **'Version'**
  String get settings_application_version;

  /// No description provided for @settings_ask_every_time.
  ///
  /// In fr, this message translates to:
  /// **'Toujours demander'**
  String get settings_ask_every_time;

  /// No description provided for @settings_ask_every_time_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'TOUJOURS DEMANDER'**
  String get settings_ask_every_time_uppercase;

  /// No description provided for @settings_audio_player_controls.
  ///
  /// In fr, this message translates to:
  /// **'Commandes du lecteur audio'**
  String get settings_audio_player_controls;

  /// No description provided for @settings_auto_update_pubs.
  ///
  /// In fr, this message translates to:
  /// **'Mettre à jour les publications automatiquement'**
  String get settings_auto_update_pubs;

  /// No description provided for @settings_auto_update_pubs_wifi_only.
  ///
  /// In fr, this message translates to:
  /// **'Via le wifi uniquement'**
  String get settings_auto_update_pubs_wifi_only;

  /// No description provided for @settings_bad_windows_music_library.
  ///
  /// In fr, this message translates to:
  /// **'La Bibliothèque Musique n\'a pas de lieu d\'enregistrement défini. Dans l\'Explorateur, ouvrez les Propriétés de Bibliothèques\\Musique et définissez un lieu d\'enregistrement.'**
  String get settings_bad_windows_music_library;

  /// No description provided for @settings_bad_windows_video_library.
  ///
  /// In fr, this message translates to:
  /// **'La Bibliothèque Vidéos n\'a pas de lieu d\'enregistrement défini. Dans l\'Explorateur, ouvrez les Propriétés de Bibliothèques\\Vidéos et définissez un lieu d\'enregistrement.'**
  String get settings_bad_windows_video_library;

  /// No description provided for @settings_cache.
  ///
  /// In fr, this message translates to:
  /// **'Cache'**
  String get settings_cache;

  /// No description provided for @settings_cache_upper.
  ///
  /// In fr, this message translates to:
  /// **'CACHE'**
  String get settings_cache_upper;

  /// No description provided for @settings_catalog_date.
  ///
  /// In fr, this message translates to:
  /// **'Date du catalogue'**
  String get settings_catalog_date;

  /// No description provided for @settings_library_date.
  ///
  /// In fr, this message translates to:
  /// **'Date de la bibliothèque'**
  String get settings_library_date;

  /// No description provided for @settings_category_app_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'APPLICATION'**
  String get settings_category_app_uppercase;

  /// No description provided for @settings_category_download.
  ///
  /// In fr, this message translates to:
  /// **'Lecture et téléchargement'**
  String get settings_category_download;

  /// No description provided for @settings_category_download_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'LECTURE ET TÉLÉCHARGEMENT'**
  String get settings_category_download_uppercase;

  /// No description provided for @settings_category_legal.
  ///
  /// In fr, this message translates to:
  /// **'Mentions légales'**
  String get settings_category_legal;

  /// No description provided for @settings_category_legal_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'MENTIONS LÉGALES'**
  String get settings_category_legal_uppercase;

  /// No description provided for @settings_category_playlists_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'LISTES DE LECTURE'**
  String get settings_category_playlists_uppercase;

  /// No description provided for @settings_category_privacy_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Afin que l\'application fonctionne sur votre appareil, certaines données essentielles doivent vous être transférées. Aucune de ces données ne sera jamais vendue ou utilisée à des fins commerciales. Pour plus d\'informations, veuillez lire {settings_how_jwl_uses_your_data}.'**
  String settings_category_privacy_subtitle(
    Object settings_how_jwl_uses_your_data,
  );

  /// No description provided for @settings_default_end_action.
  ///
  /// In fr, this message translates to:
  /// **'Action de fin de lecture par défaut'**
  String get settings_default_end_action;

  /// No description provided for @settings_download_over_cellular.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger en utilisant les données cellulaires'**
  String get settings_download_over_cellular;

  /// No description provided for @settings_download_over_cellular_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Cela peut entraîner des frais.'**
  String get settings_download_over_cellular_subtitle;

  /// No description provided for @settings_how_jwl_uses_your_data.
  ///
  /// In fr, this message translates to:
  /// **'Comment Everary utilise vos données'**
  String get settings_how_jwl_uses_your_data;

  /// No description provided for @settings_languages.
  ///
  /// In fr, this message translates to:
  /// **'Langue'**
  String get settings_languages;

  /// No description provided for @settings_languages_upper.
  ///
  /// In fr, this message translates to:
  /// **'LANGUES'**
  String get settings_languages_upper;

  /// No description provided for @settings_language_app.
  ///
  /// In fr, this message translates to:
  /// **'Langue de l\'Application'**
  String get settings_language_app;

  /// No description provided for @settings_language_library.
  ///
  /// In fr, this message translates to:
  /// **'Langue de la Bibliothèque'**
  String get settings_language_library;

  /// No description provided for @settings_license.
  ///
  /// In fr, this message translates to:
  /// **'Contrat de licence'**
  String get settings_license;

  /// No description provided for @settings_license_agreement.
  ///
  /// In fr, this message translates to:
  /// **'Contrat de licence'**
  String get settings_license_agreement;

  /// No description provided for @settings_main_color.
  ///
  /// In fr, this message translates to:
  /// **'Couleur principale'**
  String get settings_main_color;

  /// No description provided for @settings_main_books_color.
  ///
  /// In fr, this message translates to:
  /// **'Couleur des livres de la Bible'**
  String get settings_main_books_color;

  /// No description provided for @settings_never.
  ///
  /// In fr, this message translates to:
  /// **'Jamais'**
  String get settings_never;

  /// No description provided for @settings_never_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'JAMAIS'**
  String get settings_never_uppercase;

  /// No description provided for @settings_notifications.
  ///
  /// In fr, this message translates to:
  /// **'Notifications et rappels'**
  String get settings_notifications;

  /// No description provided for @settings_notifications_upper.
  ///
  /// In fr, this message translates to:
  /// **'NOTIFICATIONS & RAPPELS'**
  String get settings_notifications_upper;

  /// No description provided for @settings_notifications_daily_text.
  ///
  /// In fr, this message translates to:
  /// **'Rappel du texte du jour'**
  String get settings_notifications_daily_text;

  /// No description provided for @settings_notifications_hour.
  ///
  /// In fr, this message translates to:
  /// **'Heure du rappel: {hour}'**
  String settings_notifications_hour(Object hour);

  /// No description provided for @settings_notifications_bible_reading.
  ///
  /// In fr, this message translates to:
  /// **'Rappel de la lecture de la bible'**
  String get settings_notifications_bible_reading;

  /// No description provided for @settings_notifications_download_file.
  ///
  /// In fr, this message translates to:
  /// **'Notifications de fichiers téléchargés'**
  String get settings_notifications_download_file;

  /// No description provided for @settings_notifications_download_file_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Une notification est envoyée chaque fois qu’un fichier est téléchargé.'**
  String get settings_notifications_download_file_subtitle;

  /// No description provided for @settings_offline_mode.
  ///
  /// In fr, this message translates to:
  /// **'Mode « hors ligne »'**
  String get settings_offline_mode;

  /// No description provided for @settings_offline_mode_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Économise des données en désactivant l\'accès à Internet sur Everary.'**
  String get settings_offline_mode_subtitle;

  /// No description provided for @settings_open_source_licenses.
  ///
  /// In fr, this message translates to:
  /// **'Licences Open Source'**
  String get settings_open_source_licenses;

  /// No description provided for @settings_play_video_second_display.
  ///
  /// In fr, this message translates to:
  /// **'Lire la vidéo sur le deuxième écran'**
  String get settings_play_video_second_display;

  /// No description provided for @settings_privacy.
  ///
  /// In fr, this message translates to:
  /// **'Confidentialité'**
  String get settings_privacy;

  /// No description provided for @settings_privacy_policy.
  ///
  /// In fr, this message translates to:
  /// **'Règles de confidentialité'**
  String get settings_privacy_policy;

  /// No description provided for @settings_privacy_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'CONFIDENTIALITÉ'**
  String get settings_privacy_uppercase;

  /// No description provided for @settings_send_diagnostic_data.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer des données de diagnostic'**
  String get settings_send_diagnostic_data;

  /// No description provided for @settings_send_diagnostic_data_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Nous aimerions recueillir des informations lorsque l\'application se bloque ou présente une erreur. Nous n\'utilisons ces données que pour assurer le bon fonctionnement de l\'application.'**
  String get settings_send_diagnostic_data_subtitle;

  /// No description provided for @settings_send_usage_data.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer les données d\'utilisation'**
  String get settings_send_usage_data;

  /// No description provided for @settings_send_usage_data_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Nous souhaitons recueillir des informations sur la façon dont vous utilisez et interagissez avec l\'application. Nous utilisons ces données uniquement pour améliorer l\'application, notamment sa conception, ses performances et sa stabilité.'**
  String get settings_send_usage_data_subtitle;

  /// No description provided for @settings_start_action.
  ///
  /// In fr, this message translates to:
  /// **'Action à l\'ouverture'**
  String get settings_start_action;

  /// No description provided for @settings_stop_all_downloads.
  ///
  /// In fr, this message translates to:
  /// **'Arrêter tous les téléchargements'**
  String get settings_stop_all_downloads;

  /// No description provided for @settings_storage_device.
  ///
  /// In fr, this message translates to:
  /// **'Mémoire interne'**
  String get settings_storage_device;

  /// No description provided for @settings_storage_external.
  ///
  /// In fr, this message translates to:
  /// **'Carte SD'**
  String get settings_storage_external;

  /// No description provided for @settings_storage_folder_title_audio_programs.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger les fichiers audio dans'**
  String get settings_storage_folder_title_audio_programs;

  /// No description provided for @settings_storage_folder_title_media.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger les fichiers sur'**
  String get settings_storage_folder_title_media;

  /// No description provided for @settings_storage_folder_title_videos.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger les fichiers vidéo dans'**
  String get settings_storage_folder_title_videos;

  /// No description provided for @settings_storage_free_space.
  ///
  /// In fr, this message translates to:
  /// **'{free} disponibles sur {total}'**
  String settings_storage_free_space(Object free, Object total);

  /// No description provided for @settings_stream_over_cellular.
  ///
  /// In fr, this message translates to:
  /// **'Lecture en utilisant les données cellulaires'**
  String get settings_stream_over_cellular;

  /// No description provided for @settings_subtitles.
  ///
  /// In fr, this message translates to:
  /// **'Sous-titres'**
  String get settings_subtitles;

  /// No description provided for @settings_subtitles_not_available.
  ///
  /// In fr, this message translates to:
  /// **'Non disponibles'**
  String get settings_subtitles_not_available;

  /// No description provided for @settings_suggestions.
  ///
  /// In fr, this message translates to:
  /// **'Suggestions & Bugs'**
  String get settings_suggestions;

  /// No description provided for @settings_suggestions_upper.
  ///
  /// In fr, this message translates to:
  /// **'SUGGESTIONS & BUGS'**
  String get settings_suggestions_upper;

  /// No description provided for @settings_suggestions_send.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer une suggestion'**
  String get settings_suggestions_send;

  /// No description provided for @settings_suggestions_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Écrivez votre suggestion dans un champ qui sera automatiquement envoyé au développeur.'**
  String get settings_suggestions_subtitle;

  /// No description provided for @settings_bugs_send.
  ///
  /// In fr, this message translates to:
  /// **'Décrire un bug rencontré'**
  String get settings_bugs_send;

  /// No description provided for @settings_bugs_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Décrivez votre bug dans un champ qui sera automatiquement envoyé au développeur.'**
  String get settings_bugs_subtitle;

  /// No description provided for @settings_support.
  ///
  /// In fr, this message translates to:
  /// **'Aide'**
  String get settings_support;

  /// No description provided for @settings_terms_of_use.
  ///
  /// In fr, this message translates to:
  /// **'Conditions d’utilisation'**
  String get settings_terms_of_use;

  /// No description provided for @settings_userdata.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde'**
  String get settings_userdata;

  /// No description provided for @settings_userdata_upper.
  ///
  /// In fr, this message translates to:
  /// **'SAUVEGARDE'**
  String get settings_userdata_upper;

  /// No description provided for @settings_userdata_import.
  ///
  /// In fr, this message translates to:
  /// **'Importer une sauvegarde'**
  String get settings_userdata_import;

  /// No description provided for @settings_userdata_export.
  ///
  /// In fr, this message translates to:
  /// **'Exporter la sauvegarde'**
  String get settings_userdata_export;

  /// No description provided for @settings_userdata_reset.
  ///
  /// In fr, this message translates to:
  /// **'Réinitialiser cette sauvegarde'**
  String get settings_userdata_reset;

  /// No description provided for @settings_userdata_export_jwlibrary.
  ///
  /// In fr, this message translates to:
  /// **'Exporter les données utilisateur vers JW Library'**
  String get settings_userdata_export_jwlibrary;

  /// No description provided for @settings_video_display.
  ///
  /// In fr, this message translates to:
  /// **'Deuxième écran'**
  String get settings_video_display;

  /// No description provided for @settings_video_display_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'DEUXIÈME ÉCRAN'**
  String get settings_video_display_uppercase;

  /// No description provided for @message_download_publication.
  ///
  /// In fr, this message translates to:
  /// **'Souhaitez-vous télécharger « {publicationTitle} » ?'**
  String message_download_publication(Object publicationTitle);

  /// No description provided for @message_import_data.
  ///
  /// In fr, this message translates to:
  /// **'Importation des données de l\'app en cours…'**
  String get message_import_data;

  /// No description provided for @label_sort_title_asc.
  ///
  /// In fr, this message translates to:
  /// **'Titre (A-Z)'**
  String get label_sort_title_asc;

  /// No description provided for @label_sort_title_desc.
  ///
  /// In fr, this message translates to:
  /// **'Titre (Z-A)'**
  String get label_sort_title_desc;

  /// No description provided for @label_sort_year_asc.
  ///
  /// In fr, this message translates to:
  /// **'Année (Plus ancien)'**
  String get label_sort_year_asc;

  /// No description provided for @label_sort_year_desc.
  ///
  /// In fr, this message translates to:
  /// **'Année (Plus récent)'**
  String get label_sort_year_desc;

  /// No description provided for @label_sort_symbol_asc.
  ///
  /// In fr, this message translates to:
  /// **'Symbole (A-Z)'**
  String get label_sort_symbol_asc;

  /// No description provided for @label_sort_symbol_desc.
  ///
  /// In fr, this message translates to:
  /// **'Symbole (Z-A)'**
  String get label_sort_symbol_desc;

  /// No description provided for @message_delete_publication.
  ///
  /// In fr, this message translates to:
  /// **'Publication supprimée'**
  String get message_delete_publication;

  /// No description provided for @message_update_cancel.
  ///
  /// In fr, this message translates to:
  /// **'Mis à jour annulée'**
  String get message_update_cancel;

  /// No description provided for @message_download_cancel.
  ///
  /// In fr, this message translates to:
  /// **'Téléchargement annulé'**
  String get message_download_cancel;

  /// No description provided for @message_item_download_title.
  ///
  /// In fr, this message translates to:
  /// **'« {title} » n\'est pas téléchargé'**
  String message_item_download_title(Object title);

  /// No description provided for @message_item_download.
  ///
  /// In fr, this message translates to:
  /// **'Souhaitez-vous télécharger « {title} » ?'**
  String message_item_download(Object title);

  /// No description provided for @message_meeting_week_download_title.
  ///
  /// In fr, this message translates to:
  /// **'Semaine du {start} au {end} non téléchargée'**
  String message_meeting_week_download_title(Object end, Object start);

  /// No description provided for @message_meeting_week_download.
  ///
  /// In fr, this message translates to:
  /// **'Cette semaine fait partie de « {title} ». Souhaitez-vous télécharger cette publication pour la consulter ?'**
  String message_meeting_week_download(Object title);

  /// No description provided for @message_item_downloading.
  ///
  /// In fr, this message translates to:
  /// **'Téléchargement de « {title} »'**
  String message_item_downloading(Object title);

  /// No description provided for @message_confirm_userdata_reset_title.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer la réinitialisation'**
  String get message_confirm_userdata_reset_title;

  /// No description provided for @message_confirm_userdata_reset.
  ///
  /// In fr, this message translates to:
  /// **'Voulez-vous vraiment réinitialiser cette sauvegarde ? Vous perdrez toutes vos données de votre étude individuelle. Cette action est irréversible.'**
  String get message_confirm_userdata_reset;

  /// No description provided for @message_exporting_userdata.
  ///
  /// In fr, this message translates to:
  /// **'Exportation des données en cours...'**
  String get message_exporting_userdata;

  /// No description provided for @message_delete_userdata_title.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde supprimée'**
  String get message_delete_userdata_title;

  /// No description provided for @message_delete_userdata.
  ///
  /// In fr, this message translates to:
  /// **'La sauvegarde a bien été supprimée.'**
  String get message_delete_userdata;

  /// No description provided for @message_file_not_supported_1_extension.
  ///
  /// In fr, this message translates to:
  /// **'Le fichier doit avoir une extension {extention}.'**
  String message_file_not_supported_1_extension(Object extention);

  /// No description provided for @message_file_not_supported_2_extensions.
  ///
  /// In fr, this message translates to:
  /// **'Le fichier doit avoir une extension {exention1} ou {extention2}.'**
  String message_file_not_supported_2_extensions(
    Object exention1,
    Object extention2,
  );

  /// No description provided for @message_file_not_supported_multiple_extensions.
  ///
  /// In fr, this message translates to:
  /// **'Le fichier doit avoir l\'une des extensions suivantes : {extensions}.'**
  String message_file_not_supported_multiple_extensions(Object extensions);

  /// No description provided for @message_file_error_title.
  ///
  /// In fr, this message translates to:
  /// **'Erreur avec le fichier'**
  String get message_file_error_title;

  /// No description provided for @message_file_error.
  ///
  /// In fr, this message translates to:
  /// **'Le fichier {extension} sélectionné est corrompu ou invalide. Veuillez vérifier le fichier et réessayer.'**
  String message_file_error(Object extension);

  /// No description provided for @message_publication_invalid_title.
  ///
  /// In fr, this message translates to:
  /// **'Mauvaise publication'**
  String get message_publication_invalid_title;

  /// No description provided for @message_publication_invalid.
  ///
  /// In fr, this message translates to:
  /// **'Le fichier .jwpub sélectionné ne correspond pas à la publication requise. Veuillez choisir une publication avec pour symbol « {symbol} ».'**
  String message_publication_invalid(Object symbol);

  /// No description provided for @message_import_playlist_successful.
  ///
  /// In fr, this message translates to:
  /// **'Importation de la liste de lecture réussi.'**
  String get message_import_playlist_successful;

  /// No description provided for @message_userdata_reseting.
  ///
  /// In fr, this message translates to:
  /// **'Réinitialisation de la sauvegarde en cours…'**
  String get message_userdata_reseting;

  /// No description provided for @message_download_in_progress.
  ///
  /// In fr, this message translates to:
  /// **'Téléchargement en cours...'**
  String get message_download_in_progress;

  /// No description provided for @label_tag_notes.
  ///
  /// In fr, this message translates to:
  /// **'{count} notes'**
  String label_tag_notes(Object count);

  /// No description provided for @label_tags_and_notes.
  ///
  /// In fr, this message translates to:
  /// **'{count1} catégories et {count2} notes'**
  String label_tags_and_notes(Object count1, Object count2);

  /// No description provided for @message_delete_playlist_title.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer la liste de lecture'**
  String get message_delete_playlist_title;

  /// No description provided for @message_delete_playlist.
  ///
  /// In fr, this message translates to:
  /// **'Cette action supprimera définitivement la liste de lecture « {name} ».'**
  String message_delete_playlist(Object name);

  /// No description provided for @message_delete_item.
  ///
  /// In fr, this message translates to:
  /// **'« {item} » a été supprimé'**
  String message_delete_item(Object item);

  /// No description provided for @message_app_up_to_date.
  ///
  /// In fr, this message translates to:
  /// **' Aucune mise à jour disponible (version actuelle: {currentVersion})'**
  String message_app_up_to_date(Object currentVersion);

  /// No description provided for @message_app_update_available.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle version disponible'**
  String get message_app_update_available;

  /// No description provided for @message_whats_new.
  ///
  /// In fr, this message translates to:
  /// **'Nouveautés de la version {version}'**
  String message_whats_new(Object version);

  /// No description provided for @label_next_meeting.
  ///
  /// In fr, this message translates to:
  /// **'PROCHAINE RÉUNION'**
  String get label_next_meeting;

  /// No description provided for @label_date_next_meeting.
  ///
  /// In fr, this message translates to:
  /// **'{date} à {hour}:{minute}'**
  String label_date_next_meeting(Object date, Object hour, Object minute);

  /// No description provided for @label_workship_public_talk_choosing.
  ///
  /// In fr, this message translates to:
  /// **'Choisir le numéro de discours ici...'**
  String get label_workship_public_talk_choosing;

  /// No description provided for @action_public_talk_replace.
  ///
  /// In fr, this message translates to:
  /// **'Remplacer le discours'**
  String get action_public_talk_replace;

  /// No description provided for @action_public_talk_choose.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un discours'**
  String get action_public_talk_choose;

  /// No description provided for @action_public_talk_remove.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer le discours'**
  String get action_public_talk_remove;

  /// No description provided for @action_congregations.
  ///
  /// In fr, this message translates to:
  /// **'Assemblées Locales'**
  String get action_congregations;

  /// No description provided for @congregations_edit_title.
  ///
  /// In fr, this message translates to:
  /// **'Modifier l\'assemblée locale'**
  String get congregations_edit_title;

  /// No description provided for @congregations_name.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get congregations_name;

  /// No description provided for @congregations_midweek.
  ///
  /// In fr, this message translates to:
  /// **'Semaine : {day} à {time}'**
  String congregations_midweek(Object day, Object time);

  /// No description provided for @congregations_weekend.
  ///
  /// In fr, this message translates to:
  /// **'Week-end : {day} à {time}'**
  String congregations_weekend(Object day, Object time);

  /// No description provided for @congregations_go_there.
  ///
  /// In fr, this message translates to:
  /// **'Y aller'**
  String get congregations_go_there;

  /// No description provided for @congregations_all_updated.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les assemblées ont été mises à jour.'**
  String get congregations_all_updated;

  /// No description provided for @action_meeting_management.
  ///
  /// In fr, this message translates to:
  /// **'Planning des Réunions'**
  String get action_meeting_management;

  /// No description provided for @action_brothers_and_sisters.
  ///
  /// In fr, this message translates to:
  /// **'Frères et Sœurs'**
  String get action_brothers_and_sisters;

  /// No description provided for @action_blocking_horizontally_mode.
  ///
  /// In fr, this message translates to:
  /// **'Blocage Horizontal'**
  String get action_blocking_horizontally_mode;

  /// No description provided for @action_qr_code.
  ///
  /// In fr, this message translates to:
  /// **'Générer un code QR'**
  String get action_qr_code;

  /// No description provided for @action_scan_qr_code.
  ///
  /// In fr, this message translates to:
  /// **'Scanner un Code QR'**
  String get action_scan_qr_code;

  /// No description provided for @settings_page_transition.
  ///
  /// In fr, this message translates to:
  /// **'Transition des pages'**
  String get settings_page_transition;

  /// No description provided for @settings_page_transition_bottom.
  ///
  /// In fr, this message translates to:
  /// **'Transition par le bas'**
  String get settings_page_transition_bottom;

  /// No description provided for @settings_page_transition_right.
  ///
  /// In fr, this message translates to:
  /// **'Transition par la droite'**
  String get settings_page_transition_right;

  /// No description provided for @label_research_all.
  ///
  /// In fr, this message translates to:
  /// **'TOUT'**
  String get label_research_all;

  /// No description provided for @label_research_wol.
  ///
  /// In fr, this message translates to:
  /// **'WOL'**
  String get label_research_wol;

  /// No description provided for @label_research_bible.
  ///
  /// In fr, this message translates to:
  /// **'BIBLE'**
  String get label_research_bible;

  /// No description provided for @label_research_verses.
  ///
  /// In fr, this message translates to:
  /// **'VERSETS'**
  String get label_research_verses;

  /// No description provided for @label_research_images.
  ///
  /// In fr, this message translates to:
  /// **'IMAGES'**
  String get label_research_images;

  /// No description provided for @label_research_notes.
  ///
  /// In fr, this message translates to:
  /// **'NOTES'**
  String get label_research_notes;

  /// No description provided for @label_research_inputs_fields.
  ///
  /// In fr, this message translates to:
  /// **'CHAMPS'**
  String get label_research_inputs_fields;

  /// No description provided for @label_research_wikipedia.
  ///
  /// In fr, this message translates to:
  /// **'WIKIPÉDIA'**
  String get label_research_wikipedia;

  /// No description provided for @meps_language.
  ///
  /// In fr, this message translates to:
  /// **'F'**
  String get meps_language;

  /// No description provided for @label_icon_commentary.
  ///
  /// In fr, this message translates to:
  /// **'Note d\'étude'**
  String get label_icon_commentary;

  /// No description provided for @label_verses_side_by_side.
  ///
  /// In fr, this message translates to:
  /// **'Versets côte à côte'**
  String get label_verses_side_by_side;

  /// No description provided for @message_verses_side_by_side.
  ///
  /// In fr, this message translates to:
  /// **'Afficher les deux premières traductions côte à côte'**
  String get message_verses_side_by_side;

  /// No description provided for @settings_menu_display_upper.
  ///
  /// In fr, this message translates to:
  /// **'MENU'**
  String get settings_menu_display_upper;

  /// No description provided for @settings_show_publication_description.
  ///
  /// In fr, this message translates to:
  /// **'Afficher la description des publications'**
  String get settings_show_publication_description;

  /// No description provided for @settings_show_publication_description_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Afficher la description qui a sur le site internet en dessous du titre.'**
  String get settings_show_publication_description_subtitle;

  /// No description provided for @settings_show_document_description.
  ///
  /// In fr, this message translates to:
  /// **'Afficher la description pour les documents'**
  String get settings_show_document_description;

  /// No description provided for @settings_show_document_description_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Afficher la description qui a sur le site internet en dessous des documents'**
  String get settings_show_document_description_subtitle;

  /// No description provided for @settings_menu_auto_open_single_document.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir directement le document'**
  String get settings_menu_auto_open_single_document;

  /// No description provided for @settings_menu_auto_open_single_document_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Si un seul document est présent, l\'ouvrir sans afficher le menu.'**
  String get settings_menu_auto_open_single_document_subtitle;

  /// No description provided for @settings_display_preferences_upper.
  ///
  /// In fr, this message translates to:
  /// **'AFFICHAGE'**
  String get settings_display_preferences_upper;

  /// No description provided for @settings_show_preaching_tab.
  ///
  /// In fr, this message translates to:
  /// **'Afficher l\'onglet Prédication'**
  String get settings_show_preaching_tab;

  /// No description provided for @settings_show_preaching_tab_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Afficher ou masquer l\'onglet Prédication dans la barre de navigation.'**
  String get settings_show_preaching_tab_subtitle;

  /// No description provided for @settings_first_dialog_docked.
  ///
  /// In fr, this message translates to:
  /// **'Première fenêtre bloquée en bas'**
  String get settings_first_dialog_docked;

  /// No description provided for @settings_first_dialog_docked_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'En portrait, la première fenêtre (versets, notes…) est ancrée en bas de l\'écran et se déploie vers le haut. Sinon, elle reste une fenêtre flottante. À rouvrir pour appliquer.'**
  String get settings_first_dialog_docked_subtitle;

  /// No description provided for @settings_new_design.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau design (bêta)'**
  String get settings_new_design;

  /// No description provided for @settings_new_design_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Essayer le nouvel affichage de l\'application. Il sera activé par défaut en janvier.'**
  String get settings_new_design_subtitle;

  /// No description provided for @settings_appearance_frequently_used.
  ///
  /// In fr, this message translates to:
  /// **'Publications souvent utilisées'**
  String get settings_appearance_frequently_used;

  /// No description provided for @settings_appearance_frequently_used_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Afficher les publications les plus utilisées sur la page d\'accueil en dessous de la section « Favoris »'**
  String get settings_appearance_frequently_used_subtitle;

  /// No description provided for @action_all_selection.
  ///
  /// In fr, this message translates to:
  /// **'Tout sélectionner'**
  String get action_all_selection;

  /// No description provided for @action_translate.
  ///
  /// In fr, this message translates to:
  /// **'Traduire'**
  String get action_translate;

  /// No description provided for @action_open_in_everary.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir dans Everary'**
  String get action_open_in_everary;

  /// No description provided for @action_open_document.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir le document'**
  String get action_open_document;

  /// No description provided for @search_scope_article.
  ///
  /// In fr, this message translates to:
  /// **'Dans un même article'**
  String get search_scope_article;

  /// No description provided for @search_scope_paragraph.
  ///
  /// In fr, this message translates to:
  /// **'Dans un même paragraphe'**
  String get search_scope_paragraph;

  /// No description provided for @search_scope_sentence.
  ///
  /// In fr, this message translates to:
  /// **'Dans une même phrase'**
  String get search_scope_sentence;

  /// No description provided for @forebears_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Origine des noms'**
  String get forebears_subtitle;

  /// No description provided for @forebears_search_hint.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher un nom ou prénom...'**
  String get forebears_search_hint;

  /// No description provided for @forebears_count_description.
  ///
  /// In fr, this message translates to:
  /// **'Environ {count} personnes portent ce nom'**
  String forebears_count_description(Object count);

  /// No description provided for @forebears_prevalent_label.
  ///
  /// In fr, this message translates to:
  /// **'Le plus répandu :'**
  String get forebears_prevalent_label;

  /// No description provided for @forebears_density_label.
  ///
  /// In fr, this message translates to:
  /// **'Densité la plus élevée :'**
  String get forebears_density_label;

  /// No description provided for @forebears_map_title.
  ///
  /// In fr, this message translates to:
  /// **'Carte de répartition'**
  String get forebears_map_title;

  /// No description provided for @forebears_table_title.
  ///
  /// In fr, this message translates to:
  /// **'Répartition par pays'**
  String get forebears_table_title;

  /// No description provided for @forebears_external_link.
  ///
  /// In fr, this message translates to:
  /// **'Voir plus d\'informations sur Forebears'**
  String get forebears_external_link;

  /// No description provided for @forebears_incidence_label.
  ///
  /// In fr, this message translates to:
  /// **'Incidence :'**
  String get forebears_incidence_label;

  /// No description provided for @forebears_frequency_label.
  ///
  /// In fr, this message translates to:
  /// **'Fréquence :'**
  String get forebears_frequency_label;

  /// No description provided for @forebears_rank_label.
  ///
  /// In fr, this message translates to:
  /// **'Rang :'**
  String get forebears_rank_label;

  /// No description provided for @forebears_gender_stats_title.
  ///
  /// In fr, this message translates to:
  /// **'Répartition par genre'**
  String get forebears_gender_stats_title;

  /// No description provided for @forebears_table_header_place.
  ///
  /// In fr, this message translates to:
  /// **'Lieu'**
  String get forebears_table_header_place;

  /// No description provided for @forebears_table_header_incidence.
  ///
  /// In fr, this message translates to:
  /// **'Incidence'**
  String get forebears_table_header_incidence;

  /// No description provided for @forebears_table_header_rank.
  ///
  /// In fr, this message translates to:
  /// **'Rang'**
  String get forebears_table_header_rank;

  /// No description provided for @forebears_empty_state_text.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher un nom ou prénom sur Forebears pour connaître sa répartition mondiale.'**
  String get forebears_empty_state_text;

  /// No description provided for @forebears_type_surname.
  ///
  /// In fr, this message translates to:
  /// **'Nom de famille'**
  String get forebears_type_surname;

  /// No description provided for @forebears_type_firstname.
  ///
  /// In fr, this message translates to:
  /// **'Prénom'**
  String get forebears_type_firstname;

  /// No description provided for @forebears_frequency_format.
  ///
  /// In fr, this message translates to:
  /// **'{ratio} sur {total}'**
  String forebears_frequency_format(Object ratio, Object total);

  /// No description provided for @forebears_unknown.
  ///
  /// In fr, this message translates to:
  /// **'Inconnu'**
  String get forebears_unknown;

  /// No description provided for @action_quit.
  ///
  /// In fr, this message translates to:
  /// **'Quitter'**
  String get action_quit;

  /// No description provided for @message_quit_app.
  ///
  /// In fr, this message translates to:
  /// **'Voulez-vous vraiment quitter l\'application Everary ?'**
  String get message_quit_app;

  /// No description provided for @sort_relevance.
  ///
  /// In fr, this message translates to:
  /// **'Pertinence'**
  String get sort_relevance;

  /// No description provided for @sort_newest.
  ///
  /// In fr, this message translates to:
  /// **'Les + récents'**
  String get sort_newest;

  /// No description provided for @sort_oldest.
  ///
  /// In fr, this message translates to:
  /// **'Les - récents'**
  String get sort_oldest;

  /// No description provided for @settings_cloud_userdata_import.
  ///
  /// In fr, this message translates to:
  /// **'Récupérer les données du Cloud'**
  String get settings_cloud_userdata_import;

  /// No description provided for @settings_cloud_userdata_export.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarder vers le Cloud'**
  String get settings_cloud_userdata_export;

  /// No description provided for @settings_cloud_userdata.
  ///
  /// In fr, this message translates to:
  /// **'Cloud'**
  String get settings_cloud_userdata;

  /// No description provided for @settings_cloud_userdata_upper.
  ///
  /// In fr, this message translates to:
  /// **'CLOUD'**
  String get settings_cloud_userdata_upper;

  /// No description provided for @message_file_format_title.
  ///
  /// In fr, this message translates to:
  /// **'Format de fichier invalide'**
  String get message_file_format_title;

  /// No description provided for @message_file_format_error.
  ///
  /// In fr, this message translates to:
  /// **'Le fichier sélectionné ({wrongExtension}) n’est pas au bon format.'**
  String message_file_format_error(Object wrongExtension);

  /// No description provided for @message_file_format_expected.
  ///
  /// In fr, this message translates to:
  /// **'Formats attendus : {expectedFormatsText}'**
  String message_file_format_expected(Object expectedFormatsText);

  /// No description provided for @message_export_playlist_failed_content.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d’exporter la playlist « {playlistName} ».'**
  String message_export_playlist_failed_content(Object playlistName);

  /// No description provided for @action_download_videos_label.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger les vidéos en {label}'**
  String action_download_videos_label(Object label);

  /// No description provided for @message_tag_already_exist_title.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie déjà existante'**
  String get message_tag_already_exist_title;

  /// No description provided for @message_tag_already_exist_content.
  ///
  /// In fr, this message translates to:
  /// **'\"La catégorie « {tagName} » existe déjà.'**
  String message_tag_already_exist_content(Object tagName);

  /// No description provided for @message_file_format_error_multiple.
  ///
  /// In fr, this message translates to:
  /// **'Les fichiers suivants n\'ont pas une extension autorisée :\\n- {invalidFilesList}'**
  String message_file_format_error_multiple(Object invalidFilesList);

  /// No description provided for @label_research_dictionary.
  ///
  /// In fr, this message translates to:
  /// **'DICTIONNAIRE'**
  String get label_research_dictionary;

  /// No description provided for @terms_title.
  ///
  /// In fr, this message translates to:
  /// **'Conditions générales d\'utilisation'**
  String get terms_title;

  /// No description provided for @terms_last_update.
  ///
  /// In fr, this message translates to:
  /// **'Dernière mise à jour : 13 octobre 2026'**
  String get terms_last_update;

  /// No description provided for @terms_intro.
  ///
  /// In fr, this message translates to:
  /// **'Bienvenue sur l\'application Everary. En téléchargeant, en installant ou en utilisant cette application, vous acceptez sans réserve les présentes Conditions générales d\'utilisation (CGU). Si vous n\'acceptez pas ces conditions, veuillez ne pas utiliser l\'application.'**
  String get terms_intro;

  /// No description provided for @terms_scroll_to_accept.
  ///
  /// In fr, this message translates to:
  /// **'Faites défiler jusqu\'à la fin du document pour pouvoir accepter.'**
  String get terms_scroll_to_accept;

  /// No description provided for @terms_must_accept.
  ///
  /// In fr, this message translates to:
  /// **'Vous devez accepter ces conditions pour pouvoir utiliser l\'application.'**
  String get terms_must_accept;

  /// No description provided for @terms_article_1_title.
  ///
  /// In fr, this message translates to:
  /// **'Article 1 – Objet et description du service'**
  String get terms_article_1_title;

  /// No description provided for @terms_article_1_p1.
  ///
  /// In fr, this message translates to:
  /// **'Everary est une application tierce et indépendante, destinée à aider ses utilisateurs à gérer, consulter et organiser leurs données et contenus personnels liés à leur vie chrétienne.'**
  String get terms_article_1_p1;

  /// No description provided for @terms_article_1_notice_title.
  ///
  /// In fr, this message translates to:
  /// **'Avis important de non-affiliation'**
  String get terms_article_1_notice_title;

  /// No description provided for @terms_article_1_notice_text.
  ///
  /// In fr, this message translates to:
  /// **'Everary est une application strictement indépendante. Elle n\'est en aucun cas affiliée, associée, autorisée, soutenue, commanditée ou liée officiellement à la Watch Tower Bible and Tract Society of Pennsylvania, au site JW.ORG, ni à toute autre entité ou marque officielle liée à l\'application Everary.'**
  String get terms_article_1_notice_text;

  /// No description provided for @terms_article_2_title.
  ///
  /// In fr, this message translates to:
  /// **'Article 2 – Accessibilité et maintien du service'**
  String get terms_article_2_title;

  /// No description provided for @terms_article_2_p1.
  ///
  /// In fr, this message translates to:
  /// **'L\'éditeur s\'efforce de maintenir l\'application disponible et fonctionnelle. Toutefois,'**
  String get terms_article_2_p1;

  /// No description provided for @terms_article_2_p1_highlight.
  ///
  /// In fr, this message translates to:
  /// **'l\'éditeur ne garantit en aucun cas le maintien à vie, la continuité ou la disponibilité ininterrompue de l\'application.'**
  String get terms_article_2_p1_highlight;

  /// No description provided for @terms_article_2_p2_intro.
  ///
  /// In fr, this message translates to:
  /// **'L\'éditeur se réserve le droit, à tout moment, sans préavis et sans indemnité :'**
  String get terms_article_2_p2_intro;

  /// No description provided for @terms_article_2_p2_item1.
  ///
  /// In fr, this message translates to:
  /// **'de modifier, suspendre, interrompre ou arrêter définitivement l\'accès à tout ou partie de l\'application ;'**
  String get terms_article_2_p2_item1;

  /// No description provided for @terms_article_2_p2_item2.
  ///
  /// In fr, this message translates to:
  /// **'de procéder à des mises à jour, des corrections de bugs ou des interventions de maintenance.'**
  String get terms_article_2_p2_item2;

  /// No description provided for @terms_article_3_title.
  ///
  /// In fr, this message translates to:
  /// **'Article 3 – Interdiction de redistribution et de partage (fichier d\'installation)'**
  String get terms_article_3_title;

  /// No description provided for @terms_article_3_p1_label.
  ///
  /// In fr, this message translates to:
  /// **'Licence d\'utilisation personnelle :'**
  String get terms_article_3_p1_label;

  /// No description provided for @terms_article_3_p1_text.
  ///
  /// In fr, this message translates to:
  /// **'l\'application est mise à disposition pour un usage strictement personnel, privé et non commercial.'**
  String get terms_article_3_p1_text;

  /// No description provided for @terms_article_3_p2_label.
  ///
  /// In fr, this message translates to:
  /// **'Interdiction de partage :'**
  String get terms_article_3_p2_label;

  /// No description provided for @terms_article_3_p2_text.
  ///
  /// In fr, this message translates to:
  /// **'il est formellement interdit de redistribuer, partager, réhéberger, vendre, louer, sous-licencier ou diffuser le fichier d\'installation (APK ou tout autre format) de l\'application Everary à un tiers, sous quelque forme que ce soit, sans l\'autorisation écrite préalable et expresse de l\'éditeur.'**
  String get terms_article_3_p2_text;

  /// No description provided for @terms_article_3_p3.
  ///
  /// In fr, this message translates to:
  /// **'Tout partage ou diffusion non autorisé du fichier d\'installation constitue une violation des présentes CGU et peut entraîner la révocation immédiate du droit d\'utiliser l\'application.'**
  String get terms_article_3_p3;

  /// No description provided for @terms_article_4_title.
  ///
  /// In fr, this message translates to:
  /// **'Article 4 – Gestion et sauvegarde des données de l\'utilisateur'**
  String get terms_article_4_title;

  /// No description provided for @terms_article_4_p1_label.
  ///
  /// In fr, this message translates to:
  /// **'Responsabilité de l\'utilisateur :'**
  String get terms_article_4_p1_label;

  /// No description provided for @terms_article_4_p1_text.
  ///
  /// In fr, this message translates to:
  /// **'l\'utilisateur est seul responsable des données, fichiers et contenus qu\'il saisit, importe, sauvegarde, modifie ou manipule dans l\'application (notamment le fichier .jwlibrary).'**
  String get terms_article_4_p1_text;

  /// No description provided for @terms_article_4_p2_intro.
  ///
  /// In fr, this message translates to:
  /// **'Exclusion de responsabilité : l\'éditeur ne saurait en aucun cas être tenu responsable en cas de :'**
  String get terms_article_4_p2_intro;

  /// No description provided for @terms_article_4_p2_item1.
  ///
  /// In fr, this message translates to:
  /// **'perte, corruption, altération, effacement ou détérioration, partielle ou totale, de la base de données ou des fichiers personnels ;'**
  String get terms_article_4_p2_item1;

  /// No description provided for @terms_article_4_p2_item2.
  ///
  /// In fr, this message translates to:
  /// **'dysfonctionnement ou erreur lors de l\'importation ou de l\'exportation de fichiers de sauvegarde ;'**
  String get terms_article_4_p2_item2;

  /// No description provided for @terms_article_4_p2_item3.
  ///
  /// In fr, this message translates to:
  /// **'incompatibilité ou corruption de la base de données survenant à la suite d\'une mise à jour du système d\'exploitation, du matériel de l\'utilisateur ou de l\'application.'**
  String get terms_article_4_p2_item3;

  /// No description provided for @terms_article_4_p3.
  ///
  /// In fr, this message translates to:
  /// **'Il est fortement recommandé à l\'utilisateur d\'effectuer des sauvegardes régulières et indépendantes de ses données sur un support externe sécurisé.'**
  String get terms_article_4_p3;

  /// No description provided for @terms_article_5_title.
  ///
  /// In fr, this message translates to:
  /// **'Article 5 – Données personnelles et confidentialité'**
  String get terms_article_5_title;

  /// No description provided for @terms_article_5_p1.
  ///
  /// In fr, this message translates to:
  /// **'L\'éditeur ne collecte aucune donnée d\'utilisation : l\'application n\'intègre ni outil de mesure d\'audience, ni publicité, ni suivi. Vos données personnelles (fichier .jwlibrary, notes, etc.) restent sur votre appareil et ne sont pas transmises à l\'éditeur.'**
  String get terms_article_5_p1;

  /// No description provided for @terms_article_5_p2_intro.
  ///
  /// In fr, this message translates to:
  /// **'Seules les informations suivantes sont traitées, et uniquement si vous utilisez la fonctionnalité de feedback :'**
  String get terms_article_5_p2_intro;

  /// No description provided for @terms_article_5_p2_item1.
  ///
  /// In fr, this message translates to:
  /// **'votre prénom, votre nom et votre date de naissance ;'**
  String get terms_article_5_p2_item1;

  /// No description provided for @terms_article_5_p2_item2.
  ///
  /// In fr, this message translates to:
  /// **'le contenu des feedbacks que vous rédigez.'**
  String get terms_article_5_p2_item2;

  /// No description provided for @terms_article_5_p3.
  ///
  /// In fr, this message translates to:
  /// **'Ces informations servent uniquement à retrouver votre « compte » afin que vous puissiez envoyer des feedbacks et les consulter. Elles ne sont ni vendues, ni louées, ni utilisées à des fins publicitaires ou commerciales.'**
  String get terms_article_5_p3;

  /// No description provided for @terms_article_5_p4.
  ///
  /// In fr, this message translates to:
  /// **'Ce traitement repose sur votre consentement, que vous donnez en saisissant volontairement ces informations. La fonctionnalité de feedback est facultative : l\'application reste utilisable sans elle. Les données sont conservées le temps nécessaire au fonctionnement de ce service, puis supprimées sur simple demande.'**
  String get terms_article_5_p4;

  /// No description provided for @terms_article_5_p5.
  ///
  /// In fr, this message translates to:
  /// **'Conformément au RGPD et à la loi Informatique et Libertés, vous disposez d\'un droit d\'accès, de rectification, d\'effacement, d\'opposition, de limitation et de portabilité de vos données. Pour l\'exercer, contactez l\'éditeur à l\'adresse suivante : nodemse.bourmault@gmail.com. Vous pouvez également introduire une réclamation auprès de la CNIL (www.cnil.fr).'**
  String get terms_article_5_p5;

  /// No description provided for @terms_article_6_title.
  ///
  /// In fr, this message translates to:
  /// **'Article 6 – Contenus de tiers'**
  String get terms_article_6_title;

  /// No description provided for @terms_article_6_p1.
  ///
  /// In fr, this message translates to:
  /// **'L\'application peut afficher ou donner accès à des contenus appartenant à des tiers (textes, publications, médias, etc.). Ces contenus restent la propriété exclusive de leurs détenteurs et demeurent soumis à leurs propres conditions d\'utilisation. L\'éditeur n\'est pas responsable de leur disponibilité, de leur exactitude ni de leur contenu.'**
  String get terms_article_6_p1;

  /// No description provided for @terms_article_7_title.
  ///
  /// In fr, this message translates to:
  /// **'Article 7 – Propriété intellectuelle'**
  String get terms_article_7_title;

  /// No description provided for @terms_article_7_p1.
  ///
  /// In fr, this message translates to:
  /// **'L\'architecture, la structure, le design, l\'interface graphique et le code source de l\'application Everary sont la propriété exclusive de son éditeur, à l\'exception des éléments sous licence libre et des composants tiers.'**
  String get terms_article_7_p1;

  /// No description provided for @terms_article_7_p2.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les marques, logos, noms de domaine et autres éléments de propriété intellectuelle appartenant à des tiers (y compris Everary et JW.ORG) restent la propriété exclusive de leurs détenteurs respectifs.'**
  String get terms_article_7_p2;

  /// No description provided for @terms_article_8_title.
  ///
  /// In fr, this message translates to:
  /// **'Article 8 – Limitation de responsabilité'**
  String get terms_article_8_title;

  /// No description provided for @terms_article_8_p1.
  ///
  /// In fr, this message translates to:
  /// **'L\'application est fournie « en l\'état » (« as is ») et « selon disponibilité », sans garantie d\'aucune sorte, expresse ou implicite.'**
  String get terms_article_8_p1;

  /// No description provided for @terms_article_8_p2.
  ///
  /// In fr, this message translates to:
  /// **'Dans les limites autorisées par la loi, l\'éditeur ne pourra en aucun cas être tenu responsable de tout dommage direct, indirect, accessoire, spécial ou consécutif (y compris, sans s\'y limiter, la perte de données, la perte de temps, l\'interruption d\'activité ou les dysfonctionnements de l\'appareil) découlant de l\'utilisation ou de l\'impossibilité d\'utiliser l\'application.'**
  String get terms_article_8_p2;

  /// No description provided for @terms_article_9_title.
  ///
  /// In fr, this message translates to:
  /// **'Article 9 – Modification des CGU'**
  String get terms_article_9_title;

  /// No description provided for @terms_article_9_p1.
  ///
  /// In fr, this message translates to:
  /// **'L\'éditeur se réserve le droit de modifier les présentes CGU à tout moment. Les modifications prennent effet dès leur publication dans l\'application ou sur le support officiel du service. Il pourra vous être demandé d\'accepter à nouveau les CGU après une modification importante. L\'utilisation continue de l\'application après la publication des modifications vaut acceptation pleine et entière des nouvelles conditions.'**
  String get terms_article_9_p1;

  /// No description provided for @terms_article_10_title.
  ///
  /// In fr, this message translates to:
  /// **'Article 10 – Droit applicable et juridiction compétente'**
  String get terms_article_10_title;

  /// No description provided for @terms_article_10_p1.
  ///
  /// In fr, this message translates to:
  /// **'Les présentes CGU sont régies par le droit français. Tout litige relatif à leur interprétation, leur validité ou leur exécution relève des tribunaux français compétents, sous réserve des règles impératives de compétence applicables aux consommateurs.'**
  String get terms_article_10_p1;

  /// No description provided for @feedback_title.
  ///
  /// In fr, this message translates to:
  /// **'Retours Utilisateurs'**
  String get feedback_title;

  /// No description provided for @feedback_empty_matching.
  ///
  /// In fr, this message translates to:
  /// **'Aucun retour ne correspond à vos critères.'**
  String get feedback_empty_matching;

  /// No description provided for @feedback_empty.
  ///
  /// In fr, this message translates to:
  /// **'Aucun retour pour le moment'**
  String get feedback_empty;

  /// No description provided for @feedback_comment_hint.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un commentaire...'**
  String get feedback_comment_hint;

  /// No description provided for @feedback_edit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier mon retour'**
  String get feedback_edit;

  /// No description provided for @feedback_new.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau retour'**
  String get feedback_new;

  /// No description provided for @feedback_add_image.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une image'**
  String get feedback_add_image;

  /// No description provided for @feedback_sort.
  ///
  /// In fr, this message translates to:
  /// **'Trier'**
  String get feedback_sort;

  /// No description provided for @feedback_sort_popular.
  ///
  /// In fr, this message translates to:
  /// **'Les plus populaires'**
  String get feedback_sort_popular;

  /// No description provided for @feedback_sort_recent.
  ///
  /// In fr, this message translates to:
  /// **'Les plus récents'**
  String get feedback_sort_recent;

  /// No description provided for @feedback_sort_updated.
  ///
  /// In fr, this message translates to:
  /// **'Dernière activité'**
  String get feedback_sort_updated;

  /// No description provided for @feedback_sort_comments.
  ///
  /// In fr, this message translates to:
  /// **'Les plus commentés'**
  String get feedback_sort_comments;

  /// No description provided for @feedback_admin_banner.
  ///
  /// In fr, this message translates to:
  /// **'Mode administrateur — tu peux tout modifier, supprimer et changer les statuts.'**
  String get feedback_admin_banner;

  /// No description provided for @feedback_admin_banner_named.
  ///
  /// In fr, this message translates to:
  /// **'Mode administrateur · {name} — tu peux tout modifier, supprimer et changer les statuts.'**
  String feedback_admin_banner_named(Object name);

  /// No description provided for @feedback_stat_feedbacks.
  ///
  /// In fr, this message translates to:
  /// **'Retours'**
  String get feedback_stat_feedbacks;

  /// No description provided for @feedback_stat_in_progress.
  ///
  /// In fr, this message translates to:
  /// **'En cours'**
  String get feedback_stat_in_progress;

  /// No description provided for @feedback_stat_resolved.
  ///
  /// In fr, this message translates to:
  /// **'Résolus'**
  String get feedback_stat_resolved;

  /// No description provided for @feedback_stat_mine.
  ///
  /// In fr, this message translates to:
  /// **'Les miens'**
  String get feedback_stat_mine;

  /// No description provided for @feedback_filter_all.
  ///
  /// In fr, this message translates to:
  /// **'Tout'**
  String get feedback_filter_all;

  /// No description provided for @feedback_filter_mine.
  ///
  /// In fr, this message translates to:
  /// **'Mes retours'**
  String get feedback_filter_mine;

  /// No description provided for @feedback_filter_all_statuses.
  ///
  /// In fr, this message translates to:
  /// **'Tous statuts'**
  String get feedback_filter_all_statuses;

  /// No description provided for @feedback_answered_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'RÉPONDU'**
  String get feedback_answered_uppercase;

  /// No description provided for @feedback_admin_actions.
  ///
  /// In fr, this message translates to:
  /// **'Actions administrateur'**
  String get feedback_admin_actions;

  /// No description provided for @feedback_change_status.
  ///
  /// In fr, this message translates to:
  /// **'Changer le statut'**
  String get feedback_change_status;

  /// No description provided for @feedback_change_priority.
  ///
  /// In fr, this message translates to:
  /// **'Changer la priorité'**
  String get feedback_change_priority;

  /// No description provided for @feedback_official_response.
  ///
  /// In fr, this message translates to:
  /// **'Réponse officielle'**
  String get feedback_official_response;

  /// No description provided for @feedback_pin.
  ///
  /// In fr, this message translates to:
  /// **'Épingler'**
  String get feedback_pin;

  /// No description provided for @feedback_unpin.
  ///
  /// In fr, this message translates to:
  /// **'Désépingler'**
  String get feedback_unpin;

  /// No description provided for @feedback_lock_comments.
  ///
  /// In fr, this message translates to:
  /// **'Verrouiller les commentaires'**
  String get feedback_lock_comments;

  /// No description provided for @feedback_unlock_comments.
  ///
  /// In fr, this message translates to:
  /// **'Déverrouiller'**
  String get feedback_unlock_comments;

  /// No description provided for @feedback_detail_title.
  ///
  /// In fr, this message translates to:
  /// **'Détail'**
  String get feedback_detail_title;

  /// No description provided for @feedback_not_found.
  ///
  /// In fr, this message translates to:
  /// **'Ce retour n\'existe plus.'**
  String get feedback_not_found;

  /// No description provided for @feedback_pinned_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'ÉPINGLÉ'**
  String get feedback_pinned_uppercase;

  /// No description provided for @feedback_edited_suffix.
  ///
  /// In fr, this message translates to:
  /// **' · modifié {date}'**
  String feedback_edited_suffix(Object date);

  /// No description provided for @feedback_no_description.
  ///
  /// In fr, this message translates to:
  /// **'Aucune description.'**
  String get feedback_no_description;

  /// No description provided for @feedback_copied.
  ///
  /// In fr, this message translates to:
  /// **'Copié'**
  String get feedback_copied;

  /// No description provided for @feedback_admin_panel.
  ///
  /// In fr, this message translates to:
  /// **'Panneau administrateur'**
  String get feedback_admin_panel;

  /// No description provided for @feedback_status.
  ///
  /// In fr, this message translates to:
  /// **'Statut'**
  String get feedback_status;

  /// No description provided for @feedback_priority.
  ///
  /// In fr, this message translates to:
  /// **'Priorité'**
  String get feedback_priority;

  /// No description provided for @feedback_pin_to_top.
  ///
  /// In fr, this message translates to:
  /// **'Épingler en haut de la liste'**
  String get feedback_pin_to_top;

  /// No description provided for @feedback_team_response.
  ///
  /// In fr, this message translates to:
  /// **'Réponse de l\'équipe'**
  String get feedback_team_response;

  /// No description provided for @feedback_technical_info.
  ///
  /// In fr, this message translates to:
  /// **'Informations techniques'**
  String get feedback_technical_info;

  /// No description provided for @feedback_system.
  ///
  /// In fr, this message translates to:
  /// **'Système'**
  String get feedback_system;

  /// No description provided for @feedback_device.
  ///
  /// In fr, this message translates to:
  /// **'Appareil'**
  String get feedback_device;

  /// No description provided for @feedback_created_on.
  ///
  /// In fr, this message translates to:
  /// **'Créé le'**
  String get feedback_created_on;

  /// No description provided for @feedback_updated_on.
  ///
  /// In fr, this message translates to:
  /// **'Mis à jour le'**
  String get feedback_updated_on;

  /// No description provided for @feedback_history.
  ///
  /// In fr, this message translates to:
  /// **'Historique'**
  String get feedback_history;

  /// No description provided for @feedback_created_by.
  ///
  /// In fr, this message translates to:
  /// **'Créé par {name}'**
  String feedback_created_by(Object name);

  /// No description provided for @feedback_status_changed.
  ///
  /// In fr, this message translates to:
  /// **'Statut → {status}'**
  String feedback_status_changed(Object status);

  /// No description provided for @feedback_status_changed_by.
  ///
  /// In fr, this message translates to:
  /// **'Statut → {status} par {name}'**
  String feedback_status_changed_by(Object name, Object status);

  /// No description provided for @feedback_comments_count.
  ///
  /// In fr, this message translates to:
  /// **'Commentaires ({count})'**
  String feedback_comments_count(Object count);

  /// No description provided for @feedback_sort_comments_tooltip.
  ///
  /// In fr, this message translates to:
  /// **'Trier les commentaires'**
  String get feedback_sort_comments_tooltip;

  /// No description provided for @feedback_comments_oldest.
  ///
  /// In fr, this message translates to:
  /// **'Plus anciens'**
  String get feedback_comments_oldest;

  /// No description provided for @feedback_comments_newest.
  ///
  /// In fr, this message translates to:
  /// **'Plus récents'**
  String get feedback_comments_newest;

  /// No description provided for @feedback_comments_top.
  ///
  /// In fr, this message translates to:
  /// **'Plus aimés'**
  String get feedback_comments_top;

  /// No description provided for @feedback_no_comments.
  ///
  /// In fr, this message translates to:
  /// **'Aucun commentaire. Sois le premier à réagir !'**
  String get feedback_no_comments;

  /// No description provided for @feedback_official_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'OFFICIEL'**
  String get feedback_official_uppercase;

  /// No description provided for @feedback_edited.
  ///
  /// In fr, this message translates to:
  /// **'(modifié)'**
  String get feedback_edited;

  /// No description provided for @feedback_reply.
  ///
  /// In fr, this message translates to:
  /// **'Répondre'**
  String get feedback_reply;

  /// No description provided for @feedback_edit_comment.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le commentaire'**
  String get feedback_edit_comment;

  /// No description provided for @feedback_comment.
  ///
  /// In fr, this message translates to:
  /// **'Commentaire'**
  String get feedback_comment;

  /// No description provided for @feedback_delete_confirm_title.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer ?'**
  String get feedback_delete_confirm_title;

  /// No description provided for @feedback_delete_reply_confirm.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer ce commentaire ?'**
  String get feedback_delete_reply_confirm;

  /// No description provided for @feedback_delete_comment_confirm.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer ce commentaire ? Ses réponses seront aussi supprimées.'**
  String get feedback_delete_comment_confirm;

  /// No description provided for @feedback_comments_locked.
  ///
  /// In fr, this message translates to:
  /// **'Les commentaires sont verrouillés.'**
  String get feedback_comments_locked;

  /// No description provided for @feedback_reply_to.
  ///
  /// In fr, this message translates to:
  /// **'Réponse à {name}'**
  String feedback_reply_to(Object name);

  /// No description provided for @feedback_post_as_official.
  ///
  /// In fr, this message translates to:
  /// **'Poster en tant que réponse officielle'**
  String get feedback_post_as_official;

  /// No description provided for @transfer_title.
  ///
  /// In fr, this message translates to:
  /// **'Transfert Rapide'**
  String get transfer_title;

  /// No description provided for @transfer_ready.
  ///
  /// In fr, this message translates to:
  /// **'Prêt pour le transfert'**
  String get transfer_ready;

  /// No description provided for @transfer_unknown_device.
  ///
  /// In fr, this message translates to:
  /// **'Appareil inconnu'**
  String get transfer_unknown_device;

  /// No description provided for @transfer_receive.
  ///
  /// In fr, this message translates to:
  /// **'Recevoir'**
  String get transfer_receive;

  /// No description provided for @transfer_waiting_for_send.
  ///
  /// In fr, this message translates to:
  /// **'Attendre un envoi'**
  String get transfer_waiting_for_send;

  /// No description provided for @transfer_send.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer'**
  String get transfer_send;

  /// No description provided for @transfer_search_for_device.
  ///
  /// In fr, this message translates to:
  /// **'Chercher un appareil'**
  String get transfer_search_for_device;

  /// No description provided for @transfer_searching_devices.
  ///
  /// In fr, this message translates to:
  /// **'Recherche d\'appareils à proximité...'**
  String get transfer_searching_devices;

  /// No description provided for @transfer_waiting_for_connection.
  ///
  /// In fr, this message translates to:
  /// **'En attente d\'une connexion...'**
  String get transfer_waiting_for_connection;

  /// No description provided for @transfer_tap_receive_or_send.
  ///
  /// In fr, this message translates to:
  /// **'Appuyez sur Recevoir ou Envoyer'**
  String get transfer_tap_receive_or_send;

  /// No description provided for @transfer_devices_detected.
  ///
  /// In fr, this message translates to:
  /// **'Appareils détectés ({count})'**
  String transfer_devices_detected(Object count);

  /// No description provided for @transfer_device.
  ///
  /// In fr, this message translates to:
  /// **'Appareil'**
  String get transfer_device;

  /// No description provided for @transfer_waiting_for_send_status.
  ///
  /// In fr, this message translates to:
  /// **'En attente d\'un envoi...'**
  String get transfer_waiting_for_send_status;

  /// No description provided for @transfer_searching_devices_status.
  ///
  /// In fr, this message translates to:
  /// **'Recherche d\'appareils...'**
  String get transfer_searching_devices_status;

  /// No description provided for @transfer_receiving.
  ///
  /// In fr, this message translates to:
  /// **'Réception en cours...'**
  String get transfer_receiving;

  /// No description provided for @transfer_file_sent.
  ///
  /// In fr, this message translates to:
  /// **'Fichier envoyé avec succès !'**
  String get transfer_file_sent;

  /// No description provided for @transfer_preparing_file.
  ///
  /// In fr, this message translates to:
  /// **'Préparation du fichier...'**
  String get transfer_preparing_file;

  /// No description provided for @transfer_imported_successfully.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde importée avec succès !'**
  String get transfer_imported_successfully;

  /// No description provided for @transfer_finished.
  ///
  /// In fr, this message translates to:
  /// **'Transfert terminé'**
  String get transfer_finished;

  /// No description provided for @transfer_backup_installed.
  ///
  /// In fr, this message translates to:
  /// **'La sauvegarde a été installée avec succès sur cet appareil.'**
  String get transfer_backup_installed;

  /// No description provided for @transfer_receiving_status.
  ///
  /// In fr, this message translates to:
  /// **'Réception en cours'**
  String get transfer_receiving_status;

  /// No description provided for @transfer_stopped.
  ///
  /// In fr, this message translates to:
  /// **'Transfert arrêté'**
  String get transfer_stopped;

  /// No description provided for @predication_choose_existing_contact.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un contact existant'**
  String get predication_choose_existing_contact;

  /// No description provided for @predication_new_contact.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau contact'**
  String get predication_new_contact;

  /// No description provided for @predication_bible_studies.
  ///
  /// In fr, this message translates to:
  /// **'Cours bibliques'**
  String get predication_bible_studies;

  /// No description provided for @predication_no_bible_studies.
  ///
  /// In fr, this message translates to:
  /// **'Aucun cours biblique'**
  String get predication_no_bible_studies;

  /// No description provided for @predication_no_sessions_recorded.
  ///
  /// In fr, this message translates to:
  /// **'Aucune séance enregistrée'**
  String get predication_no_sessions_recorded;

  /// No description provided for @predication_last_study.
  ///
  /// In fr, this message translates to:
  /// **'Dernier cours :'**
  String get predication_last_study;

  /// No description provided for @predication_next_study.
  ///
  /// In fr, this message translates to:
  /// **'Prochain cours :'**
  String get predication_next_study;

  /// No description provided for @predication_edit_session.
  ///
  /// In fr, this message translates to:
  /// **'Modifier la séance'**
  String get predication_edit_session;

  /// No description provided for @predication_add_session_manually.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une séance manuellement'**
  String get predication_add_session_manually;

  /// No description provided for @predication_date_and_time.
  ///
  /// In fr, this message translates to:
  /// **'Date et heure'**
  String get predication_date_and_time;

  /// No description provided for @predication_no_session.
  ///
  /// In fr, this message translates to:
  /// **'Aucune séance'**
  String get predication_no_session;

  /// No description provided for @predication_new_visits.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelles visites'**
  String get predication_new_visits;

  /// No description provided for @predication_no_visits.
  ///
  /// In fr, this message translates to:
  /// **'Aucune visite'**
  String get predication_no_visits;

  /// No description provided for @predication_no_visits_recorded.
  ///
  /// In fr, this message translates to:
  /// **'Aucune visite enregistrée'**
  String get predication_no_visits_recorded;

  /// No description provided for @predication_edit_visit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier la visite'**
  String get predication_edit_visit;

  /// No description provided for @predication_add_visit_manually.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une visite manuellement'**
  String get predication_add_visit_manually;

  /// No description provided for @predication_choose_contact.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un contact'**
  String get predication_choose_contact;

  /// No description provided for @predication_no_contact_found.
  ///
  /// In fr, this message translates to:
  /// **'Aucun contact trouvé.'**
  String get predication_no_contact_found;

  /// No description provided for @predication_search_name.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher un nom'**
  String get predication_search_name;

  /// No description provided for @predication_future_statuses.
  ///
  /// In fr, this message translates to:
  /// **'STATUTS FUTURS'**
  String get predication_future_statuses;

  /// No description provided for @predication_auxiliary_pioneer.
  ///
  /// In fr, this message translates to:
  /// **'Pionnier Auxiliaire'**
  String get predication_auxiliary_pioneer;

  /// No description provided for @predication_permanent_pioneer.
  ///
  /// In fr, this message translates to:
  /// **'Pionnier Permanent'**
  String get predication_permanent_pioneer;

  /// No description provided for @predication_special_pioneer.
  ///
  /// In fr, this message translates to:
  /// **'Pionnier Spécial'**
  String get predication_special_pioneer;

  /// No description provided for @predication_start_month.
  ///
  /// In fr, this message translates to:
  /// **'Mois de début'**
  String get predication_start_month;

  /// No description provided for @predication_keep_status.
  ///
  /// In fr, this message translates to:
  /// **'Conserver le statut les mois suivants'**
  String get predication_keep_status;

  /// No description provided for @predication_calculate_prorata.
  ///
  /// In fr, this message translates to:
  /// **'Calculer au prorata'**
  String get predication_calculate_prorata;

  /// No description provided for @predication_no_service_scheduled.
  ///
  /// In fr, this message translates to:
  /// **'Aucun service programmé pour le moment.'**
  String get predication_no_service_scheduled;

  /// No description provided for @predication_no_visits_in_progress.
  ///
  /// In fr, this message translates to:
  /// **'Aucune visite en cours'**
  String get predication_no_visits_in_progress;

  /// No description provided for @predication_service_year.
  ///
  /// In fr, this message translates to:
  /// **'ANNÉE DE SERVICE'**
  String get predication_service_year;

  /// No description provided for @predication_cancel_service.
  ///
  /// In fr, this message translates to:
  /// **'Annuler ce service'**
  String get predication_cancel_service;

  /// No description provided for @predication_add_or_edit_territories.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter ou modifier mes territoires'**
  String get predication_add_or_edit_territories;

  /// No description provided for @predication_territories.
  ///
  /// In fr, this message translates to:
  /// **'Territoires'**
  String get predication_territories;

  /// No description provided for @predication_no_territory_created.
  ///
  /// In fr, this message translates to:
  /// **'Aucun territoire créé'**
  String get predication_no_territory_created;

  /// No description provided for @predication_letters_and_qr.
  ///
  /// In fr, this message translates to:
  /// **'Courriers & QR'**
  String get predication_letters_and_qr;

  /// No description provided for @predication_no_letters_created.
  ///
  /// In fr, this message translates to:
  /// **'Aucun courrier créé'**
  String get predication_no_letters_created;

  /// No description provided for @predication_delete_letter_qr_title.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer ce courrier ou ce QR code ?'**
  String get predication_delete_letter_qr_title;

  /// No description provided for @predication_delete_letter_qr_content.
  ///
  /// In fr, this message translates to:
  /// **'Le courrier ou le QR code avec {firstName} {lastName} et toutes ses séances seront supprimés. Cette action est irréversible.'**
  String predication_delete_letter_qr_content(
    Object firstName,
    Object lastName,
  );

  /// No description provided for @predication_choose_publication.
  ///
  /// In fr, this message translates to:
  /// **'Choisir une publication'**
  String get predication_choose_publication;

  /// No description provided for @predication_document_chapter.
  ///
  /// In fr, this message translates to:
  /// **'Document / chapitre'**
  String get predication_document_chapter;

  /// No description provided for @predication_activity_title.
  ///
  /// In fr, this message translates to:
  /// **'Activités de prédication'**
  String get predication_activity_title;

  /// No description provided for @predication_no_activity_today.
  ///
  /// In fr, this message translates to:
  /// **'Aucune activité ce jour'**
  String get predication_no_activity_today;

  /// No description provided for @predication_no_period_today.
  ///
  /// In fr, this message translates to:
  /// **'Aucune période enregistrée pour cette journée.'**
  String get predication_no_period_today;

  /// No description provided for @predication_select_student_hint.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionner l\'étudiant...'**
  String get predication_select_student_hint;

  /// No description provided for @predication_no_student_selected.
  ///
  /// In fr, this message translates to:
  /// **'Aucun étudiant sélectionné'**
  String get predication_no_student_selected;

  /// No description provided for @predication_companions_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'COMPAGNONS DE PRÉDICATION'**
  String get predication_companions_uppercase;

  /// No description provided for @predication_add_companion.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un compagnon...'**
  String get predication_add_companion;

  /// No description provided for @predication_no_companion_selected.
  ///
  /// In fr, this message translates to:
  /// **'Aucun compagnon sélectionné'**
  String get predication_no_companion_selected;

  /// No description provided for @predication_notes_remarks.
  ///
  /// In fr, this message translates to:
  /// **'Notes / Remarques'**
  String get predication_notes_remarks;

  /// No description provided for @transfer_local_between_devices.
  ///
  /// In fr, this message translates to:
  /// **'Transférer localement entre appareils'**
  String get transfer_local_between_devices;

  /// No description provided for @playlist_no_downloaded_items.
  ///
  /// In fr, this message translates to:
  /// **'Aucun élément téléchargé dans cette liste de lecture.'**
  String get playlist_no_downloaded_items;

  /// No description provided for @predication_select_student.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionner un étudiant'**
  String get predication_select_student;

  /// No description provided for @predication_no_student_found.
  ///
  /// In fr, this message translates to:
  /// **'Aucun étudiant trouvé'**
  String get predication_no_student_found;

  /// No description provided for @predication_select_people.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionner des personnes'**
  String get predication_select_people;

  /// No description provided for @predication_add_from_contacts.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter depuis mes contacts'**
  String get predication_add_from_contacts;

  /// No description provided for @predication_no_person_found.
  ///
  /// In fr, this message translates to:
  /// **'Aucune personne trouvée'**
  String get predication_no_person_found;

  /// No description provided for @predication_bible_study_with.
  ///
  /// In fr, this message translates to:
  /// **'Cours biblique avec : {name}'**
  String predication_bible_study_with(Object name);

  /// No description provided for @predication_bible_study_with_prefix.
  ///
  /// In fr, this message translates to:
  /// **'Cours biblique avec'**
  String get predication_bible_study_with_prefix;

  /// No description provided for @predication_preaching_with.
  ///
  /// In fr, this message translates to:
  /// **'Prédication avec'**
  String get predication_preaching_with;

  /// No description provided for @predication_activity_comments.
  ///
  /// In fr, this message translates to:
  /// **'Commentaires ou notes de prédication'**
  String get predication_activity_comments;

  /// No description provided for @predication_edit_activity.
  ///
  /// In fr, this message translates to:
  /// **'Modifier l\'activité'**
  String get predication_edit_activity;

  /// No description provided for @predication_new_activity.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle activité'**
  String get predication_new_activity;

  /// No description provided for @predication_activity_date.
  ///
  /// In fr, this message translates to:
  /// **'Date de l\'activité'**
  String get predication_activity_date;

  /// No description provided for @predication_ministry_time.
  ///
  /// In fr, this message translates to:
  /// **'TEMPS DANS LE MINISTÈRE'**
  String get predication_ministry_time;

  /// No description provided for @predication_bible_studies_given.
  ///
  /// In fr, this message translates to:
  /// **'Cours bibliques donnés'**
  String get predication_bible_studies_given;

  /// No description provided for @predication_duration_minutes.
  ///
  /// In fr, this message translates to:
  /// **'Durée (minutes)'**
  String get predication_duration_minutes;

  /// No description provided for @predication_notes_optional.
  ///
  /// In fr, this message translates to:
  /// **'Notes (optionnel)'**
  String get predication_notes_optional;

  /// No description provided for @predication_visit_notes_hint.
  ///
  /// In fr, this message translates to:
  /// **'Notes (sujet abordé, ressenti...)'**
  String get predication_visit_notes_hint;

  /// No description provided for @predication_delete_session_title.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer cette séance ?'**
  String get predication_delete_session_title;

  /// No description provided for @predication_delete_session_content.
  ///
  /// In fr, this message translates to:
  /// **'Cette action supprimera cette séance pour cet étudiant. Cette action est irréversible.'**
  String get predication_delete_session_content;

  /// No description provided for @predication_delete_bible_study_title.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer ce cours biblique ?'**
  String get predication_delete_bible_study_title;

  /// No description provided for @predication_delete_bible_study_with_name_content.
  ///
  /// In fr, this message translates to:
  /// **'Le cours avec {name} et toutes ses séances seront définitivement supprimés.'**
  String predication_delete_bible_study_with_name_content(Object name);

  /// No description provided for @predication_delete_bible_study_content.
  ///
  /// In fr, this message translates to:
  /// **'Le cours biblique avec {firstName} {lastName} et toutes ses séances seront supprimés. Cette action est irréversible.'**
  String predication_delete_bible_study_content(
    Object firstName,
    Object lastName,
  );

  /// No description provided for @predication_delete_visit_title.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer cette visite ?'**
  String get predication_delete_visit_title;

  /// No description provided for @predication_delete_visit_file_title.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer ce dossier de visite ?'**
  String get predication_delete_visit_file_title;

  /// No description provided for @predication_delete_visit_file_with_name_content.
  ///
  /// In fr, this message translates to:
  /// **'Le dossier de {name} et tout son historique seront définitivement supprimés.'**
  String predication_delete_visit_file_with_name_content(Object name);

  /// No description provided for @predication_delete_visit_content.
  ///
  /// In fr, this message translates to:
  /// **'Le dossier de {firstName} {lastName} et tout son historique seront supprimés.'**
  String predication_delete_visit_content(Object firstName, Object lastName);

  /// No description provided for @predication_last_visit.
  ///
  /// In fr, this message translates to:
  /// **'Dernière visite : {date} ({count})'**
  String predication_last_visit(Object count, Object date);

  /// No description provided for @predication_sessions_total_one.
  ///
  /// In fr, this message translates to:
  /// **'Total : {duration} en 1 séance'**
  String predication_sessions_total_one(Object duration);

  /// No description provided for @predication_sessions_total_other.
  ///
  /// In fr, this message translates to:
  /// **'Total : {duration} en {count} séances'**
  String predication_sessions_total_other(Object count, Object duration);

  /// No description provided for @predication_marker_paragraph.
  ///
  /// In fr, this message translates to:
  /// **'Paragraphe {number}'**
  String predication_marker_paragraph(Object number);

  /// No description provided for @predication_marker_verse.
  ///
  /// In fr, this message translates to:
  /// **'Verset {number}'**
  String predication_marker_verse(Object number);

  /// No description provided for @predication_marker_paragraphs_range.
  ///
  /// In fr, this message translates to:
  /// **'Paragraphes {start} à {end}'**
  String predication_marker_paragraphs_range(Object end, Object start);

  /// No description provided for @predication_marker_verses_range.
  ///
  /// In fr, this message translates to:
  /// **'Versets {start} à {end}'**
  String predication_marker_verses_range(Object end, Object start);

  /// No description provided for @predication_marker_todo.
  ///
  /// In fr, this message translates to:
  /// **'À faire : {marker}'**
  String predication_marker_todo(Object marker);

  /// No description provided for @predication_publication.
  ///
  /// In fr, this message translates to:
  /// **'Publication'**
  String get predication_publication;

  /// No description provided for @predication_publication_not_downloaded.
  ///
  /// In fr, this message translates to:
  /// **'Cette publication n\'est pas téléchargée, ou ne contient aucun document.'**
  String get predication_publication_not_downloaded;

  /// No description provided for @predication_start_date_label.
  ///
  /// In fr, this message translates to:
  /// **'Début : {date}'**
  String predication_start_date_label(Object date);

  /// No description provided for @predication_goal_remaining.
  ///
  /// In fr, this message translates to:
  /// **'Objectif : {target} — reste {remaining}'**
  String predication_goal_remaining(Object remaining, Object target);

  /// No description provided for @predication_monthly_goal_remaining.
  ///
  /// In fr, this message translates to:
  /// **'Objectif du mois : {target} — reste {remaining}'**
  String predication_monthly_goal_remaining(Object remaining, Object target);

  /// No description provided for @predication_annual_goal_remaining.
  ///
  /// In fr, this message translates to:
  /// **'Objectif annuel : {target} — reste {remaining}'**
  String predication_annual_goal_remaining(Object remaining, Object target);

  /// No description provided for @predication_people_to_revisit_count_one.
  ///
  /// In fr, this message translates to:
  /// **'1 personne à revoir'**
  String get predication_people_to_revisit_count_one;

  /// No description provided for @predication_people_to_revisit_count_other.
  ///
  /// In fr, this message translates to:
  /// **'{count} personnes à revoir'**
  String predication_people_to_revisit_count_other(Object count);

  /// No description provided for @predication_active_bible_studies_count_one.
  ///
  /// In fr, this message translates to:
  /// **'1 cours biblique actif'**
  String get predication_active_bible_studies_count_one;

  /// No description provided for @predication_active_bible_studies_count_other.
  ///
  /// In fr, this message translates to:
  /// **'{count} cours bibliques actifs'**
  String predication_active_bible_studies_count_other(Object count);

  /// No description provided for @predication_status.
  ///
  /// In fr, this message translates to:
  /// **'Statut'**
  String get predication_status;

  /// No description provided for @predication_this_month.
  ///
  /// In fr, this message translates to:
  /// **'Ce mois-ci'**
  String get predication_this_month;

  /// No description provided for @predication_no_hours_goal.
  ///
  /// In fr, this message translates to:
  /// **'Aucun objectif d\'heures pour ce statut.'**
  String get predication_no_hours_goal;

  /// No description provided for @predication_goal.
  ///
  /// In fr, this message translates to:
  /// **'Objectif'**
  String get predication_goal;

  /// No description provided for @predication_achieved.
  ///
  /// In fr, this message translates to:
  /// **'Réalisé'**
  String get predication_achieved;

  /// No description provided for @predication_exceeded.
  ///
  /// In fr, this message translates to:
  /// **'Dépassement'**
  String get predication_exceeded;

  /// No description provided for @predication_remaining_for_me.
  ///
  /// In fr, this message translates to:
  /// **'Il me reste'**
  String get predication_remaining_for_me;

  /// No description provided for @predication_days_left.
  ///
  /// In fr, this message translates to:
  /// **'Jours restants'**
  String get predication_days_left;

  /// No description provided for @predication_per_day.
  ///
  /// In fr, this message translates to:
  /// **'À faire par jour'**
  String get predication_per_day;

  /// No description provided for @predication_per_month.
  ///
  /// In fr, this message translates to:
  /// **'À faire par mois'**
  String get predication_per_month;

  /// No description provided for @predication_no_name.
  ///
  /// In fr, this message translates to:
  /// **'Sans nom'**
  String get predication_no_name;

  /// No description provided for @predication_outing_count_one.
  ///
  /// In fr, this message translates to:
  /// **'1 sortie'**
  String get predication_outing_count_one;

  /// No description provided for @predication_outing_count_other.
  ///
  /// In fr, this message translates to:
  /// **'{count} sorties'**
  String predication_outing_count_other(Object count);

  /// No description provided for @predication_last_outing_suffix.
  ///
  /// In fr, this message translates to:
  /// **' · dernière : {date}'**
  String predication_last_outing_suffix(Object date);

  /// No description provided for @predication_delete_activity_title.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer cette activité ?'**
  String get predication_delete_activity_title;

  /// No description provided for @predication_delete_activity_content.
  ///
  /// In fr, this message translates to:
  /// **'Cette action supprimera cette activité. Cette action est irréversible.'**
  String get predication_delete_activity_content;

  /// No description provided for @predication_month_total.
  ///
  /// In fr, this message translates to:
  /// **'{month} - Total : {total}'**
  String predication_month_total(Object month, Object total);

  /// No description provided for @predication_week_short.
  ///
  /// In fr, this message translates to:
  /// **'Sem.'**
  String get predication_week_short;

  /// No description provided for @predication_total_value.
  ///
  /// In fr, this message translates to:
  /// **'Total : {value}'**
  String predication_total_value(Object value);

  /// No description provided for @predication_entry_summary.
  ///
  /// In fr, this message translates to:
  /// **'Prédication : {preaching} | Crédit : {credit}'**
  String predication_entry_summary(Object credit, Object preaching);

  /// No description provided for @predication_period_title.
  ///
  /// In fr, this message translates to:
  /// **'Période {number} : {hours}'**
  String predication_period_title(Object hours, Object number);

  /// No description provided for @predication_credit_line.
  ///
  /// In fr, this message translates to:
  /// **'Crédit : {credit}'**
  String predication_credit_line(Object credit);

  /// No description provided for @predication_credit_line_with_notes.
  ///
  /// In fr, this message translates to:
  /// **'Crédit : {credit} | Notes : {notes}'**
  String predication_credit_line_with_notes(Object credit, Object notes);

  /// No description provided for @predication_start_time.
  ///
  /// In fr, this message translates to:
  /// **'Heure de début'**
  String get predication_start_time;

  /// No description provided for @predication_start_time_optional_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'HEURE DE DÉBUT (OPTIONNEL)'**
  String get predication_start_time_optional_uppercase;

  /// No description provided for @predication_all_day.
  ///
  /// In fr, this message translates to:
  /// **'Toute la journée'**
  String get predication_all_day;

  /// No description provided for @predication_remove_time.
  ///
  /// In fr, this message translates to:
  /// **'Retirer l\'heure'**
  String get predication_remove_time;

  /// No description provided for @predication_preaching_time_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'TEMPS DE PRÉDICATION'**
  String get predication_preaching_time_uppercase;

  /// No description provided for @predication_hours.
  ///
  /// In fr, this message translates to:
  /// **'Heures'**
  String get predication_hours;

  /// No description provided for @predication_minutes_short.
  ///
  /// In fr, this message translates to:
  /// **'Min'**
  String get predication_minutes_short;

  /// No description provided for @predication_credit_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'CRÉDIT D\'HEURES'**
  String get predication_credit_uppercase;

  /// No description provided for @predication_credit_hours.
  ///
  /// In fr, this message translates to:
  /// **'Crédit (h)'**
  String get predication_credit_hours;

  /// No description provided for @predication_credit_minutes.
  ///
  /// In fr, this message translates to:
  /// **'Crédit (min)'**
  String get predication_credit_minutes;

  /// No description provided for @predication_unknown.
  ///
  /// In fr, this message translates to:
  /// **'Inconnu'**
  String get predication_unknown;

  /// No description provided for @predication_create_named.
  ///
  /// In fr, this message translates to:
  /// **'Créer « {name} »'**
  String predication_create_named(Object name);

  /// No description provided for @people_search_contact.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher un contact'**
  String get people_search_contact;

  /// No description provided for @people_import_contacts.
  ///
  /// In fr, this message translates to:
  /// **'Importer des contacts'**
  String get people_import_contacts;

  /// No description provided for @people_import_from_contacts.
  ///
  /// In fr, this message translates to:
  /// **'Importer depuis mes contacts'**
  String get people_import_from_contacts;

  /// No description provided for @people_edit_contact.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le contact'**
  String get people_edit_contact;

  /// No description provided for @people_no_contact_matches.
  ///
  /// In fr, this message translates to:
  /// **'Aucun contact ne correspond à cette recherche.'**
  String get people_no_contact_matches;

  /// No description provided for @people_new_manual_contact.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau contact manuel'**
  String get people_new_manual_contact;

  /// No description provided for @people_search_name_hint.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher un nom...'**
  String get people_search_name_hint;

  /// No description provided for @people_last_name.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get people_last_name;

  /// No description provided for @people_phone.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone'**
  String get people_phone;

  /// No description provided for @people_email_optional.
  ///
  /// In fr, this message translates to:
  /// **'Email (optionnel)'**
  String get people_email_optional;

  /// No description provided for @people_address_optional.
  ///
  /// In fr, this message translates to:
  /// **'Adresse (optionnel)'**
  String get people_address_optional;

  /// No description provided for @people_linked_contact.
  ///
  /// In fr, this message translates to:
  /// **'Contact lié ✓'**
  String get people_linked_contact;

  /// No description provided for @debug_page_title.
  ///
  /// In fr, this message translates to:
  /// **'Page Debug'**
  String get debug_page_title;

  /// No description provided for @debug_databases.
  ///
  /// In fr, this message translates to:
  /// **'BASES DE DONNÉES'**
  String get debug_databases;

  /// No description provided for @debug_detach_databases.
  ///
  /// In fr, this message translates to:
  /// **'Détacher toutes les bases de données'**
  String get debug_detach_databases;

  /// No description provided for @debug_delete_catalog_mediator.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer Catalog & Mediator'**
  String get debug_delete_catalog_mediator;

  /// No description provided for @debug_logs_diagnostics.
  ///
  /// In fr, this message translates to:
  /// **'LOGS & DIAGNOSTIC'**
  String get debug_logs_diagnostics;

  /// No description provided for @debug_send_log_file.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer le fichier de logs'**
  String get debug_send_log_file;

  /// No description provided for @debug_share_log_description.
  ///
  /// In fr, this message translates to:
  /// **'Partager ou envoyer les logs de l\'application'**
  String get debug_share_log_description;

  /// No description provided for @debug_copy_logs.
  ///
  /// In fr, this message translates to:
  /// **'Copier les logs'**
  String get debug_copy_logs;

  /// No description provided for @debug_copy_log_description.
  ///
  /// In fr, this message translates to:
  /// **'Copier le texte des logs dans le presse-papier'**
  String get debug_copy_log_description;

  /// No description provided for @debug_backup_drive.
  ///
  /// In fr, this message translates to:
  /// **'SAUVEGARDE & DRIVE'**
  String get debug_backup_drive;

  /// No description provided for @debug_export_backup_description.
  ///
  /// In fr, this message translates to:
  /// **'Générer et exporter le fichier de sauvegarde utilisateur'**
  String get debug_export_backup_description;

  /// No description provided for @debug_sync_drive.
  ///
  /// In fr, this message translates to:
  /// **'Synchroniser / Mettre sur le Drive'**
  String get debug_sync_drive;

  /// No description provided for @debug_send_backup_cloud.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer directement la sauvegarde sur le Cloud'**
  String get debug_send_backup_cloud;

  /// No description provided for @debug_databases_detached.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les bases de données ont été détachées et fermées.'**
  String get debug_databases_detached;

  /// No description provided for @debug_databases_deleted.
  ///
  /// In fr, this message translates to:
  /// **'Bases Catalog et Mediator supprimées avec succès !'**
  String get debug_databases_deleted;

  /// No description provided for @debug_logs_copied.
  ///
  /// In fr, this message translates to:
  /// **'Logs copiés dans le presse-papier.'**
  String get debug_logs_copied;

  /// No description provided for @person_status_bible_student.
  ///
  /// In fr, this message translates to:
  /// **'Étudiant biblique'**
  String get person_status_bible_student;

  /// No description provided for @person_status_unbaptized_publisher.
  ///
  /// In fr, this message translates to:
  /// **'Proclamateur non baptisé'**
  String get person_status_unbaptized_publisher;

  /// No description provided for @person_status_baptized_publisher.
  ///
  /// In fr, this message translates to:
  /// **'Proclamateur baptisé'**
  String get person_status_baptized_publisher;

  /// No description provided for @person_status_other.
  ///
  /// In fr, this message translates to:
  /// **'Statut #{statusType}'**
  String person_status_other(Object statusType);

  /// No description provided for @person_role_ministerial_servant.
  ///
  /// In fr, this message translates to:
  /// **'Assistant ministériel'**
  String get person_role_ministerial_servant;

  /// No description provided for @person_role_elder.
  ///
  /// In fr, this message translates to:
  /// **'Ancien'**
  String get person_role_elder;

  /// No description provided for @person_role_other.
  ///
  /// In fr, this message translates to:
  /// **'Rôle #{roleType}'**
  String person_role_other(Object roleType);

  /// No description provided for @person_period_from_to.
  ///
  /// In fr, this message translates to:
  /// **'Du {start} au {end}'**
  String person_period_from_to(Object end, Object start);

  /// No description provided for @person_period_since.
  ///
  /// In fr, this message translates to:
  /// **'Depuis le {date}'**
  String person_period_since(Object date);

  /// No description provided for @person_period_until.
  ///
  /// In fr, this message translates to:
  /// **'Jusqu\'au {date}'**
  String person_period_until(Object date);

  /// No description provided for @person_dates_not_provided.
  ///
  /// In fr, this message translates to:
  /// **'Dates non renseignées'**
  String get person_dates_not_provided;

  /// No description provided for @person_edit_role.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le rôle'**
  String get person_edit_role;

  /// No description provided for @person_edit_status.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le statut'**
  String get person_edit_status;

  /// No description provided for @person_add_role.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un rôle'**
  String get person_add_role;

  /// No description provided for @person_add_status.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un statut'**
  String get person_add_status;

  /// No description provided for @person_start_date.
  ///
  /// In fr, this message translates to:
  /// **'Date de début'**
  String get person_start_date;

  /// No description provided for @person_end_date.
  ///
  /// In fr, this message translates to:
  /// **'Date de fin'**
  String get person_end_date;

  /// No description provided for @person_leave_empty_hint.
  ///
  /// In fr, this message translates to:
  /// **'Laisse vide si tu ne connais pas la date.'**
  String get person_leave_empty_hint;

  /// No description provided for @person_delete_role_title.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer ce rôle ?'**
  String get person_delete_role_title;

  /// No description provided for @person_delete_status_title.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer ce statut ?'**
  String get person_delete_status_title;

  /// No description provided for @person_delete_contact_title.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer ce contact ?'**
  String get person_delete_contact_title;

  /// No description provided for @person_delete_contact_content.
  ///
  /// In fr, this message translates to:
  /// **'Cette action est irréversible (cours bibliques et visites associés resteront mais ne seront plus reliés à personne).'**
  String get person_delete_contact_content;

  /// No description provided for @person_call.
  ///
  /// In fr, this message translates to:
  /// **'Appeler'**
  String get person_call;

  /// No description provided for @person_message.
  ///
  /// In fr, this message translates to:
  /// **'Message'**
  String get person_message;

  /// No description provided for @person_contact_details.
  ///
  /// In fr, this message translates to:
  /// **'Coordonnées'**
  String get person_contact_details;

  /// No description provided for @person_congregation.
  ///
  /// In fr, this message translates to:
  /// **'Assemblée'**
  String get person_congregation;

  /// No description provided for @congregations_none.
  ///
  /// In fr, this message translates to:
  /// **'Aucune assemblée locale'**
  String get congregations_none;

  /// No description provided for @person_no_congregation.
  ///
  /// In fr, this message translates to:
  /// **'Aucune assemblée'**
  String get person_no_congregation;

  /// No description provided for @person_preaching_together.
  ///
  /// In fr, this message translates to:
  /// **'Prédication ensemble'**
  String get person_preaching_together;

  /// No description provided for @person_no_outings_together.
  ///
  /// In fr, this message translates to:
  /// **'Aucune sortie ensemble'**
  String get person_no_outings_together;

  /// No description provided for @person_add_as_companion_hint.
  ///
  /// In fr, this message translates to:
  /// **'Ajoute cette personne comme compagnon dans ton rapport'**
  String get person_add_as_companion_hint;

  /// No description provided for @person_hours_together_outings_one.
  ///
  /// In fr, this message translates to:
  /// **'prêchées ensemble • 1 sortie'**
  String get person_hours_together_outings_one;

  /// No description provided for @person_hours_together_outings_other.
  ///
  /// In fr, this message translates to:
  /// **'prêchées ensemble • {count} sorties'**
  String person_hours_together_outings_other(Object count);

  /// No description provided for @person_statuses.
  ///
  /// In fr, this message translates to:
  /// **'Statuts'**
  String get person_statuses;

  /// No description provided for @person_no_status.
  ///
  /// In fr, this message translates to:
  /// **'Aucun statut'**
  String get person_no_status;

  /// No description provided for @person_roles.
  ///
  /// In fr, this message translates to:
  /// **'Rôles'**
  String get person_roles;

  /// No description provided for @person_no_role.
  ///
  /// In fr, this message translates to:
  /// **'Aucun rôle'**
  String get person_no_role;

  /// No description provided for @person_end_today.
  ///
  /// In fr, this message translates to:
  /// **'Terminer aujourd\'hui'**
  String get person_end_today;

  /// No description provided for @profile_title.
  ///
  /// In fr, this message translates to:
  /// **'Mon Profil'**
  String get profile_title;

  /// No description provided for @profile_myself.
  ///
  /// In fr, this message translates to:
  /// **'Moi'**
  String get profile_myself;

  /// No description provided for @profile_prompt.
  ///
  /// In fr, this message translates to:
  /// **'Cliquez ci-dessous pour renseigner vos informations'**
  String get profile_prompt;

  /// No description provided for @profile_birth_date.
  ///
  /// In fr, this message translates to:
  /// **'Date de Naissance'**
  String get profile_birth_date;

  /// No description provided for @profile_baptism_date.
  ///
  /// In fr, this message translates to:
  /// **'Date de Baptême'**
  String get profile_baptism_date;

  /// No description provided for @profile_not_provided.
  ///
  /// In fr, this message translates to:
  /// **'Non renseignée'**
  String get profile_not_provided;

  /// No description provided for @profile_notes.
  ///
  /// In fr, this message translates to:
  /// **'Remarques / Notes'**
  String get profile_notes;

  /// No description provided for @profile_email.
  ///
  /// In fr, this message translates to:
  /// **'E-mail'**
  String get profile_email;

  /// No description provided for @profile_address.
  ///
  /// In fr, this message translates to:
  /// **'Adresse'**
  String get profile_address;

  /// No description provided for @profile_baptism_info.
  ///
  /// In fr, this message translates to:
  /// **'Baptême : {date}'**
  String profile_baptism_info(Object date);

  /// No description provided for @action_default_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'PAR DÉFAUT'**
  String get action_default_uppercase;

  /// No description provided for @settings_choose_display.
  ///
  /// In fr, this message translates to:
  /// **'Choisir l\'écran d\'affichage'**
  String get settings_choose_display;

  /// No description provided for @settings_open_source_licenses_description.
  ///
  /// In fr, this message translates to:
  /// **'Afficher les licences open source des plugins de l\'application'**
  String get settings_open_source_licenses_description;

  /// No description provided for @settings_log_file.
  ///
  /// In fr, this message translates to:
  /// **'Fichier log'**
  String get settings_log_file;

  /// No description provided for @settings_log_file_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer le fichier log'**
  String get settings_log_file_subtitle;

  /// No description provided for @settings_webview_fast_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Utilise le WebView Fast pour améliorer les performances du Webview mais peut causer des problèmes de rapidité sur l\'application.'**
  String get settings_webview_fast_subtitle;

  /// No description provided for @settings_display_default_name.
  ///
  /// In fr, this message translates to:
  /// **'Écran'**
  String get settings_display_default_name;

  /// No description provided for @settings_display_selected.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionné'**
  String get settings_display_selected;

  /// No description provided for @settings_cloud_send_delta.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer mon delta (Drive)'**
  String get settings_cloud_send_delta;

  /// No description provided for @settings_cloud_receive_deltas.
  ///
  /// In fr, this message translates to:
  /// **'Récupérer les deltas (Drive)'**
  String get settings_cloud_receive_deltas;

  /// No description provided for @settings_import_delta_file.
  ///
  /// In fr, this message translates to:
  /// **'Importer un delta (fichier)'**
  String get settings_import_delta_file;

  /// No description provided for @settings_export_delta_file.
  ///
  /// In fr, this message translates to:
  /// **'Exporter mon delta (fichier)'**
  String get settings_export_delta_file;

  /// No description provided for @settings_userdata_export_to_jw_library.
  ///
  /// In fr, this message translates to:
  /// **'Exporter vers JW Library'**
  String get settings_userdata_export_to_jw_library;

  /// No description provided for @settings_notifications_preaching_report.
  ///
  /// In fr, this message translates to:
  /// **'Rapport de prédication'**
  String get settings_notifications_preaching_report;

  /// No description provided for @settings_notifications_preaching_report_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Le 1er de chaque mois, {hour}'**
  String settings_notifications_preaching_report_subtitle(Object hour);

  /// No description provided for @notification_daily_text_title.
  ///
  /// In fr, this message translates to:
  /// **'Texte du jour'**
  String get notification_daily_text_title;

  /// No description provided for @notification_read_text.
  ///
  /// In fr, this message translates to:
  /// **'Lire le texte'**
  String get notification_read_text;

  /// No description provided for @notification_read_bible.
  ///
  /// In fr, this message translates to:
  /// **'Lire la Bible'**
  String get notification_read_bible;

  /// No description provided for @notification_daily_text_body.
  ///
  /// In fr, this message translates to:
  /// **'Cliquez ici pour lire le texte du jour'**
  String get notification_daily_text_body;

  /// No description provided for @notification_bible_reading_title.
  ///
  /// In fr, this message translates to:
  /// **'Lecture de la Bible'**
  String get notification_bible_reading_title;

  /// No description provided for @notification_bible_reading_body.
  ///
  /// In fr, this message translates to:
  /// **'Cliquez ici pour ouvrir la Bible'**
  String get notification_bible_reading_body;

  /// No description provided for @notification_downloads_channel.
  ///
  /// In fr, this message translates to:
  /// **'Téléchargements'**
  String get notification_downloads_channel;

  /// No description provided for @notification_download_progress_description.
  ///
  /// In fr, this message translates to:
  /// **'Notifications de téléchargement avec progression'**
  String get notification_download_progress_description;

  /// No description provided for @notification_downloads_complete_channel.
  ///
  /// In fr, this message translates to:
  /// **'Téléchargements terminés'**
  String get notification_downloads_complete_channel;

  /// No description provided for @notification_download_complete_description.
  ///
  /// In fr, this message translates to:
  /// **'Notifications de fin de téléchargement'**
  String get notification_download_complete_description;

  /// No description provided for @cloud_update_from_cloud.
  ///
  /// In fr, this message translates to:
  /// **'Mise à jour depuis le cloud'**
  String get cloud_update_from_cloud;

  /// No description provided for @cloud_less_recent_warning.
  ///
  /// In fr, this message translates to:
  /// **'Le cloud est moins récent que votre appareil.'**
  String get cloud_less_recent_warning;

  /// No description provided for @cloud_this_device.
  ///
  /// In fr, this message translates to:
  /// **'Cet appareil'**
  String get cloud_this_device;

  /// No description provided for @cloud_importing_backup.
  ///
  /// In fr, this message translates to:
  /// **'Importation de la sauvegarde depuis Google Drive'**
  String get cloud_importing_backup;

  /// No description provided for @cloud_sync_success.
  ///
  /// In fr, this message translates to:
  /// **'Synchronisation réussie !'**
  String get cloud_sync_success;

  /// No description provided for @action_save_backup.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer la sauvegarde'**
  String get action_save_backup;

  /// No description provided for @releases_all_versions.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les versions'**
  String get releases_all_versions;

  /// No description provided for @releases_title.
  ///
  /// In fr, this message translates to:
  /// **'Les mises à jour de l\'application'**
  String get releases_title;

  /// No description provided for @releases_filter_version.
  ///
  /// In fr, this message translates to:
  /// **'Filtrer par version:'**
  String get releases_filter_version;

  /// No description provided for @label_commentary.
  ///
  /// In fr, this message translates to:
  /// **'Commentaires'**
  String get label_commentary;

  /// No description provided for @label_medias.
  ///
  /// In fr, this message translates to:
  /// **'Médias'**
  String get label_medias;

  /// No description provided for @label_guide.
  ///
  /// In fr, this message translates to:
  /// **'Guide de recherche'**
  String get label_guide;

  /// No description provided for @label_footnotes.
  ///
  /// In fr, this message translates to:
  /// **'Notes en bas de page'**
  String get label_footnotes;

  /// No description provided for @label_versions.
  ///
  /// In fr, this message translates to:
  /// **'Versions de la Bible'**
  String get label_versions;

  /// No description provided for @predication_stats_title.
  ///
  /// In fr, this message translates to:
  /// **'Statistiques'**
  String get predication_stats_title;

  /// No description provided for @predication_program_tab.
  ///
  /// In fr, this message translates to:
  /// **'PROGRAMMER'**
  String get predication_program_tab;

  /// No description provided for @predication_status_stop_service.
  ///
  /// In fr, this message translates to:
  /// **'Proclamateur (Arrêter le service)'**
  String get predication_status_stop_service;

  /// No description provided for @predication_hours_goal.
  ///
  /// In fr, this message translates to:
  /// **'Objectif d\'heures'**
  String get predication_hours_goal;

  /// No description provided for @predication_goal_15h.
  ///
  /// In fr, this message translates to:
  /// **'15 heures'**
  String get predication_goal_15h;

  /// No description provided for @predication_goal_30h.
  ///
  /// In fr, this message translates to:
  /// **'30 heures'**
  String get predication_goal_30h;

  /// No description provided for @predication_until_further_notice.
  ///
  /// In fr, this message translates to:
  /// **'Jusqu\'à nouvel ordre'**
  String get predication_until_further_notice;

  /// No description provided for @predication_proportional_adjustment.
  ///
  /// In fr, this message translates to:
  /// **'Ajuste les heures pour l\'année en cours'**
  String get predication_proportional_adjustment;

  /// No description provided for @predication_full_year_600h.
  ///
  /// In fr, this message translates to:
  /// **'Année complète (600h)'**
  String get predication_full_year_600h;

  /// No description provided for @predication_goal_monthly.
  ///
  /// In fr, this message translates to:
  /// **'Objectif du mois'**
  String get predication_goal_monthly;

  /// No description provided for @predication_goal_annual.
  ///
  /// In fr, this message translates to:
  /// **'Objectif annuel'**
  String get predication_goal_annual;

  /// No description provided for @predication_goal_reached.
  ///
  /// In fr, this message translates to:
  /// **'Objectif atteint, bravo !'**
  String get predication_goal_reached;

  /// No description provided for @predication_goal_annual_reached.
  ///
  /// In fr, this message translates to:
  /// **'Objectif annuel atteint, bravo !'**
  String get predication_goal_annual_reached;

  /// No description provided for @predication_service_year_title.
  ///
  /// In fr, this message translates to:
  /// **'Année de service {start}-{end}'**
  String predication_service_year_title(Object end, Object start);

  /// No description provided for @predication_total_preaching_credit.
  ///
  /// In fr, this message translates to:
  /// **'Total (prédication + crédit)'**
  String get predication_total_preaching_credit;

  /// No description provided for @predication_monthly_average.
  ///
  /// In fr, this message translates to:
  /// **'Moyenne par mois'**
  String get predication_monthly_average;

  /// No description provided for @predication_outing_average.
  ///
  /// In fr, this message translates to:
  /// **'Moyenne par sortie'**
  String get predication_outing_average;

  /// No description provided for @predication_outings_count.
  ///
  /// In fr, this message translates to:
  /// **'Sorties'**
  String get predication_outings_count;

  /// No description provided for @predication_preaching_days_count.
  ///
  /// In fr, this message translates to:
  /// **'Jours de prédication'**
  String get predication_preaching_days_count;

  /// No description provided for @predication_annual_projection.
  ///
  /// In fr, this message translates to:
  /// **'Projection sur l\'année'**
  String get predication_annual_projection;

  /// No description provided for @predication_required_monthly_average.
  ///
  /// In fr, this message translates to:
  /// **'Moyenne mensuelle requise'**
  String get predication_required_monthly_average;

  /// No description provided for @predication_monthly_hours_title.
  ///
  /// In fr, this message translates to:
  /// **'Heures par mois'**
  String get predication_monthly_hours_title;

  /// No description provided for @predication_companions_tab_year.
  ///
  /// In fr, this message translates to:
  /// **'Année'**
  String get predication_companions_tab_year;

  /// No description provided for @predication_companions_tab_total.
  ///
  /// In fr, this message translates to:
  /// **'Total'**
  String get predication_companions_tab_total;

  /// No description provided for @predication_no_companions_recorded.
  ///
  /// In fr, this message translates to:
  /// **'Aucune prédication avec un compagnon enregistrée.'**
  String get predication_no_companions_recorded;

  /// No description provided for @predication_companions_title.
  ///
  /// In fr, this message translates to:
  /// **'Avec qui j\'ai prêché'**
  String get predication_companions_title;

  /// No description provided for @predication_bible_studies_and_visits_title.
  ///
  /// In fr, this message translates to:
  /// **'Cours bibliques et nouvelles visites'**
  String get predication_bible_studies_and_visits_title;

  /// No description provided for @predication_active_bible_studies.
  ///
  /// In fr, this message translates to:
  /// **'Cours bibliques actifs'**
  String get predication_active_bible_studies;

  /// No description provided for @predication_people_to_revisit.
  ///
  /// In fr, this message translates to:
  /// **'Personnes à revoir'**
  String get predication_people_to_revisit;

  /// No description provided for @predication_study_hours_annual.
  ///
  /// In fr, this message translates to:
  /// **'Heures avec un étudiant (année)'**
  String get predication_study_hours_annual;

  /// No description provided for @predication_stats_menu_title.
  ///
  /// In fr, this message translates to:
  /// **'Statistiques'**
  String get predication_stats_menu_title;

  /// No description provided for @predication_stats_menu_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Heures, moyennes, compagnons de prédication'**
  String get predication_stats_menu_subtitle;

  /// No description provided for @predication_territories_menu_title.
  ///
  /// In fr, this message translates to:
  /// **'Territoires'**
  String get predication_territories_menu_title;

  /// No description provided for @predication_letters_menu_title.
  ///
  /// In fr, this message translates to:
  /// **'Courriers & QR'**
  String get predication_letters_menu_title;

  /// No description provided for @predication_letters_menu_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Lettres à déposer chez les absents, et codes QR'**
  String get predication_letters_menu_subtitle;

  /// No description provided for @predication_forebears_menu_title.
  ///
  /// In fr, this message translates to:
  /// **'Forebears'**
  String get predication_forebears_menu_title;

  /// No description provided for @chronometer_lap.
  ///
  /// In fr, this message translates to:
  /// **'Tour {number}'**
  String chronometer_lap(Object number);

  /// No description provided for @chronometer_lap_button.
  ///
  /// In fr, this message translates to:
  /// **'Tour'**
  String get chronometer_lap_button;

  /// No description provided for @chronometer_start.
  ///
  /// In fr, this message translates to:
  /// **'Démarrer'**
  String get chronometer_start;

  /// No description provided for @attendants_title.
  ///
  /// In fr, this message translates to:
  /// **'Assistance Réunion'**
  String get attendants_title;

  /// No description provided for @attendants_count_label.
  ///
  /// In fr, this message translates to:
  /// **'Nombre de présents'**
  String get attendants_count_label;

  /// No description provided for @action_attendants.
  ///
  /// In fr, this message translates to:
  /// **'Accueil'**
  String get action_attendants;

  /// No description provided for @workship_no_program_convention.
  ///
  /// In fr, this message translates to:
  /// **'Pas de programme pour l\'Assemblée Régionale'**
  String get workship_no_program_convention;

  /// No description provided for @workship_no_program_circuit_br.
  ///
  /// In fr, this message translates to:
  /// **'Pas de programme pour l\'Assemblée de circonscription avec un représentant de la filiale'**
  String get workship_no_program_circuit_br;

  /// No description provided for @workship_no_program_circuit_co.
  ///
  /// In fr, this message translates to:
  /// **'Pas de programme pour l\'Assemblée de circonscription avec le responsable de circonscription'**
  String get workship_no_program_circuit_co;

  /// No description provided for @people_sort_and_filter.
  ///
  /// In fr, this message translates to:
  /// **'Trier et filtrer'**
  String get people_sort_and_filter;

  /// No description provided for @people_sort_name.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get people_sort_name;

  /// No description provided for @people_congregation.
  ///
  /// In fr, this message translates to:
  /// **'Assemblée'**
  String get people_congregation;

  /// No description provided for @people_status.
  ///
  /// In fr, this message translates to:
  /// **'Statut'**
  String get people_status;

  /// No description provided for @people_role.
  ///
  /// In fr, this message translates to:
  /// **'Rôle'**
  String get people_role;

  /// No description provided for @people_sort_status_pioneers_first.
  ///
  /// In fr, this message translates to:
  /// **'Statut (pionniers en premier)'**
  String get people_sort_status_pioneers_first;

  /// No description provided for @people_sort_role_elders_first.
  ///
  /// In fr, this message translates to:
  /// **'Rôle (anciens, assistants…)'**
  String get people_sort_role_elders_first;

  /// No description provided for @people_all_congregations.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les assemblées'**
  String get people_all_congregations;

  /// No description provided for @people_all_statuses.
  ///
  /// In fr, this message translates to:
  /// **'Tous les statuts'**
  String get people_all_statuses;

  /// No description provided for @people_all_pioneers.
  ///
  /// In fr, this message translates to:
  /// **'Tous les pionniers'**
  String get people_all_pioneers;

  /// No description provided for @people_all_roles.
  ///
  /// In fr, this message translates to:
  /// **'Tous les rôles'**
  String get people_all_roles;

  /// No description provided for @people_pioneers.
  ///
  /// In fr, this message translates to:
  /// **'Pionniers'**
  String get people_pioneers;

  /// No description provided for @people_no_congregation.
  ///
  /// In fr, this message translates to:
  /// **'Sans assemblée'**
  String get people_no_congregation;

  /// No description provided for @people_no_status.
  ///
  /// In fr, this message translates to:
  /// **'Sans statut'**
  String get people_no_status;

  /// No description provided for @people_no_role.
  ///
  /// In fr, this message translates to:
  /// **'Sans rôle'**
  String get people_no_role;

  /// No description provided for @people_with_role.
  ///
  /// In fr, this message translates to:
  /// **'Avec un rôle'**
  String get people_with_role;

  /// No description provided for @people_delete_contact.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer le contact'**
  String get people_delete_contact;

  /// No description provided for @people_delete_contact_confirm.
  ///
  /// In fr, this message translates to:
  /// **'Voulez-vous vraiment supprimer {name} ?'**
  String people_delete_contact_confirm(Object name);

  /// No description provided for @people_contact_deleted.
  ///
  /// In fr, this message translates to:
  /// **'Contact supprimé.'**
  String get people_contact_deleted;

  /// No description provided for @people_delete_multiple.
  ///
  /// In fr, this message translates to:
  /// **'Suppression multiple'**
  String get people_delete_multiple;

  /// No description provided for @people_delete_multiple_confirm.
  ///
  /// In fr, this message translates to:
  /// **'Voulez-vous supprimer ces {count} contact(s) sélectionné(s) ?'**
  String people_delete_multiple_confirm(Object count);

  /// No description provided for @people_contacts_deleted.
  ///
  /// In fr, this message translates to:
  /// **'{count} contact(s) supprimé(s).'**
  String people_contacts_deleted(Object count);

  /// No description provided for @people_congregation_of_contacts.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{Assemblée du contact} other{Assemblée des {count} contacts}}'**
  String people_congregation_of_contacts(num count);

  /// No description provided for @people_contacts_imported.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 contact importé.} other{{count} contacts importés.}}'**
  String people_contacts_imported(num count);

  /// No description provided for @people_selected_count.
  ///
  /// In fr, this message translates to:
  /// **'{count} sélectionné(s)'**
  String people_selected_count(Object count);

  /// No description provided for @people_no_contact_matches_filters.
  ///
  /// In fr, this message translates to:
  /// **'Aucun contact ne correspond à ces filtres.'**
  String get people_no_contact_matches_filters;

  /// No description provided for @people_empty_list.
  ///
  /// In fr, this message translates to:
  /// **'Aucun contact. Ajoute un frère ou une sœur manuellement,\nou importe-les depuis les contacts de ton téléphone.'**
  String get people_empty_list;

  /// No description provided for @pdf_import_title.
  ///
  /// In fr, this message translates to:
  /// **'Importer un PDF'**
  String get pdf_import_title;

  /// No description provided for @pdf_import_replace_title.
  ///
  /// In fr, this message translates to:
  /// **'Remplacer le PDF'**
  String get pdf_import_replace_title;

  /// No description provided for @pdf_import_label_title.
  ///
  /// In fr, this message translates to:
  /// **'Titre'**
  String get pdf_import_label_title;

  /// No description provided for @pdf_import_label_language.
  ///
  /// In fr, this message translates to:
  /// **'Langue'**
  String get pdf_import_label_language;

  /// No description provided for @pdf_import_label_category.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie'**
  String get pdf_import_label_category;

  /// No description provided for @pdf_import_label_subcategory.
  ///
  /// In fr, this message translates to:
  /// **'Sous-catégorie'**
  String get pdf_import_label_subcategory;

  /// No description provided for @pdf_import_subcategory_none.
  ///
  /// In fr, this message translates to:
  /// **'Aucune'**
  String get pdf_import_subcategory_none;

  /// No description provided for @pdf_import_label_year.
  ///
  /// In fr, this message translates to:
  /// **'Année'**
  String get pdf_import_label_year;

  /// No description provided for @pdf_import_year_helper.
  ///
  /// In fr, this message translates to:
  /// **'Utilisé pour le tri par année'**
  String get pdf_import_year_helper;

  /// No description provided for @pdf_import_choose_language.
  ///
  /// In fr, this message translates to:
  /// **'Choisir une langue'**
  String get pdf_import_choose_language;

  /// No description provided for @pdf_import_error.
  ///
  /// In fr, this message translates to:
  /// **'Erreur lors de l\'import du PDF'**
  String get pdf_import_error;

  /// No description provided for @pdf_file_not_found.
  ///
  /// In fr, this message translates to:
  /// **'Fichier PDF introuvable'**
  String get pdf_file_not_found;

  /// No description provided for @pdf_delete_title.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer le PDF'**
  String get pdf_delete_title;

  /// No description provided for @pdf_delete_confirm.
  ///
  /// In fr, this message translates to:
  /// **'Voulez-vous supprimer « {title} » ?'**
  String pdf_delete_confirm(Object title);

  /// No description provided for @note_editor_bold.
  ///
  /// In fr, this message translates to:
  /// **'Gras'**
  String get note_editor_bold;

  /// No description provided for @note_editor_italic.
  ///
  /// In fr, this message translates to:
  /// **'Italique'**
  String get note_editor_italic;

  /// No description provided for @note_editor_underline.
  ///
  /// In fr, this message translates to:
  /// **'Souligné'**
  String get note_editor_underline;

  /// No description provided for @note_editor_spell.
  ///
  /// In fr, this message translates to:
  /// **'Correction orthographique'**
  String get note_editor_spell;

  /// No description provided for @note_editor_color.
  ///
  /// In fr, this message translates to:
  /// **'Couleur du texte'**
  String get note_editor_color;

  /// No description provided for @note_editor_default_color.
  ///
  /// In fr, this message translates to:
  /// **'Couleur par défaut'**
  String get note_editor_default_color;

  /// No description provided for @note_editor_left.
  ///
  /// In fr, this message translates to:
  /// **'Aligner à gauche'**
  String get note_editor_left;

  /// No description provided for @note_editor_center.
  ///
  /// In fr, this message translates to:
  /// **'Centrer'**
  String get note_editor_center;

  /// No description provided for @note_editor_right.
  ///
  /// In fr, this message translates to:
  /// **'Aligner à droite'**
  String get note_editor_right;

  /// No description provided for @note_editor_ul.
  ///
  /// In fr, this message translates to:
  /// **'Liste à puces'**
  String get note_editor_ul;

  /// No description provided for @note_editor_ol.
  ///
  /// In fr, this message translates to:
  /// **'Liste numérotée'**
  String get note_editor_ol;

  /// No description provided for @note_editor_checklist.
  ///
  /// In fr, this message translates to:
  /// **'Liste à cocher'**
  String get note_editor_checklist;

  /// No description provided for @note_editor_quote.
  ///
  /// In fr, this message translates to:
  /// **'Citation'**
  String get note_editor_quote;

  /// No description provided for @note_editor_undo.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get note_editor_undo;

  /// No description provided for @note_editor_redo.
  ///
  /// In fr, this message translates to:
  /// **'Rétablir'**
  String get note_editor_redo;

  /// No description provided for @note_editor_caps.
  ///
  /// In fr, this message translates to:
  /// **'Majuscules (Aa → AA → aa)'**
  String get note_editor_caps;

  /// No description provided for @note_editor_clear.
  ///
  /// In fr, this message translates to:
  /// **'Effacer la mise en forme'**
  String get note_editor_clear;

  /// No description provided for @note_editor_outdent.
  ///
  /// In fr, this message translates to:
  /// **'Décaler vers la gauche'**
  String get note_editor_outdent;

  /// No description provided for @note_editor_indent.
  ///
  /// In fr, this message translates to:
  /// **'Décaler vers la droite'**
  String get note_editor_indent;

  /// No description provided for @note_editor_link.
  ///
  /// In fr, this message translates to:
  /// **'Lien'**
  String get note_editor_link;

  /// No description provided for @note_editor_link_url.
  ///
  /// In fr, this message translates to:
  /// **'Adresse du lien (https://…)'**
  String get note_editor_link_url;

  /// No description provided for @note_editor_remove_link.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer le lien'**
  String get note_editor_remove_link;

  /// No description provided for @note_editor_unlink.
  ///
  /// In fr, this message translates to:
  /// **'Retirer le lien'**
  String get note_editor_unlink;

  /// No description provided for @note_editor_article.
  ///
  /// In fr, this message translates to:
  /// **'Insérer un document'**
  String get note_editor_article;

  /// No description provided for @note_editor_publication.
  ///
  /// In fr, this message translates to:
  /// **'Insérer une publication'**
  String get note_editor_publication;

  /// No description provided for @note_editor_media.
  ///
  /// In fr, this message translates to:
  /// **'Insérer une vidéo ou un audio'**
  String get note_editor_media;

  /// No description provided for @note_editor_image.
  ///
  /// In fr, this message translates to:
  /// **'Image'**
  String get note_editor_image;

  /// No description provided for @note_editor_grid.
  ///
  /// In fr, this message translates to:
  /// **'Tableau'**
  String get note_editor_grid;

  /// No description provided for @note_editor_columns.
  ///
  /// In fr, this message translates to:
  /// **'Colonnes'**
  String get note_editor_columns;

  /// No description provided for @note_editor_rows.
  ///
  /// In fr, this message translates to:
  /// **'Lignes'**
  String get note_editor_rows;

  /// No description provided for @note_editor_insert.
  ///
  /// In fr, this message translates to:
  /// **'Insérer'**
  String get note_editor_insert;

  /// No description provided for @note_editor_date.
  ///
  /// In fr, this message translates to:
  /// **'Date'**
  String get note_editor_date;

  /// No description provided for @note_editor_today.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd\'hui'**
  String get note_editor_today;

  /// No description provided for @note_editor_icon.
  ///
  /// In fr, this message translates to:
  /// **'Insérer une icône'**
  String get note_editor_icon;

  /// No description provided for @note_editor_icon_name.
  ///
  /// In fr, this message translates to:
  /// **'Nom de l\'icône (ex. puzzle-pieces)'**
  String get note_editor_icon_name;

  /// No description provided for @note_editor_icon_none.
  ///
  /// In fr, this message translates to:
  /// **'Aucune icône'**
  String get note_editor_icon_none;

  /// No description provided for @dialog_identification_title.
  ///
  /// In fr, this message translates to:
  /// **'Identification'**
  String get dialog_identification_title;

  /// No description provided for @dialog_identification_desc.
  ///
  /// In fr, this message translates to:
  /// **'Cette identification te permet de retrouver tes retours sur un autre appareil.'**
  String get dialog_identification_desc;

  /// No description provided for @dialog_identification_error_fields.
  ///
  /// In fr, this message translates to:
  /// **'Merci de remplir le prénom, le nom et la date de naissance.'**
  String get dialog_identification_error_fields;

  /// No description provided for @dialog_identification_error_save.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d\'enregistrer le profil. Vérifie ta connexion et réessaie.'**
  String get dialog_identification_error_save;

  /// No description provided for @delta_apply_title_one.
  ///
  /// In fr, this message translates to:
  /// **'Appliquer le delta'**
  String get delta_apply_title_one;

  /// No description provided for @delta_apply_title_many.
  ///
  /// In fr, this message translates to:
  /// **'Appliquer {count} deltas'**
  String delta_apply_title_many(Object count);

  /// No description provided for @delta_device_default.
  ///
  /// In fr, this message translates to:
  /// **'Appareil'**
  String get delta_device_default;

  /// No description provided for @delta_full_label.
  ///
  /// In fr, this message translates to:
  /// **'(complet)'**
  String get delta_full_label;

  /// No description provided for @delta_conflict_title.
  ///
  /// In fr, this message translates to:
  /// **'En cas de conflit :'**
  String get delta_conflict_title;

  /// No description provided for @delta_conflict_newest.
  ///
  /// In fr, this message translates to:
  /// **'Garder le plus récent'**
  String get delta_conflict_newest;

  /// No description provided for @delta_conflict_mine.
  ///
  /// In fr, this message translates to:
  /// **'Garder ma version'**
  String get delta_conflict_mine;

  /// No description provided for @delta_conflict_theirs.
  ///
  /// In fr, this message translates to:
  /// **'Prendre la version reçue'**
  String get delta_conflict_theirs;

  /// No description provided for @delta_apply_button.
  ///
  /// In fr, this message translates to:
  /// **'APPLIQUER'**
  String get delta_apply_button;

  /// No description provided for @delta_applying.
  ///
  /// In fr, this message translates to:
  /// **'Application des modifications…'**
  String get delta_applying;

  /// No description provided for @delta_applied_title.
  ///
  /// In fr, this message translates to:
  /// **'Delta appliqué'**
  String get delta_applied_title;

  /// No description provided for @delta_error_apply.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d\'appliquer le delta'**
  String get delta_error_apply;

  /// No description provided for @pitch_plus_2.
  ///
  /// In fr, this message translates to:
  /// **'+2 demi-tons au-dessus'**
  String get pitch_plus_2;

  /// No description provided for @pitch_plus_1.
  ///
  /// In fr, this message translates to:
  /// **'+1 demi-ton au-dessus'**
  String get pitch_plus_1;

  /// No description provided for @pitch_normal.
  ///
  /// In fr, this message translates to:
  /// **'Pitch normal'**
  String get pitch_normal;

  /// No description provided for @pitch_minus_1.
  ///
  /// In fr, this message translates to:
  /// **'-1 demi-ton en dessous'**
  String get pitch_minus_1;

  /// No description provided for @pitch_minus_2.
  ///
  /// In fr, this message translates to:
  /// **'-2 demi-tons en dessous'**
  String get pitch_minus_2;

  /// No description provided for @territory_delete_confirm_title.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer ce territoire ?'**
  String get territory_delete_confirm_title;

  /// No description provided for @territory_delete_confirm_message.
  ///
  /// In fr, this message translates to:
  /// **'Ce territoire sera supprimé. Cette action est irréversible.'**
  String get territory_delete_confirm_message;

  /// No description provided for @html_editor_title.
  ///
  /// In fr, this message translates to:
  /// **'Éditeur HTML'**
  String get html_editor_title;

  /// No description provided for @html_editor_placeholder.
  ///
  /// In fr, this message translates to:
  /// **'Éditez le HTML ici'**
  String get html_editor_placeholder;

  /// No description provided for @rear_display_tooltip.
  ///
  /// In fr, this message translates to:
  /// **'Afficher sur l\'écran arrière'**
  String get rear_display_tooltip;

  /// No description provided for @rear_display_sent.
  ///
  /// In fr, this message translates to:
  /// **'Envoyé à l\'écran arrière'**
  String get rear_display_sent;

  /// No description provided for @rear_display_test_title.
  ///
  /// In fr, this message translates to:
  /// **'Tester l\'écran arrière'**
  String get rear_display_test_title;

  /// No description provided for @rear_display_test_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Afficher l\'horloge sur l\'écran arrière'**
  String get rear_display_test_subtitle;

  /// No description provided for @rear_display_clock_shown.
  ///
  /// In fr, this message translates to:
  /// **'Horloge affichée sur l\'écran arrière'**
  String get rear_display_clock_shown;

  /// No description provided for @congregation_optional.
  ///
  /// In fr, this message translates to:
  /// **'Assemblée (optionnel)'**
  String get congregation_optional;

  /// No description provided for @congregation_none.
  ///
  /// In fr, this message translates to:
  /// **'Aucune'**
  String get congregation_none;

  /// No description provided for @attribution_no_studies.
  ///
  /// In fr, this message translates to:
  /// **'Aucun cours/visite en cours pour l\'instant.'**
  String get attribution_no_studies;

  /// No description provided for @congregation_not_found.
  ///
  /// In fr, this message translates to:
  /// **'Aucune assemblée trouvée'**
  String get congregation_not_found;

  /// No description provided for @bible_chapters_unavailable.
  ///
  /// In fr, this message translates to:
  /// **'Chapitres non disponibles.'**
  String get bible_chapters_unavailable;

  /// No description provided for @feedback_priority_label.
  ///
  /// In fr, this message translates to:
  /// **'Priorité'**
  String get feedback_priority_label;

  /// No description provided for @error_generic.
  ///
  /// In fr, this message translates to:
  /// **'Erreur'**
  String get error_generic;

  /// No description provided for @error_loading.
  ///
  /// In fr, this message translates to:
  /// **'Erreur de chargement'**
  String get error_loading;

  /// No description provided for @no_results.
  ///
  /// In fr, this message translates to:
  /// **'Aucun résultat'**
  String get no_results;

  /// No description provided for @no_definition_found.
  ///
  /// In fr, this message translates to:
  /// **'Aucune définition trouvée pour « {query} ».'**
  String no_definition_found(Object query);

  /// No description provided for @no_wikipedia_found.
  ///
  /// In fr, this message translates to:
  /// **'Aucun article Wikipédia trouvé pour « {query} ».'**
  String no_wikipedia_found(Object query);

  /// No description provided for @publication_filename.
  ///
  /// In fr, this message translates to:
  /// **'Nom du fichier : {name}'**
  String publication_filename(Object name);

  /// No description provided for @publication_filesize.
  ///
  /// In fr, this message translates to:
  /// **'Taille : {size}'**
  String publication_filesize(Object size);

  /// No description provided for @publication_fileformat.
  ///
  /// In fr, this message translates to:
  /// **'Format(s) : {format}'**
  String publication_fileformat(Object format);

  /// No description provided for @widget_publication.
  ///
  /// In fr, this message translates to:
  /// **'Publication'**
  String get widget_publication;

  /// No description provided for @widget_publication_desc.
  ///
  /// In fr, this message translates to:
  /// **'Affiche une publication sur votre écran d\'accueil'**
  String get widget_publication_desc;

  /// No description provided for @widget_daily_text.
  ///
  /// In fr, this message translates to:
  /// **'Texte du jour'**
  String get widget_daily_text;

  /// No description provided for @widget_daily_text_desc.
  ///
  /// In fr, this message translates to:
  /// **'Le texte du jour avec le verset biblique'**
  String get widget_daily_text_desc;

  /// No description provided for @widget_meeting.
  ///
  /// In fr, this message translates to:
  /// **'Réunions'**
  String get widget_meeting;

  /// No description provided for @widget_meeting_desc.
  ///
  /// In fr, this message translates to:
  /// **'Prochaine réunion et compte à rebours'**
  String get widget_meeting_desc;

  /// No description provided for @widget_meeting_next.
  ///
  /// In fr, this message translates to:
  /// **'Prochaine réunion'**
  String get widget_meeting_next;

  /// No description provided for @widget_meeting_midweek.
  ///
  /// In fr, this message translates to:
  /// **'Réunion de semaine'**
  String get widget_meeting_midweek;

  /// No description provided for @widget_meeting_weekend.
  ///
  /// In fr, this message translates to:
  /// **'Réunion du week-end'**
  String get widget_meeting_weekend;

  /// No description provided for @widget_meeting_countdown.
  ///
  /// In fr, this message translates to:
  /// **'Dans {days} jour(s)'**
  String widget_meeting_countdown(Object days);

  /// No description provided for @widget_meeting_today.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd\'hui'**
  String get widget_meeting_today;

  /// No description provided for @widget_visits_desc.
  ///
  /// In fr, this message translates to:
  /// **'Les personnes à revoir et leur dernière visite'**
  String get widget_visits_desc;

  /// No description provided for @widget_studies_desc.
  ///
  /// In fr, this message translates to:
  /// **'Vos cours bibliques en cours'**
  String get widget_studies_desc;

  /// No description provided for @widget_reading_desc.
  ///
  /// In fr, this message translates to:
  /// **'Votre progression de lecture biblique'**
  String get widget_reading_desc;

  /// No description provided for @widget_ministry.
  ///
  /// In fr, this message translates to:
  /// **'Service'**
  String get widget_ministry;

  /// No description provided for @widget_ministry_desc.
  ///
  /// In fr, this message translates to:
  /// **'Vos statistiques de service'**
  String get widget_ministry_desc;

  /// No description provided for @widget_ministry_hours.
  ///
  /// In fr, this message translates to:
  /// **'heures'**
  String get widget_ministry_hours;

  /// No description provided for @widget_ministry_studies.
  ///
  /// In fr, this message translates to:
  /// **'études'**
  String get widget_ministry_studies;

  /// No description provided for @widget_ministry_add_time.
  ///
  /// In fr, this message translates to:
  /// **'+ Ajouter du temps'**
  String get widget_ministry_add_time;

  /// No description provided for @widget_memorial.
  ///
  /// In fr, this message translates to:
  /// **'Mémorial'**
  String get widget_memorial;

  /// No description provided for @widget_memorial_desc.
  ///
  /// In fr, this message translates to:
  /// **'Compte à rebours vers le Mémorial'**
  String get widget_memorial_desc;

  /// No description provided for @widget_memorial_countdown.
  ///
  /// In fr, this message translates to:
  /// **'Dans {days} jour(s)'**
  String widget_memorial_countdown(Object days);

  /// No description provided for @widget_memorial_today.
  ///
  /// In fr, this message translates to:
  /// **'C\'est aujourd\'hui !'**
  String get widget_memorial_today;

  /// No description provided for @widget_yeartext.
  ///
  /// In fr, this message translates to:
  /// **'Texte de l\'année'**
  String get widget_yeartext;

  /// No description provided for @widget_yeartext_desc.
  ///
  /// In fr, this message translates to:
  /// **'Le texte de l\'année en cours'**
  String get widget_yeartext_desc;

  /// No description provided for @widget_quick_open.
  ///
  /// In fr, this message translates to:
  /// **'Accès rapide'**
  String get widget_quick_open;

  /// No description provided for @widget_quick_open_desc.
  ///
  /// In fr, this message translates to:
  /// **'Accès rapide aux fonctions principales'**
  String get widget_quick_open_desc;

  /// No description provided for @widget_quick_bible.
  ///
  /// In fr, this message translates to:
  /// **'Bible'**
  String get widget_quick_bible;

  /// No description provided for @widget_quick_meetings.
  ///
  /// In fr, this message translates to:
  /// **'Réunions'**
  String get widget_quick_meetings;

  /// No description provided for @widget_quick_media.
  ///
  /// In fr, this message translates to:
  /// **'Médias'**
  String get widget_quick_media;

  /// No description provided for @widget_quick_search.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher'**
  String get widget_quick_search;

  /// No description provided for @widget_add_to_home.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter à l\'écran d\'accueil'**
  String get widget_add_to_home;

  /// No description provided for @widget_loading.
  ///
  /// In fr, this message translates to:
  /// **'Chargement...'**
  String get widget_loading;

  /// No description provided for @widget_page_title.
  ///
  /// In fr, this message translates to:
  /// **'Widgets'**
  String get widget_page_title;

  /// No description provided for @widget_settings_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Texte du jour, réunions, verset, Mémorial…'**
  String get widget_settings_subtitle;

  /// No description provided for @widget_help_manual.
  ///
  /// In fr, this message translates to:
  /// **'Vous pouvez aussi maintenir le doigt sur l\'écran d\'accueil, puis appuyer sur « Widgets ».'**
  String get widget_help_manual;

  /// No description provided for @widget_unsupported.
  ///
  /// In fr, this message translates to:
  /// **'Les widgets ne sont disponibles que sur mobile.'**
  String get widget_unsupported;

  /// No description provided for @widget_pin_failed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d\'ajouter le widget.'**
  String get widget_pin_failed;

  /// No description provided for @widget_memorial_unknown.
  ///
  /// In fr, this message translates to:
  /// **'Date non encore annoncée'**
  String get widget_memorial_unknown;

  /// No description provided for @widget_meeting_none.
  ///
  /// In fr, this message translates to:
  /// **'Aucune réunion planifiée'**
  String get widget_meeting_none;

  /// No description provided for @widget_meeting_none_hint.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez votre assemblée dans l\'onglet Réunions'**
  String get widget_meeting_none_hint;

  /// No description provided for @widget_reading_none.
  ///
  /// In fr, this message translates to:
  /// **'Téléchargez le cahier de la réunion'**
  String get widget_reading_none;

  /// No description provided for @widget_yeartext_none.
  ///
  /// In fr, this message translates to:
  /// **'Texte de l\'année indisponible'**
  String get widget_yeartext_none;

  /// No description provided for @label_hebrew_scriptures.
  ///
  /// In fr, this message translates to:
  /// **'Écritures hébraïques'**
  String get label_hebrew_scriptures;

  /// No description provided for @label_greek_scriptures.
  ///
  /// In fr, this message translates to:
  /// **'Écritures grecques chrétiennes'**
  String get label_greek_scriptures;

  /// No description provided for @message_jwpub_unofficial_signature_title.
  ///
  /// In fr, this message translates to:
  /// **'Publication non officielle'**
  String get message_jwpub_unofficial_signature_title;

  /// No description provided for @message_jwpub_unofficial_signature_no_signature.
  ///
  /// In fr, this message translates to:
  /// **'Cette publication n\'a pas pu être vérifiée comme provenant officiellement de JW. Voulez-vous quand même l\'importer ?'**
  String get message_jwpub_unofficial_signature_no_signature;

  /// No description provided for @message_jwpub_unofficial_signature_invalid.
  ///
  /// In fr, this message translates to:
  /// **'Cette publication n\'est pas reconnue comme officielle : elle a peut-être été modifiée depuis sa publication d\'origine. Voulez-vous quand même l\'importer ?'**
  String get message_jwpub_unofficial_signature_invalid;

  /// No description provided for @everary_delete_confirm.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer « {name} » ? Cette action est irréversible.'**
  String everary_delete_confirm(String name);

  /// No description provided for @everary_field_required.
  ///
  /// In fr, this message translates to:
  /// **'Champ obligatoire'**
  String get everary_field_required;

  /// No description provided for @everary_save_uppercase.
  ///
  /// In fr, this message translates to:
  /// **'ENREGISTRER'**
  String get everary_save_uppercase;

  /// No description provided for @everary_save.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get everary_save;

  /// No description provided for @terr_new.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau territoire'**
  String get terr_new;

  /// No description provided for @terr_edit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le territoire'**
  String get terr_edit;

  /// No description provided for @terr_number.
  ///
  /// In fr, this message translates to:
  /// **'Numéro'**
  String get terr_number;

  /// No description provided for @terr_name.
  ///
  /// In fr, this message translates to:
  /// **'Nom ou zone'**
  String get terr_name;

  /// No description provided for @terr_notes.
  ///
  /// In fr, this message translates to:
  /// **'Notes'**
  String get terr_notes;

  /// No description provided for @terr_available.
  ///
  /// In fr, this message translates to:
  /// **'Disponible'**
  String get terr_available;

  /// No description provided for @terr_out.
  ///
  /// In fr, this message translates to:
  /// **'En cours depuis le {date}'**
  String terr_out(String date);

  /// No description provided for @terr_due.
  ///
  /// In fr, this message translates to:
  /// **'À rendre avant le {date}'**
  String terr_due(String date);

  /// No description provided for @terr_assignee.
  ///
  /// In fr, this message translates to:
  /// **'Attribué à'**
  String get terr_assignee;

  /// No description provided for @terr_checkout.
  ///
  /// In fr, this message translates to:
  /// **'Sortir le territoire'**
  String get terr_checkout;

  /// No description provided for @terr_return.
  ///
  /// In fr, this message translates to:
  /// **'Marquer comme rendu'**
  String get terr_return;

  /// No description provided for @terr_checkout_date.
  ///
  /// In fr, this message translates to:
  /// **'Date de sortie'**
  String get terr_checkout_date;

  /// No description provided for @terr_due_date.
  ///
  /// In fr, this message translates to:
  /// **'Retour prévu'**
  String get terr_due_date;

  /// No description provided for @terr_returned_date.
  ///
  /// In fr, this message translates to:
  /// **'Date de retour'**
  String get terr_returned_date;

  /// No description provided for @terr_history.
  ///
  /// In fr, this message translates to:
  /// **'Historique'**
  String get terr_history;

  /// No description provided for @terr_history_line.
  ///
  /// In fr, this message translates to:
  /// **'{name} — du {from} au {to}'**
  String terr_history_line(String name, String from, String to);

  /// No description provided for @terr_history_open.
  ///
  /// In fr, this message translates to:
  /// **'{name} — depuis le {from}'**
  String terr_history_open(String name, String from);

  /// No description provided for @terr_map.
  ///
  /// In fr, this message translates to:
  /// **'Carte'**
  String get terr_map;

  /// No description provided for @terr_all_map.
  ///
  /// In fr, this message translates to:
  /// **'Carte de tous les territoires'**
  String get terr_all_map;

  /// No description provided for @terr_photo_add.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une photo du plan'**
  String get terr_photo_add;

  /// No description provided for @terr_photo_change.
  ///
  /// In fr, this message translates to:
  /// **'Changer la photo'**
  String get terr_photo_change;

  /// No description provided for @terr_photo_remove.
  ///
  /// In fr, this message translates to:
  /// **'Retirer la photo'**
  String get terr_photo_remove;

  /// No description provided for @terr_addresses.
  ///
  /// In fr, this message translates to:
  /// **'Adresses'**
  String get terr_addresses;

  /// No description provided for @terr_no_address.
  ///
  /// In fr, this message translates to:
  /// **'Aucune adresse'**
  String get terr_no_address;

  /// No description provided for @terr_address_new.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle adresse'**
  String get terr_address_new;

  /// No description provided for @terr_address_edit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier l’adresse'**
  String get terr_address_edit;

  /// No description provided for @terr_street.
  ///
  /// In fr, this message translates to:
  /// **'Adresse (numéro et rue)'**
  String get terr_street;

  /// No description provided for @terr_householder.
  ///
  /// In fr, this message translates to:
  /// **'Nom de la personne'**
  String get terr_householder;

  /// No description provided for @terr_status.
  ///
  /// In fr, this message translates to:
  /// **'Statut'**
  String get terr_status;

  /// No description provided for @terr_status_todo.
  ///
  /// In fr, this message translates to:
  /// **'À faire'**
  String get terr_status_todo;

  /// No description provided for @terr_status_absent.
  ///
  /// In fr, this message translates to:
  /// **'Absent'**
  String get terr_status_absent;

  /// No description provided for @terr_status_done.
  ///
  /// In fr, this message translates to:
  /// **'Visité'**
  String get terr_status_done;

  /// No description provided for @terr_status_revisit.
  ///
  /// In fr, this message translates to:
  /// **'À revisiter'**
  String get terr_status_revisit;

  /// No description provided for @terr_status_no.
  ///
  /// In fr, this message translates to:
  /// **'Ne pas visiter'**
  String get terr_status_no;

  /// No description provided for @terr_progress.
  ///
  /// In fr, this message translates to:
  /// **'{done} / {total} adresses faites'**
  String terr_progress(String done, String total);

  /// No description provided for @terr_count_one.
  ///
  /// In fr, this message translates to:
  /// **'1 adresse'**
  String get terr_count_one;

  /// No description provided for @terr_count_other.
  ///
  /// In fr, this message translates to:
  /// **'{count} adresses'**
  String terr_count_other(String count);

  /// No description provided for @terr_reset.
  ///
  /// In fr, this message translates to:
  /// **'Réinitialiser les statuts'**
  String get terr_reset;

  /// No description provided for @terr_to_visit.
  ///
  /// In fr, this message translates to:
  /// **'Créer une nouvelle visite'**
  String get terr_to_visit;

  /// No description provided for @terr_visit_created.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle visite créée'**
  String get terr_visit_created;

  /// No description provided for @terr_directions.
  ///
  /// In fr, this message translates to:
  /// **'Itinéraire'**
  String get terr_directions;

  /// No description provided for @terr_draw.
  ///
  /// In fr, this message translates to:
  /// **'Dessiner la zone'**
  String get terr_draw;

  /// No description provided for @terr_draw_hint.
  ///
  /// In fr, this message translates to:
  /// **'Touchez la carte pour placer les points de la zone'**
  String get terr_draw_hint;

  /// No description provided for @terr_draw_undo.
  ///
  /// In fr, this message translates to:
  /// **'Retirer le dernier point'**
  String get terr_draw_undo;

  /// No description provided for @terr_draw_clear.
  ///
  /// In fr, this message translates to:
  /// **'Effacer la zone'**
  String get terr_draw_clear;

  /// No description provided for @terr_draw_save.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer la zone'**
  String get terr_draw_save;

  /// No description provided for @terr_map_hint.
  ///
  /// In fr, this message translates to:
  /// **'Appui long sur la carte pour ajouter une adresse'**
  String get terr_map_hint;

  /// No description provided for @terr_search_place.
  ///
  /// In fr, this message translates to:
  /// **'Chercher un lieu'**
  String get terr_search_place;

  /// No description provided for @terr_search_info.
  ///
  /// In fr, this message translates to:
  /// **'La recherche envoie le texte saisi à OpenStreetMap.'**
  String get terr_search_info;

  /// No description provided for @terr_my_location.
  ///
  /// In fr, this message translates to:
  /// **'Ma position'**
  String get terr_my_location;

  /// No description provided for @terr_location_unavailable.
  ///
  /// In fr, this message translates to:
  /// **'Position indisponible'**
  String get terr_location_unavailable;

  /// No description provided for @terr_not_found.
  ///
  /// In fr, this message translates to:
  /// **'Lieu introuvable'**
  String get terr_not_found;

  /// No description provided for @terr_place_on_map.
  ///
  /// In fr, this message translates to:
  /// **'Placer sur la carte'**
  String get terr_place_on_map;

  /// No description provided for @terr_tap_to_place.
  ///
  /// In fr, this message translates to:
  /// **'Touchez la carte à l’emplacement de l’adresse'**
  String get terr_tap_to_place;

  /// No description provided for @let_new.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle lettre'**
  String get let_new;

  /// No description provided for @let_templates.
  ///
  /// In fr, this message translates to:
  /// **'Modèles de lettres'**
  String get let_templates;

  /// No description provided for @let_template_new.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau modèle'**
  String get let_template_new;

  /// No description provided for @let_template_name.
  ///
  /// In fr, this message translates to:
  /// **'Nom du modèle'**
  String get let_template_name;

  /// No description provided for @let_template_body.
  ///
  /// In fr, this message translates to:
  /// **'Texte du modèle'**
  String get let_template_body;

  /// No description provided for @let_template_help.
  ///
  /// In fr, this message translates to:
  /// **'Variables : [nom], [adresse], [date], [verset], [texte], [lien], [monnom]'**
  String get let_template_help;

  /// No description provided for @let_template_choose.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un modèle'**
  String get let_template_choose;

  /// No description provided for @let_blank.
  ///
  /// In fr, this message translates to:
  /// **'Lettre vierge'**
  String get let_blank;

  /// No description provided for @let_recipient.
  ///
  /// In fr, this message translates to:
  /// **'Destinataire'**
  String get let_recipient;

  /// No description provided for @let_address.
  ///
  /// In fr, this message translates to:
  /// **'Adresse du destinataire'**
  String get let_address;

  /// No description provided for @let_subject.
  ///
  /// In fr, this message translates to:
  /// **'Objet'**
  String get let_subject;

  /// No description provided for @let_body.
  ///
  /// In fr, this message translates to:
  /// **'Lettre'**
  String get let_body;

  /// No description provided for @let_verse.
  ///
  /// In fr, this message translates to:
  /// **'Verset (ex. Jean 3:16)'**
  String get let_verse;

  /// No description provided for @let_verse_insert.
  ///
  /// In fr, this message translates to:
  /// **'Insérer le texte du verset'**
  String get let_verse_insert;

  /// No description provided for @let_verse_not_found.
  ///
  /// In fr, this message translates to:
  /// **'Verset introuvable'**
  String get let_verse_not_found;

  /// No description provided for @let_link.
  ///
  /// In fr, this message translates to:
  /// **'Lien jw.org'**
  String get let_link;

  /// No description provided for @let_qr.
  ///
  /// In fr, this message translates to:
  /// **'Code QR'**
  String get let_qr;

  /// No description provided for @let_qr_quick.
  ///
  /// In fr, this message translates to:
  /// **'Créer un code QR'**
  String get let_qr_quick;

  /// No description provided for @let_print.
  ///
  /// In fr, this message translates to:
  /// **'Imprimer / PDF'**
  String get let_print;

  /// No description provided for @let_share_pdf.
  ///
  /// In fr, this message translates to:
  /// **'Partager en PDF'**
  String get let_share_pdf;

  /// No description provided for @let_status_draft.
  ///
  /// In fr, this message translates to:
  /// **'Brouillon'**
  String get let_status_draft;

  /// No description provided for @let_status_sent.
  ///
  /// In fr, this message translates to:
  /// **'Déposée'**
  String get let_status_sent;

  /// No description provided for @let_status_replied.
  ///
  /// In fr, this message translates to:
  /// **'Réponse reçue'**
  String get let_status_replied;

  /// No description provided for @let_status_follow.
  ///
  /// In fr, this message translates to:
  /// **'À relancer'**
  String get let_status_follow;

  /// No description provided for @let_mark_sent.
  ///
  /// In fr, this message translates to:
  /// **'Marquer comme déposée'**
  String get let_mark_sent;

  /// No description provided for @let_mark_replied.
  ///
  /// In fr, this message translates to:
  /// **'Réponse reçue'**
  String get let_mark_replied;

  /// No description provided for @let_mark_follow.
  ///
  /// In fr, this message translates to:
  /// **'À relancer'**
  String get let_mark_follow;

  /// No description provided for @let_mark_draft.
  ///
  /// In fr, this message translates to:
  /// **'Repasser en brouillon'**
  String get let_mark_draft;

  /// No description provided for @let_sent_on.
  ///
  /// In fr, this message translates to:
  /// **'Déposée le {date}'**
  String let_sent_on(String date);

  /// No description provided for @let_all.
  ///
  /// In fr, this message translates to:
  /// **'Toutes'**
  String get let_all;

  /// No description provided for @let_scan_link.
  ///
  /// In fr, this message translates to:
  /// **'Scannez pour en savoir plus'**
  String get let_scan_link;

  /// No description provided for @let_tpl_visit_name.
  ///
  /// In fr, this message translates to:
  /// **'Première lettre'**
  String get let_tpl_visit_name;

  /// No description provided for @let_tpl_visit_body.
  ///
  /// In fr, this message translates to:
  /// **'Bonjour [nom],\n\nJe me permets de vous écrire car je n’ai pas pu vous rencontrer chez vous. Je souhaitais partager avec vous une pensée encourageante de la Bible :\n\n[texte] ([verset])\n\nVous trouverez des réponses à de nombreuses questions sur [lien].\n\nBien cordialement,\n[monnom]'**
  String get let_tpl_visit_body;

  /// No description provided for @let_tpl_comfort_name.
  ///
  /// In fr, this message translates to:
  /// **'Réconfort'**
  String get let_tpl_comfort_name;

  /// No description provided for @let_tpl_comfort_body.
  ///
  /// In fr, this message translates to:
  /// **'Bonjour [nom],\n\nDans les moments difficiles, chacun a besoin de réconfort. La Bible dit :\n\n[texte] ([verset])\n\nJ’espère que ces paroles vous feront du bien.\n\n[monnom]'**
  String get let_tpl_comfort_body;

  /// No description provided for @let_tpl_invite_name.
  ///
  /// In fr, this message translates to:
  /// **'Invitation à une réunion'**
  String get let_tpl_invite_name;

  /// No description provided for @let_tpl_invite_body.
  ///
  /// In fr, this message translates to:
  /// **'Bonjour [nom],\n\nVous êtes chaleureusement invité à assister à nos réunions. L’entrée est libre et il n’y a pas de quête.\n\nPour en savoir plus : [lien]\n\nÀ bientôt,\n[monnom]'**
  String get let_tpl_invite_body;

  /// No description provided for @theme_label.
  ///
  /// In fr, this message translates to:
  /// **'Thème'**
  String get theme_label;

  /// No description provided for @theme_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Couleurs et style de l’application'**
  String get theme_subtitle;

  /// No description provided for @theme_classic.
  ///
  /// In fr, this message translates to:
  /// **'Classique'**
  String get theme_classic;

  /// No description provided for @theme_new.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau design'**
  String get theme_new;

  /// No description provided for @theme_sepia.
  ///
  /// In fr, this message translates to:
  /// **'Sépia'**
  String get theme_sepia;

  /// No description provided for @theme_oled.
  ///
  /// In fr, this message translates to:
  /// **'Noir OLED'**
  String get theme_oled;

  /// No description provided for @theme_midnight.
  ///
  /// In fr, this message translates to:
  /// **'Bleu nuit'**
  String get theme_midnight;

  /// No description provided for @theme_forest.
  ///
  /// In fr, this message translates to:
  /// **'Forêt'**
  String get theme_forest;

  /// No description provided for @theme_rose.
  ///
  /// In fr, this message translates to:
  /// **'Rose poudré'**
  String get theme_rose;

  /// No description provided for @theme_manage.
  ///
  /// In fr, this message translates to:
  /// **'Créer et gérer les thèmes'**
  String get theme_manage;

  /// No description provided for @theme_mine.
  ///
  /// In fr, this message translates to:
  /// **'Mes thèmes'**
  String get theme_mine;

  /// No description provided for @theme_ready.
  ///
  /// In fr, this message translates to:
  /// **'Thèmes prêts'**
  String get theme_ready;

  /// No description provided for @theme_new_custom.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau thème'**
  String get theme_new_custom;

  /// No description provided for @theme_edit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le thème'**
  String get theme_edit;

  /// No description provided for @theme_name.
  ///
  /// In fr, this message translates to:
  /// **'Nom du thème'**
  String get theme_name;

  /// No description provided for @theme_base.
  ///
  /// In fr, this message translates to:
  /// **'Style de base'**
  String get theme_base;

  /// No description provided for @theme_light_part.
  ///
  /// In fr, this message translates to:
  /// **'Mode clair'**
  String get theme_light_part;

  /// No description provided for @theme_dark_part.
  ///
  /// In fr, this message translates to:
  /// **'Mode sombre'**
  String get theme_dark_part;

  /// No description provided for @theme_accent.
  ///
  /// In fr, this message translates to:
  /// **'Couleur principale'**
  String get theme_accent;

  /// No description provided for @theme_background.
  ///
  /// In fr, this message translates to:
  /// **'Fond'**
  String get theme_background;

  /// No description provided for @theme_surface.
  ///
  /// In fr, this message translates to:
  /// **'Cartes et fenêtres'**
  String get theme_surface;

  /// No description provided for @theme_preview.
  ///
  /// In fr, this message translates to:
  /// **'Aperçu'**
  String get theme_preview;

  /// No description provided for @theme_preview_text.
  ///
  /// In fr, this message translates to:
  /// **'Un texte d’exemple pour juger du contraste.'**
  String get theme_preview_text;

  /// No description provided for @theme_apply.
  ///
  /// In fr, this message translates to:
  /// **'Utiliser ce thème'**
  String get theme_apply;

  /// No description provided for @theme_share.
  ///
  /// In fr, this message translates to:
  /// **'Exporter le thème'**
  String get theme_share;

  /// No description provided for @theme_import.
  ///
  /// In fr, this message translates to:
  /// **'Importer un thème'**
  String get theme_import;

  /// No description provided for @theme_import_error.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier n’est pas un thème Everary'**
  String get theme_import_error;

  /// No description provided for @theme_duplicate.
  ///
  /// In fr, this message translates to:
  /// **'Dupliquer'**
  String get theme_duplicate;

  /// No description provided for @theme_reset_color.
  ///
  /// In fr, this message translates to:
  /// **'Couleur d’origine'**
  String get theme_reset_color;

  /// No description provided for @study_empty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune étude personnelle pour le moment.'**
  String get study_empty;

  /// No description provided for @study_section.
  ///
  /// In fr, this message translates to:
  /// **'Étude personnelle'**
  String get study_section;

  /// No description provided for @rp_title.
  ///
  /// In fr, this message translates to:
  /// **'Plan de lecture'**
  String get rp_title;

  /// No description provided for @rp_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Lire la Bible à votre rythme'**
  String get rp_subtitle;

  /// No description provided for @rp_new.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau plan'**
  String get rp_new;

  /// No description provided for @rp_empty.
  ///
  /// In fr, this message translates to:
  /// **'Aucun plan de lecture. Choisissez un programme ou créez le vôtre.'**
  String get rp_empty;

  /// No description provided for @rp_canonical.
  ///
  /// In fr, this message translates to:
  /// **'La Bible en un an'**
  String get rp_canonical;

  /// No description provided for @rp_chrono.
  ///
  /// In fr, this message translates to:
  /// **'La Bible en un an, livres dans l’ordre chronologique'**
  String get rp_chrono;

  /// No description provided for @rp_nt.
  ///
  /// In fr, this message translates to:
  /// **'Les Écritures grecques en six mois'**
  String get rp_nt;

  /// No description provided for @rp_gospels.
  ///
  /// In fr, this message translates to:
  /// **'Les Évangiles en un mois'**
  String get rp_gospels;

  /// No description provided for @rp_wisdom.
  ///
  /// In fr, this message translates to:
  /// **'Psaumes et Proverbes en trois mois'**
  String get rp_wisdom;

  /// No description provided for @rp_custom.
  ///
  /// In fr, this message translates to:
  /// **'Plan personnalisé'**
  String get rp_custom;

  /// No description provided for @rp_name.
  ///
  /// In fr, this message translates to:
  /// **'Nom du plan'**
  String get rp_name;

  /// No description provided for @rp_from_book.
  ///
  /// In fr, this message translates to:
  /// **'Du livre'**
  String get rp_from_book;

  /// No description provided for @rp_to_book.
  ///
  /// In fr, this message translates to:
  /// **'Au livre'**
  String get rp_to_book;

  /// No description provided for @rp_days.
  ///
  /// In fr, this message translates to:
  /// **'Nombre de jours'**
  String get rp_days;

  /// No description provided for @rp_start.
  ///
  /// In fr, this message translates to:
  /// **'Date de début'**
  String get rp_start;

  /// No description provided for @rp_today.
  ///
  /// In fr, this message translates to:
  /// **'Lecture du jour'**
  String get rp_today;

  /// No description provided for @rp_day.
  ///
  /// In fr, this message translates to:
  /// **'Jour {n}'**
  String rp_day(String n);

  /// No description provided for @rp_read.
  ///
  /// In fr, this message translates to:
  /// **'Lire'**
  String get rp_read;

  /// No description provided for @rp_mark.
  ///
  /// In fr, this message translates to:
  /// **'Marquer comme lu'**
  String get rp_mark;

  /// No description provided for @rp_done.
  ///
  /// In fr, this message translates to:
  /// **'Plan terminé, bravo !'**
  String get rp_done;

  /// No description provided for @rp_late.
  ///
  /// In fr, this message translates to:
  /// **'{n} jour(s) de retard'**
  String rp_late(String n);

  /// No description provided for @rp_ahead.
  ///
  /// In fr, this message translates to:
  /// **'{n} jour(s) d’avance'**
  String rp_ahead(String n);

  /// No description provided for @rp_on_time.
  ///
  /// In fr, this message translates to:
  /// **'À jour'**
  String get rp_on_time;

  /// No description provided for @rp_active.
  ///
  /// In fr, this message translates to:
  /// **'Plan actif (notification)'**
  String get rp_active;

  /// No description provided for @rp_set_active.
  ///
  /// In fr, this message translates to:
  /// **'Utiliser pour la notification'**
  String get rp_set_active;

  /// No description provided for @rp_restart.
  ///
  /// In fr, this message translates to:
  /// **'Recommencer'**
  String get rp_restart;

  /// No description provided for @rp_progress.
  ///
  /// In fr, this message translates to:
  /// **'{done} sur {total} jours'**
  String rp_progress(String done, String total);

  /// No description provided for @rp_no_bible.
  ///
  /// In fr, this message translates to:
  /// **'Téléchargez d’abord une Bible'**
  String get rp_no_bible;

  /// No description provided for @mem_title.
  ///
  /// In fr, this message translates to:
  /// **'Mémorisation'**
  String get mem_title;

  /// No description provided for @mem_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Apprendre des versets par cœur'**
  String get mem_subtitle;

  /// No description provided for @mem_empty.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez un verset à apprendre.'**
  String get mem_empty;

  /// No description provided for @mem_add.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un verset'**
  String get mem_add;

  /// No description provided for @mem_reference.
  ///
  /// In fr, this message translates to:
  /// **'Référence (ex. : Jean 3:16)'**
  String get mem_reference;

  /// No description provided for @mem_bad_reference.
  ///
  /// In fr, this message translates to:
  /// **'Référence non reconnue'**
  String get mem_bad_reference;

  /// No description provided for @mem_review.
  ///
  /// In fr, this message translates to:
  /// **'Réviser ({n})'**
  String mem_review(String n);

  /// No description provided for @mem_review_all.
  ///
  /// In fr, this message translates to:
  /// **'Tout réviser'**
  String get mem_review_all;

  /// No description provided for @mem_next.
  ///
  /// In fr, this message translates to:
  /// **'Prochaine révision : {date}'**
  String mem_next(String date);

  /// No description provided for @mem_due.
  ///
  /// In fr, this message translates to:
  /// **'À réviser'**
  String get mem_due;

  /// No description provided for @mem_cards.
  ///
  /// In fr, this message translates to:
  /// **'Carte'**
  String get mem_cards;

  /// No description provided for @mem_blanks.
  ///
  /// In fr, this message translates to:
  /// **'Texte à trous'**
  String get mem_blanks;

  /// No description provided for @mem_initials.
  ///
  /// In fr, this message translates to:
  /// **'Initiales'**
  String get mem_initials;

  /// No description provided for @mem_show.
  ///
  /// In fr, this message translates to:
  /// **'Afficher la réponse'**
  String get mem_show;

  /// No description provided for @mem_again.
  ///
  /// In fr, this message translates to:
  /// **'À revoir'**
  String get mem_again;

  /// No description provided for @mem_known.
  ///
  /// In fr, this message translates to:
  /// **'Je le sais'**
  String get mem_known;

  /// No description provided for @mem_finished.
  ///
  /// In fr, this message translates to:
  /// **'Révision terminée !'**
  String get mem_finished;

  /// No description provided for @mem_tap_word.
  ///
  /// In fr, this message translates to:
  /// **'Touchez un trou pour révéler le mot'**
  String get mem_tap_word;

  /// No description provided for @col_title.
  ///
  /// In fr, this message translates to:
  /// **'Collections d’étude'**
  String get col_title;

  /// No description provided for @col_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Rassembler versets, textes et liens par sujet'**
  String get col_subtitle;

  /// No description provided for @col_new.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle collection'**
  String get col_new;

  /// No description provided for @col_name.
  ///
  /// In fr, this message translates to:
  /// **'Sujet'**
  String get col_name;

  /// No description provided for @col_description.
  ///
  /// In fr, this message translates to:
  /// **'Description'**
  String get col_description;

  /// No description provided for @col_empty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune collection d’étude pour le moment.'**
  String get col_empty;

  /// No description provided for @col_entry_empty.
  ///
  /// In fr, this message translates to:
  /// **'Cette collection est vide.'**
  String get col_entry_empty;

  /// No description provided for @col_add_verse.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un verset'**
  String get col_add_verse;

  /// No description provided for @col_add_text.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un paragraphe'**
  String get col_add_text;

  /// No description provided for @col_add_link.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un lien jw.org (article, vidéo)'**
  String get col_add_link;

  /// No description provided for @col_add_note.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une de mes notes'**
  String get col_add_note;

  /// No description provided for @col_text.
  ///
  /// In fr, this message translates to:
  /// **'Texte'**
  String get col_text;

  /// No description provided for @col_link.
  ///
  /// In fr, this message translates to:
  /// **'Lien'**
  String get col_link;

  /// No description provided for @col_link_title.
  ///
  /// In fr, this message translates to:
  /// **'Titre'**
  String get col_link_title;

  /// No description provided for @col_source.
  ///
  /// In fr, this message translates to:
  /// **'Source'**
  String get col_source;

  /// No description provided for @col_export.
  ///
  /// In fr, this message translates to:
  /// **'Exporter en PDF'**
  String get col_export;

  /// No description provided for @col_copy.
  ///
  /// In fr, this message translates to:
  /// **'Copier le texte'**
  String get col_copy;

  /// No description provided for @col_choose.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter à quelle collection ?'**
  String get col_choose;

  /// No description provided for @col_added.
  ///
  /// In fr, this message translates to:
  /// **'Ajouté à la collection'**
  String get col_added;

  /// No description provided for @va_title.
  ///
  /// In fr, this message translates to:
  /// **'Outils du verset'**
  String get va_title;

  /// No description provided for @va_memorize.
  ///
  /// In fr, this message translates to:
  /// **'Mémoriser'**
  String get va_memorize;

  /// No description provided for @va_collect.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter à une collection'**
  String get va_collect;

  /// No description provided for @va_image.
  ///
  /// In fr, this message translates to:
  /// **'Créer une image'**
  String get va_image;

  /// No description provided for @va_memorized.
  ///
  /// In fr, this message translates to:
  /// **'Ajouté à la mémorisation'**
  String get va_memorized;

  /// No description provided for @img_title.
  ///
  /// In fr, this message translates to:
  /// **'Image d’un verset'**
  String get img_title;

  /// No description provided for @img_style.
  ///
  /// In fr, this message translates to:
  /// **'Style'**
  String get img_style;

  /// No description provided for @img_square.
  ///
  /// In fr, this message translates to:
  /// **'Carré'**
  String get img_square;

  /// No description provided for @img_story.
  ///
  /// In fr, this message translates to:
  /// **'Story'**
  String get img_story;

  /// No description provided for @img_share.
  ///
  /// In fr, this message translates to:
  /// **'Partager l’image'**
  String get img_share;

  /// No description provided for @resume_title.
  ///
  /// In fr, this message translates to:
  /// **'Reprendre la lecture'**
  String get resume_title;

  /// No description provided for @home_customize.
  ///
  /// In fr, this message translates to:
  /// **'Personnaliser l’accueil'**
  String get home_customize;

  /// No description provided for @home_customize_hint.
  ///
  /// In fr, this message translates to:
  /// **'Glissez pour réordonner, désactivez pour masquer'**
  String get home_customize_hint;

  /// No description provided for @home_banner.
  ///
  /// In fr, this message translates to:
  /// **'Bannière'**
  String get home_banner;

  /// No description provided for @home_daily.
  ///
  /// In fr, this message translates to:
  /// **'Texte du jour'**
  String get home_daily;

  /// No description provided for @home_resume.
  ///
  /// In fr, this message translates to:
  /// **'Reprendre la lecture'**
  String get home_resume;

  /// No description provided for @home_articles.
  ///
  /// In fr, this message translates to:
  /// **'Articles'**
  String get home_articles;

  /// No description provided for @home_favorites.
  ///
  /// In fr, this message translates to:
  /// **'Favoris'**
  String get home_favorites;

  /// No description provided for @home_frequent.
  ///
  /// In fr, this message translates to:
  /// **'Publications fréquentes'**
  String get home_frequent;

  /// No description provided for @home_toolbox.
  ///
  /// In fr, this message translates to:
  /// **'Instruments pour enseigner'**
  String get home_toolbox;

  /// No description provided for @home_news.
  ///
  /// In fr, this message translates to:
  /// **'Nouveautés'**
  String get home_news;

  /// No description provided for @home_online.
  ///
  /// In fr, this message translates to:
  /// **'En ligne'**
  String get home_online;

  /// No description provided for @tts_title.
  ///
  /// In fr, this message translates to:
  /// **'Lecture vocale'**
  String get tts_title;

  /// No description provided for @tts_speed.
  ///
  /// In fr, this message translates to:
  /// **'Vitesse'**
  String get tts_speed;

  /// No description provided for @tts_nothing.
  ///
  /// In fr, this message translates to:
  /// **'Aucun texte à lire sur cette page'**
  String get tts_nothing;

  /// No description provided for @prep_title.
  ///
  /// In fr, this message translates to:
  /// **'Préparer les réunions'**
  String get prep_title;

  /// No description provided for @prep_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'La semaine sur un seul écran'**
  String get prep_subtitle;

  /// No description provided for @prep_percent.
  ///
  /// In fr, this message translates to:
  /// **'{n} % préparé'**
  String prep_percent(String n);

  /// No description provided for @prep_open.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir'**
  String get prep_open;

  /// No description provided for @prep_none.
  ///
  /// In fr, this message translates to:
  /// **'Le contenu de cette semaine n’est pas téléchargé. Ouvrez l’onglet Réunions pour le télécharger.'**
  String get prep_none;

  /// No description provided for @prep_week_total.
  ///
  /// In fr, this message translates to:
  /// **'Semaine préparée à {n} %'**
  String prep_week_total(String n);

  /// No description provided for @stats_title.
  ///
  /// In fr, this message translates to:
  /// **'Statistiques d’étude'**
  String get stats_title;

  /// No description provided for @stats_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Temps de lecture, séries et objectif'**
  String get stats_subtitle;

  /// No description provided for @stats_today.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd’hui'**
  String get stats_today;

  /// No description provided for @stats_week.
  ///
  /// In fr, this message translates to:
  /// **'7 derniers jours'**
  String get stats_week;

  /// No description provided for @stats_month.
  ///
  /// In fr, this message translates to:
  /// **'30 derniers jours'**
  String get stats_month;

  /// No description provided for @stats_streak.
  ///
  /// In fr, this message translates to:
  /// **'Série en cours'**
  String get stats_streak;

  /// No description provided for @stats_best.
  ///
  /// In fr, this message translates to:
  /// **'Meilleure série'**
  String get stats_best;

  /// No description provided for @stats_days.
  ///
  /// In fr, this message translates to:
  /// **'{n} j'**
  String stats_days(String n);

  /// No description provided for @stats_goal.
  ///
  /// In fr, this message translates to:
  /// **'Objectif quotidien'**
  String get stats_goal;

  /// No description provided for @stats_minutes.
  ///
  /// In fr, this message translates to:
  /// **'{n} min'**
  String stats_minutes(String n);

  /// No description provided for @tm_title.
  ///
  /// In fr, this message translates to:
  /// **'Chrono de prédication'**
  String get tm_title;

  /// No description provided for @tm_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Compter son temps et l’ajouter au rapport'**
  String get tm_subtitle;

  /// No description provided for @tm_start.
  ///
  /// In fr, this message translates to:
  /// **'Démarrer'**
  String get tm_start;

  /// No description provided for @tm_pause.
  ///
  /// In fr, this message translates to:
  /// **'Pause'**
  String get tm_pause;

  /// No description provided for @tm_resume.
  ///
  /// In fr, this message translates to:
  /// **'Reprendre'**
  String get tm_resume;

  /// No description provided for @tm_finish.
  ///
  /// In fr, this message translates to:
  /// **'Terminer et ajouter au rapport'**
  String get tm_finish;

  /// No description provided for @tm_discard.
  ///
  /// In fr, this message translates to:
  /// **'Abandonner'**
  String get tm_discard;

  /// No description provided for @tm_hours.
  ///
  /// In fr, this message translates to:
  /// **'Heures'**
  String get tm_hours;

  /// No description provided for @tm_minutes.
  ///
  /// In fr, this message translates to:
  /// **'Minutes'**
  String get tm_minutes;

  /// No description provided for @tm_note.
  ///
  /// In fr, this message translates to:
  /// **'Remarque'**
  String get tm_note;

  /// No description provided for @tm_added.
  ///
  /// In fr, this message translates to:
  /// **'Ajouté au rapport'**
  String get tm_added;

  /// No description provided for @tm_running.
  ///
  /// In fr, this message translates to:
  /// **'En cours'**
  String get tm_running;

  /// No description provided for @tm_paused.
  ///
  /// In fr, this message translates to:
  /// **'En pause'**
  String get tm_paused;

  /// No description provided for @ag_title.
  ///
  /// In fr, this message translates to:
  /// **'Agenda'**
  String get ag_title;

  /// No description provided for @ag_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Visites, cours bibliques et sorties'**
  String get ag_subtitle;

  /// No description provided for @ag_new.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau rendez-vous'**
  String get ag_new;

  /// No description provided for @ag_kind.
  ///
  /// In fr, this message translates to:
  /// **'Type'**
  String get ag_kind;

  /// No description provided for @ag_outing.
  ///
  /// In fr, this message translates to:
  /// **'Sortie en prédication'**
  String get ag_outing;

  /// No description provided for @ag_visit.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle visite'**
  String get ag_visit;

  /// No description provided for @ag_study.
  ///
  /// In fr, this message translates to:
  /// **'Cours biblique'**
  String get ag_study;

  /// No description provided for @ag_other.
  ///
  /// In fr, this message translates to:
  /// **'Autre'**
  String get ag_other;

  /// No description provided for @ag_name.
  ///
  /// In fr, this message translates to:
  /// **'Intitulé'**
  String get ag_name;

  /// No description provided for @ag_date.
  ///
  /// In fr, this message translates to:
  /// **'Date'**
  String get ag_date;

  /// No description provided for @ag_time.
  ///
  /// In fr, this message translates to:
  /// **'Heure'**
  String get ag_time;

  /// No description provided for @ag_place.
  ///
  /// In fr, this message translates to:
  /// **'Lieu'**
  String get ag_place;

  /// No description provided for @ag_with.
  ///
  /// In fr, this message translates to:
  /// **'Avec qui'**
  String get ag_with;

  /// No description provided for @ag_with_pick.
  ///
  /// In fr, this message translates to:
  /// **'Choisir dans mes contacts'**
  String get ag_with_pick;

  /// No description provided for @ag_notes.
  ///
  /// In fr, this message translates to:
  /// **'Notes'**
  String get ag_notes;

  /// No description provided for @ag_reminder.
  ///
  /// In fr, this message translates to:
  /// **'Me le rappeler'**
  String get ag_reminder;

  /// No description provided for @ag_upcoming.
  ///
  /// In fr, this message translates to:
  /// **'À venir'**
  String get ag_upcoming;

  /// No description provided for @ag_past.
  ///
  /// In fr, this message translates to:
  /// **'Passés'**
  String get ag_past;

  /// No description provided for @ag_empty.
  ///
  /// In fr, this message translates to:
  /// **'Aucun rendez-vous.'**
  String get ag_empty;

  /// No description provided for @ag_notifications.
  ///
  /// In fr, this message translates to:
  /// **'Rappels de l\'agenda'**
  String get ag_notifications;

  /// No description provided for @ag_notifications_sub.
  ///
  /// In fr, this message translates to:
  /// **'Rendez-vous, sorties et événements JW Hub'**
  String get ag_notifications_sub;

  /// No description provided for @ag_lead.
  ///
  /// In fr, this message translates to:
  /// **'Me prévenir'**
  String get ag_lead;

  /// No description provided for @ag_lead_hour.
  ///
  /// In fr, this message translates to:
  /// **'1 heure avant'**
  String get ag_lead_hour;

  /// No description provided for @ag_lead_evening.
  ///
  /// In fr, this message translates to:
  /// **'La veille à 19 h'**
  String get ag_lead_evening;

  /// No description provided for @ag_lead_both.
  ///
  /// In fr, this message translates to:
  /// **'Les deux'**
  String get ag_lead_both;

  /// No description provided for @ag_notif_with.
  ///
  /// In fr, this message translates to:
  /// **'Avec {names}'**
  String ag_notif_with(String names);

  /// No description provided for @pr_title.
  ///
  /// In fr, this message translates to:
  /// **'Présentations'**
  String get pr_title;

  /// No description provided for @pr_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Préparer ce que vous montrerez à chaque personne'**
  String get pr_subtitle;

  /// No description provided for @pr_new.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle présentation'**
  String get pr_new;

  /// No description provided for @pr_person.
  ///
  /// In fr, this message translates to:
  /// **'Personne'**
  String get pr_person;

  /// No description provided for @pr_topic.
  ///
  /// In fr, this message translates to:
  /// **'Sujet'**
  String get pr_topic;

  /// No description provided for @pr_question.
  ///
  /// In fr, this message translates to:
  /// **'Question à poser'**
  String get pr_question;

  /// No description provided for @pr_verse.
  ///
  /// In fr, this message translates to:
  /// **'Verset'**
  String get pr_verse;

  /// No description provided for @pr_publication.
  ///
  /// In fr, this message translates to:
  /// **'Publication ou vidéo'**
  String get pr_publication;

  /// No description provided for @pr_link.
  ///
  /// In fr, this message translates to:
  /// **'Lien jw.org'**
  String get pr_link;

  /// No description provided for @pr_open_verse.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir le verset'**
  String get pr_open_verse;

  /// No description provided for @pr_open_link.
  ///
  /// In fr, this message translates to:
  /// **'Montrer la publication'**
  String get pr_open_link;

  /// No description provided for @pr_letter.
  ///
  /// In fr, this message translates to:
  /// **'Écrire une lettre'**
  String get pr_letter;

  /// No description provided for @pr_empty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune présentation préparée.'**
  String get pr_empty;

  /// No description provided for @as_title.
  ///
  /// In fr, this message translates to:
  /// **'Mes attributions'**
  String get as_title;

  /// No description provided for @as_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Sujets, dates, rappels et minuteur'**
  String get as_subtitle;

  /// No description provided for @as_new.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle attribution'**
  String get as_new;

  /// No description provided for @as_type.
  ///
  /// In fr, this message translates to:
  /// **'Type'**
  String get as_type;

  /// No description provided for @as_reading.
  ///
  /// In fr, this message translates to:
  /// **'Lecture de la Bible'**
  String get as_reading;

  /// No description provided for @as_initial.
  ///
  /// In fr, this message translates to:
  /// **'Engager la conversation'**
  String get as_initial;

  /// No description provided for @as_follow.
  ///
  /// In fr, this message translates to:
  /// **'Entretenir l’intérêt'**
  String get as_follow;

  /// No description provided for @as_disciples.
  ///
  /// In fr, this message translates to:
  /// **'Faire des disciples'**
  String get as_disciples;

  /// No description provided for @as_beliefs.
  ///
  /// In fr, this message translates to:
  /// **'Expliquer ses croyances'**
  String get as_beliefs;

  /// No description provided for @as_talk.
  ///
  /// In fr, this message translates to:
  /// **'Discours'**
  String get as_talk;

  /// No description provided for @as_other.
  ///
  /// In fr, this message translates to:
  /// **'Autre'**
  String get as_other;

  /// No description provided for @as_topic.
  ///
  /// In fr, this message translates to:
  /// **'Sujet'**
  String get as_topic;

  /// No description provided for @as_week.
  ///
  /// In fr, this message translates to:
  /// **'Semaine'**
  String get as_week;

  /// No description provided for @as_duration.
  ///
  /// In fr, this message translates to:
  /// **'Durée (min)'**
  String get as_duration;

  /// No description provided for @as_assistant.
  ///
  /// In fr, this message translates to:
  /// **'Interlocuteur'**
  String get as_assistant;

  /// No description provided for @as_lesson.
  ///
  /// In fr, this message translates to:
  /// **'Leçon'**
  String get as_lesson;

  /// No description provided for @as_prep.
  ///
  /// In fr, this message translates to:
  /// **'Notes de préparation'**
  String get as_prep;

  /// No description provided for @as_time.
  ///
  /// In fr, this message translates to:
  /// **'{date} à {time}'**
  String as_time(String date, String time);

  /// No description provided for @as_around.
  ///
  /// In fr, this message translates to:
  /// **'Passage vers {time}'**
  String as_around(String time);

  /// No description provided for @as_no_congregation.
  ///
  /// In fr, this message translates to:
  /// **'Indiquez le jour et l’heure de la réunion de semaine dans votre assemblée'**
  String get as_no_congregation;

  /// No description provided for @as_timer.
  ///
  /// In fr, this message translates to:
  /// **'Minuteur'**
  String get as_timer;

  /// No description provided for @as_empty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune attribution à venir.'**
  String get as_empty;

  /// No description provided for @as_from_program.
  ///
  /// In fr, this message translates to:
  /// **'Choisir dans le programme'**
  String get as_from_program;

  /// No description provided for @as_program.
  ///
  /// In fr, this message translates to:
  /// **'Horaire de la réunion de semaine'**
  String get as_program;

  /// No description provided for @as_program_sub.
  ///
  /// In fr, this message translates to:
  /// **'Heures estimées d’après le cahier de la semaine'**
  String get as_program_sub;

  /// No description provided for @as_program_none.
  ///
  /// In fr, this message translates to:
  /// **'Le cahier de cette semaine n’est pas téléchargé'**
  String get as_program_none;

  /// No description provided for @as_reminder_body.
  ///
  /// In fr, this message translates to:
  /// **'Attribution le {date}'**
  String as_reminder_body(String date);

  /// No description provided for @an_title.
  ///
  /// In fr, this message translates to:
  /// **'Cahier d’assemblée'**
  String get an_title;

  /// No description provided for @an_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Notes par discours et bilan'**
  String get an_subtitle;

  /// No description provided for @an_new_event.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle assemblée'**
  String get an_new_event;

  /// No description provided for @an_event_name.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get an_event_name;

  /// No description provided for @an_theme.
  ///
  /// In fr, this message translates to:
  /// **'Thème'**
  String get an_theme;

  /// No description provided for @an_new_talk.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau discours'**
  String get an_new_talk;

  /// No description provided for @an_talk_title.
  ///
  /// In fr, this message translates to:
  /// **'Titre du discours'**
  String get an_talk_title;

  /// No description provided for @an_speaker.
  ///
  /// In fr, this message translates to:
  /// **'Orateur'**
  String get an_speaker;

  /// No description provided for @an_notes.
  ///
  /// In fr, this message translates to:
  /// **'Notes'**
  String get an_notes;

  /// No description provided for @an_verses.
  ///
  /// In fr, this message translates to:
  /// **'Versets (séparés par ;)'**
  String get an_verses;

  /// No description provided for @an_empty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune assemblée pour le moment.'**
  String get an_empty;

  /// No description provided for @an_takeaway.
  ///
  /// In fr, this message translates to:
  /// **'Ce que je veux appliquer'**
  String get an_takeaway;

  /// No description provided for @lock_title.
  ///
  /// In fr, this message translates to:
  /// **'Verrouillage et chiffrement'**
  String get lock_title;

  /// No description provided for @lock_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Code ou empreinte pour la prédication et les notes'**
  String get lock_subtitle;

  /// No description provided for @lock_enable.
  ///
  /// In fr, this message translates to:
  /// **'Activer le verrouillage'**
  String get lock_enable;

  /// No description provided for @lock_disable.
  ///
  /// In fr, this message translates to:
  /// **'Désactiver le verrouillage'**
  String get lock_disable;

  /// No description provided for @lock_code.
  ///
  /// In fr, this message translates to:
  /// **'Code (4 caractères minimum)'**
  String get lock_code;

  /// No description provided for @lock_code_again.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer le code'**
  String get lock_code_again;

  /// No description provided for @lock_current.
  ///
  /// In fr, this message translates to:
  /// **'Code actuel'**
  String get lock_current;

  /// No description provided for @lock_wrong.
  ///
  /// In fr, this message translates to:
  /// **'Code incorrect'**
  String get lock_wrong;

  /// No description provided for @lock_mismatch.
  ///
  /// In fr, this message translates to:
  /// **'Les deux codes sont différents'**
  String get lock_mismatch;

  /// No description provided for @lock_short.
  ///
  /// In fr, this message translates to:
  /// **'Le code est trop court'**
  String get lock_short;

  /// No description provided for @lock_warning.
  ///
  /// In fr, this message translates to:
  /// **'Sans ce code, les données chiffrées sont perdues définitivement : personne ne peut les récupérer. Notez-le en lieu sûr.'**
  String get lock_warning;

  /// No description provided for @lock_scope.
  ///
  /// In fr, this message translates to:
  /// **'Sont chiffrés : adresses, téléphones, e-mails et remarques des contacts, notes de visites, de cours et de prédication, territoires, lettres, présentations et agenda. Les noms et vos notes d’étude ne sont pas chiffrés.'**
  String get lock_scope;

  /// No description provided for @lock_predication.
  ///
  /// In fr, this message translates to:
  /// **'Protéger la prédication'**
  String get lock_predication;

  /// No description provided for @lock_notes.
  ///
  /// In fr, this message translates to:
  /// **'Protéger la page Personnel et les notes'**
  String get lock_notes;

  /// No description provided for @lock_biometric.
  ///
  /// In fr, this message translates to:
  /// **'Déverrouiller avec l’empreinte ou le visage'**
  String get lock_biometric;

  /// No description provided for @lock_now.
  ///
  /// In fr, this message translates to:
  /// **'Verrouiller maintenant'**
  String get lock_now;

  /// No description provided for @lock_enter.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez votre code'**
  String get lock_enter;

  /// No description provided for @lock_unlock.
  ///
  /// In fr, this message translates to:
  /// **'Déverrouiller'**
  String get lock_unlock;

  /// No description provided for @lock_working.
  ///
  /// In fr, this message translates to:
  /// **'Chiffrement en cours…'**
  String get lock_working;

  /// No description provided for @bk_title.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde automatique'**
  String get bk_title;

  /// No description provided for @bk_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Copies régulières avec historique'**
  String get bk_subtitle;

  /// No description provided for @bk_frequency.
  ///
  /// In fr, this message translates to:
  /// **'Fréquence'**
  String get bk_frequency;

  /// No description provided for @bk_never.
  ///
  /// In fr, this message translates to:
  /// **'Désactivée'**
  String get bk_never;

  /// No description provided for @bk_daily.
  ///
  /// In fr, this message translates to:
  /// **'Chaque jour'**
  String get bk_daily;

  /// No description provided for @bk_weekly.
  ///
  /// In fr, this message translates to:
  /// **'Chaque semaine'**
  String get bk_weekly;

  /// No description provided for @bk_drive.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer aussi sur Google Drive'**
  String get bk_drive;

  /// No description provided for @bk_drive_sub.
  ///
  /// In fr, this message translates to:
  /// **'Remplace la sauvegarde Drive par la dernière copie'**
  String get bk_drive_sub;

  /// No description provided for @bk_now.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarder maintenant'**
  String get bk_now;

  /// No description provided for @bk_done.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde créée'**
  String get bk_done;

  /// No description provided for @bk_failed.
  ///
  /// In fr, this message translates to:
  /// **'La sauvegarde a échoué'**
  String get bk_failed;

  /// No description provided for @bk_history.
  ///
  /// In fr, this message translates to:
  /// **'Historique'**
  String get bk_history;

  /// No description provided for @bk_empty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune sauvegarde pour le moment.'**
  String get bk_empty;

  /// No description provided for @bk_restore.
  ///
  /// In fr, this message translates to:
  /// **'Restaurer'**
  String get bk_restore;

  /// No description provided for @bk_restore_confirm.
  ///
  /// In fr, this message translates to:
  /// **'Les données actuelles seront remplacées par cette sauvegarde. Continuer ?'**
  String get bk_restore_confirm;

  /// No description provided for @bk_restored.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde restaurée'**
  String get bk_restored;

  /// No description provided for @bk_local.
  ///
  /// In fr, this message translates to:
  /// **'Les copies restent dans l’application : désinstaller Everary les efface. Exportez-en une ou activez Google Drive pour la garder ailleurs.'**
  String get bk_local;

  /// No description provided for @bk_export.
  ///
  /// In fr, this message translates to:
  /// **'Exporter'**
  String get bk_export;

  /// No description provided for @qs_title.
  ///
  /// In fr, this message translates to:
  /// **'Recherche rapide'**
  String get qs_title;

  /// No description provided for @qs_hint.
  ///
  /// In fr, this message translates to:
  /// **'Jean 3:16, publication, fonction…'**
  String get qs_hint;

  /// No description provided for @qs_verse.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir le verset'**
  String get qs_verse;

  /// No description provided for @qs_everywhere.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher « {query} » partout'**
  String qs_everywhere(String query);

  /// No description provided for @qs_feature.
  ///
  /// In fr, this message translates to:
  /// **'Fonction'**
  String get qs_feature;

  /// No description provided for @prep_resume.
  ///
  /// In fr, this message translates to:
  /// **'Reprendre là où j’en suis'**
  String get prep_resume;

  /// No description provided for @rp_six_months.
  ///
  /// In fr, this message translates to:
  /// **'Bible entière en 6 mois'**
  String get rp_six_months;

  /// No description provided for @rp_two_years.
  ///
  /// In fr, this message translates to:
  /// **'Bible entière en 2 ans'**
  String get rp_two_years;

  /// No description provided for @rp_ninety.
  ///
  /// In fr, this message translates to:
  /// **'Bible entière en 90 jours'**
  String get rp_ninety;

  /// No description provided for @rp_hebrew.
  ///
  /// In fr, this message translates to:
  /// **'Écritures hébraïques'**
  String get rp_hebrew;

  /// No description provided for @rp_gospels_acts.
  ///
  /// In fr, this message translates to:
  /// **'Évangiles et Actes'**
  String get rp_gospels_acts;

  /// No description provided for @rp_acts.
  ///
  /// In fr, this message translates to:
  /// **'Actes des apôtres'**
  String get rp_acts;

  /// No description provided for @rp_paul.
  ///
  /// In fr, this message translates to:
  /// **'Lettres de Paul'**
  String get rp_paul;

  /// No description provided for @rp_letters.
  ///
  /// In fr, this message translates to:
  /// **'Lettres de Jacques à Jude'**
  String get rp_letters;

  /// No description provided for @rp_revelation.
  ///
  /// In fr, this message translates to:
  /// **'Révélation'**
  String get rp_revelation;

  /// No description provided for @rp_genesis.
  ///
  /// In fr, this message translates to:
  /// **'Genèse'**
  String get rp_genesis;

  /// No description provided for @rp_pentateuch.
  ///
  /// In fr, this message translates to:
  /// **'Les cinq premiers livres'**
  String get rp_pentateuch;

  /// No description provided for @rp_history.
  ///
  /// In fr, this message translates to:
  /// **'Livres historiques'**
  String get rp_history;

  /// No description provided for @rp_kings.
  ///
  /// In fr, this message translates to:
  /// **'Les rois d’Israël'**
  String get rp_kings;

  /// No description provided for @rp_job.
  ///
  /// In fr, this message translates to:
  /// **'Job'**
  String get rp_job;

  /// No description provided for @rp_psalms.
  ///
  /// In fr, this message translates to:
  /// **'Psaumes'**
  String get rp_psalms;

  /// No description provided for @rp_proverbs.
  ///
  /// In fr, this message translates to:
  /// **'Proverbes, un chapitre par jour'**
  String get rp_proverbs;

  /// No description provided for @rp_poetry.
  ///
  /// In fr, this message translates to:
  /// **'Livres poétiques'**
  String get rp_poetry;

  /// No description provided for @rp_major_prophets.
  ///
  /// In fr, this message translates to:
  /// **'Grands prophètes'**
  String get rp_major_prophets;

  /// No description provided for @rp_minor_prophets.
  ///
  /// In fr, this message translates to:
  /// **'Petits prophètes'**
  String get rp_minor_prophets;

  /// No description provided for @rp_prophets.
  ///
  /// In fr, this message translates to:
  /// **'Tous les prophètes'**
  String get rp_prophets;

  /// No description provided for @rp_mode.
  ///
  /// In fr, this message translates to:
  /// **'Je choisis'**
  String get rp_mode;

  /// No description provided for @rp_per_day.
  ///
  /// In fr, this message translates to:
  /// **'Chapitres par jour'**
  String get rp_per_day;

  /// No description provided for @rp_amount.
  ///
  /// In fr, this message translates to:
  /// **'Combien'**
  String get rp_amount;

  /// No description provided for @rp_personal.
  ///
  /// In fr, this message translates to:
  /// **'Ma lecture de la Bible'**
  String get rp_personal;

  /// No description provided for @rp_personal_hint.
  ///
  /// In fr, this message translates to:
  /// **'Indique le verset où tu en es, puis utilise « Finir à ce verset » pendant ta lecture.'**
  String get rp_personal_hint;

  /// No description provided for @rp_personal_choose.
  ///
  /// In fr, this message translates to:
  /// **'Choisir le verset'**
  String get rp_personal_choose;

  /// No description provided for @rp_personal_ref.
  ///
  /// In fr, this message translates to:
  /// **'Verset (ex. Genèse 3:1)'**
  String get rp_personal_ref;

  /// No description provided for @rp_personal_invalid.
  ///
  /// In fr, this message translates to:
  /// **'Référence non reconnue'**
  String get rp_personal_invalid;

  /// No description provided for @rp_personal_next.
  ///
  /// In fr, this message translates to:
  /// **'Prochaine lecture : {ref}'**
  String rp_personal_next(String ref);

  /// No description provided for @rp_finish_here.
  ///
  /// In fr, this message translates to:
  /// **'Finir à ce verset'**
  String get rp_finish_here;

  /// No description provided for @rp_finish_verse.
  ///
  /// In fr, this message translates to:
  /// **'Dernier verset lu'**
  String get rp_finish_verse;

  /// No description provided for @mem_suggestions.
  ///
  /// In fr, this message translates to:
  /// **'Versets très connus à apprendre'**
  String get mem_suggestions;

  /// No description provided for @mem_other.
  ///
  /// In fr, this message translates to:
  /// **'D’autres'**
  String get mem_other;

  /// No description provided for @terr_ongoing.
  ///
  /// In fr, this message translates to:
  /// **'En cours'**
  String get terr_ongoing;

  /// No description provided for @terr_finished.
  ///
  /// In fr, this message translates to:
  /// **'Terminé'**
  String get terr_finished;

  /// No description provided for @terr_go.
  ///
  /// In fr, this message translates to:
  /// **'Y aller'**
  String get terr_go;

  /// No description provided for @layout_customize.
  ///
  /// In fr, this message translates to:
  /// **'Personnaliser'**
  String get layout_customize;

  /// No description provided for @layout_status.
  ///
  /// In fr, this message translates to:
  /// **'Mon statut'**
  String get layout_status;

  /// No description provided for @layout_study.
  ///
  /// In fr, this message translates to:
  /// **'Étude personnelle'**
  String get layout_study;

  /// No description provided for @layout_notes.
  ///
  /// In fr, this message translates to:
  /// **'Notes et catégories'**
  String get layout_notes;

  /// No description provided for @layout_summary.
  ///
  /// In fr, this message translates to:
  /// **'Mes heures'**
  String get layout_summary;

  /// No description provided for @layout_congregation.
  ///
  /// In fr, this message translates to:
  /// **'Mon assemblée'**
  String get layout_congregation;

  /// No description provided for @layout_week.
  ///
  /// In fr, this message translates to:
  /// **'Choix de la semaine'**
  String get layout_week;

  /// No description provided for @theme_ocean.
  ///
  /// In fr, this message translates to:
  /// **'Océan'**
  String get theme_ocean;

  /// No description provided for @theme_lavender.
  ///
  /// In fr, this message translates to:
  /// **'Lavande'**
  String get theme_lavender;

  /// No description provided for @theme_sunset.
  ///
  /// In fr, this message translates to:
  /// **'Coucher de soleil'**
  String get theme_sunset;

  /// No description provided for @theme_cherry.
  ///
  /// In fr, this message translates to:
  /// **'Cerise'**
  String get theme_cherry;

  /// No description provided for @theme_sand.
  ///
  /// In fr, this message translates to:
  /// **'Sable'**
  String get theme_sand;

  /// No description provided for @theme_slate.
  ///
  /// In fr, this message translates to:
  /// **'Ardoise'**
  String get theme_slate;

  /// No description provided for @theme_coffee.
  ///
  /// In fr, this message translates to:
  /// **'Café'**
  String get theme_coffee;

  /// No description provided for @theme_mint.
  ///
  /// In fr, this message translates to:
  /// **'Menthe'**
  String get theme_mint;

  /// No description provided for @theme_night.
  ///
  /// In fr, this message translates to:
  /// **'Nuit dorée'**
  String get theme_night;

  /// No description provided for @theme_contrast.
  ///
  /// In fr, this message translates to:
  /// **'Contraste élevé'**
  String get theme_contrast;

  /// No description provided for @theme_paper.
  ///
  /// In fr, this message translates to:
  /// **'Papier'**
  String get theme_paper;

  /// No description provided for @theme_graphite.
  ///
  /// In fr, this message translates to:
  /// **'Graphite'**
  String get theme_graphite;

  /// No description provided for @theme_bar.
  ///
  /// In fr, this message translates to:
  /// **'Barres du haut et du bas'**
  String get theme_bar;

  /// No description provided for @theme_text.
  ///
  /// In fr, this message translates to:
  /// **'Texte'**
  String get theme_text;

  /// No description provided for @theme_corners.
  ///
  /// In fr, this message translates to:
  /// **'Coins'**
  String get theme_corners;

  /// No description provided for @theme_default.
  ///
  /// In fr, this message translates to:
  /// **'Par défaut'**
  String get theme_default;

  /// No description provided for @theme_corners_square.
  ///
  /// In fr, this message translates to:
  /// **'Carrés'**
  String get theme_corners_square;

  /// No description provided for @theme_corners_round.
  ///
  /// In fr, this message translates to:
  /// **'Arrondis'**
  String get theme_corners_round;

  /// No description provided for @theme_corners_very.
  ///
  /// In fr, this message translates to:
  /// **'Très arrondis'**
  String get theme_corners_very;

  /// No description provided for @theme_font.
  ///
  /// In fr, this message translates to:
  /// **'Police'**
  String get theme_font;

  /// No description provided for @theme_font_reading.
  ///
  /// In fr, this message translates to:
  /// **'Lecture'**
  String get theme_font_reading;

  /// No description provided for @tts_voice.
  ///
  /// In fr, this message translates to:
  /// **'Voix de lecture'**
  String get tts_voice;

  /// No description provided for @tts_voice_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'La voix utilisée quand un texte n\'a pas d\'audio'**
  String get tts_voice_subtitle;

  /// No description provided for @tts_voice_default.
  ///
  /// In fr, this message translates to:
  /// **'Voix du système'**
  String get tts_voice_default;

  /// No description provided for @tts_voice_number.
  ///
  /// In fr, this message translates to:
  /// **'Voix {n}'**
  String tts_voice_number(String n);

  /// No description provided for @tts_no_voice.
  ///
  /// In fr, this message translates to:
  /// **'Aucune voix installée pour cette langue. Ajoutez-en dans les réglages de votre appareil.'**
  String get tts_no_voice;

  /// No description provided for @tts_sample.
  ///
  /// In fr, this message translates to:
  /// **'Voici la voix qui lira vos textes.'**
  String get tts_sample;

  /// No description provided for @mem_quiz.
  ///
  /// In fr, this message translates to:
  /// **'Quiz'**
  String get mem_quiz;

  /// No description provided for @mem_quiz_question.
  ///
  /// In fr, this message translates to:
  /// **'De quel verset s\'agit-il ?'**
  String get mem_quiz_question;

  /// No description provided for @mem_next_card.
  ///
  /// In fr, this message translates to:
  /// **'Suivant'**
  String get mem_next_card;

  /// No description provided for @mem_good.
  ///
  /// In fr, this message translates to:
  /// **'Bonne réponse !'**
  String get mem_good;

  /// No description provided for @mem_wrong.
  ///
  /// In fr, this message translates to:
  /// **'C\'était {ref}'**
  String mem_wrong(String ref);

  /// No description provided for @layout_reading.
  ///
  /// In fr, this message translates to:
  /// **'Lecture de la Bible'**
  String get layout_reading;

  /// No description provided for @w_reading_title.
  ///
  /// In fr, this message translates to:
  /// **'Lecture de la Bible'**
  String get w_reading_title;

  /// No description provided for @w_reading_desc.
  ///
  /// In fr, this message translates to:
  /// **'Le prochain passage à lire, en un toucher'**
  String get w_reading_desc;

  /// No description provided for @w_reading_none.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez un programme de lecture'**
  String get w_reading_none;

  /// No description provided for @let_optional.
  ///
  /// In fr, this message translates to:
  /// **'facultatif'**
  String get let_optional;

  /// No description provided for @ag_other_name.
  ///
  /// In fr, this message translates to:
  /// **'Autre nom'**
  String get ag_other_name;

  /// No description provided for @quiz_easy.
  ///
  /// In fr, this message translates to:
  /// **'Facile'**
  String get quiz_easy;

  /// No description provided for @quiz_medium.
  ///
  /// In fr, this message translates to:
  /// **'Moyen'**
  String get quiz_medium;

  /// No description provided for @quiz_hard.
  ///
  /// In fr, this message translates to:
  /// **'Difficile'**
  String get quiz_hard;

  /// No description provided for @quiz_mine.
  ///
  /// In fr, this message translates to:
  /// **'Mes versets'**
  String get quiz_mine;

  /// No description provided for @quiz_score.
  ///
  /// In fr, this message translates to:
  /// **'{good} bonnes sur {total}'**
  String quiz_score(String good, String total);

  /// No description provided for @quiz_empty.
  ///
  /// In fr, this message translates to:
  /// **'Téléchargez une Bible ou ajoutez des versets à mémoriser.'**
  String get quiz_empty;

  /// No description provided for @qs_person.
  ///
  /// In fr, this message translates to:
  /// **'Personne'**
  String get qs_person;

  /// No description provided for @qs_tag.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie'**
  String get qs_tag;

  /// No description provided for @qs_note.
  ///
  /// In fr, this message translates to:
  /// **'Note'**
  String get qs_note;

  /// No description provided for @qs_category.
  ///
  /// In fr, this message translates to:
  /// **'Publications'**
  String get qs_category;

  /// No description provided for @qs_recent.
  ///
  /// In fr, this message translates to:
  /// **'Recherche récente'**
  String get qs_recent;

  /// No description provided for @qs_clear.
  ///
  /// In fr, this message translates to:
  /// **'Effacer l\'historique de recherche'**
  String get qs_clear;

  /// No description provided for @prep_show_all.
  ///
  /// In fr, this message translates to:
  /// **'Tout dérouler'**
  String get prep_show_all;

  /// No description provided for @prep_hide_all.
  ///
  /// In fr, this message translates to:
  /// **'Tout replier'**
  String get prep_hide_all;

  /// No description provided for @tts_preparing.
  ///
  /// In fr, this message translates to:
  /// **'Préparation de la lecture…'**
  String get tts_preparing;

  /// No description provided for @tts_listen.
  ///
  /// In fr, this message translates to:
  /// **'Lecture vocale'**
  String get tts_listen;

  /// No description provided for @col_missing.
  ///
  /// In fr, this message translates to:
  /// **'Cet élément n’existe plus.'**
  String get col_missing;

  /// No description provided for @col_remove.
  ///
  /// In fr, this message translates to:
  /// **'Retirer de la collection'**
  String get col_remove;

  /// No description provided for @col_copied.
  ///
  /// In fr, this message translates to:
  /// **'Texte copié'**
  String get col_copied;

  /// No description provided for @plan_title.
  ///
  /// In fr, this message translates to:
  /// **'Plans d’étude personnelle'**
  String get plan_title;

  /// No description provided for @plan_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Articles, vidéos et versets à étudier, à cocher au fur et à mesure'**
  String get plan_subtitle;

  /// No description provided for @plan_new.
  ///
  /// In fr, this message translates to:
  /// **'Plan d’étude'**
  String get plan_new;

  /// No description provided for @plan_empty.
  ///
  /// In fr, this message translates to:
  /// **'Créez un plan puis ajoutez-y des articles, des vidéos ou des versets. Le menu « Ajouter à une collection » fonctionne aussi avec vos plans.'**
  String get plan_empty;

  /// No description provided for @plan_add_article.
  ///
  /// In fr, this message translates to:
  /// **'Un article'**
  String get plan_add_article;

  /// No description provided for @plan_add_media.
  ///
  /// In fr, this message translates to:
  /// **'Une vidéo ou un audio'**
  String get plan_add_media;

  /// No description provided for @plan_schedule.
  ///
  /// In fr, this message translates to:
  /// **'Prévoir une date'**
  String get plan_schedule;

  /// No description provided for @plan_planned.
  ///
  /// In fr, this message translates to:
  /// **'Prévu le {date}'**
  String plan_planned(String date);

  /// No description provided for @history_reopen_impossible.
  ///
  /// In fr, this message translates to:
  /// **'Rouvrez cet article depuis JW Documents.'**
  String get history_reopen_impossible;

  /// No description provided for @bk_destination.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer sur'**
  String get bk_destination;

  /// No description provided for @bk_on_device.
  ///
  /// In fr, this message translates to:
  /// **'Cet appareil'**
  String get bk_on_device;

  /// No description provided for @bk_drive_info.
  ///
  /// In fr, this message translates to:
  /// **'La dernière sauvegarde est envoyée sur Google Drive ; aucune copie n\'est gardée sur l\'appareil.'**
  String get bk_drive_info;

  /// No description provided for @bk_restore_drive.
  ///
  /// In fr, this message translates to:
  /// **'Restaurer depuis Google Drive'**
  String get bk_restore_drive;

  /// No description provided for @label_video.
  ///
  /// In fr, this message translates to:
  /// **'Vidéo'**
  String get label_video;

  /// No description provided for @label_audio_description.
  ///
  /// In fr, this message translates to:
  /// **'Audiodescription'**
  String get label_audio_description;

  /// No description provided for @label_songs.
  ///
  /// In fr, this message translates to:
  /// **'Cantiques'**
  String get label_songs;

  /// No description provided for @col_share_file.
  ///
  /// In fr, this message translates to:
  /// **'Partager avec Everary'**
  String get col_share_file;

  /// No description provided for @col_import.
  ///
  /// In fr, this message translates to:
  /// **'Importer'**
  String get col_import;

  /// No description provided for @col_imported.
  ///
  /// In fr, this message translates to:
  /// **'Collection ajoutée'**
  String get col_imported;

  /// No description provided for @col_import_error.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier n\'est pas une collection Everary'**
  String get col_import_error;

  /// No description provided for @prep_weekly_reading.
  ///
  /// In fr, this message translates to:
  /// **'Lecture hebdomadaire : {passage}'**
  String prep_weekly_reading(String passage);

  /// No description provided for @prep_reminder_title.
  ///
  /// In fr, this message translates to:
  /// **'Préparer la réunion'**
  String get prep_reminder_title;

  /// No description provided for @prep_reminder_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'La veille à 19 h, si la préparation n\'est pas terminée'**
  String get prep_reminder_subtitle;

  /// No description provided for @prep_reminder_no_days.
  ///
  /// In fr, this message translates to:
  /// **'Renseignez les jours de réunion de votre assemblée pour recevoir ce rappel'**
  String get prep_reminder_no_days;

  /// No description provided for @prep_reminder_body.
  ///
  /// In fr, this message translates to:
  /// **'{meeting} demain : préparé à {percent} %'**
  String prep_reminder_body(String meeting, String percent);

  /// No description provided for @col_reorder.
  ///
  /// In fr, this message translates to:
  /// **'Réorganiser'**
  String get col_reorder;

  /// No description provided for @perso_section_appearance.
  ///
  /// In fr, this message translates to:
  /// **'Apparence'**
  String get perso_section_appearance;

  /// No description provided for @perso_section_lists.
  ///
  /// In fr, this message translates to:
  /// **'Listes'**
  String get perso_section_lists;

  /// No description provided for @perso_section_navigation.
  ///
  /// In fr, this message translates to:
  /// **'Navigation'**
  String get perso_section_navigation;

  /// No description provided for @perso_section_pages.
  ///
  /// In fr, this message translates to:
  /// **'Sections des pages'**
  String get perso_section_pages;

  /// No description provided for @perso_reduce_motion.
  ///
  /// In fr, this message translates to:
  /// **'Réduire les animations'**
  String get perso_reduce_motion;

  /// No description provided for @perso_file_size.
  ///
  /// In fr, this message translates to:
  /// **'Afficher la taille des fichiers'**
  String get perso_file_size;

  /// No description provided for @perso_year_symbol.
  ///
  /// In fr, this message translates to:
  /// **'Afficher l’année et le symbole'**
  String get perso_year_symbol;

  /// No description provided for @perso_tile_size.
  ///
  /// In fr, this message translates to:
  /// **'Taille des tuiles'**
  String get perso_tile_size;

  /// No description provided for @perso_tile_title_lines.
  ///
  /// In fr, this message translates to:
  /// **'Lignes de titre des tuiles'**
  String get perso_tile_title_lines;

  /// No description provided for @perso_home_dividers.
  ///
  /// In fr, this message translates to:
  /// **'Traits entre les sections'**
  String get perso_home_dividers;

  /// No description provided for @perso_resume_count.
  ///
  /// In fr, this message translates to:
  /// **'Lectures à reprendre'**
  String get perso_resume_count;

  /// No description provided for @perso_nav_labels.
  ///
  /// In fr, this message translates to:
  /// **'Libellés de la barre du bas'**
  String get perso_nav_labels;

  /// No description provided for @perso_reset.
  ///
  /// In fr, this message translates to:
  /// **'Réinitialiser la personnalisation'**
  String get perso_reset;

  /// No description provided for @perso_title.
  ///
  /// In fr, this message translates to:
  /// **'Personnalisation'**
  String get perso_title;

  /// No description provided for @perso_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Démarrage, tailles, pages et liens'**
  String get perso_subtitle;

  /// No description provided for @perso_start_tab.
  ///
  /// In fr, this message translates to:
  /// **'Onglet ouvert au démarrage'**
  String get perso_start_tab;

  /// No description provided for @perso_text_size.
  ///
  /// In fr, this message translates to:
  /// **'Taille du texte de l’application'**
  String get perso_text_size;

  /// No description provided for @perso_thumbnail_size.
  ///
  /// In fr, this message translates to:
  /// **'Taille des vignettes'**
  String get perso_thumbnail_size;

  /// No description provided for @perso_notes_count.
  ///
  /// In fr, this message translates to:
  /// **'Notes montrées sur la page Personnel'**
  String get perso_notes_count;

  /// No description provided for @perso_tags_count.
  ///
  /// In fr, this message translates to:
  /// **'Catégories montrées sur la page Personnel'**
  String get perso_tags_count;

  /// No description provided for @featured_title.
  ///
  /// In fr, this message translates to:
  /// **'Notre sélection'**
  String get featured_title;

  /// No description provided for @featured_recent.
  ///
  /// In fr, this message translates to:
  /// **'Récemment en page d’accueil'**
  String get featured_recent;

  /// No description provided for @settings_show_search_tab.
  ///
  /// In fr, this message translates to:
  /// **'Afficher l’onglet Recherche'**
  String get settings_show_search_tab;

  /// No description provided for @settings_show_search_tab_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Ajoute un onglet « Recherche » après « Personnel »'**
  String get settings_show_search_tab_subtitle;

  /// No description provided for @set_cat_appearance.
  ///
  /// In fr, this message translates to:
  /// **'Apparence'**
  String get set_cat_appearance;

  /// No description provided for @set_cat_appearance_sub.
  ///
  /// In fr, this message translates to:
  /// **'Thème, couleurs, texte, vignettes'**
  String get set_cat_appearance_sub;

  /// No description provided for @set_cat_navigation.
  ///
  /// In fr, this message translates to:
  /// **'Accueil et navigation'**
  String get set_cat_navigation;

  /// No description provided for @set_cat_navigation_sub.
  ///
  /// In fr, this message translates to:
  /// **'Démarrage, onglets, rotation, sortie'**
  String get set_cat_navigation_sub;

  /// No description provided for @set_cat_reading.
  ///
  /// In fr, this message translates to:
  /// **'Lecture'**
  String get set_cat_reading;

  /// No description provided for @set_cat_reading_sub.
  ///
  /// In fr, this message translates to:
  /// **'Affichage des documents, descriptions, voix'**
  String get set_cat_reading_sub;

  /// No description provided for @set_cat_media.
  ///
  /// In fr, this message translates to:
  /// **'Audio et vidéo'**
  String get set_cat_media;

  /// No description provided for @set_cat_media_sub.
  ///
  /// In fr, this message translates to:
  /// **'Vitesse, sous-titres, listes de lecture, écrans'**
  String get set_cat_media_sub;

  /// No description provided for @set_cat_languages.
  ///
  /// In fr, this message translates to:
  /// **'Langues'**
  String get set_cat_languages;

  /// No description provided for @set_cat_languages_sub.
  ///
  /// In fr, this message translates to:
  /// **'Application et bibliothèque'**
  String get set_cat_languages_sub;

  /// No description provided for @set_cat_notifications.
  ///
  /// In fr, this message translates to:
  /// **'Notifications'**
  String get set_cat_notifications;

  /// No description provided for @set_cat_notifications_sub.
  ///
  /// In fr, this message translates to:
  /// **'Rappels et téléchargements'**
  String get set_cat_notifications_sub;

  /// No description provided for @set_cat_network.
  ///
  /// In fr, this message translates to:
  /// **'Téléchargements et réseau'**
  String get set_cat_network;

  /// No description provided for @set_cat_network_sub.
  ///
  /// In fr, this message translates to:
  /// **'Données mobiles, mode hors connexion'**
  String get set_cat_network_sub;

  /// No description provided for @set_cat_data.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde et données'**
  String get set_cat_data;

  /// No description provided for @set_cat_data_sub.
  ///
  /// In fr, this message translates to:
  /// **'Cloud, import, export, sauvegarde automatique'**
  String get set_cat_data_sub;

  /// No description provided for @set_cat_tools.
  ///
  /// In fr, this message translates to:
  /// **'Sécurité et outils'**
  String get set_cat_tools;

  /// No description provided for @set_cat_tools_sub.
  ///
  /// In fr, this message translates to:
  /// **'Verrouillage, widgets'**
  String get set_cat_tools_sub;

  /// No description provided for @set_cat_storage.
  ///
  /// In fr, this message translates to:
  /// **'Stockage et diagnostic'**
  String get set_cat_storage;

  /// No description provided for @set_cat_storage_sub.
  ///
  /// In fr, this message translates to:
  /// **'Cache, journal'**
  String get set_cat_storage_sub;

  /// No description provided for @set_cat_about.
  ///
  /// In fr, this message translates to:
  /// **'À propos'**
  String get set_cat_about;

  /// No description provided for @set_cat_about_sub.
  ///
  /// In fr, this message translates to:
  /// **'Version, mentions légales'**
  String get set_cat_about_sub;

  /// No description provided for @set_text_size.
  ///
  /// In fr, this message translates to:
  /// **'Taille du texte des documents'**
  String get set_text_size;

  /// No description provided for @set_keep_screen_on.
  ///
  /// In fr, this message translates to:
  /// **'Garder l’écran allumé'**
  String get set_keep_screen_on;

  /// No description provided for @set_confirm_quit.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer avant de quitter'**
  String get set_confirm_quit;

  /// No description provided for @set_orientation.
  ///
  /// In fr, this message translates to:
  /// **'Rotation de l’écran'**
  String get set_orientation;

  /// No description provided for @set_orientation_auto.
  ///
  /// In fr, this message translates to:
  /// **'Automatique'**
  String get set_orientation_auto;

  /// No description provided for @set_orientation_portrait.
  ///
  /// In fr, this message translates to:
  /// **'Portrait'**
  String get set_orientation_portrait;

  /// No description provided for @set_orientation_landscape.
  ///
  /// In fr, this message translates to:
  /// **'Paysage'**
  String get set_orientation_landscape;

  /// No description provided for @set_video_speed.
  ///
  /// In fr, this message translates to:
  /// **'Vitesse des vidéos'**
  String get set_video_speed;

  /// No description provided for @set_audio_speed.
  ///
  /// In fr, this message translates to:
  /// **'Vitesse de l’audio'**
  String get set_audio_speed;

  /// No description provided for @set_subtitles.
  ///
  /// In fr, this message translates to:
  /// **'Sous-titres par défaut'**
  String get set_subtitles;

  /// No description provided for @set_search.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher un réglage'**
  String get set_search;

  /// No description provided for @set_seek_back.
  ///
  /// In fr, this message translates to:
  /// **'Bouton retour : durée du saut'**
  String get set_seek_back;

  /// No description provided for @set_seek_forward.
  ///
  /// In fr, this message translates to:
  /// **'Bouton avance : durée du saut'**
  String get set_seek_forward;

  /// No description provided for @set_sleep_timer.
  ///
  /// In fr, this message translates to:
  /// **'Minuterie d’arrêt'**
  String get set_sleep_timer;

  /// No description provided for @set_sleep_until.
  ///
  /// In fr, this message translates to:
  /// **'Arrêt à {time}'**
  String set_sleep_until(String time);

  /// No description provided for @set_greeting.
  ///
  /// In fr, this message translates to:
  /// **'Salutation sur l’accueil'**
  String get set_greeting;

  /// No description provided for @set_hello_day.
  ///
  /// In fr, this message translates to:
  /// **'Bonjour'**
  String get set_hello_day;

  /// No description provided for @set_hello_evening.
  ///
  /// In fr, this message translates to:
  /// **'Bonsoir'**
  String get set_hello_evening;

  /// No description provided for @set_accent.
  ///
  /// In fr, this message translates to:
  /// **'Couleur d’accent'**
  String get set_accent;

  /// No description provided for @set_default.
  ///
  /// In fr, this message translates to:
  /// **'Par défaut'**
  String get set_default;

  /// No description provided for @set_layout.
  ///
  /// In fr, this message translates to:
  /// **'Mise en page des documents'**
  String get set_layout;

  /// No description provided for @set_hide_par_numbers.
  ///
  /// In fr, this message translates to:
  /// **'Masquer les numéros de paragraphe'**
  String get set_hide_par_numbers;

  /// No description provided for @set_hide_images.
  ///
  /// In fr, this message translates to:
  /// **'Masquer les illustrations'**
  String get set_hide_images;

  /// No description provided for @set_dim_images.
  ///
  /// In fr, this message translates to:
  /// **'Atténuer les images en mode sombre'**
  String get set_dim_images;

  /// No description provided for @set_video_loop.
  ///
  /// In fr, this message translates to:
  /// **'Répétition des vidéos'**
  String get set_video_loop;

  /// No description provided for @set_audio_loop.
  ///
  /// In fr, this message translates to:
  /// **'Répétition de l’audio'**
  String get set_audio_loop;

  /// No description provided for @set_loop_one.
  ///
  /// In fr, this message translates to:
  /// **'Le titre en cours'**
  String get set_loop_one;

  /// No description provided for @set_loop_all.
  ///
  /// In fr, this message translates to:
  /// **'Toute la liste'**
  String get set_loop_all;

  /// No description provided for @set_video_volume.
  ///
  /// In fr, this message translates to:
  /// **'Volume des vidéos'**
  String get set_video_volume;

  /// No description provided for @set_audio_volume.
  ///
  /// In fr, this message translates to:
  /// **'Volume de l’audio'**
  String get set_audio_volume;

  /// No description provided for @set_meeting_times.
  ///
  /// In fr, this message translates to:
  /// **'Horaires dans la réunion Vie chrétienne et Ministère'**
  String get set_meeting_times;

  /// No description provided for @common_reset.
  ///
  /// In fr, this message translates to:
  /// **'Réinitialiser'**
  String get common_reset;

  /// No description provided for @hub_sign_in.
  ///
  /// In fr, this message translates to:
  /// **'Se connecter avec JW Hub'**
  String get hub_sign_in;

  /// No description provided for @hub_sign_in_subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Profil, événements et documents'**
  String get hub_sign_in_subtitle;

  /// No description provided for @hub_session_expired.
  ///
  /// In fr, this message translates to:
  /// **'Session expirée : toucher pour vous reconnecter'**
  String get hub_session_expired;

  /// No description provided for @note_open_full_screen.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir la note en plein écran'**
  String get note_open_full_screen;

  /// No description provided for @fb_new_bug.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau bug signalé'**
  String get fb_new_bug;

  /// No description provided for @fb_new_suggestion.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle suggestion'**
  String get fb_new_suggestion;

  /// No description provided for @fb_new_reply.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle réponse'**
  String get fb_new_reply;

  /// No description provided for @fb_new_comment.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau commentaire'**
  String get fb_new_comment;

  /// No description provided for @fb_new_like.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau « j’aime »'**
  String get fb_new_like;

  /// No description provided for @fb_new_comment_like.
  ///
  /// In fr, this message translates to:
  /// **'« J’aime » sur un commentaire'**
  String get fb_new_comment_like;

  /// No description provided for @section_main.
  ///
  /// In fr, this message translates to:
  /// **'Publications principales'**
  String get section_main;

  /// No description provided for @section_organize.
  ///
  /// In fr, this message translates to:
  /// **'Organiser les rubriques'**
  String get section_organize;

  /// No description provided for @notif_alert_title.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle alerte jw.org'**
  String get notif_alert_title;

  /// No description provided for @notif_article_title.
  ///
  /// In fr, this message translates to:
  /// **'Nouvel article sur jw.org'**
  String get notif_article_title;

  /// No description provided for @va_second_screen.
  ///
  /// In fr, this message translates to:
  /// **'Afficher sur le second écran'**
  String get va_second_screen;

  /// No description provided for @va_second_screen_off.
  ///
  /// In fr, this message translates to:
  /// **'Retirer le verset du second écran'**
  String get va_second_screen_off;

  /// No description provided for @settings_auto_verse_display.
  ///
  /// In fr, this message translates to:
  /// **'Afficher automatiquement les versets consultés'**
  String get settings_auto_verse_display;

  /// No description provided for @notif_news_title.
  ///
  /// In fr, this message translates to:
  /// **'Nouveauté sur jw.org'**
  String get notif_news_title;

  /// No description provided for @notif_alert_setting.
  ///
  /// In fr, this message translates to:
  /// **'Alertes jw.org'**
  String get notif_alert_setting;

  /// No description provided for @notif_alert_setting_sub.
  ///
  /// In fr, this message translates to:
  /// **'Être prévenu d\'une nouvelle alerte, même application fermée (Android)'**
  String get notif_alert_setting_sub;

  /// No description provided for @notif_news_setting.
  ///
  /// In fr, this message translates to:
  /// **'Nouveautés'**
  String get notif_news_setting;

  /// No description provided for @notif_news_setting_sub.
  ///
  /// In fr, this message translates to:
  /// **'Être prévenu des nouveautés de jw.org, même application fermée (Android)'**
  String get notif_news_setting_sub;

  /// No description provided for @notif_forum_setting.
  ///
  /// In fr, this message translates to:
  /// **'Suggestions et bugs'**
  String get notif_forum_setting;

  /// No description provided for @notif_forum_setting_sub.
  ///
  /// In fr, this message translates to:
  /// **'Nouveaux retours, réponses et « j\'aime »'**
  String get notif_forum_setting_sub;

  /// No description provided for @ag_lead_day.
  ///
  /// In fr, this message translates to:
  /// **'24 h avant'**
  String get ag_lead_day;

  /// No description provided for @ag_lead_week.
  ///
  /// In fr, this message translates to:
  /// **'1 semaine avant'**
  String get ag_lead_week;

  /// No description provided for @notif_events.
  ///
  /// In fr, this message translates to:
  /// **'Événements'**
  String get notif_events;

  /// No description provided for @map_title.
  ///
  /// In fr, this message translates to:
  /// **'Carte'**
  String get map_title;

  /// No description provided for @map_halls.
  ///
  /// In fr, this message translates to:
  /// **'Salles du Royaume'**
  String get map_halls;

  /// No description provided for @map_north.
  ///
  /// In fr, this message translates to:
  /// **'Orienter vers le nord'**
  String get map_north;

  /// No description provided for @map_geocode_title.
  ///
  /// In fr, this message translates to:
  /// **'Placer les adresses'**
  String get map_geocode_title;

  /// No description provided for @map_geocode_info.
  ///
  /// In fr, this message translates to:
  /// **'Pour placer les frères et sœurs et les salles sur la carte, leurs adresses sont envoyées au service de recherche d\'OpenStreetMap. Les noms ne sont pas envoyés.'**
  String get map_geocode_info;

  /// No description provided for @terr_finished_list.
  ///
  /// In fr, this message translates to:
  /// **'Territoires terminés'**
  String get terr_finished_list;

  /// No description provided for @terr_none_finished.
  ///
  /// In fr, this message translates to:
  /// **'Aucun territoire terminé'**
  String get terr_none_finished;

  /// No description provided for @feedback_new_badge.
  ///
  /// In fr, this message translates to:
  /// **'NOUVEAU'**
  String get feedback_new_badge;

  /// No description provided for @report_nwp_missing.
  ///
  /// In fr, this message translates to:
  /// **'NW Publisher n\'est pas installé'**
  String get report_nwp_missing;

  /// No description provided for @message_publication_import_needed.
  ///
  /// In fr, this message translates to:
  /// **'Cette publication n\'est pas disponible en ligne. Importez-la depuis un fichier.'**
  String get message_publication_import_needed;

  /// No description provided for @search_global.
  ///
  /// In fr, this message translates to:
  /// **'Recherche globale'**
  String get search_global;

  /// No description provided for @day_today.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd\'hui'**
  String get day_today;

  /// No description provided for @day_tomorrow.
  ///
  /// In fr, this message translates to:
  /// **'Demain'**
  String get day_tomorrow;

  /// No description provided for @day_in.
  ///
  /// In fr, this message translates to:
  /// **'Dans {days} jours'**
  String day_in(String days);

  /// No description provided for @cal_add.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter à mon calendrier'**
  String get cal_add;

  /// No description provided for @cal_add_meetings.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter les réunions au calendrier'**
  String get cal_add_meetings;

  /// No description provided for @map_nearby.
  ///
  /// In fr, this message translates to:
  /// **'Autour de moi'**
  String get map_nearby;

  /// No description provided for @map_unplaced.
  ///
  /// In fr, this message translates to:
  /// **'Adresses non placées : {count}'**
  String map_unplaced(String count);

  /// No description provided for @home_week.
  ///
  /// In fr, this message translates to:
  /// **'Ma semaine'**
  String get home_week;

  /// No description provided for @home_prepared.
  ///
  /// In fr, this message translates to:
  /// **'préparée à {percent} %'**
  String home_prepared(String percent);

  /// No description provided for @action_call.
  ///
  /// In fr, this message translates to:
  /// **'Appeler'**
  String get action_call;

  /// No description provided for @video_latest_none.
  ///
  /// In fr, this message translates to:
  /// **'Aucune nouvelle vidéo disponible'**
  String get video_latest_none;

  /// No description provided for @video_watch_now.
  ///
  /// In fr, this message translates to:
  /// **'Regarder maintenant'**
  String get video_watch_now;

  /// No description provided for @map_style_title.
  ///
  /// In fr, this message translates to:
  /// **'Type de carte'**
  String get map_style_title;

  /// No description provided for @map_style_standard.
  ///
  /// In fr, this message translates to:
  /// **'Plan'**
  String get map_style_standard;

  /// No description provided for @map_style_relief.
  ///
  /// In fr, this message translates to:
  /// **'Relief'**
  String get map_style_relief;

  /// No description provided for @map_style_cycle.
  ///
  /// In fr, this message translates to:
  /// **'Vélo'**
  String get map_style_cycle;

  /// No description provided for @map_style_satellite.
  ///
  /// In fr, this message translates to:
  /// **'Satellite (France)'**
  String get map_style_satellite;

  /// No description provided for @map_dark_title.
  ///
  /// In fr, this message translates to:
  /// **'Carte sombre'**
  String get map_dark_title;

  /// No description provided for @map_dark_auto.
  ///
  /// In fr, this message translates to:
  /// **'Comme l\'application'**
  String get map_dark_auto;

  /// No description provided for @map_dark_on.
  ///
  /// In fr, this message translates to:
  /// **'Toujours'**
  String get map_dark_on;

  /// No description provided for @map_dark_off.
  ///
  /// In fr, this message translates to:
  /// **'Jamais'**
  String get map_dark_off;

  /// No description provided for @map_see_more.
  ///
  /// In fr, this message translates to:
  /// **'Voir plus'**
  String get map_see_more;

  /// No description provided for @map_search_label.
  ///
  /// In fr, this message translates to:
  /// **'Adresse ou lieu'**
  String get map_search_label;

  /// No description provided for @map_search_unreachable.
  ///
  /// In fr, this message translates to:
  /// **'OpenStreetMap ne répond pas. Vérifiez la connexion puis réessayez.'**
  String get map_search_unreachable;

  /// No description provided for @map_placing.
  ///
  /// In fr, this message translates to:
  /// **'Placement de {count} adresses sur la carte…'**
  String map_placing(String count);

  /// No description provided for @cong_refresh_all.
  ///
  /// In fr, this message translates to:
  /// **'Tout actualiser'**
  String get cong_refresh_all;

  /// No description provided for @contacts_refresh.
  ///
  /// In fr, this message translates to:
  /// **'Actualiser depuis les contacts'**
  String get contacts_refresh;

  /// No description provided for @contacts_refresh_done.
  ///
  /// In fr, this message translates to:
  /// **'Fiches mises à jour : {count}'**
  String contacts_refresh_done(String count);

  /// No description provided for @agenda_open_hub.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir JW Hub'**
  String get agenda_open_hub;

  /// No description provided for @notif_update_title.
  ///
  /// In fr, this message translates to:
  /// **'Mise à jour d’Everary'**
  String get notif_update_title;

  /// No description provided for @notif_update_body.
  ///
  /// In fr, this message translates to:
  /// **'La version {version} est disponible'**
  String notif_update_body(String version);

  /// No description provided for @notif_update_setting.
  ///
  /// In fr, this message translates to:
  /// **'Mises à jour de l’application'**
  String get notif_update_setting;

  /// No description provided for @notif_update_setting_sub.
  ///
  /// In fr, this message translates to:
  /// **'Être prévenu d’une nouvelle version, même application fermée'**
  String get notif_update_setting_sub;

  /// No description provided for @notif_background_title.
  ///
  /// In fr, this message translates to:
  /// **'Vérification application fermée'**
  String get notif_background_title;

  /// No description provided for @notif_background_never.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore effectuée. Autorisez l\'application à travailler en arrière-plan.'**
  String get notif_background_never;

  /// No description provided for @notif_background_last.
  ///
  /// In fr, this message translates to:
  /// **'Dernière vérification : {date}'**
  String notif_background_last(String date);

  /// No description provided for @notif_background_allow.
  ///
  /// In fr, this message translates to:
  /// **'Autoriser'**
  String get notif_background_allow;

  /// No description provided for @search_verse_cited.
  ///
  /// In fr, this message translates to:
  /// **'Cité dans les publications'**
  String get search_verse_cited;

  /// No description provided for @fb_to_test.
  ///
  /// In fr, this message translates to:
  /// **'À tester : est-ce réglé ?'**
  String get fb_to_test;

  /// No description provided for @fb_to_test_body.
  ///
  /// In fr, this message translates to:
  /// **'« {title} » est en test. Dites-nous en commentaire si c\'est résolu ou non.'**
  String fb_to_test_body(String title);

  /// No description provided for @search_history_remove.
  ///
  /// In fr, this message translates to:
  /// **'Retirer cette recherche de l\'historique ?'**
  String get search_history_remove;

  /// No description provided for @let_show_recipient.
  ///
  /// In fr, this message translates to:
  /// **'Indiquer un destinataire'**
  String get let_show_recipient;

  /// No description provided for @let_add_verse.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un verset'**
  String get let_add_verse;

  /// No description provided for @label_other_songs.
  ///
  /// In fr, this message translates to:
  /// **'Autres cantiques'**
  String get label_other_songs;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'af',
    'am',
    'ar',
    'as',
    'ay',
    'az',
    'bg',
    'bi',
    'bm',
    'bn',
    'ca',
    'cs',
    'cy',
    'da',
    'de',
    'ee',
    'el',
    'en',
    'es',
    'et',
    'eu',
    'fa',
    'fi',
    'fj',
    'fr',
    'ga',
    'gd',
    'gl',
    'gn',
    'gu',
    'ha',
    'he',
    'hi',
    'ho',
    'hr',
    'ht',
    'hu',
    'hy',
    'hz',
    'id',
    'ig',
    'is',
    'it',
    'iu',
    'ja',
    'jv',
    'ka',
    'kg',
    'ki',
    'kj',
    'kk',
    'km',
    'kn',
    'ko',
    'ky',
    'lb',
    'lg',
    'ln',
    'lo',
    'lt',
    'lu',
    'lv',
    'mg',
    'mi',
    'mk',
    'ml',
    'mn',
    'mr',
    'ms',
    'mt',
    'my',
    'nb',
    'nd',
    'ne',
    'nl',
    'nr',
    'ny',
    'om',
    'or',
    'pa',
    'pl',
    'pt',
    'qu',
    'rn',
    'ro',
    'ru',
    'rw',
    'sg',
    'si',
    'sk',
    'sl',
    'sm',
    'sn',
    'so',
    'sq',
    'sr',
    'ss',
    'st',
    'sv',
    'sw',
    'ta',
    'te',
    'tg',
    'th',
    'ti',
    'tk',
    'tl',
    'tn',
    'to',
    'tr',
    'ts',
    'tt',
    'tw',
    'ty',
    'ug',
    'uk',
    'ur',
    'uz',
    've',
    'vi',
    'xh',
    'yo',
    'yue',
    'zh',
    'zu',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.countryCode) {
          case 'HK':
            return AppLocalizationsZhHk();
          case 'TW':
            return AppLocalizationsZhTw();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'af':
      return AppLocalizationsAf();
    case 'am':
      return AppLocalizationsAm();
    case 'ar':
      return AppLocalizationsAr();
    case 'as':
      return AppLocalizationsAs();
    case 'ay':
      return AppLocalizationsAy();
    case 'az':
      return AppLocalizationsAz();
    case 'bg':
      return AppLocalizationsBg();
    case 'bi':
      return AppLocalizationsBi();
    case 'bm':
      return AppLocalizationsBm();
    case 'bn':
      return AppLocalizationsBn();
    case 'ca':
      return AppLocalizationsCa();
    case 'cs':
      return AppLocalizationsCs();
    case 'cy':
      return AppLocalizationsCy();
    case 'da':
      return AppLocalizationsDa();
    case 'de':
      return AppLocalizationsDe();
    case 'ee':
      return AppLocalizationsEe();
    case 'el':
      return AppLocalizationsEl();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'et':
      return AppLocalizationsEt();
    case 'eu':
      return AppLocalizationsEu();
    case 'fa':
      return AppLocalizationsFa();
    case 'fi':
      return AppLocalizationsFi();
    case 'fj':
      return AppLocalizationsFj();
    case 'fr':
      return AppLocalizationsFr();
    case 'ga':
      return AppLocalizationsGa();
    case 'gd':
      return AppLocalizationsGd();
    case 'gl':
      return AppLocalizationsGl();
    case 'gn':
      return AppLocalizationsGn();
    case 'gu':
      return AppLocalizationsGu();
    case 'ha':
      return AppLocalizationsHa();
    case 'he':
      return AppLocalizationsHe();
    case 'hi':
      return AppLocalizationsHi();
    case 'ho':
      return AppLocalizationsHo();
    case 'hr':
      return AppLocalizationsHr();
    case 'ht':
      return AppLocalizationsHt();
    case 'hu':
      return AppLocalizationsHu();
    case 'hy':
      return AppLocalizationsHy();
    case 'hz':
      return AppLocalizationsHz();
    case 'id':
      return AppLocalizationsId();
    case 'ig':
      return AppLocalizationsIg();
    case 'is':
      return AppLocalizationsIs();
    case 'it':
      return AppLocalizationsIt();
    case 'iu':
      return AppLocalizationsIu();
    case 'ja':
      return AppLocalizationsJa();
    case 'jv':
      return AppLocalizationsJv();
    case 'ka':
      return AppLocalizationsKa();
    case 'kg':
      return AppLocalizationsKg();
    case 'ki':
      return AppLocalizationsKi();
    case 'kj':
      return AppLocalizationsKj();
    case 'kk':
      return AppLocalizationsKk();
    case 'km':
      return AppLocalizationsKm();
    case 'kn':
      return AppLocalizationsKn();
    case 'ko':
      return AppLocalizationsKo();
    case 'ky':
      return AppLocalizationsKy();
    case 'lb':
      return AppLocalizationsLb();
    case 'lg':
      return AppLocalizationsLg();
    case 'ln':
      return AppLocalizationsLn();
    case 'lo':
      return AppLocalizationsLo();
    case 'lt':
      return AppLocalizationsLt();
    case 'lu':
      return AppLocalizationsLu();
    case 'lv':
      return AppLocalizationsLv();
    case 'mg':
      return AppLocalizationsMg();
    case 'mi':
      return AppLocalizationsMi();
    case 'mk':
      return AppLocalizationsMk();
    case 'ml':
      return AppLocalizationsMl();
    case 'mn':
      return AppLocalizationsMn();
    case 'mr':
      return AppLocalizationsMr();
    case 'ms':
      return AppLocalizationsMs();
    case 'mt':
      return AppLocalizationsMt();
    case 'my':
      return AppLocalizationsMy();
    case 'nb':
      return AppLocalizationsNb();
    case 'nd':
      return AppLocalizationsNd();
    case 'ne':
      return AppLocalizationsNe();
    case 'nl':
      return AppLocalizationsNl();
    case 'nr':
      return AppLocalizationsNr();
    case 'ny':
      return AppLocalizationsNy();
    case 'om':
      return AppLocalizationsOm();
    case 'or':
      return AppLocalizationsOr();
    case 'pa':
      return AppLocalizationsPa();
    case 'pl':
      return AppLocalizationsPl();
    case 'pt':
      return AppLocalizationsPt();
    case 'qu':
      return AppLocalizationsQu();
    case 'rn':
      return AppLocalizationsRn();
    case 'ro':
      return AppLocalizationsRo();
    case 'ru':
      return AppLocalizationsRu();
    case 'rw':
      return AppLocalizationsRw();
    case 'sg':
      return AppLocalizationsSg();
    case 'si':
      return AppLocalizationsSi();
    case 'sk':
      return AppLocalizationsSk();
    case 'sl':
      return AppLocalizationsSl();
    case 'sm':
      return AppLocalizationsSm();
    case 'sn':
      return AppLocalizationsSn();
    case 'so':
      return AppLocalizationsSo();
    case 'sq':
      return AppLocalizationsSq();
    case 'sr':
      return AppLocalizationsSr();
    case 'ss':
      return AppLocalizationsSs();
    case 'st':
      return AppLocalizationsSt();
    case 'sv':
      return AppLocalizationsSv();
    case 'sw':
      return AppLocalizationsSw();
    case 'ta':
      return AppLocalizationsTa();
    case 'te':
      return AppLocalizationsTe();
    case 'tg':
      return AppLocalizationsTg();
    case 'th':
      return AppLocalizationsTh();
    case 'ti':
      return AppLocalizationsTi();
    case 'tk':
      return AppLocalizationsTk();
    case 'tl':
      return AppLocalizationsTl();
    case 'tn':
      return AppLocalizationsTn();
    case 'to':
      return AppLocalizationsTo();
    case 'tr':
      return AppLocalizationsTr();
    case 'ts':
      return AppLocalizationsTs();
    case 'tt':
      return AppLocalizationsTt();
    case 'tw':
      return AppLocalizationsTw();
    case 'ty':
      return AppLocalizationsTy();
    case 'ug':
      return AppLocalizationsUg();
    case 'uk':
      return AppLocalizationsUk();
    case 'ur':
      return AppLocalizationsUr();
    case 'uz':
      return AppLocalizationsUz();
    case 've':
      return AppLocalizationsVe();
    case 'vi':
      return AppLocalizationsVi();
    case 'xh':
      return AppLocalizationsXh();
    case 'yo':
      return AppLocalizationsYo();
    case 'yue':
      return AppLocalizationsYue();
    case 'zh':
      return AppLocalizationsZh();
    case 'zu':
      return AppLocalizationsZu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
