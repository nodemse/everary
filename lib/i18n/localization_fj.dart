// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'localization.dart';

// ignore_for_file: type=lint

/// The translations for Fijian (`fj`).
class AppLocalizationsFj extends AppLocalizations {
  AppLocalizationsFj([String locale = 'fj']) : super(locale);

  @override
  String get search_hint => 'Rechercher…';

  @override
  String get action_about => 'À propos';

  @override
  String get action_accept => 'Vakadonuya';

  @override
  String get action_accept_uppercase => 'VAKADONUYA';

  @override
  String get action_add => 'Biuta';

  @override
  String get action_add_a_note => 'iVakamacala';

  @override
  String get action_add_a_tag => 'iWasewase';

  @override
  String get action_add_from_camera => 'Mai na iTaba';

  @override
  String get action_add_from_files => 'Mai na File';

  @override
  String get action_add_from_photos => 'Mai na iTaba Maroroi';

  @override
  String get action_add_playlist => 'Biuta na Playlist';

  @override
  String get action_add_to_playlist => 'Biuta ina Playlist';

  @override
  String get action_add_to_playlist_uppercase => 'BIUTA INA PLAYLIST';

  @override
  String get action_add_uppercase => 'BIUTA';

  @override
  String get action_allow => 'Dolava';

  @override
  String get action_ask_me_again_later => 'Tovolea Tale';

  @override
  String get action_ask_me_again_later_uppercase => 'TOVOLEA TALE';

  @override
  String get action_back => 'Lesu';

  @override
  String get action_backup_and_restore => 'Maroroya Qai Raica Tale';

  @override
  String get action_backup_create => 'Maroroya';

  @override
  String get action_bookmark => 'Bookmark';

  @override
  String get action_bookmark_replace => 'Bookmark vou';

  @override
  String get action_bookmark_uppercase => 'BOOKMARK';

  @override
  String get action_bookmarks => 'Bookmark';

  @override
  String get action_books => 'iVola';

  @override
  String get action_cancel => 'Bokoca';

  @override
  String get action_cancel_uppercase => 'BOKOCA';

  @override
  String get action_change_color => 'Changer la couleur';

  @override
  String get action_chapters => 'Wase';

  @override
  String get action_chapters_uppercase => 'WASE';

  @override
  String get action_chronometer => 'Chronomètre';

  @override
  String get action_check => 'RAICA';

  @override
  String get action_clear => 'Vakalala';

  @override
  String get action_clear_cache => 'Vider le cache';

  @override
  String get action_clear_selection => 'Samaka';

  @override
  String get action_close => 'Sogo';

  @override
  String get action_close_upper => 'FERMER';

  @override
  String get action_collapse => 'Vunia';

  @override
  String get action_contents => 'Lewenivola';

  @override
  String get action_continue => 'Tomana';

  @override
  String get action_continue_uppercase => 'TOMANA';

  @override
  String get action_copy => 'Kopi';

  @override
  String get action_copy_uppercase => 'KOPI';

  @override
  String get action_copy_lyrics => 'Copier les paroles';

  @override
  String get action_copy_subtitles => 'Copier les sous-titres';

  @override
  String get action_create => 'Ka Vou';

  @override
  String get action_create_a_playlist => 'Playlist Vou';

  @override
  String get action_create_a_playlist_uppercase => 'PLAYLIST VOU';

  @override
  String get action_customize => 'Veisautaka';

  @override
  String get action_customize_uppercase => 'VEISAUTAKA';

  @override
  String get action_decline => 'Kua';

  @override
  String get action_decline_uppercase => 'KUA';

  @override
  String get action_define => 'Vakamacalataka';

  @override
  String get action_define_uppercase => 'VAKAMACALATAKA';

  @override
  String get action_delete => 'Bokoca';

  @override
  String get action_delete_all => 'Bokoca Kece';

  @override
  String get action_delete_all_media => 'Vidio & Katokatoni Kece';

  @override
  String get action_delete_all_media_uppercase => 'VIDIO & KATOKATONI KECE';

  @override
  String get action_delete_audio => 'Boko';

  @override
  String action_delete_item(Object name) {
    return 'Bokoca \"$name\"';
  }

  @override
  String get action_delete_media_from_this_publication =>
      'Vido & Katokatoni ni iVola Qo';

  @override
  String get action_delete_media_from_this_publication_uppercase =>
      'VIDIO & KATOKATONI NI IVOLA QO';

  @override
  String get action_delete_note => 'Boko na iVakamacala';

  @override
  String get action_delete_publication => 'Boko na iVola';

  @override
  String get action_delete_publication_media =>
      'Boko na iVola, Vidio & Katokatoni';

  @override
  String get action_delete_publication_media_uppercase =>
      'BOKO NA IVOLA, VIDIO & KATOKATONI';

  @override
  String get action_delete_publication_only => 'Boko ga na iVola';

  @override
  String get action_delete_publication_only_uppercase => 'BOKO GA NA IVOLA';

  @override
  String action_delete_publications(Object count) {
    return 'Boko $count na iVola';
  }

  @override
  String get action_delete_uppercase => 'BOKO';

  @override
  String get action_deselect_all => 'Kua ni Digia';

  @override
  String get action_discard => 'Boko';

  @override
  String get action_display_furigana => 'iCavucavuti vakaJapani';

  @override
  String get action_display_pinyin => 'iCavucavuti vakaJaina';

  @override
  String get action_display_menu => 'Afficher le menu';

  @override
  String get action_display_yale =>
      'iCavucavuti vakaJaina ena Yale Romanization';

  @override
  String get action_do_not_show_again => 'Kua ni laurai tale';

  @override
  String get action_done => 'Sa Oti';

  @override
  String get action_done_uppercase => 'TERMINÉ';

  @override
  String get action_download => 'Download';

  @override
  String get action_download_all => 'Download Kece';

  @override
  String get action_download_all_uppercase => 'DOWNLOAD KECE';

  @override
  String get action_download_audio => 'Download me Rogoci';

  @override
  String action_download_audio_size(Object size) {
    return 'Download me Rogoci ($size)';
  }

  @override
  String get action_download_bible => 'Télécharger une Bible';

  @override
  String get action_download_media => 'Download na Vidio & Katokatoni';

  @override
  String action_download_publication(Object title) {
    return 'Download $title';
  }

  @override
  String get action_download_supplemental_videos =>
      'Download Eso Tale na Vidio';

  @override
  String get action_download_uppercase => 'DOWNLOAD';

  @override
  String action_download_video(Object option, Object size) {
    return 'Download $option ($size)';
  }

  @override
  String get action_download_videos => 'Download na Vidio';

  @override
  String get action_duplicate => 'Vakaruataka';

  @override
  String get action_edit => 'Veisautaka';

  @override
  String get action_edit_uppercase => 'VEISAUTAKA';

  @override
  String get action_enter => 'Donu';

  @override
  String get action_enter_uppercase => 'DONU';

  @override
  String get action_expand => 'Raica eso tale na ka';

  @override
  String get action_export => 'Vakauta';

  @override
  String get action_favorites_add => 'Biuta ena ka o Taleitaka';

  @override
  String get action_favorites_remove => 'Biuta Tani';

  @override
  String get action_full_screen => 'Vakalevutaka';

  @override
  String get action_full_screen_exit => 'Vakalailaitaka';

  @override
  String get action_keep_system_bars => 'Conserver les barres système';

  @override
  String get action_go_to_playlist => 'Gole ina Playlist';

  @override
  String get action_go_to_publication => 'Gole ina iVola';

  @override
  String get action_got_it => 'Donu';

  @override
  String get action_got_it_uppercase => 'DONU';

  @override
  String get action_hide => 'Vunia';

  @override
  String get action_highlight => 'Makataka';

  @override
  String get action_history => 'Ka Kece o Raica';

  @override
  String get action_import_anyway => 'Vakauta Ga';

  @override
  String get action_import_file => 'Vakauta Mai';

  @override
  String get action_import_publication => 'Importer une publication';

  @override
  String get action_import_playlist => 'Vakauta na Playlist';

  @override
  String get action_just_once => 'Vakadua';

  @override
  String get action_just_once_uppercase => 'VAKADUA';

  @override
  String get action_keep_editing => 'Veisautaka Tale';

  @override
  String get action_languages => 'Duidui Vosa';

  @override
  String get action_later => 'Dua Tale na Gauna';

  @override
  String get action_learn_more => 'Eso Tale na Ka';

  @override
  String get action_make_available_offline =>
      'Rawa ni Saravi ke Sega na Internet';

  @override
  String get action_media_minimize => 'Biuta sobu';

  @override
  String get action_media_restore => 'Biuta cake';

  @override
  String get action_more_songs => 'Eso Tale na Sere';

  @override
  String get action_navigation_menu_close => 'Sogota';

  @override
  String get action_navigation_menu_open => 'Dolava';

  @override
  String get action_new_note_in_this_tag => 'iVakamacala Vou ena iWasewase Qo';

  @override
  String get action_new_tag => 'iWasewase Vou';

  @override
  String get action_next => 'Tarava';

  @override
  String get action_no => 'Sega';

  @override
  String get action_note_minimize => 'Biuta sobu';

  @override
  String get action_note_restore => 'Biuta cake';

  @override
  String get action_ok => 'DONU';

  @override
  String get action_open => 'Dolava';

  @override
  String get action_open_in => 'Dolava ena...';

  @override
  String get action_open_in_jworg => 'Dolava ena JW.ORG';

  @override
  String get action_open_in_online_library => 'Dolava ena Laibri ena Internet';

  @override
  String get action_open_in_share => 'Vakauta na Link';

  @override
  String get action_open_in_share_file => 'Vakauta na File';

  @override
  String get action_open_uppercase => 'DOLAVA';

  @override
  String get action_outline_of_contents => 'Lewe ni iVola';

  @override
  String get action_outline_of_contents_uppercase => 'LEWE NI IVOLA';

  @override
  String get action_pause => 'Cegu';

  @override
  String get action_personal_data_backup => 'Me Maroroi';

  @override
  String get action_personal_data_backup_internal =>
      'Maroroi ni Bera ni Vakavoutaki';

  @override
  String get action_personal_data_backup_internal_uppercase =>
      'MAROROI NI BERA NI VAKAVOUTAKI';

  @override
  String get action_personal_data_backup_uppercase => 'ME MAROROI';

  @override
  String get action_personal_data_backup_what_i_have_now =>
      'Maroroi ni Vakavoutaki Oti';

  @override
  String get action_personal_data_backup_what_i_have_now_uppercase =>
      'MAROROI NI VAKAVOUTAKI OTI';

  @override
  String get action_personal_data_delete_backup => 'Bokoca';

  @override
  String get action_personal_data_delete_backup_uppercase => 'BOKOCA';

  @override
  String get action_personal_data_do_not_backup => 'Kua ni Maroroya';

  @override
  String get action_personal_data_do_not_backup_uppercase => 'KUA NI MAROROYA';

  @override
  String get action_personal_data_keep_current => 'Maroroya na ka sa Tiko Rawa';

  @override
  String get action_personal_data_keep_current_uppercase =>
      'MAROROYA NA KA SA TIKO RAWA';

  @override
  String get action_personal_data_restore_internal_backup =>
      'Vakalesuya Mai na ka e Maroroi';

  @override
  String get action_personal_data_restore_internal_backup_uppercase =>
      'VAKALESUYA MAI NA KA E MAROROI';

  @override
  String get action_play => 'Sarava';

  @override
  String get action_play_all => 'Rogoca Kece';

  @override
  String get action_play_audio => 'Rogoca';

  @override
  String get action_play_downloaded => 'Rogoca na Download';

  @override
  String get action_play_this_track_only => 'Rogoca ga Vakadua';

  @override
  String get action_playlist_end_continue => 'Tomana';

  @override
  String get action_playlist_end_freeze => 'Cegu';

  @override
  String get action_playlist_end_stop => 'Tinia';

  @override
  String get action_previous => 'Lesu';

  @override
  String get action_reading_mode => 'Mode lecture';

  @override
  String get action_hide_highlights => 'Hide highlights';

  @override
  String get action_refresh => 'Vakavoutaka';

  @override
  String get action_refresh_uppercase => 'VAKAVOUTAKA';

  @override
  String get action_remove => 'Biu Laivi';

  @override
  String action_remove_audio_size(Object size) {
    return 'Bokoca na ka e Rogoci ($size)';
  }

  @override
  String get action_remove_from_device => 'Bokoca Mai na Device';

  @override
  String get action_remove_supplemental_videos => 'Biu Laivi Eso Tale na Vidio';

  @override
  String get action_remove_tag => 'Bokoca na iWasewase';

  @override
  String get action_remove_uppercase => 'BIU LAIVI';

  @override
  String action_remove_video_size(Object size) {
    return 'Biu Laivi na Vidio ($size)';
  }

  @override
  String get action_remove_videos => 'Biu Laivi na Vidio';

  @override
  String get action_rename => 'Veisautaka tale';

  @override
  String get action_rename_uppercase => 'VEISAUTAKA TALE';

  @override
  String get action_reopen_second_window => 'Dolava Tale';

  @override
  String get action_replace => 'Sosomitaka';

  @override
  String get action_reset => 'Tovolea Tale';

  @override
  String get action_reset_uppercase => 'TOVOLEA TALE';

  @override
  String get action_reset_today_uppercase => 'AUJOURD\'HUI';

  @override
  String get action_restore => 'Vakalesui';

  @override
  String get action_restore_a_backup => 'Vakalesuya mai na ka e Maroroi';

  @override
  String get action_restore_uppercase => 'VAKALESUI';

  @override
  String get action_retry => 'Tovolea tale';

  @override
  String get action_retry_uppercase => 'TOVOLEA TALE';

  @override
  String get action_save_image => 'Enregistrer l\'image';

  @override
  String get action_search => 'Vaqara';

  @override
  String get action_search_uppercase => 'VAQARA';

  @override
  String get action_see_all => 'Raica Kece';

  @override
  String get action_select => 'Digia';

  @override
  String get action_select_all => 'Digia Kece';

  @override
  String get action_settings => 'Setting';

  @override
  String get action_settings_uppercase => 'SETTING';

  @override
  String get action_share => 'Vakauta';

  @override
  String get action_share_uppercase => 'VAKAUTA';

  @override
  String get action_share_image => 'Partager l\'image';

  @override
  String get action_shuffle => 'Veicurumaki';

  @override
  String get action_show_lyrics => 'Voir les paroles';

  @override
  String get action_show_subtitles => 'Voir les sous-titres';

  @override
  String get action_sort_by => 'Wasea';

  @override
  String get action_stop_download => 'Kua ni Download';

  @override
  String get action_stop_trying => 'Sa rauta';

  @override
  String get action_stop_trying_uppercase => 'SA RAUTA';

  @override
  String get action_stream => 'Stream';

  @override
  String get action_text_settings => 'iRairai ni Matanivola';

  @override
  String get action_translations => 'Vakadewa ni iVolatabu';

  @override
  String get action_trim => 'Musuka';

  @override
  String get action_try_again => 'Tovolea Tale';

  @override
  String get action_try_again_uppercase => 'TOVOLEA TALE';

  @override
  String get action_ungroup => 'Kua ni Biu Vata';

  @override
  String get action_update => 'Vakavoutaka';

  @override
  String get action_update_all => 'Vakavoutaka Kece';

  @override
  String action_update_audio_size(Object size) {
    return 'Vakavoutaka na ka e Rogoci ($size)';
  }

  @override
  String action_update_video_size(Object size) {
    return 'Vakavoutaka na Vidio ($size)';
  }

  @override
  String get action_view_mode_image => 'Raica na iYaloyalo';

  @override
  String get action_view_mode_text => 'Qaqanisere Ga';

  @override
  String get action_view_picture => 'Raica na iTaba';

  @override
  String get action_view_source => 'iMatai';

  @override
  String get action_view_text => 'Raica na ka e Volai';

  @override
  String get action_volume_adjust => 'Vakalailai se vakalevu na rorogo';

  @override
  String get action_volume_mute => 'Kua ni rogo';

  @override
  String get action_volume_unmute => 'Me rogo';

  @override
  String get action_yes => 'Io';

  @override
  String get label_additional_reading => 'iKuri ni ka me Wiliki';

  @override
  String label_all_notes(Object count) {
    return '$count Taucoko na iVakamacala';
  }

  @override
  String label_all_tags(Object count) {
    return '$count Taucoko na iWasewase';
  }

  @override
  String get label_all_types => 'Ka Kece';

  @override
  String get label_audio_available => 'Tiko na katokatoni';

  @override
  String get label_breaking_news => 'iRogo Butakatakata';

  @override
  String label_breaking_news_count(Object count, Object total) {
    return '$count ina $total';
  }

  @override
  String get label_color_blue => 'Karakarawa';

  @override
  String get label_color_green => 'Drokadroka';

  @override
  String get label_color_orange => 'Seninawanawa';

  @override
  String get label_color_pink => 'Piqi';

  @override
  String get label_color_purple => 'Lokaloka';

  @override
  String get label_color_yellow => 'Dromodromo';

  @override
  String label_convention_day(Object number) {
    return 'Siga $number';
  }

  @override
  String get label_convention_releases => 'Ka e Sevutaki';

  @override
  String label_date_range_one_month(Object day1, Object day2, Object month) {
    return '$month $day1-$day2';
  }

  @override
  String label_date_range_two_months(
    Object day1,
    Object day2,
    Object month1,
    Object month2,
  ) {
    return '$month1 $day1-$month2 $day2';
  }

  @override
  String label_document_pub_title(Object doc, Object pub) {
    return '$doc - $pub';
  }

  @override
  String get label_download_all_cloud_uppercase => 'SE BERA NI DOWNLOAD';

  @override
  String get label_download_all_device_uppercase => 'SA TIKO';

  @override
  String label_download_all_files(Object count) {
    return '$count na file';
  }

  @override
  String get label_download_all_one_file => '1 file';

  @override
  String get label_download_all_up_to_date => 'Sa vakavoutaki kece';

  @override
  String get label_download_video => 'Download na Vidio';

  @override
  String get label_downloaded => 'Sa Download';

  @override
  String get label_downloaded_uppercase => 'SA DOWNLOAD';

  @override
  String label_duration(Object time) {
    return 'Balavu ni Vidio $time';
  }

  @override
  String get label_entire_video => 'Vidio Taucoko';

  @override
  String get label_home_frequently_used => 'Vakayagataki Wasoma';

  @override
  String get label_icon_bookmark => 'iVakatakilakila ni bookmark';

  @override
  String get label_icon_bookmark_actions => 'Ka me caka';

  @override
  String get label_icon_bookmark_delete => 'Bokoca na bookmark';

  @override
  String get label_icon_download_publication => 'Download na ivola';

  @override
  String get label_icon_extracted_content => 'Raica Kece';

  @override
  String get label_icon_footnotes => 'iVakamacala e ra';

  @override
  String get label_icon_marginal_references => 'iDusi ni iVolatabu';

  @override
  String get label_icon_parallel_translations => 'Eso Tale na Vakadewa';

  @override
  String get label_icon_scroll_down => 'Toso sobu';

  @override
  String get label_icon_search_suggestion => 'Vaqara';

  @override
  String get label_icon_supplementary_hide => 'Vunia';

  @override
  String get label_icon_supplementary_show => 'Me laurai';

  @override
  String get label_import => 'Vakauta';

  @override
  String get label_import_jwpub => 'Importer JWPUB';

  @override
  String get label_import_playlists => 'Vakauta na Playlist';

  @override
  String get label_import_uppercase => 'VAKAUTA';

  @override
  String label_languages_2(Object language1, Object language2) {
    return '$language1 & $language2';
  }

  @override
  String label_languages_3_or_more(Object count, Object language) {
    return '$language & $count tale';
  }

  @override
  String get label_languages_more => 'Eso Tale na Vosa';

  @override
  String get label_languages_more_uppercase => 'ESO TALE NA VOSA';

  @override
  String get label_languages_recommended => 'Vakayagataki vakalevu';

  @override
  String get label_languages_recommended_uppercase => 'VAKAYAGATAKI VAKALEVU';

  @override
  String label_last_updated(Object datetime) {
    return 'iOtioti ni gauna e vakavoutaki kina $datetime';
  }

  @override
  String get label_marginal_general => 'Eso Tale';

  @override
  String get label_marginal_parallel_account => 'Tikinivolatabu Veisemati';

  @override
  String get label_marginal_quotation => 'Tikinivolatabu Lavetaki';

  @override
  String get label_markers => 'iWasewase ni Vidio';

  @override
  String get label_media_gallery => 'Vidio kei na iTaba';

  @override
  String get label_memorial => 'Mémorial';

  @override
  String get label_more => 'Eso Tale';

  @override
  String get label_not_included => 'Sega ni Okati';

  @override
  String get label_not_included_uppercase => 'SEGA NI OKATI';

  @override
  String get label_note => 'iVakamacala';

  @override
  String get label_note_title => 'Ulutaga';

  @override
  String get label_notes => 'iVakamacala';

  @override
  String get label_notes_uppercase => 'IVAKAMACALA';

  @override
  String get label_off => 'Kua ni Laurai';

  @override
  String get label_on => 'On';

  @override
  String get label_other_articles => 'Eso tale na kena ulutaga';

  @override
  String get label_other_meeting_publications => 'Eso Tale na iVola ni Soqoni';

  @override
  String get label_overview => 'iVakamacala';

  @override
  String get label_paused => 'Cegu';

  @override
  String get label_pending_updates => 'Me Vakavoutaki';

  @override
  String get label_pending_updates_uppercase => 'ME VAKAVOUTAKI';

  @override
  String get label_picture => 'iYaloyalo';

  @override
  String get label_pictures => 'iYaloyalo';

  @override
  String get label_pictures_videos_uppercase => 'IYALOYALO KEI NA VIDIO';

  @override
  String get label_playback_position => 'Tosoya i muri';

  @override
  String get label_playback_speed => 'Kena totolo';

  @override
  String label_playback_speed_colon(Object speed) {
    return 'Kena totolo: $speed';
  }

  @override
  String label_playback_speed_normal(Object speed) {
    return '$speed · Sega ni veisau';
  }

  @override
  String get label_playing => 'Saravi';

  @override
  String get label_playing_pip => 'Saravi ena picture-in-picture';

  @override
  String label_playlist_duration(Object number) {
    return '$number miniti';
  }

  @override
  String label_playlist_items(Object count) {
    return '$count kena levu';
  }

  @override
  String label_playlist_midweek_meeting(Object date) {
    return 'Bula vaKarisito kei na Cakacaka Vakaitalatala · $date';
  }

  @override
  String get label_playlist_name => 'Yaca';

  @override
  String label_playlist_watchtower_study(Object date) {
    return 'Vuli Vale ni Vakatawa · $date';
  }

  @override
  String get label_playlist_when_done => 'Ni sa oti...';

  @override
  String get label_reference_works => 'iDusidusi';

  @override
  String get label_related_scriptures => 'Tikinivolatabu e Veisemati:';

  @override
  String get label_repeat => 'Taleva';

  @override
  String get label_repeat_all => 'Rogoca Tale';

  @override
  String get label_repeat_all_short => 'Kece';

  @override
  String get label_repeat_off => 'Kua ni Rogoca Tale';

  @override
  String get label_repeat_one => 'Rogoca Tale';

  @override
  String get label_repeat_one_short => 'Dua ga';

  @override
  String get label_research_guide => 'iDusidusi ni Vakadidike';

  @override
  String get label_search_jworg => 'Vaqara ena JW.ORG';

  @override
  String get label_search_playlists => 'Vaqara na playlist';

  @override
  String get label_seek_back_5 => 'Tosoya imuri ena 5 na sekodi';

  @override
  String get label_seek_forward_15 => 'Vakatotolotaka ena 15 na sekodi';

  @override
  String get label_select_a_week => 'Digia na Macawa';

  @override
  String get label_select_markers => 'Digia na iWasewase ni Vidio';

  @override
  String get label_settings => 'Setting';

  @override
  String get label_settings_airplay => 'AirPlay';

  @override
  String get label_settings_airplay_disconnect => 'Boko na AirPlay';

  @override
  String get label_settings_cast => 'Cast';

  @override
  String get label_settings_cast_disconnect => 'Boko na Cast';

  @override
  String label_share_start_at(Object marker) {
    return 'Tekivu ena $marker';
  }

  @override
  String get label_shuffle_off => 'Kua ni Veicurumaki';

  @override
  String get label_shuffle_on => 'Veicurumaki';

  @override
  String get label_sort_frequently_used => 'Vakayagataki Wasoma';

  @override
  String get label_sort_largest_size => 'Kena Levu';

  @override
  String get label_sort_publication_symbol => 'iVakatakilakila ni iVola';

  @override
  String get label_sort_rarely_used => 'Vakayagataki Vakavudua';

  @override
  String get label_sort_title => 'Ulutaga';

  @override
  String get label_sort_year => 'Yabaki';

  @override
  String label_streaming_media(Object title) {
    return 'Streaming · $title';
  }

  @override
  String get label_study_bible_content_available => 'Ka e tiko ena Study Bible';

  @override
  String get label_study_content => 'Eso Tale na ka ni Vuli';

  @override
  String get label_supplemental_videos => 'Eso Tale na Vidio';

  @override
  String get label_support_code => 'Vakalewena na code';

  @override
  String get label_support_code_uppercase => 'VAKALEWENA NA CODE';

  @override
  String get label_tags => 'iWasewase';

  @override
  String get label_tags_uppercase => 'iWASEWASE';

  @override
  String get label_text_size_slider => 'Veisautaka na levu ni matanivola';

  @override
  String get label_thumbnail_publication => 'iRairai ni ivola';

  @override
  String get label_topics_publications_media =>
      'Ulutaga, ivola vakaivolatabu, katokatoni kei na vidio';

  @override
  String label_trim_current(Object timecode) {
    return 'Qo $timecode';
  }

  @override
  String label_trim_end(Object timecode) {
    return 'Oti $timecode';
  }

  @override
  String label_trim_start(Object timecode) {
    return 'Tekivu $timecode';
  }

  @override
  String label_units_storage_bytes(Object number) {
    return '$number bytes';
  }

  @override
  String label_units_storage_gb(Object number) {
    return '$number GB';
  }

  @override
  String label_units_storage_kb(Object number) {
    return '$number KB';
  }

  @override
  String label_units_storage_mb(Object number) {
    return '$number MB';
  }

  @override
  String label_units_storage_tb(Object number) {
    return '$number TB';
  }

  @override
  String get label_untagged => 'Sega ni Vakaiwasewase';

  @override
  String get label_unused_bookmark => 'Bookmark e Lala';

  @override
  String get label_update_available => 'Me Vakavoutaki';

  @override
  String get label_videos => 'Vidio';

  @override
  String get label_view_original => 'Sarava na Kena iMatai';

  @override
  String get label_volume_level => 'Kena rogolevu';

  @override
  String label_volume_percent(Object value) {
    return '$value pasede';
  }

  @override
  String get label_weeks => 'Macawa';

  @override
  String get label_whats_new_1_day_ago => '1 na siga sa oti';

  @override
  String get label_whats_new_1_hour_ago => '1 na aua sa oti';

  @override
  String get label_whats_new_1_minute_ago => '1 na miniti sa oti';

  @override
  String get label_whats_new_1_month_ago => 'Il y a 1 mois';

  @override
  String get label_whats_new_1_year_ago => 'Il y a 1 an';

  @override
  String get label_whats_new_earlier => 'E LIU SARA';

  @override
  String get label_whats_new_last_month => 'VULA SA OTI';

  @override
  String label_whats_new_multiple_days_ago(Object count) {
    return '$count na siga sa oti';
  }

  @override
  String label_whats_new_multiple_hours_ago(Object count) {
    return '$count na aua sa oti';
  }

  @override
  String label_whats_new_multiple_minutes_ago(Object count) {
    return '$count na miniti sa oti';
  }

  @override
  String label_whats_new_multiple_months_ago(Object count) {
    return 'Il y a $count mois';
  }

  @override
  String label_whats_new_multiple_year_ago(Object count) {
    return 'Il y a $count ans';
  }

  @override
  String get label_whats_new_multiple_seconds_ago => 'Il y a quelques secondes';

  @override
  String get label_whats_new_this_month => 'VULA QO';

  @override
  String get label_whats_new_this_week => 'MACAWA QO';

  @override
  String get label_whats_new_today => 'Nikua';

  @override
  String label_yeartext_currently(Object language) {
    return 'Vakayagataki tiko: $language';
  }

  @override
  String get label_yeartext_language => 'Vosa o vinakata';

  @override
  String get label_yeartext_meetings_tab => 'Me vaka ga ena ka ni Soqoni';

  @override
  String get label_yeartext_off =>
      'Ena sega ni laurai na tikinivolatabu ni yabaki';

  @override
  String labels_media_player_elapsed_time(
    Object time_elapsed,
    Object total_duration,
  ) {
    return '$time_elapsed ina $total_duration';
  }

  @override
  String get labels_pip_exit => 'Bokoca na Picture-in-Picture';

  @override
  String get labels_pip_play => 'Picture-in-Picture';

  @override
  String get labels_this_week => 'Macawa Qo';

  @override
  String get message_access_file_permission_rationale_description =>
      'Rawa kina ni o vakauta na ivola, katokatoni & vidio kei na ka o maroroya tu ena app. Tabaka na Dolava mo rawa ni raica.';

  @override
  String get message_access_file_permission_rationale_title =>
      'Via Dolava na Everary Nomu File';

  @override
  String get message_accessibility_narrator_enabled =>
      'Sega ni rawa ni rokataki ni dola tiko na Narrator.';

  @override
  String get message_accessibility_talkback_enabled =>
      'Sega ni rawa ni rokataki ni dola tiko na TalkBack.';

  @override
  String get message_accessibility_voiceover_enabled =>
      'Sega ni rawa ni rokataki ni dola tiko na VoiceOver.';

  @override
  String get message_added_to_playlist => 'Biuta ina playlist';

  @override
  String message_added_to_playlist_name(Object playlistItem) {
    return 'Ajouté à la liste de lecture « \'$playlistItem »';
  }

  @override
  String get message_auto_update_pubs =>
      'O vinakata me vakavoutaki koya ga na ivola?';

  @override
  String get message_backup_create_explanation =>
      'Biuta nomu ivakamacala, iwasewase, ka o makataka, ka o taleitaka, kei na bookmark ena vanua me maroroi kina';

  @override
  String get message_clear_cache => 'Suppression du cache en cours...';

  @override
  String get message_catalog_downloading => 'Laurai mada eso na ka vou...';

  @override
  String get message_catalog_fail => 'Sega ni rawa';

  @override
  String get message_catalog_new => 'E tiko na ka vou';

  @override
  String get message_catalog_success => 'Sa laurai oti';

  @override
  String get message_catalog_up_to_date => 'Sega ni dua na ka vou';

  @override
  String get message_checking => 'Checking...';

  @override
  String get message_choose_playlist => 'Digia na Playlist';

  @override
  String get message_coaching_change_speed => 'Veisautaka na Kena Totolo';

  @override
  String get message_coaching_change_speed_description =>
      'Tosoya cake se tosoya sobu';

  @override
  String get message_coaching_more_button => 'Eso tale';

  @override
  String get message_coaching_more_button_description =>
      'Tabaka mo raica eso tale me vaka, \"Bokoca\"';

  @override
  String get message_coaching_next_prev_marker => 'Liu/Muri';

  @override
  String get message_coaching_next_prev_marker_description =>
      'Tosoya ina imawi se imatau';

  @override
  String get message_coaching_play_pause => 'Cegu/Sarava';

  @override
  String get message_coaching_play_pause_description =>
      'Tabaka ena rua na iqaqalo';

  @override
  String get message_coaching_playlists =>
      'Cakava na playlist ni vidio, katokatoni, kei na iyaloyalo. Vakayagataka se editataka ena vanua o biuta kina Ka o Vulica.';

  @override
  String get message_coaching_publications_download =>
      'Me laurai na vidio, ena vinakati me download rawa na ivola yadua.';

  @override
  String get message_confirm_delete => 'O via bokoca?';

  @override
  String get message_confirm_stop_download => 'Sa rauta na download?';

  @override
  String get message_content_not_available => 'Sega tiko qo.';

  @override
  String get message_content_not_available_in_selected_language =>
      'Eso na ka e sega ni vakarautaki ena vosa o digia.';

  @override
  String get message_delete_failure_title => 'Sega ni Rawa ni Boko';

  @override
  String get message_delete_publication_media =>
      'E tiko ena ivola qo e dua na iyaloyalo. Cava o via bokoca?';

  @override
  String message_delete_publication_media_multiple(Object count) {
    return 'E tiko ena ivola qo e $count na iyaloyalo. Cava o via bokoca?';
  }

  @override
  String get message_delete_publication_videos =>
      'Ena boko tale ga na vidio ni ivola qo.';

  @override
  String get message_discard_changes => 'Sega ni maroroi na veisau o cakava.';

  @override
  String get message_discard_changes_title => 'Boko na Veisau?';

  @override
  String get message_do_not_close_app => 'Kerekere, kua ni bokoca.';

  @override
  String get message_download_complete => 'Download Oti';

  @override
  String get message_download_from_jworg =>
      'Raica qo ena jw.org me download kina.';

  @override
  String get message_download_from_jworg_title => 'Download mai na JW.ORG';

  @override
  String get message_download_publications_for_meeting =>
      'Me download na ka ni soqoni qo.';

  @override
  String get message_download_research_guide =>
      'Me download na iDusidusi ni Vakadidike vou me rawa ni laurai mai na eso tale na idusidusi.';

  @override
  String get message_download_will_close_item => 'Ena boko qo ke o download.';

  @override
  String get message_empty_audio => 'Sega na katokatoni.';

  @override
  String get message_empty_pictures_videos =>
      'Sega ni tiko e dua na iyaloyalo se na vidio.';

  @override
  String get message_file_cannot_open =>
      'Qo e sega ni rawa ni dola ena Everary.';

  @override
  String message_file_corrupted(Object filename) {
    return '\"$filename\" e cala tiko, e sega kina ni laurai ena Everary. Kerekere download tale.';
  }

  @override
  String get message_file_corrupted_title => 'E Leqa na File';

  @override
  String message_file_fail_multiple(Object number) {
    return '$number na file e sega ni rawa ni laurai';
  }

  @override
  String get message_file_failed => '1 na file e sega ni rawa ni laurai';

  @override
  String get message_file_found =>
      'Dua tale na file e tiko eke e rawa ni laurai ena Everary. O na vinakata?';

  @override
  String message_file_found_multiple(Object number) {
    return 'E $number tale na file e tiko eke e rawa ni laurai ena Everary. O na vinakata?';
  }

  @override
  String get message_file_found_title => 'Kune Eso Tale na File';

  @override
  String get message_file_import_complete => 'Sa Rawa ni Laurai';

  @override
  String get message_file_import_fail => 'Sega ni rawa ni vakau na file qo.';

  @override
  String get message_file_importing => 'Vo tale e dua na file';

  @override
  String message_file_importing_multiple(Object number) {
    return 'Vo tale e $number na file';
  }

  @override
  String get message_file_importing_title => 'Vakau na File';

  @override
  String message_file_importing_name(Object fileName) {
    return 'Importation du fichier $fileName en cours…';
  }

  @override
  String message_file_missing_pub(Object symbol) {
    return 'E sega ni laurai na kena ivola. Me install na ivola \"$symbol\" qai tovolea tale. Se, ke tiko e dua na ivola e vakayagataka tale ga na vidio se katokatoni qo, vakayagataka na bulukau ni Import mo digitaka kina.';
  }

  @override
  String get message_file_missing_pub_title => 'E Sega ni Tiko na iVola';

  @override
  String get message_file_not_recognized =>
      'E veicalati na file kei na ka e tiko ena Everary. Kerekere, digia e dua tale na file.';

  @override
  String get message_file_not_recognized_title => 'Sega ni Vakadonui';

  @override
  String get message_file_not_supported_title => 'Sega ni Vakadonui na File Qo';

  @override
  String get message_file_success =>
      'Sa laurai e dua na file, sa biu ena Everary';

  @override
  String message_file_success_multiple(Object number) {
    return 'E $number na file sa laurai, sa biu ena Everary';
  }

  @override
  String get message_file_unknown_type => 'Sega ni rawa ni dola na file qo.';

  @override
  String get message_file_wrong => 'E cala na yaca ni file.';

  @override
  String get message_file_wrong_title => 'File Cala';

  @override
  String get message_full_screen_left_swipe => 'Mo raica, tosoya ina imatau.';

  @override
  String get message_full_screen_title => 'Sa vakalevutaki';

  @override
  String get message_full_screen_top_swipe => 'Me vakalailaitaki, tosoya sobu.';

  @override
  String get message_help_us_improve =>
      'E boko vakasauri na Everary. O via vakauta mai na diagnostic data? Qori ena vukei keitou me keitou vakavinakataka kina na app qo.';

  @override
  String get message_help_us_improve_title => 'Vukei Keitou me Vakavinakataki';

  @override
  String get message_import_jwlsl_playlist =>
      'Na ka e maroroi qo e tiko kina na playlist mai na Everary Sign Language. Me vakau na playlist?';

  @override
  String get message_install_failure =>
      'E sega ni rawa ni vakaoti na ka me biu.';

  @override
  String get message_install_failure_description =>
      'Sega ni rawa ni install na ivola qo ena Everary. Yalovinaka, download tale mada qai install.';

  @override
  String get message_install_failure_title => 'Sega ni Rawa Tiko ni Biu';

  @override
  String get message_install_latest =>
      'Vakavoutaka na Everary ena kena ka vou duadua me rawa ni install.';

  @override
  String get message_install_media_extensions =>
      'Vinakati ena file qo me install na HEIF Image kei na HEVC Video Extensions mai na Microsoft Store.';

  @override
  String get message_install_study_edition =>
      'Ena tosoya nomu bookmark, ka o rokataka, kei na nomu ivakamacala mai na New World Translation ina Study Edition.';

  @override
  String get message_install_study_edition_title => 'Install na Study Edition';

  @override
  String get message_install_success_study_edition =>
      'Sa tosoi na ka o rokataka kei na nomu ivakamacala mai na New World Translation ina Study Edition.';

  @override
  String get message_install_success_title => 'Install Oti';

  @override
  String get message_installing => 'Install Tiko...';

  @override
  String get message_item_unavailable =>
      'E se bera ni tiko na file qo. Kerea qai tovolea tale vakamalua, se mo vakauta ke sa tiko ena nomu iyaya vakalivaliva.';

  @override
  String get message_item_unavailable_title => 'Sega ni Tiko';

  @override
  String message_large_file_warning(Object size) {
    return 'Na file qo e $size MB, ena vinakati kina e levu na vanua ina nomu iyaya vakalivaliva. O na via vakauta mai na file?';
  }

  @override
  String get message_large_file_warning_title => 'File Levu';

  @override
  String get message_media_starting_may_2016 =>
      'Ena laurai mai na vidio & katokatoni kece ni soqoni me tekivu ena Me 2016.';

  @override
  String message_media_up_next(Object title) {
    return 'Tarava: $title';
  }

  @override
  String get message_migration_failure_study_edition =>
      'E sega ni tosoi rawa na ivakamacala, kei na ka e rokataki mai na New World Translation ina Study Edition. Bokoca na Study Edition qai download tale me rawa ni laurai.';

  @override
  String get message_migration_failure_title => 'Sega ni Rawa';

  @override
  String get message_migration_study_edition =>
      'Kerekere, wawa vakalailai me rawa ni tosoi ina Study Edition na ivakamacala kei na ka e rokataki. Ena via dede toka.';

  @override
  String get message_missing_download_location =>
      'Gole ina Setting, qai digia na vanua me download kina.';

  @override
  String get message_missing_download_location_title => 'Sega ni Download Rawa';

  @override
  String get message_missing_download_location_windows_n =>
      'Sega ni dua na vanua me download kina.';

  @override
  String get message_name_taken => 'Sa tiko rawa qo.';

  @override
  String get message_no_audio_programs =>
      'Sega ni laurai na katokatoni ena vosa qo.';

  @override
  String get message_no_content => 'Sega ni dua na ka e biu';

  @override
  String get message_no_lyrics => 'Aucune parole disponible';

  @override
  String get message_no_footnotes => 'Sega na ivakamacala e ra';

  @override
  String get message_no_internet_audio =>
      'Kerekere, me tiko na internet mo rawa ni raica na katokatoni qo.';

  @override
  String get message_no_internet_audio_programs =>
      'Me tiko na internet mo rawa ni raica na katokatoni.';

  @override
  String get message_no_internet_connection => 'Kerekere me tiko na internet.';

  @override
  String get message_no_internet_connection_title => 'Sega na Internet';

  @override
  String get message_no_internet_language =>
      'Me tiko na internet mo rawa ni raica na vosa kece.';

  @override
  String get message_no_internet_media =>
      'Me tiko na internet mo rawa ni raica na vidio kei na katokatoni.';

  @override
  String get message_no_internet_meeting =>
      'Waqaca nomu internet mo raica na porokaramu ni soqoni';

  @override
  String get message_no_internet_publications =>
      'Waqaca nomu internet mo raica na ka e vakarautaki.';

  @override
  String get message_no_internet_videos_media =>
      'Me tiko na internet mo rawa ni raica na vidio.';

  @override
  String get message_no_items_audios =>
      'Il n\'y a pas d\'audios disponibles dans cette langue.';

  @override
  String get message_no_items_publications =>
      'Il n\'y a pas de publications disponibles dans cette langue.';

  @override
  String get message_no_items_videos =>
      'Il n\'y a pas de vidéos disponibles dans cette langue.';

  @override
  String get message_no_marginal_references =>
      'Sega na idusi ni tikinivolatabu.';

  @override
  String get message_no_media =>
      'Kerekere me download eso na katokatoni se vidio.';

  @override
  String get message_no_media_items =>
      'E sega ni tiko na vidio kei na katokatoni vou ena vosa qo.';

  @override
  String get message_no_media_title => 'Sega na Katokatoni & Vidio';

  @override
  String get message_no_midweek_meeting_content =>
      'Aucun contenu pour la réunion de semaine pour cette date.';

  @override
  String get message_no_weekend_meeting_content =>
      'Aucun contenu pour pour la réunions du weekend pour cette date.';

  @override
  String get message_no_ministry_publications =>
      'E sega ni laurai ena vosa qo na ivola ni cakacaka vakavunau.';

  @override
  String get message_no_notes => 'Laurai eke na nomu ivakamacala.';

  @override
  String get message_no_other_bibles =>
      'E sega ni tiko ena so tale na iVolatabu na ivakamacala ni wase qo.';

  @override
  String get message_no_playlist_items =>
      'Sega ni dua na ka e tu ena playlist.';

  @override
  String get message_no_playlists => 'Sega na playlist.';

  @override
  String get message_no_study_content => 'Sega na ivakamacala';

  @override
  String message_no_tags(Object name) {
    return 'Laurai ike na iwasewase \"$name\".';
  }

  @override
  String get message_no_topics_found => 'Sega ni laurai na ulutaga.';

  @override
  String get message_no_verses_available => 'Sega ni tu ike na tikinivolatabu.';

  @override
  String get message_no_videos => 'Sega na vidio ena vosa qo.';

  @override
  String get message_no_wifi_connection =>
      'Ena rawa ni saumi na data. Rawa ni porokaramutaki ena Setting na cellular data. Vacava o via toso ga?';

  @override
  String get message_no_wifi_connection_missing_items =>
      'Mo sarava kece, eso ena vinakati me stream. Qori ena musu kina nomu data. Vacava o vinakata ya?';

  @override
  String get message_not_enough_storage =>
      'Lailai na vanua me download kina na ivola. Raica tale mada na Setting.';

  @override
  String get message_not_enough_storage_title => 'Vakalala Eso na Ka';

  @override
  String get message_offline_mode_enabled => 'Mode hors ligne activé';

  @override
  String get message_offline_mode =>
      'Sega tiko na internet ena Everary. O na via dolava ga?';

  @override
  String get message_offline_mode_multiple_items =>
      'Sega tiko na internet ena Everary. Mo sarava kece, eso ena vinakati me stream. O via dolava ga?';

  @override
  String message_offline_terms(Object url) {
    return 'E sega ni rawa ni dola qo ena Everary. Kerekere, na iVakavakayagataki ena $url ena iyaya vakalivaliva e tiko kina na internet, ni bera ni o vakadonuya na iVakavakayagataki.';
  }

  @override
  String get message_permission_files =>
      'Me dola na file mai na so tale na app, ena vinakati me dola eso na folder ena nomu iyaya vakalivaliva.';

  @override
  String get message_permission_photos =>
      'Me maroroya eso na iyaloyalo mai na ivola.';

  @override
  String get message_permission_title => 'Vinakati na Veivadonui';

  @override
  String get message_personal_data_backup_confirmation =>
      'O sa vakadeitaka? E vinaka mo maroroya nomu ivakamacala kei na ka o rokataka mo rawa ni raica tale.';

  @override
  String get message_personal_data_backup_found_description =>
      'Gauna e vakavoutaki kina na Everary, e yali na nomu ivakamacala kei na ka o rokataka. Ia o rawa ni raica tale. O via maroroya na kena qori se na ka vou?';

  @override
  String get message_personal_data_backup_found_title =>
      'Laurai na ka o Maroroya';

  @override
  String get message_personal_data_delete_backup =>
      'Ke sa tiko na ka o vinakata, o rawa ni bokoca na ka o maroroya tu ena nomu ivakamacala kei na ka o rokataka. O na sega ni raici ira tale. O na via bokoca na ka o maroroya tu?';

  @override
  String get message_personal_data_not_enough_storage =>
      'Dua na ka e leqa, e sega ni rawa ni dola na Everary. Kena irairai ni lailai na vanua me download kina eso na ka.';

  @override
  String get message_personal_data_restore_internal_backup_description =>
      'E maroroi tu ga na nomu ivakamacala kei na ka o rokataka ena gauna e vakavoutaki kina na Everary. O na via raici ira tale?';

  @override
  String get message_personal_data_update_fail_description =>
      'E yali nomu ivakamacala kei na ka o rokataka ni vakavoutaki na Everary. Kerekere, cakava e dua na kena backup. O na rawa ni raica kece qori ena gauna e vakavoutaki tale kina na Everary.';

  @override
  String get message_personal_data_update_fail_title => 'E Dua na Leqa...';

  @override
  String get message_playing_pip => 'Saravi ena picture-in-picture';

  @override
  String get message_please_select_a_bible => 'Me Download na iVolatabu';

  @override
  String get message_privacy_settings =>
      'Ena vakayagataki tiko eso na data mo rawa ni raica kina na app qo ena nomu iyaya vakalivaliva. Me rawa ni cakacaka vinaka na app qo, keitou na vakayagataka tiko eso na data. O rawa ni vakadonuya se sega me vakayagataki na diagnostic data kei na usage data. Ni o tabaka “Vakadonuya,” o sa vakadonuya me keitou vakayagataka na data me vakavinakataki qai laurai vinaka kina na app qo. Ena sega ni volitaki na data se vakayagataki ena veivoli. O rawa ni wilika eso tale na itukutuku me baleta na vakayagataki ni data, kei na veisau ni setting ni o tabaka na “Veisautaka” se rai ena Setting ni app qo.';

  @override
  String get message_privacy_settings_title => 'Privacy Setting';

  @override
  String get message_publication_no_videos =>
      'Na ivola qo e sega na kena vidio. Ia e veisemati kei na so tale na ka e vakarautaki ena porokaramu qo.';

  @override
  String get message_publication_unavailable =>
      'E sega ni tiko ena gauna qo. Qai tovolea tale.';

  @override
  String get message_publication_unavailable_title => 'Sega tu na iVola Qo';

  @override
  String message_remove_tag(Object name) {
    return 'Ena boko laivi ga na iwasewase \"$name.\" Ia ena tiko ga na nomu ivakamacala.';
  }

  @override
  String get message_request_timed_out_title => 'Sa Oti na Gauna';

  @override
  String get message_restore_a_backup_explanation =>
      'Ena yali na ka kece era maroroi tu ena nomu ivakamacala';

  @override
  String get message_restore_confirm_explanation =>
      'Ena yali kece na nomu ivakamacala, iwasewase, ka e rokataki, ka o taleitaka kei na bookmark.';

  @override
  String get message_restore_confirm_explanation_playlists =>
      'Ena boko na playlist makawa.';

  @override
  String get message_restore_confirm_explanation_updated =>
      'Ena yali kece nomu ivakamacala, iwasewase, ka e rokataki, ka o taleitaka kei na bookmark ena backup qo:';

  @override
  String get message_restore_failed => 'Sega ni Rawa';

  @override
  String get message_restore_failed_explanation =>
      'E sega ni rawa ni laurai na ka o maroroya.';

  @override
  String get message_restore_in_progress => 'Wawa vakalailai...';

  @override
  String get message_restore_successful => 'Sa Oti';

  @override
  String get message_ruby_coaching_tip =>
      'Raica na icavucavuti ni vosa vakaJaina kei na vakaJapani.';

  @override
  String get message_search_topics_publications => 'Vaqara na ulutaga se ivola';

  @override
  String get message_second_window_closed =>
      'Sa sogo na ikarua ni display window.';

  @override
  String get message_select_a_bible => 'Digia na iVolatabu';

  @override
  String get message_select_video_size_title => 'Makare ni Vidio';

  @override
  String message_selection_count(Object count) {
    return 'Digitaki e $count';
  }

  @override
  String get message_setting_up => 'Se vakarautaki tiko...';

  @override
  String get message_sideload_older_than_current =>
      'A sega ni install na file. De dua sa tu rawa vei iko, se na kena ka vou.';

  @override
  String message_sideload_overwrite(Object title) {
    return 'Sa vakavoutaki na file ni \"$title.\"';
  }

  @override
  String get message_sideload_unsupported_version =>
      'Sega ni rawa ni dola ena Everary na file qo.';

  @override
  String get message_still_watching =>
      'E sega ni vinakati me maumau na stream ni vidio.';

  @override
  String get message_still_watching_title => 'O se sarasara tiko?';

  @override
  String get message_support_code_invalid =>
      'Yalovinaka, raica tale nomu code qai tovolea tale.';

  @override
  String get message_support_code_invalid_title => 'Cala na Code';

  @override
  String get message_support_enter_code =>
      'Ke tiko nomu support code, mo vakalewena ike.';

  @override
  String get message_support_read_help =>
      'Kila na isau ni nomu taro me baleta na Everary ena jw.org.';

  @override
  String get message_support_reset_confirmation =>
      'O via bokoca dina na support mode?';

  @override
  String get message_support_reset_confirmation_title => 'Support Mode';

  @override
  String get message_tap_link => 'Tabaka na link qo.';

  @override
  String get message_tap_verse_number => 'Tabaka na tikinivolatabu.';

  @override
  String get message_terms_accept =>
      'Ni o tabaka \"Vakadonuya,\" o sa vakadonuya na iVakavakayagataki. O rawa ni wilika qori kei na Privacy Policy ena gauna cava ga ena Setting ni app qo.';

  @override
  String get message_terms_of_use =>
      'Raica tale mada na iVakavakayagataki. Wilika kece na ka e vakamacalataki kina ni bera ni o vakadonuya:';

  @override
  String get message_this_cannot_be_undone => 'Sega ni rawa ni veisautaki.';

  @override
  String get message_try_again_later => 'Tovolea tale.';

  @override
  String message_unavailable_playlist_media(Object title) {
    return 'Kerekere, me download na \"$title\" qai tovolea tale.';
  }

  @override
  String get message_uninstall_deletes_media =>
      'Ena boko na katokatoni ke kau laivi na app qo.';

  @override
  String message_unrecognized_language_title(Object languageid) {
    return 'Sega ni Kilai na Vosa Qo ($languageid)';
  }

  @override
  String get message_update_android_webview =>
      'Me rawa ni laurai vinaka, me install na ka vou duadua ni \"Android System WebView\" se \"Google Chrome\" mai na Google Play.';

  @override
  String get message_update_app =>
      'Me vakavoutaki na Everary mo raica kina na ka vovou.';

  @override
  String get message_update_in_progress_title => 'Vakavoutaki Tiko';

  @override
  String message_update_os(Object version) {
    return 'Me rawa ni vakavoutaki na Everary ena vinakati na $version se kena ka vou.';
  }

  @override
  String get message_update_os_description =>
      'Me rawa ni taqomaki qai vakayagataki tiko ga na Everary, ena vinakati ena so na gauna me veisau na minimum requirements. Saga mo vakavoutaka nomu iyaya vakalivaliva ena kena operating system vou duadua. Ke sega, de dua o na rawa ni raica tiko ga na Everary. Ia sa na sega ga ni vakavoutaki.';

  @override
  String get message_update_os_title => 'Vinakati na System Update';

  @override
  String get message_updated_item => 'Sa vakavoutaki qo.';

  @override
  String get message_updated_publication => 'Sa vakavoutaki na ivola qo.';

  @override
  String get message_updated_video => 'Sa vakavoutaki na vidio qo.';

  @override
  String get message_updated_video_trim =>
      'Rawa ni o vakalekalekataka tale na vidio.';

  @override
  String get message_updated_video_trim_title => 'Sa vakavoutaki na vidio';

  @override
  String get message_verse_not_present =>
      'Na tikinivolatabu qo e sega ni tiko ena iVolatabu qo';

  @override
  String get message_verses_not_present =>
      'Na tikinivolatabu qo e sega ni tiko ena iVolatabu qo';

  @override
  String get message_video_import_incomplete =>
      'Sega ni tiko kece qo na vidio era download.';

  @override
  String get message_video_import_incomplete_titel =>
      'Se Sega ni Vakau Kece Mai na Vidio';

  @override
  String get message_video_playback_failed =>
      'Sega ni dola rawa tiko na vidio qo ena nomu iyaya vakalivaliva.';

  @override
  String get message_video_playback_failed_title =>
      'Sega ni Rawa ni Saravi na Vidio';

  @override
  String get message_welcome_to_everary => 'Bienvenue sur Everary';

  @override
  String get message_app_for_jehovah_witnesses =>
      'Une application pour la vie d\'un Témoin de Jéhovah';

  @override
  String message_download_daily_text(Object year) {
    return 'Télécharger le Texte du jour de l\'année $year';
  }

  @override
  String get message_whatsnew_add_favorites =>
      'Tabaka na Eso Tale, mo rawa ni biuta ena ka o taleitaka';

  @override
  String get message_whatsnew_audio_recordings =>
      'Rogoca na katokatoni ni iVolatabu kei na so tale na ivola';

  @override
  String get message_whatsnew_bible_gem =>
      'Ena iVolatabu, tabaka na ivakatakilakila (gem icon) ena dua na tikinivolatabu, mo raica kina na ka ni vuli kece e okati kina, kei na iDusidusi ni Vakadidike.';

  @override
  String get message_whatsnew_bookmarks => 'Biuta na bookmark ena yatuvosa.';

  @override
  String get message_whatsnew_create_tags =>
      'Cakava na iwasewase mo rawa ni biuta kina nomu ivola kei na ivakamacala';

  @override
  String get message_whatsnew_download_media =>
      'Download na katokatoni kei na vidio mai na ivola.';

  @override
  String get message_whatsnew_download_sorting =>
      'Tuvani ira na ivola sa download';

  @override
  String get message_whatsnew_highlight =>
      'Tabaka qai tosoya na roka o vakayagataka.';

  @override
  String get message_whatsnew_highlight_textselection =>
      'Rokataka na yatuvosa ena gauna ni nomu vuli.';

  @override
  String get message_whatsnew_home =>
      'Ena laurai ena, Tekivu, na ka kece o dau vakayagataka wasoma';

  @override
  String get message_whatsnew_many_sign_languages =>
      'Sa rawa ni download qo e levu na vidio ena vosa vagalu!';

  @override
  String get message_whatsnew_media =>
      'O na raica eke na vidio kei na katokatoni';

  @override
  String get message_whatsnew_meetings =>
      'Raica na ivola ena vakayagataki ena soqoni';

  @override
  String get message_whatsnew_noversion_title => 'Ka Vou ena Everary';

  @override
  String get message_whatsnew_playlists =>
      'Me biu ina playlist na vidio o taleitaka.';

  @override
  String get message_whatsnew_research_guide =>
      'Me download na iDusidusi ni Vakadidike me rawa ni laurai kina na idusidusi ni iVolatabu.';

  @override
  String get message_whatsnew_sign_language =>
      'Sa tiko na kena ena vosa vagalu.';

  @override
  String get message_whatsnew_sign_language_migration =>
      'Kerekere, wawa vakalailai me kau mai na vidio sa download oti mai na version makawa. Ena rairai dede toka qo.';

  @override
  String get message_whatsnew_stream =>
      'Me stream se download na vidio kei na sere.';

  @override
  String get message_whatsnew_stream_video => 'Me stream se download na vidio.';

  @override
  String get message_whatsnew_study_edition =>
      'Sa tiko na New World Translation Study Edition!';

  @override
  String get message_whatsnew_take_notes =>
      'Vakavola na ka o vulica ena gauna ni nomu vuli';

  @override
  String get message_whatsnew_tap_longpress =>
      'Tabaka me stream. Tabaka vakadede se tabaka ena imatau me download.';

  @override
  String message_whatsnew_title(Object version) {
    return 'Ka Vou ena Everary $version';
  }

  @override
  String get messages_coaching_appearance_setting_description =>
      'Rawa ni o digia na kena ramase ena Setting.';

  @override
  String get messages_coaching_library_tab_description =>
      'Na iwasewase ni iVola kei na Vidio & Katokatoni sa veisau me dua ga na iwasewase vou.';

  @override
  String get messages_convention_releases_prompt =>
      'O sa tiko oti ena soqo ni veiwasewase ni yabaki qo?';

  @override
  String get messages_convention_releases_prompt_watched =>
      'O sa sarava oti na soqo ni veiwasewase ni yabaki qo?';

  @override
  String get messages_convention_theme_2015 => 'Vakatotomuri Jisu!';

  @override
  String get messages_convention_theme_2016 => 'Yalodina Tiko ga Vei Jiova!';

  @override
  String get messages_convention_theme_2017 => 'Kua ni Soro!';

  @override
  String get messages_convention_theme_2018 => '\"Mo Yaloqaqa\"!';

  @override
  String get messages_empty_downloads =>
      'Ena laurai eke na ivola kece e download.';

  @override
  String get messages_empty_favorites =>
      'Ena laurai eke na ka kece o taleitaka.';

  @override
  String get messages_help_download_bibles =>
      'Me rawa ni download eso tale na ivakadewa, gole ina iVolatabu qai tabaka na Duidui Vosa.';

  @override
  String get messages_internal_publication =>
      'Na ivola qo era vakayagataka ga na iVakadinadina i Jiova, e sega ni veisoliyaki vei ira na lewenivanua.';

  @override
  String get messages_internal_publication_title => 'O na via download ga?';

  @override
  String get messages_locked_sd_card =>
      'E sega ni vakadonuya na iyaya vakalivaliva qo me biu na Everary ina SD card.';

  @override
  String get messages_no_new_publications =>
      'Sega ni dua na ivola vou e tiko ena vosa qo.';

  @override
  String get messages_no_pending_updates =>
      'Sa vakavoutaki kece na ivola era download.';

  @override
  String get messages_tap_publication_type =>
      'Tabaka na kena mataqali mo raica na ivola.';

  @override
  String get messages_turn_on_pip =>
      'Mo sarava na vidio qo ena picture-in-picture, waqaca na kena bulukau ena settings.';

  @override
  String get navigation_home => 'Tekivu';

  @override
  String get navigation_bible => 'iVolatabu';

  @override
  String get navigation_library => 'Laibri';

  @override
  String get navigation_workship => 'Culte';

  @override
  String get navigation_predication => 'Prédication';

  @override
  String get navigation_personal => 'Personnel';

  @override
  String get navigation_settings => 'Paramètres';

  @override
  String get navigation_favorites => 'Ka o Taleitaka';

  @override
  String get navigation_frequently_used => 'Souvent Utilisé';

  @override
  String get navigation_ministry => 'iVukevuke ni Veivakavulici';

  @override
  String get navigation_whats_new => 'Ka Vou';

  @override
  String get navigation_online => 'Website';

  @override
  String get navigation_official_website => 'Website Vakadonui';

  @override
  String get navigation_online_broadcasting => 'Broadcasting';

  @override
  String get navigation_online_library => 'Laibri ena Internet';

  @override
  String get navigation_online_donation => 'Cau';

  @override
  String get navigation_online_gitub => 'GitHub de Everary';

  @override
  String get navigation_bible_reading => 'Ma lecture de la Bible';

  @override
  String get navigation_workship_assembly_br =>
      'Assemblées de circonscription avec un représentant de la filiale';

  @override
  String get navigation_workship_assembly_co =>
      'Assemblées de circonscription avec le responsable de circonscription';

  @override
  String get navigation_workship_convention => 'Assemblée régionale';

  @override
  String get navigation_workship_life_and_ministry => 'Réunion de semaine';

  @override
  String get navigation_workship_watchtower_study => 'Réunion du weekend';

  @override
  String get navigation_workship_meetings => 'RÉUNIONS';

  @override
  String get navigation_workship_conventions => 'ASSEMBLÉES';

  @override
  String get navigation_drawer_content_description => 'Panneau de navigation';

  @override
  String get navigation_meetings_assembly => 'Soqo ni Tabacakacaka';

  @override
  String get navigation_meetings_assembly_uppercase => 'SOQO NI TABACAKACAKA';

  @override
  String get navigation_meetings_convention => 'Soqo ni Veiwasewase';

  @override
  String get navigation_meetings_convention_uppercase => 'SOQO NI VEIWASEWASE';

  @override
  String get navigation_meetings_life_and_ministry =>
      'Bula vaKaristo & Cakacaka Vakaitalatala';

  @override
  String get navigation_meetings_life_and_ministry_uppercase =>
      'BULA VAKARISTO & CAKACAKA VAKAITALATALA';

  @override
  String get navigation_meetings_show_media => 'Vidio & Katokatoni';

  @override
  String get navigation_meetings_watchtower_study => 'Vale ni Vakatawa Vulici';

  @override
  String get navigation_meetings_watchtower_study_uppercase =>
      'VALE NI VAKATAWA VULICI';

  @override
  String get navigation_menu => 'Menu de navigation';

  @override
  String get navigation_notes_and_tag => 'Note kei na Tag';

  @override
  String get navigation_personal_study => 'Ka o Vulica';

  @override
  String get navigation_playlists => 'Playlist';

  @override
  String get navigation_publications => 'iVola';

  @override
  String get navigation_publications_uppercase => 'IVOLA';

  @override
  String get navigation_pubs_by_type => 'Kena Mataqali';

  @override
  String get navigation_pubs_by_type_uppercase => 'KENA MATAQALI';

  @override
  String get pub_attributes_archive => 'Ivola makawa';

  @override
  String get pub_attributes_ao_form => 'Formulaire AO';

  @override
  String get pub_attributes_assembly_hall => 'Salle d’assemblée';

  @override
  String get pub_attributes_assembly_convention =>
      'Soqo ni tabacakacaka kei na soqo ni veiwasewase';

  @override
  String get pub_attributes_b_form => 'Formulaire B';

  @override
  String get pub_attributes_bethel => 'Peceli';

  @override
  String get pub_attributes_circuit_assembly => 'Soqo ni tabacakacaka';

  @override
  String get pub_attributes_circuit_overseer => 'Ivakatawa ni tabacakacaka';

  @override
  String get pub_attributes_congregation => 'Ivavakoso';

  @override
  String get pub_attributes_congregation_circuit_overseer =>
      'Ivavakoso kei na ivakatawa ni tabacakacaka';

  @override
  String get pub_attributes_convention => 'Soqo';

  @override
  String get pub_attributes_convention_invitation => 'Veisureti ena soqo';

  @override
  String get pub_attributes_ca_form => 'Formulaire CA';

  @override
  String get pub_attributes_cn_form => 'Formulaire CN';

  @override
  String get pub_attributes_co_form => 'Formulaire CO';

  @override
  String get pub_attributes_dc_form => 'Formulaire DC';

  @override
  String get pub_attributes_design_construction => 'Tarataravaki';

  @override
  String get pub_attributes_drama => 'Drama';

  @override
  String get pub_attributes_dramatic_bible_reading => 'Wili ivolatabu veiuqeti';

  @override
  String get pub_attributes_envelope => 'Enveloppe';

  @override
  String get pub_attributes_examining_the_scriptures =>
      'Dikevi na tikinivolatabu';

  @override
  String get pub_attributes_f_form => 'Formulaire F';

  @override
  String get pub_attributes_financial => 'Ka vakailavo';

  @override
  String get pub_attributes_invitation => 'Veisureti';

  @override
  String get pub_attributes_h_form => 'Formulaire H';

  @override
  String get pub_attributes_insert => 'Encart';

  @override
  String get pub_attributes_kingdom_news => 'Itukutuku ni matanitu';

  @override
  String get pub_attributes_large_print => 'Gros caractères';

  @override
  String get pub_attributes_m_form => 'Formulaire M';

  @override
  String get pub_attributes_medical => 'Ka vakavuniwai';

  @override
  String get pub_attributes_meetings => 'Soqoni';

  @override
  String get pub_attributes_ministry => 'Cakacaka vakaitalatala';

  @override
  String get pub_attributes_music => 'Ivakatagi';

  @override
  String get pub_attributes_ost => 'Bande originale';

  @override
  String get pub_attributes_outline => 'Plan';

  @override
  String get pub_attributes_pd_form => 'Formulaire PD';

  @override
  String get pub_attributes_poster => 'Affiche';

  @override
  String get pub_attributes_public => 'Itabataba veisoliyaki';

  @override
  String get pub_attributes_reprint => 'Réimpression';

  @override
  String get pub_attributes_purchasing => 'Volivoli';

  @override
  String get pub_attributes_safety => 'Tataqomaki';

  @override
  String get pub_attributes_s_form => 'Formulaire S';

  @override
  String get pub_attributes_sad => 'Assemblée spéciale';

  @override
  String get pub_attributes_script => 'Script';

  @override
  String get pub_attributes_schools => 'Koronivuli';

  @override
  String get pub_attributes_sign_language => 'Langue des signes';

  @override
  String get pub_attributes_simplified => 'Kena e vakarawarawataki';

  @override
  String get pub_attributes_study => 'Itabataba vulici';

  @override
  String get pub_attributes_study_questions =>
      'Taro ni vale ni vakatawa vulici';

  @override
  String get pub_attributes_study_simplified =>
      'Itabataba ni vale ni vakatawa vakavalagi rawarawa';

  @override
  String get pub_attributes_t_form => 'Formulaire T';

  @override
  String get pub_attributes_to_form => 'Formulaire TO';

  @override
  String get pub_attributes_transcript => 'Transcription';

  @override
  String get pub_attributes_vocal_rendition => 'Matasere';

  @override
  String get pub_attributes_web => 'Web';

  @override
  String get pub_attributes_writing_translation => 'Volavola / vakadewa';

  @override
  String get pub_attributes_yearbook =>
      'Ivolaniyabaki kei na ripote ni yabaki vakacakacaka';

  @override
  String get pub_type_audio_programs => 'Katokatoni';

  @override
  String get pub_type_audio_programs_sign_language => 'Sere & Drama';

  @override
  String get pub_type_audio_programs_uppercase => 'KATOKATONI';

  @override
  String get pub_type_audio_programs_uppercase_sign_language => 'SERE & DRAMA';

  @override
  String get pub_type_awake => 'Yadra!';

  @override
  String get pub_type_bibles => 'Bibles';

  @override
  String get pub_type_books => 'iVola';

  @override
  String get pub_type_broadcast_programs => 'Porokaramu ni Broadcasting';

  @override
  String get pub_type_brochures_booklets => 'Brochure kei na iVola Lalai';

  @override
  String get pub_type_calendars => 'iVolanivula';

  @override
  String get pub_type_curriculums => 'Suinivunau & Ka ni Vuli';

  @override
  String get pub_type_forms => 'Fomu';

  @override
  String get pub_type_index => 'Ka ni Vakekeli';

  @override
  String get pub_type_information_packets =>
      'iTukutuku ni Veiqaravi Vakavuniwai';

  @override
  String get pub_type_kingdom_ministry => 'Cakacaka Vakaitalatala';

  @override
  String get pub_type_letters => 'iVola';

  @override
  String get pub_type_manuals_guidelines => 'iDusidusi';

  @override
  String get pub_type_meeting_workbook => 'iVola ni Soqoni';

  @override
  String get pub_type_other => 'Eso Tale';

  @override
  String get pub_type_programs => 'Porokaramu';

  @override
  String get pub_type_talks => 'Suinivunau';

  @override
  String get pub_type_tour_items => 'iVola ni Sarasara';

  @override
  String get pub_type_tracts => 'Tikidua';

  @override
  String get pub_type_videos => 'Vidio';

  @override
  String get pub_type_videos_uppercase => 'VIDIO';

  @override
  String get pub_type_watchtower => 'Vale ni Vakatawa';

  @override
  String get pub_type_web => 'Duidui Ulutaga';

  @override
  String get search_all_results => 'Kena macala kece';

  @override
  String get search_bar_search => 'Rechercher';

  @override
  String get search_commonly_used => 'Vakayagataki vakalevu';

  @override
  String get search_match_exact_phrase => 'Vosa e tautauvata';

  @override
  String get search_menu_title => 'Rechercher';

  @override
  String get search_prompt => 'Taipataka na vosa se tabana';

  @override
  String search_prompt_languages(Object count) {
    return 'Vaqara na vosa ($count)';
  }

  @override
  String search_prompt_playlists(Object count) {
    return 'Vaqara na playlist ($count)';
  }

  @override
  String get search_results_articles => 'Ulutaga';

  @override
  String get search_results_none => 'Sega ni laurai rawa';

  @override
  String get search_results_occurence => 'vakadua ga';

  @override
  String search_results_occurences(Object count) {
    return 'vaka $count';
  }

  @override
  String get search_results_title => 'Kena Macala';

  @override
  String search_results_title_with_query(Object query) {
    return 'Macala ni vosa \"$query\"';
  }

  @override
  String search_suggestion_page_number_title(Object number, Object title) {
    return 'Tabana e $number, $title';
  }

  @override
  String get search_suggestions => 'Eso na Vakatutu';

  @override
  String get search_suggestions_page_number => 'Tabana e';

  @override
  String get search_results_per_chronological => 'CHRONOLOGIQUE';

  @override
  String get search_results_per_top_verses => 'LES PLUS CITÉS';

  @override
  String get search_results_per_occurences => 'OCCURENCES';

  @override
  String get search_show_less => 'VOIR MOINS';

  @override
  String get search_show_more => 'VOIR PLUS';

  @override
  String get search_suggestions_recent => 'Sa qai oti ga';

  @override
  String get search_suggestions_topics => 'Ulutaga';

  @override
  String get search_suggestions_topics_uppercase => 'ULUTAGA';

  @override
  String get searchview_clear_text_content_description => 'Effacer le texte';

  @override
  String get searchview_navigation_content_description => 'Retour';

  @override
  String get selected => 'Sélectionné';

  @override
  String get settings_about => 'Kena iTukutuku';

  @override
  String get settings_about_uppercase => 'KENA ITUKUTUKU';

  @override
  String get settings_acknowledgements => 'Veika Vakalawa';

  @override
  String get settings_always => 'Veigauna';

  @override
  String get settings_always_uppercase => 'VEIGAUNA';

  @override
  String get settings_appearance => 'Kena Ramase';

  @override
  String get settings_appearance_dark => 'Buto';

  @override
  String get settings_appearance_display => 'Kena iRairai';

  @override
  String get settings_appearance_display_upper => 'KENA IRAIRAI';

  @override
  String get settings_transparent_system_bars => 'Barres système transparentes';

  @override
  String get settings_transparent_system_bars_subtitle =>
      'Rendre transparentes les barres système en haut et en bas.';

  @override
  String get settings_appearance_light => 'Ramase';

  @override
  String get settings_appearance_system => 'Kena Rarama Ga';

  @override
  String get settings_application_version => 'Version';

  @override
  String get settings_ask_every_time => 'Gauna Kece';

  @override
  String get settings_ask_every_time_uppercase => 'GAUNA KECE';

  @override
  String get settings_audio_player_controls => 'Audio player control';

  @override
  String get settings_auto_update_pubs => 'Vakavoutaka na iVola';

  @override
  String get settings_auto_update_pubs_wifi_only => 'Wi-Fi';

  @override
  String get settings_bad_windows_music_library =>
      'Sega ni dua na vanua e tiko kina na Window Music. Gole ina File Explorer, dolava na Properties for Libraries\\Music qai biuta ena vanua me maroroi kina.';

  @override
  String get settings_bad_windows_video_library =>
      'Sega ni dua na vanua e tiko kina na Windows Music. Gole ina File Explorer, dolava na Properties for Libraries\\Music qai biuta ena vanua me maroroi kina.';

  @override
  String get settings_cache => 'Cache';

  @override
  String get settings_cache_upper => 'CACHE';

  @override
  String get settings_catalog_date => 'Gauna e vakavoutaki kina';

  @override
  String get settings_library_date => 'Date de la bibliothèque';

  @override
  String get settings_category_app_uppercase => 'APP';

  @override
  String get settings_category_download => 'Stream & Download';

  @override
  String get settings_category_download_uppercase => 'STREAM & DOWNLOAD';

  @override
  String get settings_category_legal => 'Ka Vakalawa';

  @override
  String get settings_category_legal_uppercase => 'KA VAKALAWA';

  @override
  String get settings_category_playlists_uppercase => 'PLAYLIST';

  @override
  String settings_category_privacy_subtitle(
    Object settings_how_jwl_uses_your_data,
  ) {
    return 'Ena vakayagataki tiko eso na data mo rawa ni raica kina na app qo ena nomu iyaya vakalivaliva. Ena sega ni volitaki se vakayagataki me ka ni veivoli. Mo kila e levu tale na ka, wilika na $settings_how_jwl_uses_your_data.';
  }

  @override
  String get settings_default_end_action => 'Default end action';

  @override
  String get settings_download_over_cellular => 'Download ena data ni talevoni';

  @override
  String get settings_download_over_cellular_subtitle => 'Ena saumi na data.';

  @override
  String get settings_how_jwl_uses_your_data =>
      'Sala e Vayagataka Kina na Everary Nomu Data';

  @override
  String get settings_languages => 'Langue';

  @override
  String get settings_languages_upper => 'LANGUES';

  @override
  String get settings_language_app => 'Langue de l\'Application';

  @override
  String get settings_language_library => 'Langue de la Bibliothèque';

  @override
  String get settings_license => 'Contrat de licence';

  @override
  String get settings_license_agreement => 'Veidinadinati';

  @override
  String get settings_main_color => 'Couleur principale';

  @override
  String get settings_main_books_color => 'Couleur des livres de la Bible';

  @override
  String get settings_never => 'Kua';

  @override
  String get settings_never_uppercase => 'KUA';

  @override
  String get settings_notifications => 'Notifications et rappels';

  @override
  String get settings_notifications_upper => 'NOTIFICATIONS & RAPPELS';

  @override
  String get settings_notifications_daily_text => 'Rappel du texte du jour';

  @override
  String settings_notifications_hour(Object hour) {
    return 'Heure du rappel: $hour';
  }

  @override
  String get settings_notifications_bible_reading =>
      'Rappel de la lecture de la bible';

  @override
  String get settings_notifications_download_file =>
      'Notifications de fichiers téléchargés';

  @override
  String get settings_notifications_download_file_subtitle =>
      'Une notification est envoyée chaque fois qu’un fichier est téléchargé.';

  @override
  String get settings_offline_mode => 'Ni sega na internet';

  @override
  String get settings_offline_mode_subtitle =>
      'Maroroya na data ni o bokoca nomu internet ni o vakayagataka na Everary.';

  @override
  String get settings_open_source_licenses => 'Laiseni ni veivakadonui';

  @override
  String get settings_play_video_second_display =>
      'Sarava na vidio ena ikarua ni screen';

  @override
  String get settings_privacy => 'Privacy';

  @override
  String get settings_privacy_policy => 'Veivakadonui';

  @override
  String get settings_privacy_uppercase => 'PRIVACY';

  @override
  String get settings_send_diagnostic_data => 'Vakauta na diagnostic data';

  @override
  String get settings_send_diagnostic_data_subtitle =>
      'Keitou via kila eso na itukutuku ke boko vakasauri se leqa na app. Na data qo ena vukea me cakacaka vinaka na app.';

  @override
  String get settings_send_usage_data => 'Vakauta na usage data';

  @override
  String get settings_send_usage_data_subtitle =>
      'Keitou via kila na sala o vakayagataka kina na app. Na data qo me vakavinakataka ga na app, okati kina na ka e vakarautaka, ka e cakava, me kua tale ga ni yaco kina na leqa.';

  @override
  String get settings_start_action => 'iTekitekivu';

  @override
  String get settings_stop_all_downloads => 'Tinia na Download Kece';

  @override
  String get settings_storage_device => 'iYaya Vakalivaliva';

  @override
  String get settings_storage_external => 'SD card';

  @override
  String get settings_storage_folder_title_audio_programs =>
      'Download na katokatoni ina';

  @override
  String get settings_storage_folder_title_media =>
      'Download na vidio kei na katokatoni ina';

  @override
  String get settings_storage_folder_title_videos => 'Download na vidio ina';

  @override
  String settings_storage_free_space(Object free, Object total) {
    return '$free e vo tu ena $total';
  }

  @override
  String get settings_stream_over_cellular => 'Stream ena data ni talevoni';

  @override
  String get settings_subtitles => 'Subtitle';

  @override
  String get settings_subtitles_not_available => 'Sega Tu';

  @override
  String get settings_suggestions => 'Suggestions & Bugs';

  @override
  String get settings_suggestions_upper => 'SUGGESTIONS & BUGS';

  @override
  String get settings_suggestions_send => 'Envoyer une suggestion';

  @override
  String get settings_suggestions_subtitle =>
      'Écrivez votre suggestion dans un champ qui sera automatiquement envoyé au développeur.';

  @override
  String get settings_bugs_send => 'Décrire un bug rencontré';

  @override
  String get settings_bugs_subtitle =>
      'Décrivez votre bug dans un champ qui sera automatiquement envoyé au développeur.';

  @override
  String get settings_support => 'Support';

  @override
  String get settings_terms_of_use => 'Kena iVakavakayagataki';

  @override
  String get settings_userdata => 'Sauvegarde';

  @override
  String get settings_userdata_upper => 'SAUVEGARDE';

  @override
  String get settings_userdata_import => 'Importer une sauvegarde';

  @override
  String get settings_userdata_export => 'Exporter la sauvegarde';

  @override
  String get settings_userdata_reset => 'Réinitialiser cette sauvegarde';

  @override
  String get settings_userdata_export_jwlibrary =>
      'Exporter les données utilisateur vers JW Library';

  @override
  String get settings_video_display => 'Vakaraitaki na Vidio';

  @override
  String get settings_video_display_uppercase => 'VAKARAITAKI NA VIDIO';

  @override
  String message_download_publication(Object publicationTitle) {
    return 'Souhaitez-vous télécharger « $publicationTitle » ?';
  }

  @override
  String get message_import_data =>
      'Importation des données de l\'app en cours…';

  @override
  String get label_sort_title_asc => 'Titre (A-Z)';

  @override
  String get label_sort_title_desc => 'Titre (Z-A)';

  @override
  String get label_sort_year_asc => 'Année (Plus ancien)';

  @override
  String get label_sort_year_desc => 'Année (Plus récent)';

  @override
  String get label_sort_symbol_asc => 'Symbole (A-Z)';

  @override
  String get label_sort_symbol_desc => 'Symbole (Z-A)';

  @override
  String get message_delete_publication => 'Publication supprimée';

  @override
  String get message_update_cancel => 'Mis à jour annulée';

  @override
  String get message_download_cancel => 'Téléchargement annulé';

  @override
  String message_item_download_title(Object title) {
    return '« $title » n\'est pas téléchargé';
  }

  @override
  String message_item_download(Object title) {
    return 'Souhaitez-vous télécharger « $title » ?';
  }

  @override
  String message_meeting_week_download_title(Object end, Object start) {
    return 'Semaine du $start au $end non téléchargée';
  }

  @override
  String message_meeting_week_download(Object title) {
    return 'Cette semaine fait partie de « $title ». Souhaitez-vous télécharger cette publication pour la consulter ?';
  }

  @override
  String message_item_downloading(Object title) {
    return 'Téléchargement de « $title »';
  }

  @override
  String get message_confirm_userdata_reset_title =>
      'Confirmer la réinitialisation';

  @override
  String get message_confirm_userdata_reset =>
      'Voulez-vous vraiment réinitialiser cette sauvegarde ? Vous perdrez toutes vos données de votre étude individuelle. Cette action est irréversible.';

  @override
  String get message_exporting_userdata =>
      'Exportation des données en cours...';

  @override
  String get message_delete_userdata_title => 'Sauvegarde supprimée';

  @override
  String get message_delete_userdata => 'La sauvegarde a bien été supprimée.';

  @override
  String message_file_not_supported_1_extension(Object extention) {
    return 'Le fichier doit avoir une extension $extention.';
  }

  @override
  String message_file_not_supported_2_extensions(
    Object exention1,
    Object extention2,
  ) {
    return 'Le fichier doit avoir une extension $exention1 ou $extention2.';
  }

  @override
  String message_file_not_supported_multiple_extensions(Object extensions) {
    return 'Le fichier doit avoir l\'une des extensions suivantes : $extensions.';
  }

  @override
  String get message_file_error_title => 'Erreur avec le fichier';

  @override
  String message_file_error(Object extension) {
    return 'Le fichier $extension sélectionné est corrompu ou invalide. Veuillez vérifier le fichier et réessayer.';
  }

  @override
  String get message_publication_invalid_title => 'Mauvaise publication';

  @override
  String message_publication_invalid(Object symbol) {
    return 'Le fichier .jwpub sélectionné ne correspond pas à la publication requise. Veuillez choisir une publication avec pour symbol « $symbol ».';
  }

  @override
  String get message_import_playlist_successful =>
      'Importation de la liste de lecture réussi.';

  @override
  String get message_userdata_reseting =>
      'Réinitialisation de la sauvegarde en cours…';

  @override
  String get message_download_in_progress => 'Téléchargement en cours...';

  @override
  String label_tag_notes(Object count) {
    return '$count notes';
  }

  @override
  String label_tags_and_notes(Object count1, Object count2) {
    return '$count1 catégories et $count2 notes';
  }

  @override
  String get message_delete_playlist_title => 'Supprimer la liste de lecture';

  @override
  String message_delete_playlist(Object name) {
    return 'Cette action supprimera définitivement la liste de lecture « $name ».';
  }

  @override
  String message_delete_item(Object item) {
    return '« $item » a été supprimé';
  }

  @override
  String message_app_up_to_date(Object currentVersion) {
    return ' Aucune mise à jour disponible (version actuelle: $currentVersion)';
  }

  @override
  String get message_app_update_available => 'Nouvelle version disponible';

  @override
  String message_whats_new(Object version) {
    return 'Nouveautés de la version $version';
  }

  @override
  String get label_next_meeting => 'PROCHAINE RÉUNION';

  @override
  String label_date_next_meeting(Object date, Object hour, Object minute) {
    return '$date à $hour:$minute';
  }

  @override
  String get label_workship_public_talk_choosing =>
      'Choisir le numéro de discours ici...';

  @override
  String get action_public_talk_replace => 'Remplacer le discours';

  @override
  String get action_public_talk_choose => 'Choisir un discours';

  @override
  String get action_public_talk_remove => 'Supprimer le discours';

  @override
  String get action_congregations => 'Assemblées Locales';

  @override
  String get congregations_edit_title => 'Modifier l\'assemblée locale';

  @override
  String get congregations_name => 'Nom';

  @override
  String congregations_midweek(Object day, Object time) {
    return 'Semaine : $day à $time';
  }

  @override
  String congregations_weekend(Object day, Object time) {
    return 'Week-end : $day à $time';
  }

  @override
  String get congregations_go_there => 'Y aller';

  @override
  String get congregations_all_updated =>
      'Toutes les assemblées ont été mises à jour.';

  @override
  String get action_meeting_management => 'Planning des Réunions';

  @override
  String get action_brothers_and_sisters => 'Frères et Sœurs';

  @override
  String get action_blocking_horizontally_mode => 'Blocage Horizontal';

  @override
  String get action_qr_code => 'Générer un code QR';

  @override
  String get action_scan_qr_code => 'Scanner un Code QR';

  @override
  String get settings_page_transition => 'Transition des pages';

  @override
  String get settings_page_transition_bottom => 'Transition par le bas';

  @override
  String get settings_page_transition_right => 'Transition par la droite';

  @override
  String get label_research_all => 'TOUT';

  @override
  String get label_research_wol => 'WOL';

  @override
  String get label_research_bible => 'BIBLE';

  @override
  String get label_research_verses => 'VERSETS';

  @override
  String get label_research_images => 'IMAGES';

  @override
  String get label_research_notes => 'NOTES';

  @override
  String get label_research_inputs_fields => 'CHAMPS';

  @override
  String get label_research_wikipedia => 'WIKIPÉDIA';

  @override
  String get meps_language => 'FN';

  @override
  String get label_icon_commentary => 'Note d\'étude';

  @override
  String get label_verses_side_by_side => 'Versets côte à côte';

  @override
  String get message_verses_side_by_side =>
      'Afficher les deux premières traductions côte à côte';

  @override
  String get settings_menu_display_upper => 'MENU';

  @override
  String get settings_show_publication_description =>
      'Afficher la description des publications';

  @override
  String get settings_show_publication_description_subtitle =>
      'Afficher la description qui a sur le site internet en dessous du titre.';

  @override
  String get settings_show_document_description =>
      'Afficher la description pour les documents';

  @override
  String get settings_show_document_description_subtitle =>
      'Afficher la description qui a sur le site internet en dessous des documents';

  @override
  String get settings_menu_auto_open_single_document =>
      'Ouvrir directement le document';

  @override
  String get settings_menu_auto_open_single_document_subtitle =>
      'Si un seul document est présent, l\'ouvrir sans afficher le menu.';

  @override
  String get settings_display_preferences_upper => 'AFFICHAGE';

  @override
  String get settings_show_preaching_tab => 'Afficher l\'onglet Prédication';

  @override
  String get settings_show_preaching_tab_subtitle =>
      'Afficher ou masquer l\'onglet Prédication dans la barre de navigation.';

  @override
  String get settings_first_dialog_docked => 'Première fenêtre bloquée en bas';

  @override
  String get settings_first_dialog_docked_subtitle =>
      'En portrait, la première fenêtre (versets, notes…) est ancrée en bas de l\'écran et se déploie vers le haut. Sinon, elle reste une fenêtre flottante. À rouvrir pour appliquer.';

  @override
  String get settings_new_design => 'Nouveau design (bêta)';

  @override
  String get settings_new_design_subtitle =>
      'Essayer le nouvel affichage de l\'application. Il sera activé par défaut en janvier.';

  @override
  String get settings_appearance_frequently_used =>
      'Publications souvent utilisées';

  @override
  String get settings_appearance_frequently_used_subtitle =>
      'Afficher les publications les plus utilisées sur la page d\'accueil en dessous de la section « Favoris »';

  @override
  String get action_all_selection => 'Tout sélectionner';

  @override
  String get action_translate => 'Traduire';

  @override
  String get action_open_in_everary => 'Ouvrir dans Everary';

  @override
  String get action_open_document => 'Ouvrir le document';

  @override
  String get search_scope_article => 'Dans un même article';

  @override
  String get search_scope_paragraph => 'Dans un même paragraphe';

  @override
  String get search_scope_sentence => 'Dans une même phrase';

  @override
  String get forebears_subtitle => 'Origine des noms';

  @override
  String get forebears_search_hint => 'Rechercher un nom ou prénom...';

  @override
  String forebears_count_description(Object count) {
    return 'Environ $count personnes portent ce nom';
  }

  @override
  String get forebears_prevalent_label => 'Le plus répandu :';

  @override
  String get forebears_density_label => 'Densité la plus élevée :';

  @override
  String get forebears_map_title => 'Carte de répartition';

  @override
  String get forebears_table_title => 'Répartition par pays';

  @override
  String get forebears_external_link =>
      'Voir plus d\'informations sur Forebears';

  @override
  String get forebears_incidence_label => 'Incidence :';

  @override
  String get forebears_frequency_label => 'Fréquence :';

  @override
  String get forebears_rank_label => 'Rang :';

  @override
  String get forebears_gender_stats_title => 'Répartition par genre';

  @override
  String get forebears_table_header_place => 'Lieu';

  @override
  String get forebears_table_header_incidence => 'Incidence';

  @override
  String get forebears_table_header_rank => 'Rang';

  @override
  String get forebears_empty_state_text =>
      'Rechercher un nom ou prénom sur Forebears pour connaître sa répartition mondiale.';

  @override
  String get forebears_type_surname => 'Nom de famille';

  @override
  String get forebears_type_firstname => 'Prénom';

  @override
  String forebears_frequency_format(Object ratio, Object total) {
    return '$ratio sur $total';
  }

  @override
  String get forebears_unknown => 'Inconnu';

  @override
  String get action_quit => 'Quitter';

  @override
  String get message_quit_app =>
      'Voulez-vous vraiment quitter l\'application Everary ?';

  @override
  String get sort_relevance => 'Pertinence';

  @override
  String get sort_newest => 'Les + récents';

  @override
  String get sort_oldest => 'Les - récents';

  @override
  String get settings_cloud_userdata_import => 'Récupérer les données du Cloud';

  @override
  String get settings_cloud_userdata_export => 'Sauvegarder vers le Cloud';

  @override
  String get settings_cloud_userdata => 'Cloud';

  @override
  String get settings_cloud_userdata_upper => 'CLOUD';

  @override
  String get message_file_format_title => 'Format de fichier invalide';

  @override
  String message_file_format_error(Object wrongExtension) {
    return 'Le fichier sélectionné ($wrongExtension) n’est pas au bon format.';
  }

  @override
  String message_file_format_expected(Object expectedFormatsText) {
    return 'Formats attendus : $expectedFormatsText';
  }

  @override
  String message_export_playlist_failed_content(Object playlistName) {
    return 'Impossible d’exporter la playlist « $playlistName ».';
  }

  @override
  String action_download_videos_label(Object label) {
    return 'Télécharger les vidéos en $label';
  }

  @override
  String get message_tag_already_exist_title => 'Catégorie déjà existante';

  @override
  String message_tag_already_exist_content(Object tagName) {
    return '\"La catégorie « $tagName » existe déjà.';
  }

  @override
  String message_file_format_error_multiple(Object invalidFilesList) {
    return 'Les fichiers suivants n\'ont pas une extension autorisée :\\n- $invalidFilesList';
  }

  @override
  String get label_research_dictionary => 'DICTIONNAIRE';

  @override
  String get terms_title => 'Conditions générales d\'utilisation';

  @override
  String get terms_last_update => 'Dernière mise à jour : 13 octobre 2026';

  @override
  String get terms_intro =>
      'Bienvenue sur l\'application Everary. En téléchargeant, en installant ou en utilisant cette application, vous acceptez sans réserve les présentes Conditions générales d\'utilisation (CGU). Si vous n\'acceptez pas ces conditions, veuillez ne pas utiliser l\'application.';

  @override
  String get terms_scroll_to_accept =>
      'Faites défiler jusqu\'à la fin du document pour pouvoir accepter.';

  @override
  String get terms_must_accept =>
      'Vous devez accepter ces conditions pour pouvoir utiliser l\'application.';

  @override
  String get terms_article_1_title =>
      'Article 1 – Objet et description du service';

  @override
  String get terms_article_1_p1 =>
      'Everary est une application tierce et indépendante, destinée à aider ses utilisateurs à gérer, consulter et organiser leurs données et contenus personnels liés à leur vie chrétienne.';

  @override
  String get terms_article_1_notice_title =>
      'Avis important de non-affiliation';

  @override
  String get terms_article_1_notice_text =>
      'Everary est une application strictement indépendante. Elle n\'est en aucun cas affiliée, associée, autorisée, soutenue, commanditée ou liée officiellement à la Watch Tower Bible and Tract Society of Pennsylvania, au site JW.ORG, ni à toute autre entité ou marque officielle liée à l\'application Everary.';

  @override
  String get terms_article_2_title =>
      'Article 2 – Accessibilité et maintien du service';

  @override
  String get terms_article_2_p1 =>
      'L\'éditeur s\'efforce de maintenir l\'application disponible et fonctionnelle. Toutefois,';

  @override
  String get terms_article_2_p1_highlight =>
      'l\'éditeur ne garantit en aucun cas le maintien à vie, la continuité ou la disponibilité ininterrompue de l\'application.';

  @override
  String get terms_article_2_p2_intro =>
      'L\'éditeur se réserve le droit, à tout moment, sans préavis et sans indemnité :';

  @override
  String get terms_article_2_p2_item1 =>
      'de modifier, suspendre, interrompre ou arrêter définitivement l\'accès à tout ou partie de l\'application ;';

  @override
  String get terms_article_2_p2_item2 =>
      'de procéder à des mises à jour, des corrections de bugs ou des interventions de maintenance.';

  @override
  String get terms_article_3_title =>
      'Article 3 – Interdiction de redistribution et de partage (fichier d\'installation)';

  @override
  String get terms_article_3_p1_label => 'Licence d\'utilisation personnelle :';

  @override
  String get terms_article_3_p1_text =>
      'l\'application est mise à disposition pour un usage strictement personnel, privé et non commercial.';

  @override
  String get terms_article_3_p2_label => 'Interdiction de partage :';

  @override
  String get terms_article_3_p2_text =>
      'il est formellement interdit de redistribuer, partager, réhéberger, vendre, louer, sous-licencier ou diffuser le fichier d\'installation (APK ou tout autre format) de l\'application Everary à un tiers, sous quelque forme que ce soit, sans l\'autorisation écrite préalable et expresse de l\'éditeur.';

  @override
  String get terms_article_3_p3 =>
      'Tout partage ou diffusion non autorisé du fichier d\'installation constitue une violation des présentes CGU et peut entraîner la révocation immédiate du droit d\'utiliser l\'application.';

  @override
  String get terms_article_4_title =>
      'Article 4 – Gestion et sauvegarde des données de l\'utilisateur';

  @override
  String get terms_article_4_p1_label => 'Responsabilité de l\'utilisateur :';

  @override
  String get terms_article_4_p1_text =>
      'l\'utilisateur est seul responsable des données, fichiers et contenus qu\'il saisit, importe, sauvegarde, modifie ou manipule dans l\'application (notamment le fichier .jwlibrary).';

  @override
  String get terms_article_4_p2_intro =>
      'Exclusion de responsabilité : l\'éditeur ne saurait en aucun cas être tenu responsable en cas de :';

  @override
  String get terms_article_4_p2_item1 =>
      'perte, corruption, altération, effacement ou détérioration, partielle ou totale, de la base de données ou des fichiers personnels ;';

  @override
  String get terms_article_4_p2_item2 =>
      'dysfonctionnement ou erreur lors de l\'importation ou de l\'exportation de fichiers de sauvegarde ;';

  @override
  String get terms_article_4_p2_item3 =>
      'incompatibilité ou corruption de la base de données survenant à la suite d\'une mise à jour du système d\'exploitation, du matériel de l\'utilisateur ou de l\'application.';

  @override
  String get terms_article_4_p3 =>
      'Il est fortement recommandé à l\'utilisateur d\'effectuer des sauvegardes régulières et indépendantes de ses données sur un support externe sécurisé.';

  @override
  String get terms_article_5_title =>
      'Article 5 – Données personnelles et confidentialité';

  @override
  String get terms_article_5_p1 =>
      'L\'éditeur ne collecte aucune donnée d\'utilisation : l\'application n\'intègre ni outil de mesure d\'audience, ni publicité, ni suivi. Vos données personnelles (fichier .jwlibrary, notes, etc.) restent sur votre appareil et ne sont pas transmises à l\'éditeur.';

  @override
  String get terms_article_5_p2_intro =>
      'Seules les informations suivantes sont traitées, et uniquement si vous utilisez la fonctionnalité de feedback :';

  @override
  String get terms_article_5_p2_item1 =>
      'votre prénom, votre nom et votre date de naissance ;';

  @override
  String get terms_article_5_p2_item2 =>
      'le contenu des feedbacks que vous rédigez.';

  @override
  String get terms_article_5_p3 =>
      'Ces informations servent uniquement à retrouver votre « compte » afin que vous puissiez envoyer des feedbacks et les consulter. Elles ne sont ni vendues, ni louées, ni utilisées à des fins publicitaires ou commerciales.';

  @override
  String get terms_article_5_p4 =>
      'Ce traitement repose sur votre consentement, que vous donnez en saisissant volontairement ces informations. La fonctionnalité de feedback est facultative : l\'application reste utilisable sans elle. Les données sont conservées le temps nécessaire au fonctionnement de ce service, puis supprimées sur simple demande.';

  @override
  String get terms_article_5_p5 =>
      'Conformément au RGPD et à la loi Informatique et Libertés, vous disposez d\'un droit d\'accès, de rectification, d\'effacement, d\'opposition, de limitation et de portabilité de vos données. Pour l\'exercer, contactez l\'éditeur à l\'adresse suivante : nodemse.bourmault@gmail.com. Vous pouvez également introduire une réclamation auprès de la CNIL (www.cnil.fr).';

  @override
  String get terms_article_6_title => 'Article 6 – Contenus de tiers';

  @override
  String get terms_article_6_p1 =>
      'L\'application peut afficher ou donner accès à des contenus appartenant à des tiers (textes, publications, médias, etc.). Ces contenus restent la propriété exclusive de leurs détenteurs et demeurent soumis à leurs propres conditions d\'utilisation. L\'éditeur n\'est pas responsable de leur disponibilité, de leur exactitude ni de leur contenu.';

  @override
  String get terms_article_7_title => 'Article 7 – Propriété intellectuelle';

  @override
  String get terms_article_7_p1 =>
      'L\'architecture, la structure, le design, l\'interface graphique et le code source de l\'application Everary sont la propriété exclusive de son éditeur, à l\'exception des éléments sous licence libre et des composants tiers.';

  @override
  String get terms_article_7_p2 =>
      'Toutes les marques, logos, noms de domaine et autres éléments de propriété intellectuelle appartenant à des tiers (y compris Everary et JW.ORG) restent la propriété exclusive de leurs détenteurs respectifs.';

  @override
  String get terms_article_8_title =>
      'Article 8 – Limitation de responsabilité';

  @override
  String get terms_article_8_p1 =>
      'L\'application est fournie « en l\'état » (« as is ») et « selon disponibilité », sans garantie d\'aucune sorte, expresse ou implicite.';

  @override
  String get terms_article_8_p2 =>
      'Dans les limites autorisées par la loi, l\'éditeur ne pourra en aucun cas être tenu responsable de tout dommage direct, indirect, accessoire, spécial ou consécutif (y compris, sans s\'y limiter, la perte de données, la perte de temps, l\'interruption d\'activité ou les dysfonctionnements de l\'appareil) découlant de l\'utilisation ou de l\'impossibilité d\'utiliser l\'application.';

  @override
  String get terms_article_9_title => 'Article 9 – Modification des CGU';

  @override
  String get terms_article_9_p1 =>
      'L\'éditeur se réserve le droit de modifier les présentes CGU à tout moment. Les modifications prennent effet dès leur publication dans l\'application ou sur le support officiel du service. Il pourra vous être demandé d\'accepter à nouveau les CGU après une modification importante. L\'utilisation continue de l\'application après la publication des modifications vaut acceptation pleine et entière des nouvelles conditions.';

  @override
  String get terms_article_10_title =>
      'Article 10 – Droit applicable et juridiction compétente';

  @override
  String get terms_article_10_p1 =>
      'Les présentes CGU sont régies par le droit français. Tout litige relatif à leur interprétation, leur validité ou leur exécution relève des tribunaux français compétents, sous réserve des règles impératives de compétence applicables aux consommateurs.';

  @override
  String get feedback_title => 'Retours Utilisateurs';

  @override
  String get feedback_empty_matching =>
      'Aucun retour ne correspond à vos critères.';

  @override
  String get feedback_empty => 'Aucun retour pour le moment';

  @override
  String get feedback_comment_hint => 'Ajouter un commentaire...';

  @override
  String get feedback_edit => 'Modifier mon retour';

  @override
  String get feedback_new => 'Nouveau retour';

  @override
  String get feedback_add_image => 'Ajouter une image';

  @override
  String get feedback_sort => 'Trier';

  @override
  String get feedback_sort_popular => 'Les plus populaires';

  @override
  String get feedback_sort_recent => 'Les plus récents';

  @override
  String get feedback_sort_updated => 'Dernière activité';

  @override
  String get feedback_sort_comments => 'Les plus commentés';

  @override
  String get feedback_admin_banner =>
      'Mode administrateur — tu peux tout modifier, supprimer et changer les statuts.';

  @override
  String feedback_admin_banner_named(Object name) {
    return 'Mode administrateur · $name — tu peux tout modifier, supprimer et changer les statuts.';
  }

  @override
  String get feedback_stat_feedbacks => 'Retours';

  @override
  String get feedback_stat_in_progress => 'En cours';

  @override
  String get feedback_stat_resolved => 'Résolus';

  @override
  String get feedback_stat_mine => 'Les miens';

  @override
  String get feedback_filter_all => 'Tout';

  @override
  String get feedback_filter_mine => 'Mes retours';

  @override
  String get feedback_filter_all_statuses => 'Tous statuts';

  @override
  String get feedback_answered_uppercase => 'RÉPONDU';

  @override
  String get feedback_admin_actions => 'Actions administrateur';

  @override
  String get feedback_change_status => 'Changer le statut';

  @override
  String get feedback_change_priority => 'Changer la priorité';

  @override
  String get feedback_official_response => 'Réponse officielle';

  @override
  String get feedback_pin => 'Épingler';

  @override
  String get feedback_unpin => 'Désépingler';

  @override
  String get feedback_lock_comments => 'Verrouiller les commentaires';

  @override
  String get feedback_unlock_comments => 'Déverrouiller';

  @override
  String get feedback_detail_title => 'Détail';

  @override
  String get feedback_not_found => 'Ce retour n\'existe plus.';

  @override
  String get feedback_pinned_uppercase => 'ÉPINGLÉ';

  @override
  String feedback_edited_suffix(Object date) {
    return ' · modifié $date';
  }

  @override
  String get feedback_no_description => 'Aucune description.';

  @override
  String get feedback_copied => 'Copié';

  @override
  String get feedback_admin_panel => 'Panneau administrateur';

  @override
  String get feedback_status => 'Statut';

  @override
  String get feedback_priority => 'Priorité';

  @override
  String get feedback_pin_to_top => 'Épingler en haut de la liste';

  @override
  String get feedback_team_response => 'Réponse de l\'équipe';

  @override
  String get feedback_technical_info => 'Informations techniques';

  @override
  String get feedback_system => 'Système';

  @override
  String get feedback_device => 'Appareil';

  @override
  String get feedback_created_on => 'Créé le';

  @override
  String get feedback_updated_on => 'Mis à jour le';

  @override
  String get feedback_history => 'Historique';

  @override
  String feedback_created_by(Object name) {
    return 'Créé par $name';
  }

  @override
  String feedback_status_changed(Object status) {
    return 'Statut → $status';
  }

  @override
  String feedback_status_changed_by(Object name, Object status) {
    return 'Statut → $status par $name';
  }

  @override
  String feedback_comments_count(Object count) {
    return 'Commentaires ($count)';
  }

  @override
  String get feedback_sort_comments_tooltip => 'Trier les commentaires';

  @override
  String get feedback_comments_oldest => 'Plus anciens';

  @override
  String get feedback_comments_newest => 'Plus récents';

  @override
  String get feedback_comments_top => 'Plus aimés';

  @override
  String get feedback_no_comments =>
      'Aucun commentaire. Sois le premier à réagir !';

  @override
  String get feedback_official_uppercase => 'OFFICIEL';

  @override
  String get feedback_edited => '(modifié)';

  @override
  String get feedback_reply => 'Répondre';

  @override
  String get feedback_edit_comment => 'Modifier le commentaire';

  @override
  String get feedback_comment => 'Commentaire';

  @override
  String get feedback_delete_confirm_title => 'Supprimer ?';

  @override
  String get feedback_delete_reply_confirm => 'Supprimer ce commentaire ?';

  @override
  String get feedback_delete_comment_confirm =>
      'Supprimer ce commentaire ? Ses réponses seront aussi supprimées.';

  @override
  String get feedback_comments_locked => 'Les commentaires sont verrouillés.';

  @override
  String feedback_reply_to(Object name) {
    return 'Réponse à $name';
  }

  @override
  String get feedback_post_as_official =>
      'Poster en tant que réponse officielle';

  @override
  String get transfer_title => 'Transfert Rapide';

  @override
  String get transfer_ready => 'Prêt pour le transfert';

  @override
  String get transfer_unknown_device => 'Appareil inconnu';

  @override
  String get transfer_receive => 'Recevoir';

  @override
  String get transfer_waiting_for_send => 'Attendre un envoi';

  @override
  String get transfer_send => 'Envoyer';

  @override
  String get transfer_search_for_device => 'Chercher un appareil';

  @override
  String get transfer_searching_devices =>
      'Recherche d\'appareils à proximité...';

  @override
  String get transfer_waiting_for_connection =>
      'En attente d\'une connexion...';

  @override
  String get transfer_tap_receive_or_send => 'Appuyez sur Recevoir ou Envoyer';

  @override
  String transfer_devices_detected(Object count) {
    return 'Appareils détectés ($count)';
  }

  @override
  String get transfer_device => 'Appareil';

  @override
  String get transfer_waiting_for_send_status => 'En attente d\'un envoi...';

  @override
  String get transfer_searching_devices_status => 'Recherche d\'appareils...';

  @override
  String get transfer_receiving => 'Réception en cours...';

  @override
  String get transfer_file_sent => 'Fichier envoyé avec succès !';

  @override
  String get transfer_preparing_file => 'Préparation du fichier...';

  @override
  String get transfer_imported_successfully =>
      'Sauvegarde importée avec succès !';

  @override
  String get transfer_finished => 'Transfert terminé';

  @override
  String get transfer_backup_installed =>
      'La sauvegarde a été installée avec succès sur cet appareil.';

  @override
  String get transfer_receiving_status => 'Réception en cours';

  @override
  String get transfer_stopped => 'Transfert arrêté';

  @override
  String get predication_choose_existing_contact =>
      'Choisir un contact existant';

  @override
  String get predication_new_contact => 'Nouveau contact';

  @override
  String get predication_bible_studies => 'Cours bibliques';

  @override
  String get predication_no_bible_studies => 'Aucun cours biblique';

  @override
  String get predication_no_sessions_recorded => 'Aucune séance enregistrée';

  @override
  String get predication_last_study => 'Dernier cours :';

  @override
  String get predication_next_study => 'Prochain cours :';

  @override
  String get predication_edit_session => 'Modifier la séance';

  @override
  String get predication_add_session_manually =>
      'Ajouter une séance manuellement';

  @override
  String get predication_date_and_time => 'Date et heure';

  @override
  String get predication_no_session => 'Aucune séance';

  @override
  String get predication_new_visits => 'Nouvelles visites';

  @override
  String get predication_no_visits => 'Aucune visite';

  @override
  String get predication_no_visits_recorded => 'Aucune visite enregistrée';

  @override
  String get predication_edit_visit => 'Modifier la visite';

  @override
  String get predication_add_visit_manually =>
      'Ajouter une visite manuellement';

  @override
  String get predication_choose_contact => 'Choisir un contact';

  @override
  String get predication_no_contact_found => 'Aucun contact trouvé.';

  @override
  String get predication_search_name => 'Rechercher un nom';

  @override
  String get predication_future_statuses => 'STATUTS FUTURS';

  @override
  String get predication_auxiliary_pioneer => 'Pionnier Auxiliaire';

  @override
  String get predication_permanent_pioneer => 'Pionnier Permanent';

  @override
  String get predication_special_pioneer => 'Pionnier Spécial';

  @override
  String get predication_start_month => 'Mois de début';

  @override
  String get predication_keep_status => 'Conserver le statut les mois suivants';

  @override
  String get predication_calculate_prorata => 'Calculer au prorata';

  @override
  String get predication_no_service_scheduled =>
      'Aucun service programmé pour le moment.';

  @override
  String get predication_no_visits_in_progress => 'Aucune visite en cours';

  @override
  String get predication_service_year => 'ANNÉE DE SERVICE';

  @override
  String get predication_cancel_service => 'Annuler ce service';

  @override
  String get predication_add_or_edit_territories =>
      'Ajouter ou modifier mes territoires';

  @override
  String get predication_territories => 'Territoires';

  @override
  String get predication_no_territory_created => 'Aucun territoire créé';

  @override
  String get predication_letters_and_qr => 'Courriers & QR';

  @override
  String get predication_no_letters_created => 'Aucun courrier créé';

  @override
  String get predication_delete_letter_qr_title =>
      'Supprimer ce courrier ou ce QR code ?';

  @override
  String predication_delete_letter_qr_content(
    Object firstName,
    Object lastName,
  ) {
    return 'Le courrier ou le QR code avec $firstName $lastName et toutes ses séances seront supprimés. Cette action est irréversible.';
  }

  @override
  String get predication_choose_publication => 'Choisir une publication';

  @override
  String get predication_document_chapter => 'Document / chapitre';

  @override
  String get predication_activity_title => 'Activités de prédication';

  @override
  String get predication_no_activity_today => 'Aucune activité ce jour';

  @override
  String get predication_no_period_today =>
      'Aucune période enregistrée pour cette journée.';

  @override
  String get predication_select_student_hint => 'Sélectionner l\'étudiant...';

  @override
  String get predication_no_student_selected => 'Aucun étudiant sélectionné';

  @override
  String get predication_companions_uppercase => 'COMPAGNONS DE PRÉDICATION';

  @override
  String get predication_add_companion => 'Ajouter un compagnon...';

  @override
  String get predication_no_companion_selected => 'Aucun compagnon sélectionné';

  @override
  String get predication_notes_remarks => 'Notes / Remarques';

  @override
  String get transfer_local_between_devices =>
      'Transférer localement entre appareils';

  @override
  String get playlist_no_downloaded_items =>
      'Aucun élément téléchargé dans cette liste de lecture.';

  @override
  String get predication_select_student => 'Sélectionner un étudiant';

  @override
  String get predication_no_student_found => 'Aucun étudiant trouvé';

  @override
  String get predication_select_people => 'Sélectionner des personnes';

  @override
  String get predication_add_from_contacts => 'Ajouter depuis mes contacts';

  @override
  String get predication_no_person_found => 'Aucune personne trouvée';

  @override
  String predication_bible_study_with(Object name) {
    return 'Cours biblique avec : $name';
  }

  @override
  String get predication_bible_study_with_prefix => 'Cours biblique avec';

  @override
  String get predication_preaching_with => 'Prédication avec';

  @override
  String get predication_activity_comments =>
      'Commentaires ou notes de prédication';

  @override
  String get predication_edit_activity => 'Modifier l\'activité';

  @override
  String get predication_new_activity => 'Nouvelle activité';

  @override
  String get predication_activity_date => 'Date de l\'activité';

  @override
  String get predication_ministry_time => 'TEMPS DANS LE MINISTÈRE';

  @override
  String get predication_bible_studies_given => 'Cours bibliques donnés';

  @override
  String get predication_duration_minutes => 'Durée (minutes)';

  @override
  String get predication_notes_optional => 'Notes (optionnel)';

  @override
  String get predication_visit_notes_hint =>
      'Notes (sujet abordé, ressenti...)';

  @override
  String get predication_delete_session_title => 'Supprimer cette séance ?';

  @override
  String get predication_delete_session_content =>
      'Cette action supprimera cette séance pour cet étudiant. Cette action est irréversible.';

  @override
  String get predication_delete_bible_study_title =>
      'Supprimer ce cours biblique ?';

  @override
  String predication_delete_bible_study_with_name_content(Object name) {
    return 'Le cours avec $name et toutes ses séances seront définitivement supprimés.';
  }

  @override
  String predication_delete_bible_study_content(
    Object firstName,
    Object lastName,
  ) {
    return 'Le cours biblique avec $firstName $lastName et toutes ses séances seront supprimés. Cette action est irréversible.';
  }

  @override
  String get predication_delete_visit_title => 'Supprimer cette visite ?';

  @override
  String get predication_delete_visit_file_title =>
      'Supprimer ce dossier de visite ?';

  @override
  String predication_delete_visit_file_with_name_content(Object name) {
    return 'Le dossier de $name et tout son historique seront définitivement supprimés.';
  }

  @override
  String predication_delete_visit_content(Object firstName, Object lastName) {
    return 'Le dossier de $firstName $lastName et tout son historique seront supprimés.';
  }

  @override
  String predication_last_visit(Object count, Object date) {
    return 'Dernière visite : $date ($count)';
  }

  @override
  String predication_sessions_total_one(Object duration) {
    return 'Total : $duration en 1 séance';
  }

  @override
  String predication_sessions_total_other(Object count, Object duration) {
    return 'Total : $duration en $count séances';
  }

  @override
  String predication_marker_paragraph(Object number) {
    return 'Paragraphe $number';
  }

  @override
  String predication_marker_verse(Object number) {
    return 'Verset $number';
  }

  @override
  String predication_marker_paragraphs_range(Object end, Object start) {
    return 'Paragraphes $start à $end';
  }

  @override
  String predication_marker_verses_range(Object end, Object start) {
    return 'Versets $start à $end';
  }

  @override
  String predication_marker_todo(Object marker) {
    return 'À faire : $marker';
  }

  @override
  String get predication_publication => 'Publication';

  @override
  String get predication_publication_not_downloaded =>
      'Cette publication n\'est pas téléchargée, ou ne contient aucun document.';

  @override
  String predication_start_date_label(Object date) {
    return 'Début : $date';
  }

  @override
  String predication_goal_remaining(Object remaining, Object target) {
    return 'Objectif : $target — reste $remaining';
  }

  @override
  String predication_monthly_goal_remaining(Object remaining, Object target) {
    return 'Objectif du mois : $target — reste $remaining';
  }

  @override
  String predication_annual_goal_remaining(Object remaining, Object target) {
    return 'Objectif annuel : $target — reste $remaining';
  }

  @override
  String get predication_people_to_revisit_count_one => '1 personne à revoir';

  @override
  String predication_people_to_revisit_count_other(Object count) {
    return '$count personnes à revoir';
  }

  @override
  String get predication_active_bible_studies_count_one =>
      '1 cours biblique actif';

  @override
  String predication_active_bible_studies_count_other(Object count) {
    return '$count cours bibliques actifs';
  }

  @override
  String get predication_status => 'Statut';

  @override
  String get predication_this_month => 'Ce mois-ci';

  @override
  String get predication_no_hours_goal =>
      'Aucun objectif d\'heures pour ce statut.';

  @override
  String get predication_goal => 'Objectif';

  @override
  String get predication_achieved => 'Réalisé';

  @override
  String get predication_exceeded => 'Dépassement';

  @override
  String get predication_remaining_for_me => 'Il me reste';

  @override
  String get predication_days_left => 'Jours restants';

  @override
  String get predication_per_day => 'À faire par jour';

  @override
  String get predication_per_month => 'À faire par mois';

  @override
  String get predication_no_name => 'Sans nom';

  @override
  String get predication_outing_count_one => '1 sortie';

  @override
  String predication_outing_count_other(Object count) {
    return '$count sorties';
  }

  @override
  String predication_last_outing_suffix(Object date) {
    return ' · dernière : $date';
  }

  @override
  String get predication_delete_activity_title => 'Supprimer cette activité ?';

  @override
  String get predication_delete_activity_content =>
      'Cette action supprimera cette activité. Cette action est irréversible.';

  @override
  String predication_month_total(Object month, Object total) {
    return '$month - Total : $total';
  }

  @override
  String get predication_week_short => 'Sem.';

  @override
  String predication_total_value(Object value) {
    return 'Total : $value';
  }

  @override
  String predication_entry_summary(Object credit, Object preaching) {
    return 'Prédication : $preaching | Crédit : $credit';
  }

  @override
  String predication_period_title(Object hours, Object number) {
    return 'Période $number : $hours';
  }

  @override
  String predication_credit_line(Object credit) {
    return 'Crédit : $credit';
  }

  @override
  String predication_credit_line_with_notes(Object credit, Object notes) {
    return 'Crédit : $credit | Notes : $notes';
  }

  @override
  String get predication_start_time => 'Heure de début';

  @override
  String get predication_start_time_optional_uppercase =>
      'HEURE DE DÉBUT (OPTIONNEL)';

  @override
  String get predication_all_day => 'Toute la journée';

  @override
  String get predication_remove_time => 'Retirer l\'heure';

  @override
  String get predication_preaching_time_uppercase => 'TEMPS DE PRÉDICATION';

  @override
  String get predication_hours => 'Heures';

  @override
  String get predication_minutes_short => 'Min';

  @override
  String get predication_credit_uppercase => 'CRÉDIT D\'HEURES';

  @override
  String get predication_credit_hours => 'Crédit (h)';

  @override
  String get predication_credit_minutes => 'Crédit (min)';

  @override
  String get predication_unknown => 'Inconnu';

  @override
  String predication_create_named(Object name) {
    return 'Créer « $name »';
  }

  @override
  String get people_search_contact => 'Rechercher un contact';

  @override
  String get people_import_contacts => 'Importer des contacts';

  @override
  String get people_import_from_contacts => 'Importer depuis mes contacts';

  @override
  String get people_edit_contact => 'Modifier le contact';

  @override
  String get people_no_contact_matches =>
      'Aucun contact ne correspond à cette recherche.';

  @override
  String get people_new_manual_contact => 'Nouveau contact manuel';

  @override
  String get people_search_name_hint => 'Rechercher un nom...';

  @override
  String get people_last_name => 'Nom';

  @override
  String get people_phone => 'Téléphone';

  @override
  String get people_email_optional => 'Email (optionnel)';

  @override
  String get people_address_optional => 'Adresse (optionnel)';

  @override
  String get people_linked_contact => 'Contact lié ✓';

  @override
  String get debug_page_title => 'Page Debug';

  @override
  String get debug_databases => 'BASES DE DONNÉES';

  @override
  String get debug_detach_databases => 'Détacher toutes les bases de données';

  @override
  String get debug_delete_catalog_mediator => 'Supprimer Catalog & Mediator';

  @override
  String get debug_logs_diagnostics => 'LOGS & DIAGNOSTIC';

  @override
  String get debug_send_log_file => 'Envoyer le fichier de logs';

  @override
  String get debug_share_log_description =>
      'Partager ou envoyer les logs de l\'application';

  @override
  String get debug_copy_logs => 'Copier les logs';

  @override
  String get debug_copy_log_description =>
      'Copier le texte des logs dans le presse-papier';

  @override
  String get debug_backup_drive => 'SAUVEGARDE & DRIVE';

  @override
  String get debug_export_backup_description =>
      'Générer et exporter le fichier de sauvegarde utilisateur';

  @override
  String get debug_sync_drive => 'Synchroniser / Mettre sur le Drive';

  @override
  String get debug_send_backup_cloud =>
      'Envoyer directement la sauvegarde sur le Cloud';

  @override
  String get debug_databases_detached =>
      'Toutes les bases de données ont été détachées et fermées.';

  @override
  String get debug_databases_deleted =>
      'Bases Catalog et Mediator supprimées avec succès !';

  @override
  String get debug_logs_copied => 'Logs copiés dans le presse-papier.';

  @override
  String get person_status_bible_student => 'Étudiant biblique';

  @override
  String get person_status_unbaptized_publisher => 'Proclamateur non baptisé';

  @override
  String get person_status_baptized_publisher => 'Proclamateur baptisé';

  @override
  String person_status_other(Object statusType) {
    return 'Statut #$statusType';
  }

  @override
  String get person_role_ministerial_servant => 'Assistant ministériel';

  @override
  String get person_role_elder => 'Ancien';

  @override
  String person_role_other(Object roleType) {
    return 'Rôle #$roleType';
  }

  @override
  String person_period_from_to(Object end, Object start) {
    return 'Du $start au $end';
  }

  @override
  String person_period_since(Object date) {
    return 'Depuis le $date';
  }

  @override
  String person_period_until(Object date) {
    return 'Jusqu\'au $date';
  }

  @override
  String get person_dates_not_provided => 'Dates non renseignées';

  @override
  String get person_edit_role => 'Modifier le rôle';

  @override
  String get person_edit_status => 'Modifier le statut';

  @override
  String get person_add_role => 'Ajouter un rôle';

  @override
  String get person_add_status => 'Ajouter un statut';

  @override
  String get person_start_date => 'Date de début';

  @override
  String get person_end_date => 'Date de fin';

  @override
  String get person_leave_empty_hint =>
      'Laisse vide si tu ne connais pas la date.';

  @override
  String get person_delete_role_title => 'Supprimer ce rôle ?';

  @override
  String get person_delete_status_title => 'Supprimer ce statut ?';

  @override
  String get person_delete_contact_title => 'Supprimer ce contact ?';

  @override
  String get person_delete_contact_content =>
      'Cette action est irréversible (cours bibliques et visites associés resteront mais ne seront plus reliés à personne).';

  @override
  String get person_call => 'Appeler';

  @override
  String get person_message => 'Message';

  @override
  String get person_contact_details => 'Coordonnées';

  @override
  String get person_congregation => 'Assemblée';

  @override
  String get congregations_none => 'Aucune assemblée locale';

  @override
  String get person_no_congregation => 'Aucune assemblée';

  @override
  String get person_preaching_together => 'Prédication ensemble';

  @override
  String get person_no_outings_together => 'Aucune sortie ensemble';

  @override
  String get person_add_as_companion_hint =>
      'Ajoute cette personne comme compagnon dans ton rapport';

  @override
  String get person_hours_together_outings_one =>
      'prêchées ensemble • 1 sortie';

  @override
  String person_hours_together_outings_other(Object count) {
    return 'prêchées ensemble • $count sorties';
  }

  @override
  String get person_statuses => 'Statuts';

  @override
  String get person_no_status => 'Aucun statut';

  @override
  String get person_roles => 'Rôles';

  @override
  String get person_no_role => 'Aucun rôle';

  @override
  String get person_end_today => 'Terminer aujourd\'hui';

  @override
  String get profile_title => 'Mon Profil';

  @override
  String get profile_myself => 'Moi';

  @override
  String get profile_prompt =>
      'Cliquez ci-dessous pour renseigner vos informations';

  @override
  String get profile_birth_date => 'Date de Naissance';

  @override
  String get profile_baptism_date => 'Date de Baptême';

  @override
  String get profile_not_provided => 'Non renseignée';

  @override
  String get profile_notes => 'Remarques / Notes';

  @override
  String get profile_email => 'E-mail';

  @override
  String get profile_address => 'Adresse';

  @override
  String profile_baptism_info(Object date) {
    return 'Baptême : $date';
  }

  @override
  String get action_default_uppercase => 'PAR DÉFAUT';

  @override
  String get settings_choose_display => 'Choisir l\'écran d\'affichage';

  @override
  String get settings_open_source_licenses_description =>
      'Afficher les licences open source des plugins de l\'application';

  @override
  String get settings_log_file => 'Fichier log';

  @override
  String get settings_log_file_subtitle => 'Envoyer le fichier log';

  @override
  String get settings_webview_fast_subtitle =>
      'Utilise le WebView Fast pour améliorer les performances du Webview mais peut causer des problèmes de rapidité sur l\'application.';

  @override
  String get settings_display_default_name => 'Écran';

  @override
  String get settings_display_selected => 'Sélectionné';

  @override
  String get settings_cloud_send_delta => 'Envoyer mon delta (Drive)';

  @override
  String get settings_cloud_receive_deltas => 'Récupérer les deltas (Drive)';

  @override
  String get settings_import_delta_file => 'Importer un delta (fichier)';

  @override
  String get settings_export_delta_file => 'Exporter mon delta (fichier)';

  @override
  String get settings_userdata_export_to_jw_library =>
      'Exporter vers JW Library';

  @override
  String get settings_notifications_preaching_report =>
      'Rapport de prédication';

  @override
  String settings_notifications_preaching_report_subtitle(Object hour) {
    return 'Le 1er de chaque mois, $hour';
  }

  @override
  String get notification_daily_text_title => 'Texte du jour';

  @override
  String get notification_read_text => 'Lire le texte';

  @override
  String get notification_read_bible => 'Lire la Bible';

  @override
  String get notification_daily_text_body =>
      'Cliquez ici pour lire le texte du jour';

  @override
  String get notification_bible_reading_title => 'Lecture de la Bible';

  @override
  String get notification_bible_reading_body =>
      'Cliquez ici pour ouvrir la Bible';

  @override
  String get notification_downloads_channel => 'Téléchargements';

  @override
  String get notification_download_progress_description =>
      'Notifications de téléchargement avec progression';

  @override
  String get notification_downloads_complete_channel =>
      'Téléchargements terminés';

  @override
  String get notification_download_complete_description =>
      'Notifications de fin de téléchargement';

  @override
  String get cloud_update_from_cloud => 'Mise à jour depuis le cloud';

  @override
  String get cloud_less_recent_warning =>
      'Le cloud est moins récent que votre appareil.';

  @override
  String get cloud_this_device => 'Cet appareil';

  @override
  String get cloud_importing_backup =>
      'Importation de la sauvegarde depuis Google Drive';

  @override
  String get cloud_sync_success => 'Synchronisation réussie !';

  @override
  String get action_save_backup => 'Enregistrer la sauvegarde';

  @override
  String get releases_all_versions => 'Toutes les versions';

  @override
  String get releases_title => 'Les mises à jour de l\'application';

  @override
  String get releases_filter_version => 'Filtrer par version:';

  @override
  String get label_commentary => 'Commentaires';

  @override
  String get label_medias => 'Médias';

  @override
  String get label_guide => 'Guide de recherche';

  @override
  String get label_footnotes => 'Notes en bas de page';

  @override
  String get label_versions => 'Versions de la Bible';

  @override
  String get predication_stats_title => 'Statistiques';

  @override
  String get predication_program_tab => 'PROGRAMMER';

  @override
  String get predication_status_stop_service =>
      'Proclamateur (Arrêter le service)';

  @override
  String get predication_hours_goal => 'Objectif d\'heures';

  @override
  String get predication_goal_15h => '15 heures';

  @override
  String get predication_goal_30h => '30 heures';

  @override
  String get predication_until_further_notice => 'Jusqu\'à nouvel ordre';

  @override
  String get predication_proportional_adjustment =>
      'Ajuste les heures pour l\'année en cours';

  @override
  String get predication_full_year_600h => 'Année complète (600h)';

  @override
  String get predication_goal_monthly => 'Objectif du mois';

  @override
  String get predication_goal_annual => 'Objectif annuel';

  @override
  String get predication_goal_reached => 'Objectif atteint, bravo !';

  @override
  String get predication_goal_annual_reached =>
      'Objectif annuel atteint, bravo !';

  @override
  String predication_service_year_title(Object end, Object start) {
    return 'Année de service $start-$end';
  }

  @override
  String get predication_total_preaching_credit =>
      'Total (prédication + crédit)';

  @override
  String get predication_monthly_average => 'Moyenne par mois';

  @override
  String get predication_outing_average => 'Moyenne par sortie';

  @override
  String get predication_outings_count => 'Sorties';

  @override
  String get predication_preaching_days_count => 'Jours de prédication';

  @override
  String get predication_annual_projection => 'Projection sur l\'année';

  @override
  String get predication_required_monthly_average =>
      'Moyenne mensuelle requise';

  @override
  String get predication_monthly_hours_title => 'Heures par mois';

  @override
  String get predication_companions_tab_year => 'Année';

  @override
  String get predication_companions_tab_total => 'Total';

  @override
  String get predication_no_companions_recorded =>
      'Aucune prédication avec un compagnon enregistrée.';

  @override
  String get predication_companions_title => 'Avec qui j\'ai prêché';

  @override
  String get predication_bible_studies_and_visits_title =>
      'Cours bibliques et nouvelles visites';

  @override
  String get predication_active_bible_studies => 'Cours bibliques actifs';

  @override
  String get predication_people_to_revisit => 'Personnes à revoir';

  @override
  String get predication_study_hours_annual =>
      'Heures avec un étudiant (année)';

  @override
  String get predication_stats_menu_title => 'Statistiques';

  @override
  String get predication_stats_menu_subtitle =>
      'Heures, moyennes, compagnons de prédication';

  @override
  String get predication_territories_menu_title => 'Territoires';

  @override
  String get predication_letters_menu_title => 'Courriers & QR';

  @override
  String get predication_letters_menu_subtitle =>
      'Lettres à déposer chez les absents, et codes QR';

  @override
  String get predication_forebears_menu_title => 'Forebears';

  @override
  String chronometer_lap(Object number) {
    return 'Tour $number';
  }

  @override
  String get chronometer_lap_button => 'Tour';

  @override
  String get chronometer_start => 'Démarrer';

  @override
  String get attendants_title => 'Assistance Réunion';

  @override
  String get attendants_count_label => 'Nombre de présents';

  @override
  String get action_attendants => 'Accueil';

  @override
  String get workship_no_program_convention =>
      'Pas de programme pour l\'Assemblée Régionale';

  @override
  String get workship_no_program_circuit_br =>
      'Pas de programme pour l\'Assemblée de circonscription avec un représentant de la filiale';

  @override
  String get workship_no_program_circuit_co =>
      'Pas de programme pour l\'Assemblée de circonscription avec le responsable de circonscription';

  @override
  String get people_sort_and_filter => 'Trier et filtrer';

  @override
  String get people_sort_name => 'Nom';

  @override
  String get people_congregation => 'Assemblée';

  @override
  String get people_status => 'Statut';

  @override
  String get people_role => 'Rôle';

  @override
  String get people_sort_status_pioneers_first =>
      'Statut (pionniers en premier)';

  @override
  String get people_sort_role_elders_first => 'Rôle (anciens, assistants…)';

  @override
  String get people_all_congregations => 'Toutes les assemblées';

  @override
  String get people_all_statuses => 'Tous les statuts';

  @override
  String get people_all_pioneers => 'Tous les pionniers';

  @override
  String get people_all_roles => 'Tous les rôles';

  @override
  String get people_pioneers => 'Pionniers';

  @override
  String get people_no_congregation => 'Sans assemblée';

  @override
  String get people_no_status => 'Sans statut';

  @override
  String get people_no_role => 'Sans rôle';

  @override
  String get people_with_role => 'Avec un rôle';

  @override
  String get people_delete_contact => 'Supprimer le contact';

  @override
  String people_delete_contact_confirm(Object name) {
    return 'Voulez-vous vraiment supprimer $name ?';
  }

  @override
  String get people_contact_deleted => 'Contact supprimé.';

  @override
  String get people_delete_multiple => 'Suppression multiple';

  @override
  String people_delete_multiple_confirm(Object count) {
    return 'Voulez-vous supprimer ces $count contact(s) sélectionné(s) ?';
  }

  @override
  String people_contacts_deleted(Object count) {
    return '$count contact(s) supprimé(s).';
  }

  @override
  String people_congregation_of_contacts(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Assemblée des $count contacts',
      one: 'Assemblée du contact',
    );
    return '$_temp0';
  }

  @override
  String people_contacts_imported(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contacts importés.',
      one: '1 contact importé.',
    );
    return '$_temp0';
  }

  @override
  String people_selected_count(Object count) {
    return '$count sélectionné(s)';
  }

  @override
  String get people_no_contact_matches_filters =>
      'Aucun contact ne correspond à ces filtres.';

  @override
  String get people_empty_list =>
      'Aucun contact. Ajoute un frère ou une sœur manuellement,\nou importe-les depuis les contacts de ton téléphone.';

  @override
  String get pdf_import_title => 'Importer un PDF';

  @override
  String get pdf_import_replace_title => 'Remplacer le PDF';

  @override
  String get pdf_import_label_title => 'Titre';

  @override
  String get pdf_import_label_language => 'Langue';

  @override
  String get pdf_import_label_category => 'Catégorie';

  @override
  String get pdf_import_label_subcategory => 'Sous-catégorie';

  @override
  String get pdf_import_subcategory_none => 'Aucune';

  @override
  String get pdf_import_label_year => 'Année';

  @override
  String get pdf_import_year_helper => 'Utilisé pour le tri par année';

  @override
  String get pdf_import_choose_language => 'Choisir une langue';

  @override
  String get pdf_import_error => 'Erreur lors de l\'import du PDF';

  @override
  String get pdf_file_not_found => 'Fichier PDF introuvable';

  @override
  String get pdf_delete_title => 'Supprimer le PDF';

  @override
  String pdf_delete_confirm(Object title) {
    return 'Voulez-vous supprimer « $title » ?';
  }

  @override
  String get note_editor_bold => 'Gras';

  @override
  String get note_editor_italic => 'Italique';

  @override
  String get note_editor_underline => 'Souligné';

  @override
  String get note_editor_spell => 'Correction orthographique';

  @override
  String get note_editor_color => 'Couleur du texte';

  @override
  String get note_editor_default_color => 'Couleur par défaut';

  @override
  String get note_editor_left => 'Aligner à gauche';

  @override
  String get note_editor_center => 'Centrer';

  @override
  String get note_editor_right => 'Aligner à droite';

  @override
  String get note_editor_ul => 'Liste à puces';

  @override
  String get note_editor_ol => 'Liste numérotée';

  @override
  String get note_editor_checklist => 'Liste à cocher';

  @override
  String get note_editor_quote => 'Citation';

  @override
  String get note_editor_undo => 'Annuler';

  @override
  String get note_editor_redo => 'Rétablir';

  @override
  String get note_editor_caps => 'Majuscules (Aa → AA → aa)';

  @override
  String get note_editor_clear => 'Effacer la mise en forme';

  @override
  String get note_editor_outdent => 'Décaler vers la gauche';

  @override
  String get note_editor_indent => 'Décaler vers la droite';

  @override
  String get note_editor_link => 'Lien';

  @override
  String get note_editor_link_url => 'Adresse du lien (https://…)';

  @override
  String get note_editor_remove_link => 'Supprimer le lien';

  @override
  String get note_editor_unlink => 'Retirer le lien';

  @override
  String get note_editor_article => 'Insérer un document';

  @override
  String get note_editor_publication => 'Insérer une publication';

  @override
  String get note_editor_media => 'Insérer une vidéo ou un audio';

  @override
  String get note_editor_image => 'Image';

  @override
  String get note_editor_grid => 'Tableau';

  @override
  String get note_editor_columns => 'Colonnes';

  @override
  String get note_editor_rows => 'Lignes';

  @override
  String get note_editor_insert => 'Insérer';

  @override
  String get note_editor_date => 'Date';

  @override
  String get note_editor_today => 'Aujourd\'hui';

  @override
  String get note_editor_icon => 'Insérer une icône';

  @override
  String get note_editor_icon_name => 'Nom de l\'icône (ex. puzzle-pieces)';

  @override
  String get note_editor_icon_none => 'Aucune icône';

  @override
  String get dialog_identification_title => 'Identification';

  @override
  String get dialog_identification_desc =>
      'Cette identification te permet de retrouver tes retours sur un autre appareil.';

  @override
  String get dialog_identification_error_fields =>
      'Merci de remplir le prénom, le nom et la date de naissance.';

  @override
  String get dialog_identification_error_save =>
      'Impossible d\'enregistrer le profil. Vérifie ta connexion et réessaie.';

  @override
  String get delta_apply_title_one => 'Appliquer le delta';

  @override
  String delta_apply_title_many(Object count) {
    return 'Appliquer $count deltas';
  }

  @override
  String get delta_device_default => 'Appareil';

  @override
  String get delta_full_label => '(complet)';

  @override
  String get delta_conflict_title => 'En cas de conflit :';

  @override
  String get delta_conflict_newest => 'Garder le plus récent';

  @override
  String get delta_conflict_mine => 'Garder ma version';

  @override
  String get delta_conflict_theirs => 'Prendre la version reçue';

  @override
  String get delta_apply_button => 'APPLIQUER';

  @override
  String get delta_applying => 'Application des modifications…';

  @override
  String get delta_applied_title => 'Delta appliqué';

  @override
  String get delta_error_apply => 'Impossible d\'appliquer le delta';

  @override
  String get pitch_plus_2 => '+2 demi-tons au-dessus';

  @override
  String get pitch_plus_1 => '+1 demi-ton au-dessus';

  @override
  String get pitch_normal => 'Pitch normal';

  @override
  String get pitch_minus_1 => '-1 demi-ton en dessous';

  @override
  String get pitch_minus_2 => '-2 demi-tons en dessous';

  @override
  String get territory_delete_confirm_title => 'Supprimer ce territoire ?';

  @override
  String get territory_delete_confirm_message =>
      'Ce territoire sera supprimé. Cette action est irréversible.';

  @override
  String get html_editor_title => 'Éditeur HTML';

  @override
  String get html_editor_placeholder => 'Éditez le HTML ici';

  @override
  String get rear_display_tooltip => 'Afficher sur l\'écran arrière';

  @override
  String get rear_display_sent => 'Envoyé à l\'écran arrière';

  @override
  String get rear_display_test_title => 'Tester l\'écran arrière';

  @override
  String get rear_display_test_subtitle =>
      'Afficher l\'horloge sur l\'écran arrière';

  @override
  String get rear_display_clock_shown =>
      'Horloge affichée sur l\'écran arrière';

  @override
  String get congregation_optional => 'Assemblée (optionnel)';

  @override
  String get congregation_none => 'Aucune';

  @override
  String get attribution_no_studies =>
      'Aucun cours/visite en cours pour l\'instant.';

  @override
  String get congregation_not_found => 'Aucune assemblée trouvée';

  @override
  String get bible_chapters_unavailable => 'Chapitres non disponibles.';

  @override
  String get feedback_priority_label => 'Priorité';

  @override
  String get error_generic => 'Erreur';

  @override
  String get error_loading => 'Erreur de chargement';

  @override
  String get no_results => 'Aucun résultat';

  @override
  String no_definition_found(Object query) {
    return 'Aucune définition trouvée pour « $query ».';
  }

  @override
  String no_wikipedia_found(Object query) {
    return 'Aucun article Wikipédia trouvé pour « $query ».';
  }

  @override
  String publication_filename(Object name) {
    return 'Nom du fichier : $name';
  }

  @override
  String publication_filesize(Object size) {
    return 'Taille : $size';
  }

  @override
  String publication_fileformat(Object format) {
    return 'Format(s) : $format';
  }

  @override
  String get widget_publication => 'Publication';

  @override
  String get widget_publication_desc =>
      'Affiche une publication sur votre écran d\'accueil';

  @override
  String get widget_daily_text => 'Texte du jour';

  @override
  String get widget_daily_text_desc =>
      'Le texte du jour avec le verset biblique';

  @override
  String get widget_meeting => 'Réunions';

  @override
  String get widget_meeting_desc => 'Prochaine réunion et compte à rebours';

  @override
  String get widget_meeting_next => 'Prochaine réunion';

  @override
  String get widget_meeting_midweek => 'Réunion de semaine';

  @override
  String get widget_meeting_weekend => 'Réunion du week-end';

  @override
  String widget_meeting_countdown(Object days) {
    return 'Dans $days jour(s)';
  }

  @override
  String get widget_meeting_today => 'Aujourd\'hui';

  @override
  String get widget_visits_desc =>
      'Les personnes à revoir et leur dernière visite';

  @override
  String get widget_studies_desc => 'Vos cours bibliques en cours';

  @override
  String get widget_reading_desc => 'Votre progression de lecture biblique';

  @override
  String get widget_ministry => 'Service';

  @override
  String get widget_ministry_desc => 'Vos statistiques de service';

  @override
  String get widget_ministry_hours => 'heures';

  @override
  String get widget_ministry_studies => 'études';

  @override
  String get widget_ministry_add_time => '+ Ajouter du temps';

  @override
  String get widget_memorial => 'Mémorial';

  @override
  String get widget_memorial_desc => 'Compte à rebours vers le Mémorial';

  @override
  String widget_memorial_countdown(Object days) {
    return 'Dans $days jour(s)';
  }

  @override
  String get widget_memorial_today => 'C\'est aujourd\'hui !';

  @override
  String get widget_yeartext => 'Texte de l\'année';

  @override
  String get widget_yeartext_desc => 'Le texte de l\'année en cours';

  @override
  String get widget_quick_open => 'Accès rapide';

  @override
  String get widget_quick_open_desc => 'Accès rapide aux fonctions principales';

  @override
  String get widget_quick_bible => 'Bible';

  @override
  String get widget_quick_meetings => 'Réunions';

  @override
  String get widget_quick_media => 'Médias';

  @override
  String get widget_quick_search => 'Rechercher';

  @override
  String get widget_add_to_home => 'Ajouter à l\'écran d\'accueil';

  @override
  String get widget_loading => 'Chargement...';

  @override
  String get widget_page_title => 'Widgets';

  @override
  String get widget_settings_subtitle =>
      'Texte du jour, réunions, verset, Mémorial…';

  @override
  String get widget_help_manual =>
      'Vous pouvez aussi maintenir le doigt sur l\'écran d\'accueil, puis appuyer sur « Widgets ».';

  @override
  String get widget_unsupported =>
      'Les widgets ne sont disponibles que sur mobile.';

  @override
  String get widget_pin_failed => 'Impossible d\'ajouter le widget.';

  @override
  String get widget_memorial_unknown => 'Date non encore annoncée';

  @override
  String get widget_meeting_none => 'Aucune réunion planifiée';

  @override
  String get widget_meeting_none_hint =>
      'Ajoutez votre assemblée dans l\'onglet Réunions';

  @override
  String get widget_reading_none => 'Téléchargez le cahier de la réunion';

  @override
  String get widget_yeartext_none => 'Texte de l\'année indisponible';

  @override
  String get label_hebrew_scriptures => 'Écritures hébraïques';

  @override
  String get label_greek_scriptures => 'Écritures grecques chrétiennes';

  @override
  String get message_jwpub_unofficial_signature_title =>
      'Publication non officielle';

  @override
  String get message_jwpub_unofficial_signature_no_signature =>
      'Cette publication n\'a pas pu être vérifiée comme provenant officiellement de JW. Voulez-vous quand même l\'importer ?';

  @override
  String get message_jwpub_unofficial_signature_invalid =>
      'Cette publication n\'est pas reconnue comme officielle : elle a peut-être été modifiée depuis sa publication d\'origine. Voulez-vous quand même l\'importer ?';

  @override
  String everary_delete_confirm(String name) {
    return 'Delete “$name”? This cannot be undone.';
  }

  @override
  String get everary_field_required => 'Required field';

  @override
  String get everary_save_uppercase => 'SAVE';

  @override
  String get everary_save => 'Save';

  @override
  String get terr_new => 'New territory';

  @override
  String get terr_edit => 'Edit territory';

  @override
  String get terr_number => 'Number';

  @override
  String get terr_name => 'Name or area';

  @override
  String get terr_notes => 'Notes';

  @override
  String get terr_available => 'Available';

  @override
  String terr_out(String date) {
    return 'Checked out since $date';
  }

  @override
  String terr_due(String date) {
    return 'Due $date';
  }

  @override
  String get terr_assignee => 'Assigned to';

  @override
  String get terr_checkout => 'Check out';

  @override
  String get terr_return => 'Mark as returned';

  @override
  String get terr_checkout_date => 'Check-out date';

  @override
  String get terr_due_date => 'Due date';

  @override
  String get terr_returned_date => 'Return date';

  @override
  String get terr_history => 'History';

  @override
  String terr_history_line(String name, String from, String to) {
    return '$name — $from to $to';
  }

  @override
  String terr_history_open(String name, String from) {
    return '$name — since $from';
  }

  @override
  String get terr_map => 'Map';

  @override
  String get terr_all_map => 'All territories map';

  @override
  String get terr_photo_add => 'Add a picture of the map';

  @override
  String get terr_photo_change => 'Change picture';

  @override
  String get terr_photo_remove => 'Remove picture';

  @override
  String get terr_addresses => 'Addresses';

  @override
  String get terr_no_address => 'No address';

  @override
  String get terr_address_new => 'New address';

  @override
  String get terr_address_edit => 'Edit address';

  @override
  String get terr_street => 'Address (number and street)';

  @override
  String get terr_householder => 'Householder name';

  @override
  String get terr_status => 'Status';

  @override
  String get terr_status_todo => 'To do';

  @override
  String get terr_status_absent => 'Not at home';

  @override
  String get terr_status_done => 'Visited';

  @override
  String get terr_status_revisit => 'Return visit';

  @override
  String get terr_status_no => 'Do not call';

  @override
  String terr_progress(String done, String total) {
    return '$done / $total addresses done';
  }

  @override
  String get terr_count_one => '1 address';

  @override
  String terr_count_other(String count) {
    return '$count addresses';
  }

  @override
  String get terr_reset => 'Reset statuses';

  @override
  String get terr_to_visit => 'Create a return visit';

  @override
  String get terr_visit_created => 'Return visit created';

  @override
  String get terr_directions => 'Directions';

  @override
  String get terr_draw => 'Draw area';

  @override
  String get terr_draw_hint => 'Tap the map to place the area points';

  @override
  String get terr_draw_undo => 'Remove last point';

  @override
  String get terr_draw_clear => 'Clear area';

  @override
  String get terr_draw_save => 'Save area';

  @override
  String get terr_map_hint => 'Long press the map to add an address';

  @override
  String get terr_search_place => 'Search a place';

  @override
  String get terr_search_info =>
      'The search sends the typed text to OpenStreetMap.';

  @override
  String get terr_my_location => 'My location';

  @override
  String get terr_location_unavailable => 'Location unavailable';

  @override
  String get terr_not_found => 'Place not found';

  @override
  String get terr_place_on_map => 'Place on map';

  @override
  String get terr_tap_to_place => 'Tap the map where the address is';

  @override
  String get let_new => 'New letter';

  @override
  String get let_templates => 'Letter templates';

  @override
  String get let_template_new => 'New template';

  @override
  String get let_template_name => 'Template name';

  @override
  String get let_template_body => 'Template text';

  @override
  String get let_template_help =>
      'Variables: [name], [address], [date], [verse], [text], [link], [myname]';

  @override
  String get let_template_choose => 'Choose a template';

  @override
  String get let_blank => 'Blank letter';

  @override
  String get let_recipient => 'Recipient';

  @override
  String get let_address => 'Recipient address';

  @override
  String get let_subject => 'Subject';

  @override
  String get let_body => 'Letter';

  @override
  String get let_verse => 'Verse (e.g. John 3:16)';

  @override
  String get let_verse_insert => 'Insert verse text';

  @override
  String get let_verse_not_found => 'Verse not found';

  @override
  String get let_link => 'jw.org link';

  @override
  String get let_qr => 'QR code';

  @override
  String get let_qr_quick => 'Create a QR code';

  @override
  String get let_print => 'Print / PDF';

  @override
  String get let_share_pdf => 'Share as PDF';

  @override
  String get let_status_draft => 'Draft';

  @override
  String get let_status_sent => 'Sent';

  @override
  String get let_status_replied => 'Reply received';

  @override
  String get let_status_follow => 'To follow up';

  @override
  String get let_mark_sent => 'Mark as sent';

  @override
  String get let_mark_replied => 'Reply received';

  @override
  String get let_mark_follow => 'Follow up';

  @override
  String get let_mark_draft => 'Back to draft';

  @override
  String let_sent_on(String date) {
    return 'Sent $date';
  }

  @override
  String get let_all => 'All';

  @override
  String get let_scan_link => 'Scan to learn more';

  @override
  String get let_tpl_visit_name => 'First letter';

  @override
  String get let_tpl_visit_body =>
      'Hello [name],\n\nI am writing because I was not able to meet you at home. I wanted to share an encouraging thought from the Bible with you:\n\n[text] ([verse])\n\nYou will find answers to many questions at [link].\n\nKind regards,\n[myname]';

  @override
  String get let_tpl_comfort_name => 'Comfort';

  @override
  String get let_tpl_comfort_body =>
      'Hello [name],\n\nIn hard times everyone needs comfort. The Bible says:\n\n[text] ([verse])\n\nI hope these words will encourage you.\n\n[myname]';

  @override
  String get let_tpl_invite_name => 'Meeting invitation';

  @override
  String get let_tpl_invite_body =>
      'Hello [name],\n\nYou are warmly invited to attend our meetings. Admission is free and no collections are taken.\n\nLearn more: [link]\n\nSee you soon,\n[myname]';

  @override
  String get theme_label => 'Theme';

  @override
  String get theme_subtitle => 'App colors and style';

  @override
  String get theme_classic => 'Classic';

  @override
  String get theme_new => 'New design';

  @override
  String get theme_sepia => 'Sepia';

  @override
  String get theme_oled => 'OLED black';

  @override
  String get theme_midnight => 'Midnight blue';

  @override
  String get theme_forest => 'Forest';

  @override
  String get theme_rose => 'Dusty rose';

  @override
  String get theme_manage => 'Create and manage themes';

  @override
  String get theme_mine => 'My themes';

  @override
  String get theme_ready => 'Built-in themes';

  @override
  String get theme_new_custom => 'New theme';

  @override
  String get theme_edit => 'Edit theme';

  @override
  String get theme_name => 'Theme name';

  @override
  String get theme_base => 'Base style';

  @override
  String get theme_light_part => 'Light mode';

  @override
  String get theme_dark_part => 'Dark mode';

  @override
  String get theme_accent => 'Accent color';

  @override
  String get theme_background => 'Background';

  @override
  String get theme_surface => 'Cards and dialogs';

  @override
  String get theme_preview => 'Preview';

  @override
  String get theme_preview_text => 'Sample text to check the contrast.';

  @override
  String get theme_apply => 'Use this theme';

  @override
  String get theme_share => 'Export theme';

  @override
  String get theme_import => 'Import a theme';

  @override
  String get theme_import_error => 'This file is not an Everary theme';

  @override
  String get theme_duplicate => 'Duplicate';

  @override
  String get theme_reset_color => 'Original color';

  @override
  String get study_empty => 'No personal study yet.';

  @override
  String get study_section => 'Personal study';

  @override
  String get rp_title => 'Reading plan';

  @override
  String get rp_subtitle => 'Read the Bible at your own pace';

  @override
  String get rp_new => 'New plan';

  @override
  String get rp_empty =>
      'No reading plan yet. Pick a program or create your own.';

  @override
  String get rp_canonical => 'The Bible in one year';

  @override
  String get rp_chrono => 'The Bible in one year, books in chronological order';

  @override
  String get rp_nt => 'Greek Scriptures in six months';

  @override
  String get rp_gospels => 'The Gospels in one month';

  @override
  String get rp_wisdom => 'Psalms and Proverbs in three months';

  @override
  String get rp_custom => 'Custom plan';

  @override
  String get rp_name => 'Plan name';

  @override
  String get rp_from_book => 'From book';

  @override
  String get rp_to_book => 'To book';

  @override
  String get rp_days => 'Number of days';

  @override
  String get rp_start => 'Start date';

  @override
  String get rp_today => 'Today’s reading';

  @override
  String rp_day(String n) {
    return 'Day $n';
  }

  @override
  String get rp_read => 'Read';

  @override
  String get rp_mark => 'Mark as read';

  @override
  String get rp_done => 'Plan completed, well done!';

  @override
  String rp_late(String n) {
    return '$n day(s) behind';
  }

  @override
  String rp_ahead(String n) {
    return '$n day(s) ahead';
  }

  @override
  String get rp_on_time => 'On track';

  @override
  String get rp_active => 'Active plan (notification)';

  @override
  String get rp_set_active => 'Use for the notification';

  @override
  String get rp_restart => 'Restart';

  @override
  String rp_progress(String done, String total) {
    return '$done of $total days';
  }

  @override
  String get rp_no_bible => 'Download a Bible first';

  @override
  String get mem_title => 'Memorization';

  @override
  String get mem_subtitle => 'Learn verses by heart';

  @override
  String get mem_empty => 'Add a verse to learn.';

  @override
  String get mem_add => 'Add a verse';

  @override
  String get mem_reference => 'Reference (e.g. John 3:16)';

  @override
  String get mem_bad_reference => 'Reference not recognized';

  @override
  String mem_review(String n) {
    return 'Review ($n)';
  }

  @override
  String get mem_review_all => 'Review all';

  @override
  String mem_next(String date) {
    return 'Next review: $date';
  }

  @override
  String get mem_due => 'Due now';

  @override
  String get mem_cards => 'Card';

  @override
  String get mem_blanks => 'Fill in the blanks';

  @override
  String get mem_initials => 'First letters';

  @override
  String get mem_show => 'Show answer';

  @override
  String get mem_again => 'Again';

  @override
  String get mem_known => 'I know it';

  @override
  String get mem_finished => 'Review finished!';

  @override
  String get mem_tap_word => 'Tap a blank to reveal the word';

  @override
  String get col_title => 'Study collections';

  @override
  String get col_subtitle => 'Gather verses, texts and links by topic';

  @override
  String get col_new => 'New collection';

  @override
  String get col_name => 'Topic';

  @override
  String get col_description => 'Description';

  @override
  String get col_empty => 'No collection yet.';

  @override
  String get col_entry_empty => 'This collection is empty.';

  @override
  String get col_add_verse => 'Add a verse';

  @override
  String get col_add_text => 'Add a paragraph';

  @override
  String get col_add_link => 'Add a jw.org link (article, video)';

  @override
  String get col_add_note => 'Add one of my notes';

  @override
  String get col_text => 'Text';

  @override
  String get col_link => 'Link';

  @override
  String get col_link_title => 'Title';

  @override
  String get col_source => 'Source';

  @override
  String get col_export => 'Export as PDF';

  @override
  String get col_copy => 'Copy text';

  @override
  String get col_choose => 'Add to which collection?';

  @override
  String get col_added => 'Added to the collection';

  @override
  String get va_title => 'Verse tools';

  @override
  String get va_memorize => 'Memorize';

  @override
  String get va_collect => 'Add to a collection';

  @override
  String get va_image => 'Create an image';

  @override
  String get va_memorized => 'Added to memorization';

  @override
  String get img_title => 'Verse image';

  @override
  String get img_style => 'Style';

  @override
  String get img_square => 'Square';

  @override
  String get img_story => 'Story';

  @override
  String get img_share => 'Share image';

  @override
  String get resume_title => 'Resume reading';

  @override
  String get home_customize => 'Customize home';

  @override
  String get home_customize_hint => 'Drag to reorder, switch off to hide';

  @override
  String get home_banner => 'Banner';

  @override
  String get home_daily => 'Daily text';

  @override
  String get home_resume => 'Resume reading';

  @override
  String get home_articles => 'Articles';

  @override
  String get home_favorites => 'Favorites';

  @override
  String get home_frequent => 'Frequently used';

  @override
  String get home_toolbox => 'Teaching toolbox';

  @override
  String get home_news => 'What’s new';

  @override
  String get home_online => 'Online';

  @override
  String get tts_title => 'Read aloud';

  @override
  String get tts_speed => 'Speed';

  @override
  String get tts_nothing => 'No text to read on this page';

  @override
  String get prep_title => 'Prepare the meetings';

  @override
  String get prep_subtitle => 'The week on one screen';

  @override
  String prep_percent(String n) {
    return '$n% prepared';
  }

  @override
  String get prep_open => 'Open';

  @override
  String get prep_none =>
      'This week’s content is not downloaded. Open the Meetings tab to download it.';

  @override
  String prep_week_total(String n) {
    return 'Week $n% prepared';
  }

  @override
  String get stats_title => 'Study statistics';

  @override
  String get stats_subtitle => 'Reading time, streaks and goal';

  @override
  String get stats_today => 'Today';

  @override
  String get stats_week => 'Last 7 days';

  @override
  String get stats_month => 'Last 30 days';

  @override
  String get stats_streak => 'Current streak';

  @override
  String get stats_best => 'Best streak';

  @override
  String stats_days(String n) {
    return '$n d';
  }

  @override
  String get stats_goal => 'Daily goal';

  @override
  String stats_minutes(String n) {
    return '$n min';
  }

  @override
  String get tm_title => 'Ministry timer';

  @override
  String get tm_subtitle => 'Track your time and add it to the report';

  @override
  String get tm_start => 'Start';

  @override
  String get tm_pause => 'Pause';

  @override
  String get tm_resume => 'Resume';

  @override
  String get tm_finish => 'Finish and add to report';

  @override
  String get tm_discard => 'Discard';

  @override
  String get tm_hours => 'Hours';

  @override
  String get tm_minutes => 'Minutes';

  @override
  String get tm_note => 'Note';

  @override
  String get tm_added => 'Added to the report';

  @override
  String get tm_running => 'Running';

  @override
  String get tm_paused => 'Paused';

  @override
  String get ag_title => 'Schedule';

  @override
  String get ag_subtitle => 'Visits, studies and field service';

  @override
  String get ag_new => 'New appointment';

  @override
  String get ag_kind => 'Type';

  @override
  String get ag_outing => 'Field service';

  @override
  String get ag_visit => 'Return visit';

  @override
  String get ag_study => 'Bible study';

  @override
  String get ag_other => 'Other';

  @override
  String get ag_name => 'Title';

  @override
  String get ag_date => 'Date';

  @override
  String get ag_time => 'Time';

  @override
  String get ag_place => 'Place';

  @override
  String get ag_with => 'With';

  @override
  String get ag_with_pick => 'Pick from my contacts';

  @override
  String get ag_notes => 'Notes';

  @override
  String get ag_reminder => 'Remind me';

  @override
  String get ag_upcoming => 'Upcoming';

  @override
  String get ag_past => 'Past';

  @override
  String get ag_empty => 'No appointment.';

  @override
  String get ag_notifications => '“Who I’m going with” notifications';

  @override
  String get ag_notifications_sub => 'A reminder before each appointment';

  @override
  String get ag_lead => 'Notify me';

  @override
  String get ag_lead_hour => '1 hour before';

  @override
  String get ag_lead_evening => 'The day before at 7 pm';

  @override
  String get ag_lead_both => 'Both';

  @override
  String ag_notif_with(String names) {
    return 'With $names';
  }

  @override
  String get pr_title => 'Presentations';

  @override
  String get pr_subtitle => 'Prepare what to show each person';

  @override
  String get pr_new => 'New presentation';

  @override
  String get pr_person => 'Person';

  @override
  String get pr_topic => 'Topic';

  @override
  String get pr_question => 'Question to ask';

  @override
  String get pr_verse => 'Verse';

  @override
  String get pr_publication => 'Publication or video';

  @override
  String get pr_link => 'jw.org link';

  @override
  String get pr_open_verse => 'Open the verse';

  @override
  String get pr_open_link => 'Show the publication';

  @override
  String get pr_letter => 'Write a letter';

  @override
  String get pr_empty => 'No presentation yet.';

  @override
  String get as_title => 'My assignments';

  @override
  String get as_subtitle => 'Topics, dates, reminders and timer';

  @override
  String get as_new => 'New assignment';

  @override
  String get as_type => 'Type';

  @override
  String get as_reading => 'Bible reading';

  @override
  String get as_initial => 'Starting a conversation';

  @override
  String get as_follow => 'Following up';

  @override
  String get as_disciples => 'Making disciples';

  @override
  String get as_beliefs => 'Explaining your beliefs';

  @override
  String get as_talk => 'Talk';

  @override
  String get as_other => 'Other';

  @override
  String get as_topic => 'Topic';

  @override
  String get as_week => 'Week';

  @override
  String get as_duration => 'Duration (min)';

  @override
  String get as_assistant => 'Assistant';

  @override
  String get as_lesson => 'Lesson';

  @override
  String get as_prep => 'Preparation notes';

  @override
  String as_time(String date, String time) {
    return '$date at $time';
  }

  @override
  String as_around(String time) {
    return 'Your part around $time';
  }

  @override
  String get as_no_congregation =>
      'Set the midweek meeting day and time in your congregation';

  @override
  String get as_timer => 'Timer';

  @override
  String get as_empty => 'No upcoming assignment.';

  @override
  String get as_from_program => 'Pick from the program';

  @override
  String get as_program => 'Midweek meeting timetable';

  @override
  String get as_program_sub => 'Estimated times from this week’s workbook';

  @override
  String get as_program_none => 'This week’s workbook is not downloaded';

  @override
  String as_reminder_body(String date) {
    return 'Assignment on $date';
  }

  @override
  String get an_title => 'Assembly notebook';

  @override
  String get an_subtitle => 'Notes per talk and summary';

  @override
  String get an_new_event => 'New assembly';

  @override
  String get an_event_name => 'Name';

  @override
  String get an_theme => 'Theme';

  @override
  String get an_new_talk => 'New talk';

  @override
  String get an_talk_title => 'Talk title';

  @override
  String get an_speaker => 'Speaker';

  @override
  String get an_notes => 'Notes';

  @override
  String get an_verses => 'Verses (separated by ;)';

  @override
  String get an_empty => 'No assembly yet.';

  @override
  String get an_takeaway => 'What I want to apply';

  @override
  String get lock_title => 'Lock and encryption';

  @override
  String get lock_subtitle => 'Passcode or fingerprint for ministry and notes';

  @override
  String get lock_enable => 'Turn on the lock';

  @override
  String get lock_disable => 'Turn off the lock';

  @override
  String get lock_code => 'Passcode (at least 4 characters)';

  @override
  String get lock_code_again => 'Confirm passcode';

  @override
  String get lock_current => 'Current passcode';

  @override
  String get lock_wrong => 'Wrong passcode';

  @override
  String get lock_mismatch => 'The passcodes do not match';

  @override
  String get lock_short => 'The passcode is too short';

  @override
  String get lock_warning =>
      'Without this passcode the encrypted data is lost for good: nobody can recover it. Keep it somewhere safe.';

  @override
  String get lock_scope =>
      'Encrypted: contacts’ addresses, phones, emails and comments, visit, study and ministry notes, territories, letters, presentations and schedule. Names and your study notes are not encrypted.';

  @override
  String get lock_predication => 'Protect the ministry';

  @override
  String get lock_notes => 'Protect the Personal page and notes';

  @override
  String get lock_biometric => 'Unlock with fingerprint or face';

  @override
  String get lock_now => 'Lock now';

  @override
  String get lock_enter => 'Enter your passcode';

  @override
  String get lock_unlock => 'Unlock';

  @override
  String get lock_working => 'Encrypting…';

  @override
  String get bk_title => 'Automatic backup';

  @override
  String get bk_subtitle => 'Regular copies with history';

  @override
  String get bk_frequency => 'Frequency';

  @override
  String get bk_never => 'Off';

  @override
  String get bk_daily => 'Daily';

  @override
  String get bk_weekly => 'Weekly';

  @override
  String get bk_drive => 'Also upload to Google Drive';

  @override
  String get bk_drive_sub => 'Replaces the Drive backup with the latest copy';

  @override
  String get bk_now => 'Back up now';

  @override
  String get bk_done => 'Backup created';

  @override
  String get bk_failed => 'The backup failed';

  @override
  String get bk_history => 'History';

  @override
  String get bk_empty => 'No backup yet.';

  @override
  String get bk_restore => 'Restore';

  @override
  String get bk_restore_confirm =>
      'Current data will be replaced by this backup. Continue?';

  @override
  String get bk_restored => 'Backup restored';

  @override
  String get bk_local =>
      'Copies stay inside the app: uninstalling Everary deletes them. Export one or turn on Google Drive to keep it elsewhere.';

  @override
  String get bk_export => 'Export';

  @override
  String get qs_title => 'Quick search';

  @override
  String get qs_hint => 'John 3:16, publication, feature…';

  @override
  String get qs_verse => 'Open the verse';

  @override
  String qs_everywhere(String query) {
    return 'Search “$query” everywhere';
  }

  @override
  String get qs_feature => 'Feature';

  @override
  String get prep_resume => 'Continue where I left off';

  @override
  String get rp_six_months => 'Whole Bible in 6 months';

  @override
  String get rp_two_years => 'Whole Bible in 2 years';

  @override
  String get rp_ninety => 'Whole Bible in 90 days';

  @override
  String get rp_hebrew => 'Hebrew Scriptures';

  @override
  String get rp_gospels_acts => 'Gospels and Acts';

  @override
  String get rp_acts => 'Acts of Apostles';

  @override
  String get rp_paul => 'Paul\'s letters';

  @override
  String get rp_letters => 'James to Jude';

  @override
  String get rp_revelation => 'Revelation';

  @override
  String get rp_genesis => 'Genesis';

  @override
  String get rp_pentateuch => 'The first five books';

  @override
  String get rp_history => 'Historical books';

  @override
  String get rp_kings => 'The kings of Israel';

  @override
  String get rp_job => 'Job';

  @override
  String get rp_psalms => 'Psalms';

  @override
  String get rp_proverbs => 'Proverbs, one chapter a day';

  @override
  String get rp_poetry => 'Poetic books';

  @override
  String get rp_major_prophets => 'Major prophets';

  @override
  String get rp_minor_prophets => 'Minor prophets';

  @override
  String get rp_prophets => 'All the prophets';

  @override
  String get rp_mode => 'I choose';

  @override
  String get rp_per_day => 'Chapters per day';

  @override
  String get rp_amount => 'How many';

  @override
  String get rp_personal => 'My Bible reading';

  @override
  String get rp_personal_hint =>
      'Enter the verse you are at, then use “Finish at this verse” while reading.';

  @override
  String get rp_personal_choose => 'Choose the verse';

  @override
  String get rp_personal_ref => 'Verse (e.g. Genesis 3:1)';

  @override
  String get rp_personal_invalid => 'Reference not recognised';

  @override
  String rp_personal_next(String ref) {
    return 'Next reading: $ref';
  }

  @override
  String get rp_finish_here => 'Finish at this verse';

  @override
  String get rp_finish_verse => 'Last verse read';

  @override
  String get mem_suggestions => 'Well-known verses to learn';

  @override
  String get mem_other => 'Others';

  @override
  String get terr_ongoing => 'In progress';

  @override
  String get terr_finished => 'Finished';

  @override
  String get terr_go => 'Go there';

  @override
  String get layout_customize => 'Customize';

  @override
  String get layout_status => 'My status';

  @override
  String get layout_study => 'Personal study';

  @override
  String get layout_notes => 'Notes and tags';

  @override
  String get layout_summary => 'My hours';

  @override
  String get layout_congregation => 'My congregation';

  @override
  String get layout_week => 'Week selector';

  @override
  String get theme_ocean => 'Ocean';

  @override
  String get theme_lavender => 'Lavender';

  @override
  String get theme_sunset => 'Sunset';

  @override
  String get theme_cherry => 'Cherry';

  @override
  String get theme_sand => 'Sand';

  @override
  String get theme_slate => 'Slate';

  @override
  String get theme_coffee => 'Coffee';

  @override
  String get theme_mint => 'Mint';

  @override
  String get theme_night => 'Golden night';

  @override
  String get theme_contrast => 'High contrast';

  @override
  String get theme_paper => 'Paper';

  @override
  String get theme_graphite => 'Graphite';

  @override
  String get theme_bar => 'Top and bottom bars';

  @override
  String get theme_text => 'Text';

  @override
  String get theme_corners => 'Corners';

  @override
  String get theme_default => 'Default';

  @override
  String get theme_corners_square => 'Square';

  @override
  String get theme_corners_round => 'Rounded';

  @override
  String get theme_corners_very => 'Very rounded';

  @override
  String get theme_font => 'Font';

  @override
  String get theme_font_reading => 'Reading';

  @override
  String get tts_voice => 'Reading voice';

  @override
  String get tts_voice_subtitle => 'The voice used when a text has no audio';

  @override
  String get tts_voice_default => 'System voice';

  @override
  String tts_voice_number(String n) {
    return 'Voice $n';
  }

  @override
  String get tts_no_voice =>
      'No voice installed for this language. Add one in your device settings.';

  @override
  String get tts_sample => 'This is the voice that will read your texts.';

  @override
  String get mem_quiz => 'Quiz';

  @override
  String get mem_quiz_question => 'Which verse is this?';

  @override
  String get mem_next_card => 'Next';

  @override
  String get mem_good => 'Correct!';

  @override
  String mem_wrong(String ref) {
    return 'It was $ref';
  }

  @override
  String get layout_reading => 'Bible reading';

  @override
  String get w_reading_title => 'Bible reading';

  @override
  String get w_reading_desc => 'The next passage to read, one tap away';

  @override
  String get w_reading_none => 'Choose a reading plan';

  @override
  String get let_optional => 'optional';

  @override
  String get ag_other_name => 'Other name';

  @override
  String get quiz_easy => 'Easy';

  @override
  String get quiz_medium => 'Medium';

  @override
  String get quiz_hard => 'Hard';

  @override
  String get quiz_mine => 'My verses';

  @override
  String quiz_score(String good, String total) {
    return '$good right out of $total';
  }

  @override
  String get quiz_empty => 'Download a Bible or add verses to memorize.';

  @override
  String get qs_person => 'Person';

  @override
  String get qs_tag => 'Tag';

  @override
  String get qs_note => 'Note';

  @override
  String get qs_category => 'Publications';

  @override
  String get qs_recent => 'Recent search';

  @override
  String get qs_clear => 'Clear search history';

  @override
  String get prep_show_all => 'Expand all';

  @override
  String get prep_hide_all => 'Collapse all';

  @override
  String get tts_preparing => 'Preparing audio…';

  @override
  String get tts_listen => 'Read aloud';

  @override
  String get col_missing => 'This item no longer exists.';

  @override
  String get col_remove => 'Remove from collection';

  @override
  String get col_copied => 'Text copied';

  @override
  String get plan_title => 'Personal study plans';

  @override
  String get plan_subtitle =>
      'Articles, videos and verses to study, ticked off as you go';

  @override
  String get plan_new => 'Study plan';

  @override
  String get plan_empty =>
      'Create a plan, then add articles, videos or verses. The “Add to a collection” menu also works with your plans.';

  @override
  String get plan_add_article => 'An article';

  @override
  String get plan_add_media => 'A video or audio';

  @override
  String get plan_schedule => 'Schedule a date';

  @override
  String plan_planned(String date) {
    return 'Planned for $date';
  }

  @override
  String get history_reopen_impossible =>
      'Open this article again from JW Documents.';

  @override
  String get bk_destination => 'Save to';

  @override
  String get bk_on_device => 'This device';

  @override
  String get bk_drive_info =>
      'The latest backup is sent to Google Drive; no copy is kept on the device.';

  @override
  String get bk_restore_drive => 'Restore from Google Drive';

  @override
  String get label_video => 'Video';

  @override
  String get label_audio_description => 'Audio description';

  @override
  String get label_songs => 'Songs';

  @override
  String get col_share_file => 'Share with Everary';

  @override
  String get col_import => 'Import';

  @override
  String get col_imported => 'Collection added';

  @override
  String get col_import_error => 'This file is not an Everary collection';

  @override
  String prep_weekly_reading(String passage) {
    return 'Lecture hebdomadaire : $passage';
  }

  @override
  String get prep_reminder_title => 'Prepare for the meeting';

  @override
  String get prep_reminder_subtitle =>
      'The evening before at 7 pm, if preparation is not finished';

  @override
  String get prep_reminder_no_days =>
      'Set your congregation\'s meeting days to get this reminder';

  @override
  String prep_reminder_body(String meeting, String percent) {
    return '$meeting tomorrow: $percent% prepared';
  }

  @override
  String get col_reorder => 'Reorder';

  @override
  String get perso_section_appearance => 'Appearance';

  @override
  String get perso_section_lists => 'Lists';

  @override
  String get perso_section_navigation => 'Navigation';

  @override
  String get perso_section_pages => 'Page sections';

  @override
  String get perso_reduce_motion => 'Reduce animations';

  @override
  String get perso_file_size => 'Show file sizes';

  @override
  String get perso_year_symbol => 'Show year and symbol';

  @override
  String get perso_tile_size => 'Tile size';

  @override
  String get perso_tile_title_lines => 'Tile title lines';

  @override
  String get perso_home_dividers => 'Lines between sections';

  @override
  String get perso_resume_count => 'Readings to resume';

  @override
  String get perso_nav_labels => 'Bottom bar labels';

  @override
  String get perso_reset => 'Reset personalisation';

  @override
  String get perso_title => 'Personalisation';

  @override
  String get perso_subtitle => 'Startup, sizes, pages and links';

  @override
  String get perso_start_tab => 'Tab opened at startup';

  @override
  String get perso_text_size => 'App text size';

  @override
  String get perso_thumbnail_size => 'Thumbnail size';

  @override
  String get perso_notes_count => 'Notes shown on the Personal page';

  @override
  String get perso_tags_count => 'Categories shown on the Personal page';

  @override
  String get featured_title => 'Featured';

  @override
  String get featured_recent => 'Recently Featured';

  @override
  String get settings_show_search_tab => 'Show the Search tab';

  @override
  String get settings_show_search_tab_subtitle =>
      'Adds a “Search” tab after “Personal”';

  @override
  String get set_cat_appearance => 'Appearance';

  @override
  String get set_cat_appearance_sub => 'Theme, colors, text, thumbnails';

  @override
  String get set_cat_navigation => 'Home and navigation';

  @override
  String get set_cat_navigation_sub => 'Startup, tabs, rotation, exit';

  @override
  String get set_cat_reading => 'Reading';

  @override
  String get set_cat_reading_sub => 'Document display, descriptions, voice';

  @override
  String get set_cat_media => 'Audio and video';

  @override
  String get set_cat_media_sub => 'Speed, subtitles, playlists, screens';

  @override
  String get set_cat_languages => 'Languages';

  @override
  String get set_cat_languages_sub => 'App and library';

  @override
  String get set_cat_notifications => 'Notifications';

  @override
  String get set_cat_notifications_sub => 'Reminders and downloads';

  @override
  String get set_cat_network => 'Downloads and network';

  @override
  String get set_cat_network_sub => 'Mobile data, offline mode';

  @override
  String get set_cat_data => 'Backup and data';

  @override
  String get set_cat_data_sub => 'Cloud, import, export, automatic backup';

  @override
  String get set_cat_tools => 'Security and tools';

  @override
  String get set_cat_tools_sub => 'Lock, widgets';

  @override
  String get set_cat_storage => 'Storage and diagnostics';

  @override
  String get set_cat_storage_sub => 'Cache, log file';

  @override
  String get set_cat_about => 'About';

  @override
  String get set_cat_about_sub => 'Version, legal notices';

  @override
  String get set_text_size => 'Document text size';

  @override
  String get set_keep_screen_on => 'Keep the screen on';

  @override
  String get set_confirm_quit => 'Confirm before quitting';

  @override
  String get set_orientation => 'Screen rotation';

  @override
  String get set_orientation_auto => 'Automatic';

  @override
  String get set_orientation_portrait => 'Portrait';

  @override
  String get set_orientation_landscape => 'Landscape';

  @override
  String get set_video_speed => 'Video speed';

  @override
  String get set_audio_speed => 'Audio speed';

  @override
  String get set_subtitles => 'Subtitles by default';

  @override
  String get set_search => 'Search settings';

  @override
  String get set_seek_back => 'Rewind button step';

  @override
  String get set_seek_forward => 'Forward button step';

  @override
  String get set_sleep_timer => 'Sleep timer';

  @override
  String set_sleep_until(String time) {
    return 'Stops at $time';
  }

  @override
  String get set_greeting => 'Greeting on Home';

  @override
  String get set_hello_day => 'Hello';

  @override
  String get set_hello_evening => 'Good evening';

  @override
  String get set_accent => 'Accent color';

  @override
  String get set_default => 'Default';

  @override
  String get set_layout => 'Document layout';

  @override
  String get set_hide_par_numbers => 'Hide paragraph numbers';

  @override
  String get set_hide_images => 'Hide illustrations';

  @override
  String get set_dim_images => 'Dim images in dark mode';

  @override
  String get set_video_loop => 'Video repeat';

  @override
  String get set_audio_loop => 'Audio repeat';

  @override
  String get set_loop_one => 'Current track';

  @override
  String get set_loop_all => 'Whole list';

  @override
  String get set_video_volume => 'Video volume';

  @override
  String get set_audio_volume => 'Audio volume';

  @override
  String get set_meeting_times => 'Times in the Life and Ministry meeting';

  @override
  String get common_reset => 'Reset';

  @override
  String get hub_sign_in => 'Sign in with JW Hub';

  @override
  String get hub_sign_in_subtitle => 'Profile, events and documents';

  @override
  String get hub_session_expired => 'Session expired: tap to sign in again';

  @override
  String get note_open_full_screen => 'Open note full screen';

  @override
  String get fb_new_bug => 'New bug report';

  @override
  String get fb_new_suggestion => 'New suggestion';

  @override
  String get fb_new_reply => 'New reply';

  @override
  String get fb_new_comment => 'New comment';

  @override
  String get fb_new_like => 'New like';

  @override
  String get fb_new_comment_like => 'Like on a comment';

  @override
  String get section_main => 'Main publications';

  @override
  String get section_organize => 'Arrange sections';

  @override
  String get notif_alert_title => 'New jw.org alert';

  @override
  String get notif_article_title => 'Nouvel article sur jw.org';

  @override
  String get va_second_screen => 'Afficher sur le second écran';

  @override
  String get va_second_screen_off => 'Retirer le verset du second écran';

  @override
  String get settings_auto_verse_display =>
      'Afficher automatiquement les versets consultés';

  @override
  String get notif_news_title => 'New on jw.org';

  @override
  String get notif_alert_setting => 'jw.org alerts';

  @override
  String get notif_alert_setting_sub =>
      'Be told about a new alert, even when the app is closed (Android)';

  @override
  String get notif_news_setting => 'What\'s new';

  @override
  String get notif_news_setting_sub =>
      'Be told about new content on jw.org, even when the app is closed (Android)';

  @override
  String get notif_forum_setting => 'Suggestions and bugs';

  @override
  String get notif_forum_setting_sub => 'New feedback, replies and likes';

  @override
  String get ag_lead_day => '24 h before';

  @override
  String get ag_lead_week => '1 week before';

  @override
  String get notif_events => 'Events';

  @override
  String get map_title => 'Map';

  @override
  String get map_halls => 'Kingdom Halls';

  @override
  String get map_north => 'Point north';

  @override
  String get map_geocode_title => 'Place addresses';

  @override
  String get map_geocode_info =>
      'To place brothers and sisters and halls on the map, their addresses are sent to the OpenStreetMap search service. Names are not sent.';

  @override
  String get terr_finished_list => 'Completed territories';

  @override
  String get terr_none_finished => 'No completed territory';

  @override
  String get feedback_new_badge => 'NEW';

  @override
  String get report_nwp_missing => 'NW Publisher is not installed';

  @override
  String get message_publication_import_needed =>
      'This publication is not available online. Import it from a file.';

  @override
  String get search_global => 'Global search';

  @override
  String get day_today => 'Today';

  @override
  String get day_tomorrow => 'Tomorrow';

  @override
  String day_in(String days) {
    return 'In $days days';
  }

  @override
  String get cal_add => 'Add to my calendar';

  @override
  String get cal_add_meetings => 'Add meetings to calendar';

  @override
  String get map_nearby => 'Around me';

  @override
  String map_unplaced(String count) {
    return 'Addresses not found: $count';
  }

  @override
  String get home_week => 'My week';

  @override
  String home_prepared(String percent) {
    return '$percent% prepared';
  }

  @override
  String get action_call => 'Call';

  @override
  String get video_latest_none => 'No new video available';

  @override
  String get video_watch_now => 'Watch now';

  @override
  String get map_style_title => 'Type de carte';

  @override
  String get map_style_standard => 'Plan';

  @override
  String get map_style_relief => 'Relief';

  @override
  String get map_style_cycle => 'Vélo';

  @override
  String get map_style_satellite => 'Satellite (France)';

  @override
  String get map_dark_title => 'Carte sombre';

  @override
  String get map_dark_auto => 'Comme l\'application';

  @override
  String get map_dark_on => 'Toujours';

  @override
  String get map_dark_off => 'Jamais';

  @override
  String get map_see_more => 'Voir plus';

  @override
  String get map_search_label => 'Adresse ou lieu';

  @override
  String get map_search_unreachable =>
      'OpenStreetMap ne répond pas. Vérifiez la connexion puis réessayez.';

  @override
  String map_placing(String count) {
    return 'Placement de $count adresses sur la carte…';
  }

  @override
  String get cong_refresh_all => 'Tout actualiser';

  @override
  String get contacts_refresh => 'Actualiser depuis les contacts';

  @override
  String contacts_refresh_done(String count) {
    return 'Fiches mises à jour : $count';
  }

  @override
  String get agenda_open_hub => 'Ouvrir JW Hub';

  @override
  String get notif_update_title => 'Mise à jour d’Everary';

  @override
  String notif_update_body(String version) {
    return 'La version $version est disponible';
  }

  @override
  String get notif_update_setting => 'Mises à jour de l’application';

  @override
  String get notif_update_setting_sub =>
      'Être prévenu d’une nouvelle version, même application fermée';

  @override
  String get notif_background_title => 'Vérification application fermée';

  @override
  String get notif_background_never =>
      'Pas encore effectuée. Autorisez l\'application à travailler en arrière-plan.';

  @override
  String notif_background_last(String date) {
    return 'Dernière vérification : $date';
  }

  @override
  String get notif_background_allow => 'Autoriser';

  @override
  String get search_verse_cited => 'Cité dans les publications';

  @override
  String get fb_to_test => 'À tester : est-ce réglé ?';

  @override
  String fb_to_test_body(String title) {
    return '« $title » est en test. Dites-nous en commentaire si c\'est résolu ou non.';
  }

  @override
  String get search_history_remove =>
      'Retirer cette recherche de l\'historique ?';

  @override
  String get let_show_recipient => 'Indiquer un destinataire';

  @override
  String get let_add_verse => 'Ajouter un verset';

  @override
  String get label_other_songs => 'Autres cantiques';
}
