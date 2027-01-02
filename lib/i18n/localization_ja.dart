// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'localization.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get search_hint => '検索...';

  @override
  String get action_about => '情報';

  @override
  String get action_accept => '受け入れる';

  @override
  String get action_accept_uppercase => '受け入れる';

  @override
  String get action_add => '追加';

  @override
  String get action_add_a_note => 'メモを追加';

  @override
  String get action_add_a_tag => 'タグを追加';

  @override
  String get action_add_from_camera => '写真や動画を撮影して追加';

  @override
  String get action_add_from_files => 'ファイルを追加';

  @override
  String get action_add_from_photos => '撮影済みの写真や動画を追加';

  @override
  String get action_add_playlist => 'プレイリストを追加';

  @override
  String get action_add_to_playlist => 'プレイリストに追加';

  @override
  String get action_add_to_playlist_uppercase => 'プレイリストに追加';

  @override
  String get action_add_uppercase => '追加';

  @override
  String get action_allow => '許可';

  @override
  String get action_ask_me_again_later => '後で確認する';

  @override
  String get action_ask_me_again_later_uppercase => '後で確認する';

  @override
  String get action_back => '戻る';

  @override
  String get action_backup_and_restore => 'バックアップと復元';

  @override
  String get action_backup_create => 'バックアップを作成';

  @override
  String get action_bookmark => 'ブックマーク';

  @override
  String get action_bookmark_replace => 'ブックマークを移動';

  @override
  String get action_bookmark_uppercase => 'ブックマーク';

  @override
  String get action_bookmarks => 'ブックマーク';

  @override
  String get action_books => '聖書の各書';

  @override
  String get action_cancel => 'キャンセル';

  @override
  String get action_cancel_uppercase => 'キャンセル';

  @override
  String get action_change_color => '色を変更';

  @override
  String get action_chapters => '章';

  @override
  String get action_chapters_uppercase => '章';

  @override
  String get action_chronometer => 'ストップウォッチ';

  @override
  String get action_check => '確認';

  @override
  String get action_clear => 'クリア';

  @override
  String get action_clear_cache => 'キャッシュをクリア';

  @override
  String get action_clear_selection => '全て選択を解除';

  @override
  String get action_close => '閉じる';

  @override
  String get action_close_upper => '閉じる';

  @override
  String get action_collapse => '折り畳む';

  @override
  String get action_contents => '目次';

  @override
  String get action_continue => '続ける';

  @override
  String get action_continue_uppercase => '続ける';

  @override
  String get action_copy => 'コピー';

  @override
  String get action_copy_uppercase => 'コピー';

  @override
  String get action_copy_lyrics => '歌詞をコピー';

  @override
  String get action_copy_subtitles => '字幕をコピー';

  @override
  String get action_create => '作成';

  @override
  String get action_create_a_playlist => 'プレイリストを作成';

  @override
  String get action_create_a_playlist_uppercase => 'プレイリストを作成';

  @override
  String get action_customize => 'カスタマイズ';

  @override
  String get action_customize_uppercase => 'カスタマイズ';

  @override
  String get action_decline => '受け入れない';

  @override
  String get action_decline_uppercase => '受け入れない';

  @override
  String get action_define => '辞書';

  @override
  String get action_define_uppercase => '辞書';

  @override
  String get action_delete => '削除';

  @override
  String get action_delete_all => '全て削除';

  @override
  String get action_delete_all_media => '全てのメディア';

  @override
  String get action_delete_all_media_uppercase => '全てのメディア';

  @override
  String get action_delete_audio => '朗読版を削除';

  @override
  String action_delete_item(Object name) {
    return '$nameを削除する';
  }

  @override
  String get action_delete_media_from_this_publication => 'この出版物のメディア';

  @override
  String get action_delete_media_from_this_publication_uppercase =>
      'この出版物のメディア';

  @override
  String get action_delete_note => 'メモを削除する';

  @override
  String get action_delete_publication => '削除する';

  @override
  String get action_delete_publication_media => '出版物とメディアを削除';

  @override
  String get action_delete_publication_media_uppercase => '出版物とメディアを削除';

  @override
  String get action_delete_publication_only => '出版物のみ削除';

  @override
  String get action_delete_publication_only_uppercase => '出版物のみ削除';

  @override
  String action_delete_publications(Object count) {
    return '$count個を削除する';
  }

  @override
  String get action_delete_uppercase => '削除';

  @override
  String get action_deselect_all => '全ての選択を解除';

  @override
  String get action_discard => '破棄';

  @override
  String get action_display_furigana => 'ふりがなを表示';

  @override
  String get action_display_pinyin => 'ピンインを表示';

  @override
  String get action_display_menu => 'メニューを表示';

  @override
  String get action_display_yale => 'エール式ローマ字を表示';

  @override
  String get action_do_not_show_again => '次回からは表示しない';

  @override
  String get action_done => '完了';

  @override
  String get action_done_uppercase => '完了';

  @override
  String get action_download => 'ダウンロード';

  @override
  String get action_download_all => '全てダウンロード';

  @override
  String get action_download_all_uppercase => '全てダウンロード';

  @override
  String get action_download_audio => '朗読版をダウンロード';

  @override
  String action_download_audio_size(Object size) {
    return '朗読版（$size）をダウンロード';
  }

  @override
  String get action_download_bible => '聖書をダウンロード';

  @override
  String get action_download_media => 'メディアをダウンロード';

  @override
  String action_download_publication(Object title) {
    return '「$title」をダウンロードする';
  }

  @override
  String get action_download_supplemental_videos => '補足動画をダウンロード';

  @override
  String get action_download_uppercase => 'ダウンロード';

  @override
  String action_download_video(Object option, Object size) {
    return '$option ($size)をダウンロード';
  }

  @override
  String get action_download_videos => '動画をダウンロード';

  @override
  String get action_duplicate => 'コピー';

  @override
  String get action_edit => '編集';

  @override
  String get action_edit_uppercase => '編集';

  @override
  String get action_enter => '決定';

  @override
  String get action_enter_uppercase => '決定';

  @override
  String get action_expand => '展開する';

  @override
  String get action_export => 'エクスポート';

  @override
  String get action_favorites_add => 'お気に入りに追加';

  @override
  String get action_favorites_remove => 'お気に入りから削除';

  @override
  String get action_full_screen => '全画面';

  @override
  String get action_full_screen_exit => '全画面を終了する';

  @override
  String get action_keep_system_bars => 'Conserver les barres système';

  @override
  String get action_go_to_playlist => 'プレイリストへ移動する';

  @override
  String get action_go_to_publication => '出版物を見る';

  @override
  String get action_got_it => '了解';

  @override
  String get action_got_it_uppercase => '了解';

  @override
  String get action_hide => '隠す';

  @override
  String get action_highlight => 'ハイライト';

  @override
  String get action_history => '履歴';

  @override
  String get action_import_anyway => 'OK';

  @override
  String get action_import_file => 'ファイルをインポート';

  @override
  String get action_import_publication => '出版物をインポート';

  @override
  String get action_import_playlist => 'プレイリストをインポート';

  @override
  String get action_just_once => '今回のみ';

  @override
  String get action_just_once_uppercase => '今回のみ';

  @override
  String get action_keep_editing => '編集を続ける';

  @override
  String get action_languages => '言語';

  @override
  String get action_later => '後で';

  @override
  String get action_learn_more => 'もっと詳しく';

  @override
  String get action_make_available_offline => 'デバイスに保存';

  @override
  String get action_media_minimize => '最小化する';

  @override
  String get action_media_restore => '再表示する';

  @override
  String get action_more_songs => '他の曲';

  @override
  String get action_navigation_menu_close => 'ナビゲーション・メニューを閉じる';

  @override
  String get action_navigation_menu_open => 'ナビゲーション・メニューを開く';

  @override
  String get action_new_note_in_this_tag => 'このタグで新しいメモを作成';

  @override
  String get action_new_tag => '新規タグ';

  @override
  String get action_next => '次へ';

  @override
  String get action_no => 'いいえ';

  @override
  String get action_note_minimize => 'メモを最小化';

  @override
  String get action_note_restore => 'メモを再表示';

  @override
  String get action_ok => 'OK';

  @override
  String get action_open => '開く';

  @override
  String get action_open_in => '開く';

  @override
  String get action_open_in_jworg => 'JW.ORGで開く';

  @override
  String get action_open_in_online_library => 'オンライン・ライブラリーで開く';

  @override
  String get action_open_in_share => 'リンクをシェア';

  @override
  String get action_open_in_share_file => 'ファイルをシェア';

  @override
  String get action_open_uppercase => '開く';

  @override
  String get action_outline_of_contents => '概要';

  @override
  String get action_outline_of_contents_uppercase => '概要';

  @override
  String get action_pause => '一時停止';

  @override
  String get action_personal_data_backup => 'バックアップを作成';

  @override
  String get action_personal_data_backup_internal => '更新前のデータもバックアップ';

  @override
  String get action_personal_data_backup_internal_uppercase => '更新前のデータもバックアップ';

  @override
  String get action_personal_data_backup_uppercase => 'バックアップを作成';

  @override
  String get action_personal_data_backup_what_i_have_now =>
      '端末に今あるデータだけをバックアップ';

  @override
  String get action_personal_data_backup_what_i_have_now_uppercase =>
      '端末に今あるデータだけをバックアップ';

  @override
  String get action_personal_data_delete_backup => 'バックアップを削除';

  @override
  String get action_personal_data_delete_backup_uppercase => 'バックアップを削除';

  @override
  String get action_personal_data_do_not_backup => 'バックアップを作成しない';

  @override
  String get action_personal_data_do_not_backup_uppercase => 'バックアップを作成しない';

  @override
  String get action_personal_data_keep_current => '端末に今あるデータだけで続行';

  @override
  String get action_personal_data_keep_current_uppercase => '端末に今あるデータだけで続行';

  @override
  String get action_personal_data_restore_internal_backup => 'バックアップを復元';

  @override
  String get action_personal_data_restore_internal_backup_uppercase =>
      'バックアップを復元';

  @override
  String get action_play => '再生';

  @override
  String get action_play_all => '全て再生';

  @override
  String get action_play_audio => '朗読版を再生';

  @override
  String get action_play_downloaded => 'ダウンロード済みのものだけを再生する';

  @override
  String get action_play_this_track_only => '1曲のみ再生';

  @override
  String get action_playlist_end_continue => '次を再生';

  @override
  String get action_playlist_end_freeze => '一時停止';

  @override
  String get action_playlist_end_stop => '停止';

  @override
  String get action_previous => '戻る';

  @override
  String get action_reading_mode => '閲覧モード';

  @override
  String get action_hide_highlights => 'ハイライトを非表示';

  @override
  String get action_refresh => '更新';

  @override
  String get action_refresh_uppercase => '更新';

  @override
  String get action_remove => '削除';

  @override
  String action_remove_audio_size(Object size) {
    return '朗読版（$size）を削除';
  }

  @override
  String get action_remove_from_device => 'デバイスから削除';

  @override
  String get action_remove_supplemental_videos => '補足動画を削除';

  @override
  String get action_remove_tag => 'タグを削除する';

  @override
  String get action_remove_uppercase => '削除';

  @override
  String action_remove_video_size(Object size) {
    return '動画（$size）を削除';
  }

  @override
  String get action_remove_videos => '動画を削除';

  @override
  String get action_rename => '名前の変更';

  @override
  String get action_rename_uppercase => '名前の変更';

  @override
  String get action_reopen_second_window => 'もう一度開く';

  @override
  String get action_replace => '移動';

  @override
  String get action_reset => 'リセット';

  @override
  String get action_reset_uppercase => 'リセット';

  @override
  String get action_reset_today_uppercase => '今日';

  @override
  String get action_restore => '復元';

  @override
  String get action_restore_a_backup => 'バックアップを復元';

  @override
  String get action_restore_uppercase => '復元';

  @override
  String get action_retry => '再試行';

  @override
  String get action_retry_uppercase => '再試行';

  @override
  String get action_save_image => '画像を保存';

  @override
  String get action_search => '検索';

  @override
  String get action_search_uppercase => '検索';

  @override
  String get action_see_all => '全て見る';

  @override
  String get action_select => '選択';

  @override
  String get action_select_all => '全て選択';

  @override
  String get action_settings => '設定';

  @override
  String get action_settings_uppercase => '設定';

  @override
  String get action_share => '共有';

  @override
  String get action_share_uppercase => '共有';

  @override
  String get action_share_image => '画像を共有';

  @override
  String get action_shuffle => 'シャッフル';

  @override
  String get action_show_lyrics => '歌詞を表示';

  @override
  String get action_show_subtitles => '字幕を表示';

  @override
  String get action_sort_by => '並べ替える';

  @override
  String get action_stop_download => 'ダウンロードの中止';

  @override
  String get action_stop_trying => '中止';

  @override
  String get action_stop_trying_uppercase => '中止';

  @override
  String get action_stream => 'ストリーミング';

  @override
  String get action_text_settings => '文字サイズ';

  @override
  String get action_translations => '他の翻訳';

  @override
  String get action_trim => 'トリミング';

  @override
  String get action_try_again => '再試行';

  @override
  String get action_try_again_uppercase => '再試行';

  @override
  String get action_ungroup => '分割';

  @override
  String get action_update => '更新';

  @override
  String get action_update_all => '全て更新';

  @override
  String action_update_audio_size(Object size) {
    return '朗読版（$size）を更新';
  }

  @override
  String action_update_video_size(Object size) {
    return '動画（$size）を更新';
  }

  @override
  String get action_view_mode_image => '印刷版を表示';

  @override
  String get action_view_mode_text => 'テキストを表示';

  @override
  String get action_view_picture => '画像を見る';

  @override
  String get action_view_source => '元のビデオに戻る';

  @override
  String get action_view_text => '文章を表示';

  @override
  String get action_volume_adjust => '音量調整';

  @override
  String get action_volume_mute => 'ミュート';

  @override
  String get action_volume_unmute => 'ミュート解除';

  @override
  String get action_yes => 'はい';

  @override
  String get label_additional_reading => 'さらに読む';

  @override
  String label_all_notes(Object count) {
    return '$count個のメモ';
  }

  @override
  String label_all_tags(Object count) {
    return '$count個のタグ';
  }

  @override
  String get label_all_types => '全種類';

  @override
  String get label_audio_available => '朗読版が利用可能';

  @override
  String get label_breaking_news => 'ニュース速報';

  @override
  String label_breaking_news_count(Object count, Object total) {
    return '$count / $total';
  }

  @override
  String get label_color_blue => 'ブルー';

  @override
  String get label_color_green => 'グリーン';

  @override
  String get label_color_orange => 'オレンジ';

  @override
  String get label_color_pink => 'ピンク';

  @override
  String get label_color_purple => 'パープル';

  @override
  String get label_color_yellow => 'イエロー';

  @override
  String label_convention_day(Object number) {
    return '$number日目';
  }

  @override
  String get label_convention_releases => '大会の発表物';

  @override
  String label_date_range_one_month(Object day1, Object day2, Object month) {
    return '$month$day1-$day2日';
  }

  @override
  String label_date_range_two_months(
    Object day1,
    Object day2,
    Object month1,
    Object month2,
  ) {
    return '$month1$day1日-$month2$day2日';
  }

  @override
  String label_document_pub_title(Object doc, Object pub) {
    return '$doc - $pub';
  }

  @override
  String get label_download_all_cloud_uppercase => '未ダウンロード';

  @override
  String get label_download_all_device_uppercase => 'ダウンロード済み';

  @override
  String label_download_all_files(Object count) {
    return '$countファイル';
  }

  @override
  String get label_download_all_one_file => '1個のファイル';

  @override
  String get label_download_all_up_to_date => '全てダウンロード済み';

  @override
  String get label_download_video => '動画をダウンロード';

  @override
  String get label_downloaded => 'ダウンロード済み';

  @override
  String get label_downloaded_uppercase => 'ダウンロード済み';

  @override
  String label_duration(Object time) {
    return '長さ $time';
  }

  @override
  String get label_entire_video => '動画全体';

  @override
  String get label_home_frequently_used => 'よく使うもの';

  @override
  String get label_icon_bookmark => 'ブックマーク';

  @override
  String get label_icon_bookmark_actions => 'ブックマークの編集';

  @override
  String get label_icon_bookmark_delete => 'ブックマークの削除';

  @override
  String get label_icon_download_publication => 'ダウンロードする';

  @override
  String get label_icon_extracted_content => '抽出した情報';

  @override
  String get label_icon_footnotes => '脚注';

  @override
  String get label_icon_marginal_references => '欄外参照';

  @override
  String get label_icon_parallel_translations => '他の翻訳';

  @override
  String get label_icon_scroll_down => '下にスクロール';

  @override
  String get label_icon_search_suggestion => '検索候補';

  @override
  String get label_icon_supplementary_hide => 'スタディー・ペインを隠す';

  @override
  String get label_icon_supplementary_show => 'スタディー・ペインを表示';

  @override
  String get label_import => 'インポート';

  @override
  String get label_import_jwpub => 'JWPUBをインポート';

  @override
  String get label_import_playlists => 'プレイリストをインポート';

  @override
  String get label_import_uppercase => 'インポート';

  @override
  String label_languages_2(Object language1, Object language2) {
    return '$language1と$language2';
  }

  @override
  String label_languages_3_or_more(Object count, Object language) {
    return '$languageと他の$count言語';
  }

  @override
  String get label_languages_more => '利用可能な言語';

  @override
  String get label_languages_more_uppercase => '利用可能な言語';

  @override
  String get label_languages_recommended => 'おすすめ';

  @override
  String get label_languages_recommended_uppercase => 'おすすめ';

  @override
  String label_last_updated(Object datetime) {
    return '前回のアップデート $datetime';
  }

  @override
  String get label_marginal_general => '全般';

  @override
  String get label_marginal_parallel_account => '並行記述';

  @override
  String get label_marginal_quotation => '引用元';

  @override
  String get label_markers => 'マーカー';

  @override
  String get label_media_gallery => 'メディア・ギャラリー';

  @override
  String get label_memorial => '記念式';

  @override
  String get label_more => 'その他';

  @override
  String get label_not_included => '非表示アイテム';

  @override
  String get label_not_included_uppercase => '非表示アイテム';

  @override
  String get label_note => 'メモ';

  @override
  String get label_note_title => 'タイトル';

  @override
  String get label_notes => 'メモ';

  @override
  String get label_notes_uppercase => 'メモ';

  @override
  String get label_off => 'オフ';

  @override
  String get label_on => 'オン';

  @override
  String get label_other_articles => 'この号のほかの記事';

  @override
  String get label_other_meeting_publications => '他の資料';

  @override
  String get label_overview => '概略';

  @override
  String get label_paused => '一時停止中';

  @override
  String get label_pending_updates => '更新待ち';

  @override
  String get label_pending_updates_uppercase => '更新待ち';

  @override
  String get label_picture => '画像';

  @override
  String get label_pictures => '画像';

  @override
  String get label_pictures_videos_uppercase => '画像と動画';

  @override
  String get label_playback_position => '再生位置';

  @override
  String get label_playback_speed => '再生スピード';

  @override
  String label_playback_speed_colon(Object speed) {
    return '再生スピード: $speed';
  }

  @override
  String label_playback_speed_normal(Object speed) {
    return '$speed · 標準';
  }

  @override
  String get label_playing => '再生中';

  @override
  String get label_playing_pip => 'ピクチャー・イン・ピクチャーで再生中';

  @override
  String label_playlist_duration(Object number) {
    return '​$number分';
  }

  @override
  String label_playlist_items(Object count) {
    return '​$count項目';
  }

  @override
  String label_playlist_midweek_meeting(Object date) {
    return '生活と奉仕（$date ）';
  }

  @override
  String get label_playlist_name => 'プレイリストの名称';

  @override
  String label_playlist_watchtower_study(Object date) {
    return '「ものみの塔」研究（$date）';
  }

  @override
  String get label_playlist_when_done => '再生が終わったら...';

  @override
  String get label_reference_works => '参照資料';

  @override
  String get label_related_scriptures => '関連聖句';

  @override
  String get label_repeat => 'リピート';

  @override
  String get label_repeat_all => '全曲リピート再生';

  @override
  String get label_repeat_all_short => '全て';

  @override
  String get label_repeat_off => 'リピート再生オフ';

  @override
  String get label_repeat_one => '1曲リピート再生';

  @override
  String get label_repeat_one_short => '1つ';

  @override
  String get label_research_guide => 'リサーチガイド';

  @override
  String get label_search_jworg => 'JW.ORGで検索';

  @override
  String get label_search_playlists => 'プレイリストを検索';

  @override
  String get label_seek_back_5 => '5秒戻す';

  @override
  String get label_seek_forward_15 => '15秒進める';

  @override
  String get label_select_a_week => '週を選択';

  @override
  String get label_select_markers => 'マーカーを選択';

  @override
  String get label_settings => '設定';

  @override
  String get label_settings_airplay => 'AirPlayに接続';

  @override
  String get label_settings_airplay_disconnect => 'AirPlayを解除';

  @override
  String get label_settings_cast => 'キャスト';

  @override
  String get label_settings_cast_disconnect => 'キャストを解除';

  @override
  String label_share_start_at(Object marker) {
    return '$markerから再生';
  }

  @override
  String get label_shuffle_off => 'シャッフル再生オフ';

  @override
  String get label_shuffle_on => 'シャッフル再生オン';

  @override
  String get label_sort_frequently_used => 'よく使うもの';

  @override
  String get label_sort_largest_size => 'データの大きいもの';

  @override
  String get label_sort_publication_symbol => '出版物の略号';

  @override
  String get label_sort_rarely_used => 'あまり使わないもの';

  @override
  String get label_sort_title => 'タイトル';

  @override
  String get label_sort_year => '年';

  @override
  String label_streaming_media(Object title) {
    return 'ストリーミング ・ $title';
  }

  @override
  String get label_study_bible_content_available => 'スタディー版聖書のコンテンツが利用可能';

  @override
  String get label_study_content => '研究用コンテンツ';

  @override
  String get label_supplemental_videos => '補足動画';

  @override
  String get label_support_code => 'コード';

  @override
  String get label_support_code_uppercase => 'コード';

  @override
  String get label_tags => 'タグ';

  @override
  String get label_tags_uppercase => 'タグ';

  @override
  String get label_text_size_slider => '文字サイズの調節バー';

  @override
  String get label_thumbnail_publication => '出版物のサムネイル';

  @override
  String get label_topics_publications_media => 'トピック，出版物，メディアなど';

  @override
  String label_trim_current(Object timecode) {
    return '現在の位置 $timecode';
  }

  @override
  String label_trim_end(Object timecode) {
    return '終点の位置 $timecode';
  }

  @override
  String label_trim_start(Object timecode) {
    return '始点の位置 $timecode';
  }

  @override
  String label_units_storage_bytes(Object number) {
    return '$numberバイト';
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
  String get label_untagged => 'タグなし';

  @override
  String get label_unused_bookmark => '未使用のブックマーク';

  @override
  String get label_update_available => 'アップデートがあります。';

  @override
  String get label_videos => '動画';

  @override
  String get label_view_original => '元のビデオを見る';

  @override
  String get label_volume_level => '音量';

  @override
  String label_volume_percent(Object value) {
    return '$valueパーセント';
  }

  @override
  String get label_weeks => '週';

  @override
  String get label_whats_new_1_day_ago => '1日前';

  @override
  String get label_whats_new_1_hour_ago => '1時間前';

  @override
  String get label_whats_new_1_minute_ago => '1分前';

  @override
  String get label_whats_new_1_month_ago => '1か月前';

  @override
  String get label_whats_new_1_year_ago => '1年前';

  @override
  String get label_whats_new_earlier => '2カ月前以前';

  @override
  String get label_whats_new_last_month => '先月';

  @override
  String label_whats_new_multiple_days_ago(Object count) {
    return '$count日前';
  }

  @override
  String label_whats_new_multiple_hours_ago(Object count) {
    return '$count時間前';
  }

  @override
  String label_whats_new_multiple_minutes_ago(Object count) {
    return '$count分前';
  }

  @override
  String label_whats_new_multiple_months_ago(Object count) {
    return '$countか月前';
  }

  @override
  String label_whats_new_multiple_year_ago(Object count) {
    return '$count年前';
  }

  @override
  String get label_whats_new_multiple_seconds_ago => '数秒前';

  @override
  String get label_whats_new_this_month => '今月';

  @override
  String get label_whats_new_this_week => '今週';

  @override
  String get label_whats_new_today => '今日';

  @override
  String label_yeartext_currently(Object language) {
    return '現在の設定: $language';
  }

  @override
  String get label_yeartext_language => '年句の言語';

  @override
  String get label_yeartext_meetings_tab => '集会タブと同じ言語';

  @override
  String get label_yeartext_off => '年句は表示されません。';

  @override
  String labels_media_player_elapsed_time(
    Object time_elapsed,
    Object total_duration,
  ) {
    return '$total_duration中$time_elapsed';
  }

  @override
  String get labels_pip_exit => 'ピクチャー・イン・ピクチャーを終了';

  @override
  String get labels_pip_play => 'ピクチャー・イン・ピクチャーを開始';

  @override
  String get labels_this_week => '今週';

  @override
  String get message_access_file_permission_rationale_description =>
      '出版物，メディア，バックアップデータをインポートするためのアクセスです。次の画面で「許可」をタップすると，アクセスが許可されます。';

  @override
  String get message_access_file_permission_rationale_title =>
      'Everaryがこの端末のファイルにアクセスしようとしています';

  @override
  String get message_accessibility_narrator_enabled =>
      'ナレーター機能が有効になっていると，ハイライト機能は使えません。';

  @override
  String get message_accessibility_talkback_enabled =>
      'TalkBack（音声読み上げ機能）が有効になっていると，ハイライト機能は使えません。';

  @override
  String get message_accessibility_voiceover_enabled =>
      'VoiceOver（画面読み上げ機能）が有効になっていると，ハイライト機能は使えません。';

  @override
  String get message_added_to_playlist => 'プレイリストに追加されました';

  @override
  String message_added_to_playlist_name(Object playlistItem) {
    return 'プレイリスト「$playlistItem」に追加されました';
  }

  @override
  String get message_auto_update_pubs => '今後，コンテンツを自動的に更新しますか？';

  @override
  String get message_backup_create_explanation =>
      'メモ，タグ，ハイライト，お気に入り，ブックマークをバックアップファイルに保存します。';

  @override
  String get message_clear_cache => 'キャッシュをクリアしています...';

  @override
  String get message_catalog_downloading => '新しいコンテンツを確認中…';

  @override
  String get message_catalog_fail => '確認に失敗しました';

  @override
  String get message_catalog_new => '新しいコンテンツがあります';

  @override
  String get message_catalog_success => '確認が完了しました';

  @override
  String get message_catalog_up_to_date => '新しいコンテンツはありません';

  @override
  String get message_checking => '確認中・・・・・・';

  @override
  String get message_choose_playlist => 'プレイリストを選択';

  @override
  String get message_coaching_change_speed => '再生スピードの調整';

  @override
  String get message_coaching_change_speed_description => '上か下にスワイプ';

  @override
  String get message_coaching_more_button => 'その他ボタン';

  @override
  String get message_coaching_more_button_description =>
      '「削除」などのオプションを見たい時にタップします。';

  @override
  String get message_coaching_next_prev_marker => '前後のマーカーに移動';

  @override
  String get message_coaching_next_prev_marker_description => '右か左にスワイプ';

  @override
  String get message_coaching_play_pause => '一時停止/再生';

  @override
  String get message_coaching_play_pause_description => '2本指でタップ';

  @override
  String get message_coaching_playlists =>
      '動画，オーディオファイル，画像をプレイリストに追加できます。作成したプレイリストは「個人研究」タブで確認・編集できます。';

  @override
  String get message_coaching_publications_download =>
      'ビデオを入手するには，まずそれぞれの出版物をダウンロードしてください。';

  @override
  String get message_confirm_delete => '削除してもよろしいですか？';

  @override
  String get message_confirm_stop_download => 'ダウンロードを中止しますか？';

  @override
  String get message_content_not_available => 'このコンテンツは利用できません。';

  @override
  String get message_content_not_available_in_selected_language =>
      '選択されている言語では利用できないコンテンツがあります。';

  @override
  String get message_delete_failure_title => '削除失敗';

  @override
  String get message_delete_publication_media =>
      'この出版物には，メディアのコンテンツが1個含まれています。削除しますか。';

  @override
  String message_delete_publication_media_multiple(Object count) {
    return 'この出版物には，メディアのコンテンツが$count個含まれています。削除しますか。';
  }

  @override
  String get message_delete_publication_videos => 'この出版物のビデオも削除されます。';

  @override
  String get message_discard_changes => '変更は保存されていません。';

  @override
  String get message_discard_changes_title => '変更を破棄しますか？';

  @override
  String get message_do_not_close_app => 'アプリを閉じないでください。';

  @override
  String get message_download_complete => 'ダウンロード完了';

  @override
  String get message_download_from_jworg => 'jw.orgへ移動してファイルをダウンロードします。';

  @override
  String get message_download_from_jworg_title => 'JW.ORGからファイルをダウンロード';

  @override
  String get message_download_publications_for_meeting =>
      '集会で使用する出版物をダウンロードしてください。';

  @override
  String get message_download_research_guide =>
      '最新のリサーチガイドをダウンロードすると，役立つ資料を見ることができます。';

  @override
  String get message_download_will_close_item => 'ダウンロードを始めると，このコンテンツは終了します。';

  @override
  String get message_empty_audio => '朗読版はありません。';

  @override
  String get message_empty_pictures_videos => '画像と動画はありません。';

  @override
  String get message_file_cannot_open => 'このファイルはEveraryでは開けません。';

  @override
  String message_file_corrupted(Object filename) {
    return 'ファイルに不具合があるため，\"$filename\"はEveraryにインポートされませんでした。ファイルをダウンロードし直してください。';
  }

  @override
  String get message_file_corrupted_title => 'ファイルの不具合';

  @override
  String message_file_fail_multiple(Object number) {
    return 'インポートされなかったファイル: $number';
  }

  @override
  String get message_file_failed => 'インポートされなかったファイル: 1';

  @override
  String get message_file_found =>
      'この場所には，Everaryにインポートできるファイルが他にも1個あります。今すぐインポートしますか？';

  @override
  String message_file_found_multiple(Object number) {
    return 'この場所には，Everaryにインポートできるファイルが他にも$number個あります。今すぐインポートしますか？';
  }

  @override
  String get message_file_found_title => 'インポート可能なファイル';

  @override
  String get message_file_import_complete => 'インポート完了';

  @override
  String get message_file_import_fail => 'このファイルはインポートできません。';

  @override
  String get message_file_importing => '残り1ファイル';

  @override
  String message_file_importing_multiple(Object number) {
    return '残り$numberファイル';
  }

  @override
  String get message_file_importing_title => 'インポート中…';

  @override
  String message_file_importing_name(Object fileName) {
    return 'ファイル $fileName をインポートしています...';
  }

  @override
  String message_file_missing_pub(Object symbol) {
    return 'このファイルに対応する出版物が見つかりません。\"$symbol”に対応する出版物をインストールしてから，もう一度お試しください。ほかの出版物でこのファイルを参照しようとしているなら，その出版物の画面に移動し，インポート機能を使ってこのファイルを直接選択してください。';
  }

  @override
  String get message_file_missing_pub_title => '出版物がインストールされていません';

  @override
  String get message_file_not_recognized =>
      'このファイルはEveraryのコンテンツに対応していません。該当する出版物を先にダウンロードするか，別のファイルを選択してください。';

  @override
  String get message_file_not_recognized_title => '対応していないファイル';

  @override
  String get message_file_not_supported_title => '対応していないファイル';

  @override
  String get message_file_success => 'インポートされたファイル: 1';

  @override
  String message_file_success_multiple(Object number) {
    return 'インポートされたファイル: $number';
  }

  @override
  String get message_file_unknown_type => 'このファイルを開くことができませんでした。';

  @override
  String get message_file_wrong => 'ファイル名が間違っています。';

  @override
  String get message_file_wrong_title => '間違ったファイル';

  @override
  String get message_full_screen_left_swipe => 'ナビゲーションウィンドウを表示するには，右にスワイプします。';

  @override
  String get message_full_screen_title => '全画面表示になっています';

  @override
  String get message_full_screen_top_swipe => '全画面表示を終了するには，下にスワイプします。';

  @override
  String get message_help_us_improve =>
      '前回Everaryが予期せずに終了しました。原因の診断に役立つ情報を開発者に提供しますか。この情報はアプリ性能の向上に役立ちます。';

  @override
  String get message_help_us_improve_title => '診断データを提供';

  @override
  String get message_import_jwlsl_playlist =>
      'このバックアップファイルには，手話用Everaryで作成されたプレイリストが含まれています。インポートしますか？';

  @override
  String get message_install_failure => 'インストールを完了できませんでした。';

  @override
  String get message_install_failure_description =>
      'この出版物をEveraryに読み込むことができませんでした。ダウンロードと読み込みをもう一度やり直してください。';

  @override
  String get message_install_failure_title => 'インストールに失敗しました';

  @override
  String get message_install_latest =>
      'この出版物をインストールするには，Everaryアプリを最新版に更新してください。';

  @override
  String get message_install_media_extensions =>
      'このファイルを使用するには，Microsoft Storeから「HEIF 画像拡張機能」と「HEVC ビデオ拡張機能」をインストールしてください。';

  @override
  String get message_install_study_edition =>
      '「新世界訳聖書」のブックマーク，ハイライト，メモの全てが，スタディー版でも見れるようにコピーされます。';

  @override
  String get message_install_study_edition_title => 'スタディー版をインストールする';

  @override
  String get message_install_success_study_edition =>
      '「新世界訳聖書」のハイライトとメモをスタディー版にコピーしました。';

  @override
  String get message_install_success_title => 'インストール完了';

  @override
  String get message_installing => '読み込み中…';

  @override
  String get message_item_unavailable =>
      '現在，このファイルは利用できません。後でもう一度お試しください。または，このファイルが端末に保存されているなら，インポートしてください。';

  @override
  String get message_item_unavailable_title => '利用できないファイル';

  @override
  String message_large_file_warning(Object size) {
    return 'このファイルは$sizeあり，デバイスの容量を消費します。このファイルをインポートしますか。';
  }

  @override
  String get message_large_file_warning_title => '容量の大きなファイル';

  @override
  String get message_media_starting_may_2016 =>
      '集会で用いる出版物にメディアが含まれるようになるのは，2016年5月以降です。';

  @override
  String message_media_up_next(Object title) {
    return '次の曲: $title';
  }

  @override
  String get message_migration_failure_study_edition =>
      '「新世界訳聖書」のハイライトとメモをスタディー版にコピーできませんでした。再試行するにはスタディー版を削除し，もう一度ダウンロードしてください。';

  @override
  String get message_migration_failure_title => 'コピー失敗';

  @override
  String get message_migration_study_edition =>
      'メモとハイライトをスタディー版にコピーしています。しばらくお待ちください。これには多少時間がかかります。';

  @override
  String get message_missing_download_location => '「設定」でダウンロードする場所を選択してください。';

  @override
  String get message_missing_download_location_title => 'ダウンロードできません';

  @override
  String get message_missing_download_location_windows_n => 'ダウンロードする場所がありません。';

  @override
  String get message_name_taken => 'この名前はすでに使われています。';

  @override
  String get message_no_audio_programs => 'この言語のオーディオ・プログラムはありません。';

  @override
  String get message_no_content => 'コンテンツはありません。';

  @override
  String get message_no_lyrics => '歌詞がありません';

  @override
  String get message_no_footnotes => '脚注はありません。';

  @override
  String get message_no_internet_audio => '朗読版があるかを確認するにはインターネットに接続してください。';

  @override
  String get message_no_internet_audio_programs =>
      'オーディオ・プログラムを聞くには，インターネットに接続してください。';

  @override
  String get message_no_internet_connection => 'インターネットに接続してください。';

  @override
  String get message_no_internet_connection_title => 'インターネット接続なし';

  @override
  String get message_no_internet_language => '全ての言語を確認するには，インターネットに接続してください。';

  @override
  String get message_no_internet_media => 'メディアを確認するには，インターネットに接続してください。';

  @override
  String get message_no_internet_meeting => '集会の予定を確認するには，インターネットに接続してください。';

  @override
  String get message_no_internet_publications => '出版物を確認するには，インターネットに接続してください。';

  @override
  String get message_no_internet_videos_media => 'ビデオを見るには，インターネットに接続してください。';

  @override
  String get message_no_items_audios => 'この言語では音声は利用できません。';

  @override
  String get message_no_items_publications => 'この言語では出版物は利用できません。';

  @override
  String get message_no_items_videos => 'この言語では動画は利用できません。';

  @override
  String get message_no_marginal_references => '欄外参照はありません。';

  @override
  String get message_no_media => 'オーディオ・プログラムかビデオをダウンロードしてください。';

  @override
  String get message_no_media_items => 'この言語の新しいメディアはありません。';

  @override
  String get message_no_media_title => 'メディアがありません';

  @override
  String get message_no_midweek_meeting_content => 'この日付の週半ばの集会のコンテンツはありません。';

  @override
  String get message_no_weekend_meeting_content => 'この日付の週末の集会のコンテンツはありません。';

  @override
  String get message_no_ministry_publications => 'この言語では，「宣教」に該当するコンテンツがありません。';

  @override
  String get message_no_notes => 'メモを作成するとここに表示されます。';

  @override
  String get message_no_other_bibles => 'この章を含む他の翻訳はありません。';

  @override
  String get message_no_playlist_items => 'プレイリストにアイテムを追加してください。';

  @override
  String get message_no_playlists => 'ビデオ，オーディオ，画像をプレイリストに追加できます。';

  @override
  String get message_no_study_content => '研究用コンテンツはありません。';

  @override
  String message_no_tags(Object name) {
    return '\"$name\"というタグが付いたものがここに表示されます。';
  }

  @override
  String get message_no_topics_found => 'トピックはありません。';

  @override
  String get message_no_verses_available => 'この書で利用できる節はありません。';

  @override
  String get message_no_videos => 'この言語のビデオはありません。';

  @override
  String get message_no_wifi_connection =>
      'データ通信料が発生する可能性があります。「設定」から，モバイルデータ通信の使用を常に有効にできます。再生しますか。';

  @override
  String get message_no_wifi_connection_missing_items =>
      '全てを再生するには，幾つかのアイテムをストリーミングで再生する必要があります。データ通信料が発生する可能性があります。続行しますか。';

  @override
  String get message_not_enough_storage =>
      'ストレージに十分な空き容量がありません。「設定」からストレージの管理を行ってください。';

  @override
  String get message_not_enough_storage_title => '空き容量不足';

  @override
  String get message_offline_mode_enabled => 'オフラインモードが有効になりました';

  @override
  String get message_offline_mode =>
      'Everaryでのインターネット接続が無効になっています。インターネット接続を許可しますか。';

  @override
  String get message_offline_mode_multiple_items =>
      'Everaryでのインターネット接続が無効になっています。全てを再生するには，インターネット経由のストリーミングが必要です。';

  @override
  String message_offline_terms(Object url) {
    return 'Everaryはこの文書を読み込めませんでした。インターネットにつながっている端末で，$urlにアクセスし，利用規約をご覧ください。その後に「受け入れる」をタップしてください。';
  }

  @override
  String get message_permission_files => '他のアプリにあるファイルを開くには，アクセスを許可する必要があります。';

  @override
  String get message_permission_photos => '出版物の画像を保存することを許可します。';

  @override
  String get message_permission_title => 'アクセスの許可';

  @override
  String get message_personal_data_backup_confirmation =>
      'バックアップを作成しないとメモやハイライトを復元できなくなります。バックアップを作成することをお勧めします。';

  @override
  String get message_personal_data_backup_found_description =>
      'アプリの更新の際に失われたメモとハイライトのデータを復元できます。どちらのデータをバックアップしますか。';

  @override
  String get message_personal_data_backup_found_title => 'バックアップファイルがあります';

  @override
  String get message_personal_data_delete_backup =>
      '失われたメモやハイライトのデータは復元できなくなります。削除しますか。';

  @override
  String get message_personal_data_not_enough_storage =>
      'Everaryをうまく起動できません。ストレージに十分な空き容量がない可能性があります。';

  @override
  String get message_personal_data_restore_internal_backup_description =>
      'アプリの更新の際に失われたメモとハイライトが自動的にバックアップされています。バックアップを復元しますか。';

  @override
  String get message_personal_data_update_fail_description =>
      'アプリの更新の時にメモやハイライトの一部が失われました。メモとハイライトのバックアップを作成しておけば，次のアプリの更新の時に復元できるかもしれません。';

  @override
  String get message_personal_data_update_fail_title => '申し訳ありません…';

  @override
  String get message_playing_pip => 'ピクチャー・イン・ピクチャーで再生中';

  @override
  String get message_please_select_a_bible => 'まず聖書をダウンロードしましょう';

  @override
  String get message_privacy_settings =>
      'アプリがきちんと動作するために必須のデータが，お使いのデバイスと開発者の間でやり取りされます。さらに，アプリをさらに使いやすいものにするために，アプリの使用に関するデータも収集されます。診断に役立つデータやアプリの使用に関するデータは，「受け入れる」か「受け入れない」かを選ぶことができます。「受け入れる」をクリックすると，アプリの性能や使いやすさを向上させるために開発者がこのデータを使用することに同意したことになります。このデータが販売されたり商業目的で利用されたりすることは決してありません。データの使用に関してさらに知りたい場合や，細かな設定をしたい場合には，下にある「カスタマイズ」をクリックするか，アプリの「設定」ページをご覧ください。';

  @override
  String get message_privacy_settings_title => 'プライバシー設定';

  @override
  String get message_publication_no_videos =>
      'この出版物にはビデオがありません。この出版物は，このアプリの他の機能をサポートするために使われている可能性があります。';

  @override
  String get message_publication_unavailable =>
      '現在このコンテンツを利用できません。後でもう一度お試しください。';

  @override
  String get message_publication_unavailable_title => 'このコンテンツはご利用いただけません';

  @override
  String message_remove_tag(Object name) {
    return '\"$name\"というタグが全てのアイテムから削除されます。メモは削除されません。';
  }

  @override
  String get message_request_timed_out_title => '接続要求がタイムアウトしました';

  @override
  String get message_restore_a_backup_explanation => 'この端末の個人研究データを上書きします。';

  @override
  String get message_restore_confirm_explanation =>
      'この端末のメモ，タグ，ハイライト，お気に入り，ブックマーク，プレイリストを上書きします。';

  @override
  String get message_restore_confirm_explanation_playlists =>
      'この端末のプレイリストを上書きします。';

  @override
  String get message_restore_confirm_explanation_updated =>
      'この端末のメモ，タグ，ハイライト，お気に入り，ブックマーク，プレイリストを以下のデータで上書きします。';

  @override
  String get message_restore_failed => '復元に失敗しました';

  @override
  String get message_restore_failed_explanation => 'バックアップファイルに問題があります。';

  @override
  String get message_restore_in_progress => '復元中...';

  @override
  String get message_restore_successful => '復元完了';

  @override
  String get message_ruby_coaching_tip => '中国語のピンインや日本語のふりがなを表示できるようになりました。';

  @override
  String get message_search_topics_publications => 'トピックまたは出版物の検索';

  @override
  String get message_second_window_closed => 'セカンドディスプレーが閉じられました。';

  @override
  String get message_select_a_bible => '聖書を選択';

  @override
  String get message_select_video_size_title => '動画の画質';

  @override
  String message_selection_count(Object count) {
    return '$count個を選択中';
  }

  @override
  String get message_setting_up => '設定中...';

  @override
  String get message_sideload_older_than_current =>
      'ファイルはインストールされませんでした。お使いの端末には，この出版物の同じバージョンかもっと新しいバージョンがすでにインストールされています。';

  @override
  String message_sideload_overwrite(Object title) {
    return '「$title」が最新のデータに更新されました。';
  }

  @override
  String get message_sideload_unsupported_version =>
      'このファイルはこのバージョンのEveraryではサポートされていません。';

  @override
  String get message_still_watching => '視聴していない場合は終了してください。';

  @override
  String get message_still_watching_title => '再生を続けますか？';

  @override
  String get message_support_code_invalid => 'コードを確認して，もう一度やり直してください。';

  @override
  String get message_support_code_invalid_title => '無効なコード';

  @override
  String get message_support_enter_code =>
      'サポートコードがあるなら，以下の欄に入力し，サポートモードを有効にしてください。';

  @override
  String get message_support_read_help => 'Everaryに関するよくある質問はjw.orgに載せられています。';

  @override
  String get message_support_reset_confirmation => 'サポートモードを終了します。よろしいですか。';

  @override
  String get message_support_reset_confirmation_title => 'サポートモード';

  @override
  String get message_tap_link => 'リンクをタップしてください。';

  @override
  String get message_tap_verse_number => '節番号をタップしてください。';

  @override
  String get message_terms_accept =>
      '「受け入れる」を選択すると，この利用規約に同意したことになります。利用規約と「プライバシーに関する方針」は，このアプリの「設定」ページからいつでも確認できます。';

  @override
  String get message_terms_of_use => '利用規約をご確認ください。受け入れる前に，規約を全てお読みください。';

  @override
  String get message_this_cannot_be_undone => 'この操作は取り消すことができません。';

  @override
  String get message_try_again_later => '後でもう一度お試しください。';

  @override
  String message_unavailable_playlist_media(Object title) {
    return '“$title”をダウンロードしてからやり直してください。';
  }

  @override
  String get message_uninstall_deletes_media => 'アプリをアンインストールすると，メディアも削除されます。';

  @override
  String message_unrecognized_language_title(Object languageid) {
    return '対応していない言語 ($languageid)';
  }

  @override
  String get message_update_android_webview =>
      'コンテンツをきちんと表示するには，Playストアから「AndroidシステムのWebView」か「Google Chrome」の最新版をインストールしてください。';

  @override
  String get message_update_app => '新しいコンテンツを入手するには、Everaryのバージョンアップが必要です。';

  @override
  String get message_update_in_progress_title => 'アップデート中...';

  @override
  String message_update_os(Object version) {
    return '次回のアプリの更新を行うには，$version以降のOSが必要です。';
  }

  @override
  String get message_update_os_description =>
      'Everaryを安全で信頼できる状態に保つために，アプリの最小要件が時折引き上げられます。可能なら，お使いの端末のOSを最新のバージョンに更新してください。端末のOSが最小要件を満たさない場合も，しばらくの間はアプリを使用できるかもしれません。ただし，アプリを更新することはできなくなります。';

  @override
  String get message_update_os_title => 'システムアップデートが必要です';

  @override
  String get message_updated_item => 'このアイテムを更新することができます。';

  @override
  String get message_updated_publication => 'この出版物を更新することができます。';

  @override
  String get message_updated_video => 'このビデオを更新することができます。';

  @override
  String get message_updated_video_trim => '動画をトリミングし直す必要があるかもしれません。';

  @override
  String get message_updated_video_trim_title => '動画が更新されました';

  @override
  String get message_verse_not_present => '選択した節は，この聖書にありません。';

  @override
  String get message_verses_not_present => '選択した節は，この聖書にありません。';

  @override
  String get message_video_import_incomplete => 'ダウンロード未完了のビデオがあります。';

  @override
  String get message_video_import_incomplete_titel => 'ビデオのインポート未完了';

  @override
  String get message_video_playback_failed => 'デバイスがこのファイル形式に対応していません。';

  @override
  String get message_video_playback_failed_title => 'ビデオの再生に失敗しました';

  @override
  String get message_welcome_to_everary => 'Everaryへようこそ';

  @override
  String get message_app_for_jehovah_witnesses => 'エホバの証人の生活のためのアプリ';

  @override
  String message_download_daily_text(Object year) {
    return '年 $year の日々の聖句をダウンロード';
  }

  @override
  String get message_whatsnew_add_favorites => 'お気に入りに追加するには，その他ボタンをタップします';

  @override
  String get message_whatsnew_audio_recordings => '聖書や出版物のオーディオ版を再生する';

  @override
  String get message_whatsnew_bible_gem =>
      '聖句を開いて，コンテキストメニューの「宝石」アイコンをタップすると，その節に関連のあるすべての研究用コンテンツ（リサーチガイドにある資料を含む）が表示されます。';

  @override
  String get message_whatsnew_bookmarks => '選択したテキストにブックマークを付けられます。';

  @override
  String get message_whatsnew_create_tags => 'タグを作成するとメモを整理できます。';

  @override
  String get message_whatsnew_download_media => '出版物の朗読版やビデオをダウンロードできます。';

  @override
  String get message_whatsnew_download_sorting => 'ダウンロードした出版物を何通りかに並べ替えられます';

  @override
  String get message_whatsnew_highlight => '長押ししてドラッグするとハイライトを付けられます。';

  @override
  String get message_whatsnew_highlight_textselection =>
      '個人研究をしながらハイライトを付けられます。';

  @override
  String get message_whatsnew_home => 'ホームセクションには，あなたが一番よく使うものが表示されます。';

  @override
  String get message_whatsnew_many_sign_languages =>
      'いろいろな手話言語のビデオをダウンロードできるようになりました。';

  @override
  String get message_whatsnew_media => 'メディアセクションで，ビデオやオーディオ・プログラムを視聴できます';

  @override
  String get message_whatsnew_meetings => '集会で使用する出版物を見ることができます';

  @override
  String get message_whatsnew_noversion_title => 'Everaryの新機能';

  @override
  String get message_whatsnew_playlists => 'プレイリストを作成して，お気に入りのビデオを登録できます。';

  @override
  String get message_whatsnew_research_guide =>
      'リサーチガイドをダウンロードすると，聖書のスタディー・ペインで参照資料を見ることができます。';

  @override
  String get message_whatsnew_sign_language => '手話の出版物も見られるようになりました。';

  @override
  String get message_whatsnew_sign_language_migration =>
      '以前のバージョンからダウンロード済みのビデオを移行中です。しばらくお待ちください。これには多少時間がかかります。';

  @override
  String get message_whatsnew_stream =>
      '全てのビデオや歌で，ストリーミング再生するかダウンロードするかを選択できます。';

  @override
  String get message_whatsnew_stream_video => 'ビデオのストリーミング再生とダウンロードが可能です。';

  @override
  String get message_whatsnew_study_edition => '「新世界訳聖書」スタディー版が利用できるようになりました。';

  @override
  String get message_whatsnew_take_notes => '個人研究をしながらメモを作成できます';

  @override
  String get message_whatsnew_tap_longpress =>
      'タップするとストリーミング再生できます。長押しまたは右クリックでダウンロードできます。';

  @override
  String message_whatsnew_title(Object version) {
    return 'Everary $versionの新機能';
  }

  @override
  String get messages_coaching_appearance_setting_description =>
      '「設定」で画面表示をライトかダークにできます。';

  @override
  String get messages_coaching_library_tab_description =>
      '「出版物」タブと「メディア」タブは，「ライブラリー」という新しいタブに統合されました。';

  @override
  String get messages_convention_releases_prompt => '今年の地区大会にもう出席しましたか？';

  @override
  String get messages_convention_releases_prompt_watched =>
      '今年の地区大会をすでに視聴しましたか？';

  @override
  String get messages_convention_theme_2015 => '「イエスに倣いましょう！」';

  @override
  String get messages_convention_theme_2016 => '「エホバへの忠節を保ちましょう！」';

  @override
  String get messages_convention_theme_2017 => '「あきらめてはいけない！」';

  @override
  String get messages_convention_theme_2018 => '勇気を出しなさい！';

  @override
  String get messages_empty_downloads => 'ダウンロードしたアイテムがここに表示されます。';

  @override
  String get messages_empty_favorites => 'お気に入りに追加したアイテムがここに表示されます。';

  @override
  String get messages_help_download_bibles =>
      '他の翻訳をダウンロードするには，聖書の画面から言語ボタンをタップしてください。';

  @override
  String get messages_internal_publication =>
      'この出版物はエホバの証人の会衆内でのみ使用されるもので，一般向けに配布するものではありません。';

  @override
  String get messages_internal_publication_title => 'ダウンロードを続けますか？';

  @override
  String get messages_locked_sd_card => 'この端末では，EveraryからSDカードへの書き込みができません。';

  @override
  String get messages_no_new_publications => '選択中の言語で新しい出版物はありません。';

  @override
  String get messages_no_pending_updates => 'ダウンロード済みの出版物は全て最新です。';

  @override
  String get messages_tap_publication_type => '出版物の種類を選択してください。';

  @override
  String get messages_turn_on_pip => 'この動画をピクチャー・イン・ピクチャーで再生するには，設定を変更してください。';

  @override
  String get navigation_home => 'ホーム';

  @override
  String get navigation_bible => '聖書';

  @override
  String get navigation_library => 'ライブラリ－';

  @override
  String get navigation_workship => '崇拝';

  @override
  String get navigation_predication => '宣べ伝える活動';

  @override
  String get navigation_personal => '個人';

  @override
  String get navigation_settings => '設定';

  @override
  String get navigation_favorites => 'お気に入り';

  @override
  String get navigation_frequently_used => '頻繁に使用';

  @override
  String get navigation_ministry => '宣教ツールボックス';

  @override
  String get navigation_whats_new => '新着情報';

  @override
  String get navigation_online => 'オンライン';

  @override
  String get navigation_official_website => '公式ウェブサイト';

  @override
  String get navigation_online_broadcasting => 'Broadcasting';

  @override
  String get navigation_online_library => 'オンライン・ライブラリー';

  @override
  String get navigation_online_donation => '寄付をする';

  @override
  String get navigation_online_gitub => 'Everary Github';

  @override
  String get navigation_bible_reading => '私の聖書通読';

  @override
  String get navigation_workship_assembly_br => '支部代表者との巡回大会';

  @override
  String get navigation_workship_assembly_co => '巡回監督との巡回大会';

  @override
  String get navigation_workship_convention => '地域大会';

  @override
  String get navigation_workship_life_and_ministry => '週半ばの集会';

  @override
  String get navigation_workship_watchtower_study => '週末の集会';

  @override
  String get navigation_workship_meetings => '集会';

  @override
  String get navigation_workship_conventions => '大会';

  @override
  String get navigation_drawer_content_description => 'ナビゲーション ドロワー';

  @override
  String get navigation_meetings_assembly => '巡回大会';

  @override
  String get navigation_meetings_assembly_uppercase => '巡回大会';

  @override
  String get navigation_meetings_convention => '地区大会';

  @override
  String get navigation_meetings_convention_uppercase => '地区大会';

  @override
  String get navigation_meetings_life_and_ministry => '生活と奉仕の集会';

  @override
  String get navigation_meetings_life_and_ministry_uppercase => '生活と奉仕の集会';

  @override
  String get navigation_meetings_show_media => 'メディアを視聴';

  @override
  String get navigation_meetings_watchtower_study => '「ものみの塔」研究';

  @override
  String get navigation_meetings_watchtower_study_uppercase => '「ものみの塔」研究';

  @override
  String get navigation_menu => 'ナビゲーションメニュー';

  @override
  String get navigation_notes_and_tag => 'メモとタグ';

  @override
  String get navigation_personal_study => '個人研究';

  @override
  String get navigation_playlists => 'プレイリスト';

  @override
  String get navigation_publications => '出版物';

  @override
  String get navigation_publications_uppercase => '出版物';

  @override
  String get navigation_pubs_by_type => '種類別';

  @override
  String get navigation_pubs_by_type_uppercase => '種類別';

  @override
  String get pub_attributes_archive => '過去の出版物';

  @override
  String get pub_attributes_ao_form => 'Aoフォーム';

  @override
  String get pub_attributes_assembly_hall => '大会ホール';

  @override
  String get pub_attributes_assembly_convention => '大会';

  @override
  String get pub_attributes_b_form => 'Bフォーム';

  @override
  String get pub_attributes_bethel => 'ベテル';

  @override
  String get pub_attributes_circuit_assembly => '巡回大会';

  @override
  String get pub_attributes_circuit_overseer => '巡回監督';

  @override
  String get pub_attributes_congregation => '会衆';

  @override
  String get pub_attributes_congregation_circuit_overseer => '会衆／巡回監督';

  @override
  String get pub_attributes_convention => '地区大会';

  @override
  String get pub_attributes_convention_invitation => '地区大会の招待状';

  @override
  String get pub_attributes_ca_form => 'Caフォーム';

  @override
  String get pub_attributes_cn_form => 'Cnフォーム';

  @override
  String get pub_attributes_co_form => 'Coフォーム';

  @override
  String get pub_attributes_dc_form => 'Dcフォーム';

  @override
  String get pub_attributes_design_construction => '設計／建設';

  @override
  String get pub_attributes_drama => '劇';

  @override
  String get pub_attributes_dramatic_bible_reading => '劇形式の聖書朗読';

  @override
  String get pub_attributes_envelope => '封筒';

  @override
  String get pub_attributes_examining_the_scriptures => '聖書を調べる';

  @override
  String get pub_attributes_f_form => 'Fフォーム';

  @override
  String get pub_attributes_financial => '会計';

  @override
  String get pub_attributes_invitation => '招待状';

  @override
  String get pub_attributes_h_form => 'Hフォーム';

  @override
  String get pub_attributes_insert => '差し込み';

  @override
  String get pub_attributes_kingdom_news => '王国ニュース';

  @override
  String get pub_attributes_large_print => '大活字版';

  @override
  String get pub_attributes_m_form => 'Mフォーム';

  @override
  String get pub_attributes_medical => '医療';

  @override
  String get pub_attributes_meetings => '集会';

  @override
  String get pub_attributes_ministry => '宣教';

  @override
  String get pub_attributes_music => '音楽';

  @override
  String get pub_attributes_ost => 'サウンドトラック';

  @override
  String get pub_attributes_outline => 'のアウトライン';

  @override
  String get pub_attributes_pd_form => 'Pdフォーム';

  @override
  String get pub_attributes_poster => 'ポスター';

  @override
  String get pub_attributes_public => '一般用';

  @override
  String get pub_attributes_reprint => '増刷';

  @override
  String get pub_attributes_purchasing => '購買';

  @override
  String get pub_attributes_safety => '安全';

  @override
  String get pub_attributes_s_form => 'Sフォーム';

  @override
  String get pub_attributes_sad => '特別大会';

  @override
  String get pub_attributes_script => '台本';

  @override
  String get pub_attributes_schools => '学校';

  @override
  String get pub_attributes_sign_language => '手話';

  @override
  String get pub_attributes_simplified => '簡易版';

  @override
  String get pub_attributes_study => '研究用';

  @override
  String get pub_attributes_study_questions => '研究用の質問';

  @override
  String get pub_attributes_study_simplified => '研究用（簡易版）';

  @override
  String get pub_attributes_t_form => 'Tフォーム';

  @override
  String get pub_attributes_to_form => 'Toフォーム';

  @override
  String get pub_attributes_transcript => '文字起こし';

  @override
  String get pub_attributes_vocal_rendition => 'コーラス版';

  @override
  String get pub_attributes_web => 'ウェブ';

  @override
  String get pub_attributes_writing_translation => '執筆／翻訳';

  @override
  String get pub_attributes_yearbook => '年鑑と奉仕年度の報告';

  @override
  String get pub_type_audio_programs => 'オーディオ・プログラム';

  @override
  String get pub_type_audio_programs_sign_language => '歌と劇';

  @override
  String get pub_type_audio_programs_uppercase => 'オーディオ・プログラム';

  @override
  String get pub_type_audio_programs_uppercase_sign_language => '歌と劇';

  @override
  String get pub_type_awake => '目ざめよ！';

  @override
  String get pub_type_bibles => '聖書';

  @override
  String get pub_type_books => '書籍';

  @override
  String get pub_type_broadcast_programs => 'ブロードキャスティング・プログラム';

  @override
  String get pub_type_brochures_booklets => '冊子類';

  @override
  String get pub_type_calendars => 'カレンダー';

  @override
  String get pub_type_curriculums => 'カリキュラム';

  @override
  String get pub_type_forms => '用紙類';

  @override
  String get pub_type_index => '索引';

  @override
  String get pub_type_information_packets => '資料';

  @override
  String get pub_type_kingdom_ministry => '王国宣教';

  @override
  String get pub_type_letters => '手紙類';

  @override
  String get pub_type_manuals_guidelines => 'ガイドライン';

  @override
  String get pub_type_meeting_workbook => '集会ワークブック';

  @override
  String get pub_type_other => 'その他';

  @override
  String get pub_type_programs => 'プログラム';

  @override
  String get pub_type_talks => '筋書き';

  @override
  String get pub_type_tour_items => 'ベテル見学の情報';

  @override
  String get pub_type_tracts => 'パンフレット／招待状';

  @override
  String get pub_type_videos => 'ビデオ';

  @override
  String get pub_type_videos_uppercase => 'ビデオ';

  @override
  String get pub_type_watchtower => 'ものみの塔';

  @override
  String get pub_type_web => 'シリーズ記事';

  @override
  String get search_all_results => '全ての検索結果';

  @override
  String get search_bar_search => '検索';

  @override
  String get search_commonly_used => 'よく使う聖句';

  @override
  String get search_match_exact_phrase => '完全一致語句';

  @override
  String get search_menu_title => '検索';

  @override
  String get search_prompt => '単語かページ数を入力する';

  @override
  String search_prompt_languages(Object count) {
    return '言語を探す ($count)';
  }

  @override
  String search_prompt_playlists(Object count) {
    return 'プレイリストの検索 ($count)';
  }

  @override
  String get search_results_articles => '他の出例';

  @override
  String get search_results_none => '該当するものがありません';

  @override
  String get search_results_occurence => '1件';

  @override
  String search_results_occurences(Object count) {
    return '$count件';
  }

  @override
  String get search_results_title => '検索結果';

  @override
  String search_results_title_with_query(Object query) {
    return '”$query”の検索結果';
  }

  @override
  String search_suggestion_page_number_title(Object number, Object title) {
    return '$title, $numberページ';
  }

  @override
  String get search_suggestions => '予測候補';

  @override
  String get search_suggestions_page_number => 'ページ番号';

  @override
  String get search_results_per_chronological => '年代順';

  @override
  String get search_results_per_top_verses => '最も引用されたもの';

  @override
  String get search_results_per_occurences => '出現';

  @override
  String get search_show_less => '少なく表示';

  @override
  String get search_show_more => 'さらに表示';

  @override
  String get search_suggestions_recent => '検索履歴';

  @override
  String get search_suggestions_topics => '見出し';

  @override
  String get search_suggestions_topics_uppercase => '見出し';

  @override
  String get searchview_clear_text_content_description => 'テキストを消去';

  @override
  String get searchview_navigation_content_description => '戻る';

  @override
  String get selected => '選択済み';

  @override
  String get settings_about => '情報';

  @override
  String get settings_about_uppercase => '情報';

  @override
  String get settings_acknowledgements => '謝辞';

  @override
  String get settings_always => '常に許可';

  @override
  String get settings_always_uppercase => '常に許可';

  @override
  String get settings_appearance => '画面表示';

  @override
  String get settings_appearance_dark => 'ダーク';

  @override
  String get settings_appearance_display => 'ディスプレー';

  @override
  String get settings_appearance_display_upper => 'ディスプレー';

  @override
  String get settings_transparent_system_bars => '透明なシステムバー';

  @override
  String get settings_transparent_system_bars_subtitle => '上下のシステムバーを透明にします。';

  @override
  String get settings_appearance_light => 'ライト';

  @override
  String get settings_appearance_system => 'システム';

  @override
  String get settings_application_version => 'バージョン';

  @override
  String get settings_ask_every_time => '毎回確認する';

  @override
  String get settings_ask_every_time_uppercase => '毎回確認する';

  @override
  String get settings_audio_player_controls => 'オーディオ・プレーヤー・コントロール';

  @override
  String get settings_auto_update_pubs => 'コンテンツを自動的に更新する';

  @override
  String get settings_auto_update_pubs_wifi_only => 'Wi-Fi接続のみ';

  @override
  String get settings_bad_windows_music_library =>
      'Windowsのミュージック・ライブラリで保管場所が設定されていません。ファイルエクスプローラで，ミュージック・ライブラリのプロパティを開き，保管場所を設定してください。';

  @override
  String get settings_bad_windows_video_library =>
      'Windowsのビデオ・ライブラリで保管場所が設定されていません。ファイルエクスプローラで，ビデオ・ライブラリのプロパティを開き，保管場所を設定してください。';

  @override
  String get settings_cache => 'キャッシュ';

  @override
  String get settings_cache_upper => 'キャッシュ';

  @override
  String get settings_catalog_date => 'コンテンツ更新日';

  @override
  String get settings_library_date => 'ライブラリの日付';

  @override
  String get settings_category_app_uppercase => 'アプリ';

  @override
  String get settings_category_download => 'ストリーミングとダウンロード';

  @override
  String get settings_category_download_uppercase => 'ストリーミングとダウンロード';

  @override
  String get settings_category_legal => 'リーガルポリシー';

  @override
  String get settings_category_legal_uppercase => 'リーガルポリシー';

  @override
  String get settings_category_playlists_uppercase => 'プレイリスト';

  @override
  String settings_category_privacy_subtitle(
    Object settings_how_jwl_uses_your_data,
  ) {
    return 'アプリがきちんと動作するために必須のデータが，お使いのデバイスと開発者の間でやり取りされます。このデータが販売されたり商業目的で利用されたりすることは決してありません。詳しくは$settings_how_jwl_uses_your_dataをご覧ください。';
  }

  @override
  String get settings_default_end_action => 'ビデオ終了時の設定';

  @override
  String get settings_download_over_cellular => 'モバイルデータ通信経由のダウンロード';

  @override
  String get settings_download_over_cellular_subtitle => 'データ通信料が発生する可能性があります。';

  @override
  String get settings_how_jwl_uses_your_data => 'データの使用方法';

  @override
  String get settings_languages => '言語';

  @override
  String get settings_languages_upper => '言語';

  @override
  String get settings_language_app => 'アプリケーションの言語';

  @override
  String get settings_language_library => 'ライブラリの言語';

  @override
  String get settings_license => 'ライセンス契約';

  @override
  String get settings_license_agreement => '使用許諾契約';

  @override
  String get settings_main_color => 'メインカラー';

  @override
  String get settings_main_books_color => '聖書の本の色';

  @override
  String get settings_never => '許可しない';

  @override
  String get settings_never_uppercase => '許可しない';

  @override
  String get settings_notifications => '通知とリマインダー';

  @override
  String get settings_notifications_upper => '通知とリマインダー';

  @override
  String get settings_notifications_daily_text => '日々の聖句のリマインダー';

  @override
  String settings_notifications_hour(Object hour) {
    return 'リマインダー時間: $hour';
  }

  @override
  String get settings_notifications_bible_reading => '聖書通読のリマインダー';

  @override
  String get settings_notifications_download_file => 'ダウンロードされたファイルの通知';

  @override
  String get settings_notifications_download_file_subtitle =>
      'ファイルがダウンロードされるたびに通知が送信されます。';

  @override
  String get settings_offline_mode => 'オフラインモード';

  @override
  String get settings_offline_mode_subtitle =>
      'Everaryでのインターネット接続を無効にして，データ通信を節約します。';

  @override
  String get settings_open_source_licenses => 'オープンソースライセンス';

  @override
  String get settings_play_video_second_display => 'ビデオをセカンドディスプレーで再生する';

  @override
  String get settings_privacy => 'プライバシー';

  @override
  String get settings_privacy_policy => 'プライバシーに関する方針';

  @override
  String get settings_privacy_uppercase => 'プライバシー';

  @override
  String get settings_send_diagnostic_data => '診断データを提供';

  @override
  String get settings_send_diagnostic_data_subtitle =>
      'アプリが突然終了した時やエラーが起きた時のデータが開発者に送信されます。このデータはアプリの性能を向上させるためだけに使用されます。';

  @override
  String get settings_send_usage_data => 'アプリの使用に関するデータを提供';

  @override
  String get settings_send_usage_data_subtitle =>
      'どのようにアプリを使っているかに関するデータが開発者に送信されます。このデータは，アプリのデザイン，性能，安定性などを向上させるためだけに使用されます。';

  @override
  String get settings_start_action => '開いた時の設定';

  @override
  String get settings_stop_all_downloads => '全てのダウンロードを中止する';

  @override
  String get settings_storage_device => '端末本体';

  @override
  String get settings_storage_external => 'SDカード';

  @override
  String get settings_storage_folder_title_audio_programs =>
      'ダウンロードしたオーディオ・プログラムの保存先';

  @override
  String get settings_storage_folder_title_media => 'ダウンロードしたメディアの保存先';

  @override
  String get settings_storage_folder_title_videos => 'ダウンロードしたビデオの保存先';

  @override
  String settings_storage_free_space(Object free, Object total) {
    return '空き領域 $free/$total';
  }

  @override
  String get settings_stream_over_cellular => 'モバイルデータ通信経由のストリーミング';

  @override
  String get settings_subtitles => '字幕';

  @override
  String get settings_subtitles_not_available => '利用不可';

  @override
  String get settings_suggestions => '提案とバグ';

  @override
  String get settings_suggestions_upper => '提案とバグ';

  @override
  String get settings_suggestions_send => '提案を送信';

  @override
  String get settings_suggestions_subtitle => '開発者に自動的に送信されるフィールドに提案を書いてください。';

  @override
  String get settings_bugs_send => '発生したバグを説明';

  @override
  String get settings_bugs_subtitle => '開発者に自動的に送信されるフィールドにバグを説明してください。';

  @override
  String get settings_support => 'サポート';

  @override
  String get settings_terms_of_use => '利用規約';

  @override
  String get settings_userdata => 'バックアップ';

  @override
  String get settings_userdata_upper => 'バックアップ';

  @override
  String get settings_userdata_import => 'バックアップをインポート';

  @override
  String get settings_userdata_export => 'バックアップをエクスポート';

  @override
  String get settings_userdata_reset => 'このバックアップをリセット';

  @override
  String get settings_userdata_export_jwlibrary => 'ユーザーデータをJW Libraryにエクスポート';

  @override
  String get settings_video_display => 'ビデオの表示';

  @override
  String get settings_video_display_uppercase => 'ビデオの表示';

  @override
  String message_download_publication(Object publicationTitle) {
    return '「$publicationTitle」をダウンロードしますか？';
  }

  @override
  String get message_import_data => 'アプリデータをインポート中です…';

  @override
  String get label_sort_title_asc => 'タイトル (A-Z)';

  @override
  String get label_sort_title_desc => 'タイトル (Z-A)';

  @override
  String get label_sort_year_asc => '年 (古い順)';

  @override
  String get label_sort_year_desc => '年 (新しい順)';

  @override
  String get label_sort_symbol_asc => 'シンボル (A-Z)';

  @override
  String get label_sort_symbol_desc => 'シンボル (Z-A)';

  @override
  String get message_delete_publication => '出版物を削除しました';

  @override
  String get message_update_cancel => 'アップデートがキャンセルされました';

  @override
  String get message_download_cancel => 'ダウンロードがキャンセルされました';

  @override
  String message_item_download_title(Object title) {
    return '「 $title 」はダウンロードされていません';
  }

  @override
  String message_item_download(Object title) {
    return '「 $title 」をダウンロードしますか？';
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
    return '「 $title 」をダウンロードしています';
  }

  @override
  String get message_confirm_userdata_reset_title => 'リセットを確認';

  @override
  String get message_confirm_userdata_reset =>
      'このバックアップをリセットしてもよろしいですか？個人的な学習のデータがすべて失われます。この操作は元に戻せません。';

  @override
  String get message_exporting_userdata => 'データをエクスポートしています...';

  @override
  String get message_delete_userdata_title => 'バックアップが削除されました';

  @override
  String get message_delete_userdata => 'バックアップは正常に削除されました。';

  @override
  String message_file_not_supported_1_extension(Object extention) {
    return 'ファイルは $extention 拡張子を持っている必要があります。';
  }

  @override
  String message_file_not_supported_2_extensions(
    Object exention1,
    Object extention2,
  ) {
    return 'ファイルは $exention1 または $extention2 拡張子を持っている必要があります。';
  }

  @override
  String message_file_not_supported_multiple_extensions(Object extensions) {
    return 'ファイルは次の拡張子のいずれかを持っている必要があります: $extensions。';
  }

  @override
  String get message_file_error_title => 'ファイルのエラー';

  @override
  String message_file_error(Object extension) {
    return '選択された $extension ファイルは破損しているか無効です。ファイルを確認して、もう一度お試しください。';
  }

  @override
  String get message_publication_invalid_title => '間違った出版物';

  @override
  String message_publication_invalid(Object symbol) {
    return '選択された.jwpubファイルは、必要な出版物と一致しません。シンボル「 $symbol 」の出版物を選択してください。';
  }

  @override
  String get message_import_playlist_successful => 'プレイリストのインポートに成功しました。';

  @override
  String get message_userdata_reseting => 'バックアップをリセットしています...';

  @override
  String get message_download_in_progress => 'ダウンロード中...';

  @override
  String label_tag_notes(Object count) {
    return '$count 件のメモ';
  }

  @override
  String label_tags_and_notes(Object count1, Object count2) {
    return '$count1 件のタグと $count2 件のメモ';
  }

  @override
  String get message_delete_playlist_title => 'プレイリストを削除';

  @override
  String message_delete_playlist(Object name) {
    return 'この操作を行うと、プレイリスト「$name」は完全に削除されます。';
  }

  @override
  String message_delete_item(Object item) {
    return '「$item」は削除されました';
  }

  @override
  String message_app_up_to_date(Object currentVersion) {
    return '利用可能なアップデートはありません (現在のバージョン: $currentVersion)';
  }

  @override
  String get message_app_update_available => '新しいバージョンが利用可能です';

  @override
  String message_whats_new(Object version) {
    return 'What\'s New in $version';
  }

  @override
  String get label_next_meeting => '次回の会議';

  @override
  String label_date_next_meeting(Object date, Object hour, Object minute) {
    return '$date $hour:$minute';
  }

  @override
  String get label_workship_public_talk_choosing => 'ここで話の番号を選択...';

  @override
  String get action_public_talk_replace => '話の差し替え';

  @override
  String get action_public_talk_choose => '話を選択';

  @override
  String get action_public_talk_remove => '話を削除';

  @override
  String get action_congregations => '地方集会';

  @override
  String get congregations_edit_title => '地域の会衆を編集';

  @override
  String get congregations_name => '名前';

  @override
  String congregations_midweek(Object day, Object time) {
    return '週間集会: $day $time';
  }

  @override
  String congregations_weekend(Object day, Object time) {
    return '週末集会: $day $time';
  }

  @override
  String get congregations_go_there => 'そこに行く';

  @override
  String get congregations_all_updated => 'すべての会衆が更新されました。';

  @override
  String get action_meeting_management => '集会の計画';

  @override
  String get action_brothers_and_sisters => '兄弟姉妹';

  @override
  String get action_blocking_horizontally_mode => '水平方向のブロック';

  @override
  String get action_qr_code => 'QRコードを生成';

  @override
  String get action_scan_qr_code => 'QRコードをスキャン';

  @override
  String get settings_page_transition => 'ページの切り替え';

  @override
  String get settings_page_transition_bottom => '下からの切り替え';

  @override
  String get settings_page_transition_right => '右からの切り替え';

  @override
  String get label_research_all => 'すべて';

  @override
  String get label_research_wol => 'WOL';

  @override
  String get label_research_bible => '聖書';

  @override
  String get label_research_verses => '節';

  @override
  String get label_research_images => '画像';

  @override
  String get label_research_notes => 'ノート';

  @override
  String get label_research_inputs_fields => 'フィールド';

  @override
  String get label_research_wikipedia => 'ウィキペディア';

  @override
  String get meps_language => 'J';

  @override
  String get label_icon_commentary => '学習ノート';

  @override
  String get label_verses_side_by_side => '節を並べて表示';

  @override
  String get message_verses_side_by_side => '最初の2つの翻訳を並べて表示する';

  @override
  String get settings_menu_display_upper => 'メニュー';

  @override
  String get settings_show_publication_description => '出版物の説明を表示する';

  @override
  String get settings_show_publication_description_subtitle =>
      'ウェブサイト上の説明をタイトルの下に表示します。';

  @override
  String get settings_show_document_description => 'ドキュメントの説明を表示する';

  @override
  String get settings_show_document_description_subtitle =>
      'ウェブサイト上の説明をドキュメントの下に表示します。';

  @override
  String get settings_menu_auto_open_single_document => 'ドキュメントを直接開く';

  @override
  String get settings_menu_auto_open_single_document_subtitle =>
      'ドキュメントが1つしかない場合は、メニューを表示せずに開きます。';

  @override
  String get settings_display_preferences_upper => '表示';

  @override
  String get settings_show_preaching_tab => '「宣教」タブを表示';

  @override
  String get settings_show_preaching_tab_subtitle =>
      'ナビゲーションバーの「宣教」タブを表示または非表示にします。';

  @override
  String get settings_first_dialog_docked => '最初のウィンドウを下部に固定';

  @override
  String get settings_first_dialog_docked_subtitle =>
      '縦向きでは、最初のウィンドウ(聖句、メモなど)が画面下部に固定され、上に展開します。それ以外ではフローティングウィンドウのままです。反映するには開き直してください。';

  @override
  String get settings_new_design => '新デザイン(ベータ)';

  @override
  String get settings_new_design_subtitle => 'アプリの新しい表示を試せます。1月にデフォルトで有効になります。';

  @override
  String get settings_appearance_frequently_used => '頻繁に使用される出版物';

  @override
  String get settings_appearance_frequently_used_subtitle =>
      'ホームページの「お気に入り」セクションの下に、最も頻繁に使用される出版物を表示します';

  @override
  String get action_all_selection => 'すべて選択';

  @override
  String get action_translate => '翻訳する';

  @override
  String get action_open_in_everary => 'Everaryで開く';

  @override
  String get action_open_document => 'ドキュメントを開く';

  @override
  String get search_scope_article => '同じ記事内';

  @override
  String get search_scope_paragraph => '同じ段落内';

  @override
  String get search_scope_sentence => '同じ一文中';

  @override
  String get forebears_subtitle => '名前の由来';

  @override
  String get forebears_search_hint => '名前または苗字を検索...';

  @override
  String forebears_count_description(Object count) {
    return '約 $count 人がこの名前を持っています';
  }

  @override
  String get forebears_prevalent_label => '最も一般的：';

  @override
  String get forebears_density_label => '最高の密度：';

  @override
  String get forebears_map_title => '分布図';

  @override
  String get forebears_table_title => '国別の分布';

  @override
  String get forebears_external_link => 'Forebearsで詳細情報を見る';

  @override
  String get forebears_incidence_label => '出現数：';

  @override
  String get forebears_frequency_label => '頻度：';

  @override
  String get forebears_rank_label => '順位：';

  @override
  String get forebears_gender_stats_title => '性別の分布';

  @override
  String get forebears_table_header_place => '場所';

  @override
  String get forebears_table_header_incidence => '出現数';

  @override
  String get forebears_table_header_rank => '順位';

  @override
  String get forebears_empty_state_text =>
      'Forebearsで名前または苗字を検索して、世界的な分布を確認してください。';

  @override
  String get forebears_type_surname => '苗字';

  @override
  String get forebears_type_firstname => '名前';

  @override
  String forebears_frequency_format(Object ratio, Object total) {
    return '$total 人中 $ratio 人';
  }

  @override
  String get forebears_unknown => '不明';

  @override
  String get action_quit => '終了';

  @override
  String get message_quit_app => 'Everary アプリを終了してもよろしいですか？';

  @override
  String get sort_relevance => '関連性';

  @override
  String get sort_newest => '最新';

  @override
  String get sort_oldest => '古い順';

  @override
  String get settings_cloud_userdata_import => 'クラウドからデータを復元';

  @override
  String get settings_cloud_userdata_export => 'クラウドに保存';

  @override
  String get settings_cloud_userdata => 'クラウド';

  @override
  String get settings_cloud_userdata_upper => 'クラウド';

  @override
  String get message_file_format_title => '無効なファイル形式';

  @override
  String message_file_format_error(Object wrongExtension) {
    return '選択されたファイル（$wrongExtension）は正しい形式ではありません。';
  }

  @override
  String message_file_format_expected(Object expectedFormatsText) {
    return 'サポートされている形式: $expectedFormatsText';
  }

  @override
  String message_export_playlist_failed_content(Object playlistName) {
    return 'プレイリスト「$playlistName」をエクスポートできません。';
  }

  @override
  String action_download_videos_label(Object label) {
    return '$label で動画をダウンロード';
  }

  @override
  String get message_tag_already_exist_title => 'カテゴリは既に存在します';

  @override
  String message_tag_already_exist_content(Object tagName) {
    return 'カテゴリ「$tagName」は既に存在します。';
  }

  @override
  String message_file_format_error_multiple(Object invalidFilesList) {
    return '以下のファイルは許可されている拡張子ではありません:\\n- $invalidFilesList';
  }

  @override
  String get label_research_dictionary => '辞書';

  @override
  String get terms_title => '利用規約';

  @override
  String get terms_last_update => '最終更新日：2026年10月13日';

  @override
  String get terms_intro =>
      'Everaryアプリへようこそ。このアプリをダウンロード、インストール、または使用することにより、利用規約に異議なく同意したものとみなされます。これらの条件に同意されない場合は、アプリを使用しないでください。';

  @override
  String get terms_scroll_to_accept => '同意するには、ドキュメントの一番下までスクロールしてください。';

  @override
  String get terms_must_accept => 'アプリを使用するには、これらの条件に同意する必要があります。';

  @override
  String get terms_article_1_title => '第1条 – サービスの目的と説明';

  @override
  String get terms_article_1_p1 =>
      'Everaryは、クリスチャン生活に関連する個人データやコンテンツの管理、閲覧、整理をユーザーが支援することを目的とした、独立したサードパーティアプリです。';

  @override
  String get terms_article_1_notice_title => '提携関係の非該当に関する重要なお知らせ';

  @override
  String get terms_article_1_notice_text =>
      'Everaryは完全に独立したアプリケーションです。ペンシルベニア州ウオッチタワー・バイブル・アンド・トラクト・ソサエティ（Watch Tower Bible and Tract Society of Pennsylvania）、JW.ORGウェブサイト、あるいはEveraryアプリに関連する他のいかなる組織や公式ブランドとも、提携、関連、承認、支持、後援、または公式なつながりは一切ありません。';

  @override
  String get terms_article_2_title => '第2条 – アクセシビリティとサービスの維持';

  @override
  String get terms_article_2_p1 => '発行者は、アプリを利用可能かつ機能的な状態に保つよう努めます。ただし、';

  @override
  String get terms_article_2_p1_highlight =>
      '発行者は、アプリの生涯にわたる維持、継続性、または中断のない可用性をいかなる形でも保証するものではありません。';

  @override
  String get terms_article_2_p2_intro => '発行者は、いつでも、予告なしに、補償なしに、以下の権利を留保します：';

  @override
  String get terms_article_2_p2_item1 =>
      'アプリの全部または一部へのアクセスを変更、一時停止、中断、または完全に停止すること；';

  @override
  String get terms_article_2_p2_item2 => 'アップデート、バグ修正、または保守作業を実施すること。';

  @override
  String get terms_article_3_title => '第3条 – 再配布および共有の禁止（インストールファイル）';

  @override
  String get terms_article_3_p1_label => '個人利用ライセンス：';

  @override
  String get terms_article_3_p1_text => '本アプリは、厳に個人的、私的かつ非商業的な使用のために提供されています。';

  @override
  String get terms_article_3_p2_label => '共有の禁止：';

  @override
  String get terms_article_3_p2_text =>
      '発行者の事前の明示的な書面による許可なしに、Everaryアプリのインストールファイル（APKまたはその他の形式）をいかなる形式でも第三者に再配布、共有、再ホスト、販売、賃貸、サブライセンス、または拡散することは固く禁じられています。';

  @override
  String get terms_article_3_p3 =>
      'インストールファイルの不正な共有または拡散は、本利用規約の違反を構成し、アプリを使用する権利の即時取り消しにつながる可能性があります。';

  @override
  String get terms_article_4_title => '第4条 – ユーザーデータの管理とバックアップ';

  @override
  String get terms_article_4_p1_label => 'ユーザーの責任：';

  @override
  String get terms_article_4_p1_text =>
      'ユーザーは、アプリ内で入力、インポート、バックアップ、変更、または操作するデータ、ファイル、およびコンテンツ（特に.jwlibraryファイル）について単独で責任を負います。';

  @override
  String get terms_article_4_p2_intro =>
      '免責事項：発行者は、以下の場合においていかなる責任も負わないものとします：';

  @override
  String get terms_article_4_p2_item1 =>
      'データベースまたは個人ファイルの、部分的または全体的な紛失、破損、改ざん、消去、または劣化；';

  @override
  String get terms_article_4_p2_item2 => 'バックアップファイルのインポートまたはエクスポート中の不具合やエラー；';

  @override
  String get terms_article_4_p2_item3 =>
      'オペレーティングシステム、ユーザーのハードウェア、またはアプリのアップデートの結果として発生する、データベースの非互換性または破損。';

  @override
  String get terms_article_4_p3 =>
      'ユーザーは、安全な外部メディアにデータの定期的かつ独立したバックアップを作成することを強くお勧めします。';

  @override
  String get terms_article_5_title => '第5条 – 個人データと機密保持';

  @override
  String get terms_article_5_p1 =>
      '発行者は使用状況データを一切収集しません：アプリには視聴者測定ツール、広告、追跡機能は組み込まれていません。あなたの個人データ（.jwlibraryファイル、メモなど）はあなたのデバイスに残り、発行者に送信されることはありません。';

  @override
  String get terms_article_5_p2_intro =>
      '処理されるのは以下の情報のみであり、フィードバック機能を使用する場合に限ります：';

  @override
  String get terms_article_5_p2_item1 => '名、姓、生年月日；';

  @override
  String get terms_article_5_p2_item2 => '作成するフィードバックの内容。';

  @override
  String get terms_article_5_p3 =>
      'この情報は、フィードバックを送信および閲覧できるように「アカウント」を見つけるためにのみ使用されます。販売されることも、賃貸されることも、広告や商業目的で使用されることもありません。';

  @override
  String get terms_article_5_p4 =>
      'この処理はあなたの同意に基づいています。この情報はあなたが自発的に入力することによって提供されます。フィードバック機能はオプションであり、なしでもアプリは使用できます。データはこのサービスの運営に必要な期間保存され、簡単な要求により削除されます。';

  @override
  String get terms_article_5_p5 =>
      'GDPRおよび個人情報保護法に基づき、お客様にはデータのアクセス、訂正、消去、異議申し立て、制限、およびポータビリティの権利があります。これらを行使するには、次のアドレスで発行者にお問い合わせください：nodemse.bourmault@gmail.com。また、CNIL（www.cnil.fr）に苦情を申し立てることもできます。';

  @override
  String get terms_article_6_title => '第6条 – サードパーティのコンテンツ';

  @override
  String get terms_article_6_p1 =>
      '本アプリは、第三者に属するコンテンツ（テキスト、出版物、メディアなど）を表示またはアクセスを提供することがあります。これらのコンテンツは所有者の独占的財産であり続け、それぞれの利用規約が適用されます。発行者は、その可用性、正確性、または内容について責任を負いません。';

  @override
  String get terms_article_7_title => '第7条 – 知的財産権';

  @override
  String get terms_article_7_p1 =>
      'Everaryアプリのアーキテクチャ、構造、デザイン、グラフィカルインターフェース、ソースコードは、オープンソースの要素およびサードパーティ製コンポーネントを除き、発行者の独占的財産です。';

  @override
  String get terms_article_7_p2 =>
      '第三者に属するすべての商標、ロゴ、ドメイン名、およびその他の知的財産権の要素（EveraryおよびJW.ORGを含みます）は、それぞれの所有者の独占的財産のままです。';

  @override
  String get terms_article_8_title => '第8条 – 責任の制限';

  @override
  String get terms_article_8_p1 =>
      '本アプリは、明示または黙示を問わず、いかなる種類の保証もなく、「現状のまま」（「as is」）および「利用可能な範囲で」提供されます。';

  @override
  String get terms_article_8_p2 =>
      '法律で認められる範囲において、発行者は、アプリの使用または使用不能に起因する直接的、間接的、付随的、特別、または派生的な損害（データの損失、時間の損失、業務の中断、またはデバイスの不具合を含みますが、これらに限定されません）について、いかなる場合も責任を負わないものとします。';

  @override
  String get terms_article_9_title => '第9条 – 利用規約の変更';

  @override
  String get terms_article_9_p1 =>
      '発行者は、いつでも本利用規約を変更する権利を留保します。変更は、アプリ内またはサービスの公式サポートで公開された時点で有効になります。重要な変更の後、利用規約への再同意を求められる場合があります。変更の公開後にアプリを継続して使用することは、新しい条件の完全かつ全面的な同意を意味します。';

  @override
  String get terms_article_10_title => '第10条 – 準拠法と管轄裁判所';

  @override
  String get terms_article_10_p1 =>
      '本利用規約はフランス法に準拠します。その解釈、有効性、または執行に関するあらゆる紛争は、消費者に適用される強行法規の管轄規則を条件として、管轄権を有するフランスの裁判所の管轄に属するものとします。';

  @override
  String get feedback_title => 'ユーザーフィードバック';

  @override
  String get feedback_empty_matching => '条件に一致するフィードバックはありません。';

  @override
  String get feedback_empty => 'まだフィードバックはありません';

  @override
  String get feedback_comment_hint => 'コメントを追加...';

  @override
  String get feedback_edit => 'フィードバックを編集';

  @override
  String get feedback_new => '新しいフィードバック';

  @override
  String get feedback_add_image => '画像を追加';

  @override
  String get feedback_sort => '並べ替え';

  @override
  String get feedback_sort_popular => '人気順';

  @override
  String get feedback_sort_recent => '新着順';

  @override
  String get feedback_sort_updated => '最近のアクティビティ';

  @override
  String get feedback_sort_comments => 'コメント数順';

  @override
  String get feedback_admin_banner => '管理者モード — すべての編集、削除、ステータスの変更が可能です。';

  @override
  String feedback_admin_banner_named(Object name) {
    return '管理者モード · $name — すべての編集、削除、ステータスの変更が可能です。';
  }

  @override
  String get feedback_stat_feedbacks => 'フィードバック';

  @override
  String get feedback_stat_in_progress => '進行中';

  @override
  String get feedback_stat_resolved => '解決済み';

  @override
  String get feedback_stat_mine => '自分';

  @override
  String get feedback_filter_all => 'すべて';

  @override
  String get feedback_filter_mine => '自分のフィードバック';

  @override
  String get feedback_filter_all_statuses => 'すべてのステータス';

  @override
  String get feedback_answered_uppercase => '回答済み';

  @override
  String get feedback_admin_actions => '管理者アクション';

  @override
  String get feedback_change_status => 'ステータスを変更';

  @override
  String get feedback_change_priority => '優先度を変更';

  @override
  String get feedback_official_response => '公式回答';

  @override
  String get feedback_pin => 'ピン留め';

  @override
  String get feedback_unpin => 'ピン留め解除';

  @override
  String get feedback_lock_comments => 'コメントをロック';

  @override
  String get feedback_unlock_comments => 'ロック解除';

  @override
  String get feedback_detail_title => '詳細';

  @override
  String get feedback_not_found => 'このフィードバックはもう存在しません。';

  @override
  String get feedback_pinned_uppercase => 'ピン留め済み';

  @override
  String feedback_edited_suffix(Object date) {
    return ' · 編集済み $date';
  }

  @override
  String get feedback_no_description => '説明はありません。';

  @override
  String get feedback_copied => 'コピー完了';

  @override
  String get feedback_admin_panel => '管理パネル';

  @override
  String get feedback_status => 'ステータス';

  @override
  String get feedback_priority => '優先度';

  @override
  String get feedback_pin_to_top => 'リストの一番上にピン留め';

  @override
  String get feedback_team_response => 'チームの回答';

  @override
  String get feedback_technical_info => 'テクニカル情報';

  @override
  String get feedback_system => 'システム';

  @override
  String get feedback_device => 'デバイス';

  @override
  String get feedback_created_on => '作成日';

  @override
  String get feedback_updated_on => '更新日';

  @override
  String get feedback_history => '履歴';

  @override
  String feedback_created_by(Object name) {
    return '作成者: $name';
  }

  @override
  String feedback_status_changed(Object status) {
    return 'ステータス → $status';
  }

  @override
  String feedback_status_changed_by(Object name, Object status) {
    return 'ステータス → $status (担当: $name)';
  }

  @override
  String feedback_comments_count(Object count) {
    return 'コメント ($count)';
  }

  @override
  String get feedback_sort_comments_tooltip => 'コメントを並べ替え';

  @override
  String get feedback_comments_oldest => '古い順';

  @override
  String get feedback_comments_newest => '新しい順';

  @override
  String get feedback_comments_top => 'いいね順';

  @override
  String get feedback_no_comments => 'コメントはありません。最初の反応者になりましょう！';

  @override
  String get feedback_official_uppercase => '公式';

  @override
  String get feedback_edited => '(編集済み)';

  @override
  String get feedback_reply => '返信';

  @override
  String get feedback_edit_comment => 'コメントを編集';

  @override
  String get feedback_comment => 'コメント';

  @override
  String get feedback_delete_confirm_title => '削除しますか？';

  @override
  String get feedback_delete_reply_confirm => 'このコメントを削除しますか？';

  @override
  String get feedback_delete_comment_confirm => 'このコメントを削除しますか？返信もすべて削除されます。';

  @override
  String get feedback_comments_locked => 'コメントはロックされています。';

  @override
  String feedback_reply_to(Object name) {
    return '$name への返信';
  }

  @override
  String get feedback_post_as_official => '公式回答として投稿';

  @override
  String get transfer_title => 'クイック転送';

  @override
  String get transfer_ready => '転送の準備完了';

  @override
  String get transfer_unknown_device => '不明なデバイス';

  @override
  String get transfer_receive => '受信';

  @override
  String get transfer_waiting_for_send => '送信待ち';

  @override
  String get transfer_send => '送信';

  @override
  String get transfer_search_for_device => 'デバイスを検索';

  @override
  String get transfer_searching_devices => '近くのデバイスを検索中...';

  @override
  String get transfer_waiting_for_connection => '接続待ち...';

  @override
  String get transfer_tap_receive_or_send => '「受信」または「送信」をタップ';

  @override
  String transfer_devices_detected(Object count) {
    return '検出されたデバイス ($count)';
  }

  @override
  String get transfer_device => 'デバイス';

  @override
  String get transfer_waiting_for_send_status => '送信待ち...';

  @override
  String get transfer_searching_devices_status => 'デバイスを検索中...';

  @override
  String get transfer_receiving => '受信中...';

  @override
  String get transfer_file_sent => 'ファイルの送信に成功しました！';

  @override
  String get transfer_preparing_file => 'ファイルを準備中...';

  @override
  String get transfer_imported_successfully => 'バックアップのインポートに成功しました！';

  @override
  String get transfer_finished => '転送完了';

  @override
  String get transfer_backup_installed => 'バックアップはこのデバイスに正常にインストールされました。';

  @override
  String get transfer_receiving_status => '受信中';

  @override
  String get transfer_stopped => '転送停止';

  @override
  String get predication_choose_existing_contact => '既存の連絡先を選択';

  @override
  String get predication_new_contact => '新しい連絡先';

  @override
  String get predication_bible_studies => '聖書レッスン';

  @override
  String get predication_no_bible_studies => '聖書レッスンなし';

  @override
  String get predication_no_sessions_recorded => '記録されたセッションはありません';

  @override
  String get predication_last_study => '最後のレッスン:';

  @override
  String get predication_next_study => '次回のレッスン:';

  @override
  String get predication_edit_session => 'セッションを編集';

  @override
  String get predication_add_session_manually => '手動でセッションを追加';

  @override
  String get predication_date_and_time => '日時';

  @override
  String get predication_no_session => 'セッションなし';

  @override
  String get predication_new_visits => '新しい訪問';

  @override
  String get predication_no_visits => '訪問なし';

  @override
  String get predication_no_visits_recorded => '記録された訪問はありません';

  @override
  String get predication_edit_visit => '訪問を編集';

  @override
  String get predication_add_visit_manually => '手動で訪問を追加';

  @override
  String get predication_choose_contact => '連絡先を選択';

  @override
  String get predication_no_contact_found => '連絡先が見つかりません。';

  @override
  String get predication_search_name => '名前を検索';

  @override
  String get predication_future_statuses => '将来のステータス';

  @override
  String get predication_auxiliary_pioneer => '補助開拓者';

  @override
  String get predication_permanent_pioneer => '正規開拓者';

  @override
  String get predication_special_pioneer => '特別開拓者';

  @override
  String get predication_start_month => '開始月';

  @override
  String get predication_keep_status => '翌月以降もステータスを維持';

  @override
  String get predication_calculate_prorata => '日割り計算する';

  @override
  String get predication_no_service_scheduled => '現在予定されている奉仕はありません。';

  @override
  String get predication_no_visits_in_progress => '進行中の訪問はありません';

  @override
  String get predication_service_year => '奉仕年度';

  @override
  String get predication_cancel_service => 'この奉仕をキャンセル';

  @override
  String get predication_add_or_edit_territories => '自分の領域を追加または編集';

  @override
  String get predication_territories => '領域';

  @override
  String get predication_no_territory_created => '作成された領域はありません';

  @override
  String get predication_letters_and_qr => '手紙とQR';

  @override
  String get predication_no_letters_created => '作成された手紙はありません';

  @override
  String get predication_delete_letter_qr_title => 'この手紙またはQRコードを削除しますか？';

  @override
  String predication_delete_letter_qr_content(
    Object firstName,
    Object lastName,
  ) {
    return '$firstName $lastName の手紙またはQRコード、およびすべてのセッションが削除されます。この操作は元に戻せません。';
  }

  @override
  String get predication_choose_publication => '出版物を選択';

  @override
  String get predication_document_chapter => '文書 / 章';

  @override
  String get predication_activity_title => '宣教活動';

  @override
  String get predication_no_activity_today => '本日の活動はありません';

  @override
  String get predication_no_period_today => 'この日の記録された期間はありません。';

  @override
  String get predication_select_student_hint => '生徒を選択...';

  @override
  String get predication_no_student_selected => '生徒が選択されていません';

  @override
  String get predication_companions_uppercase => '宣教の伴侶';

  @override
  String get predication_add_companion => '伴侶を追加...';

  @override
  String get predication_no_companion_selected => '伴侶が選択されていません';

  @override
  String get predication_notes_remarks => 'メモ / 備考';

  @override
  String get transfer_local_between_devices => 'デバイス間でローカルに転送';

  @override
  String get playlist_no_downloaded_items => 'このプレイリストにダウンロードされたアイテムはありません。';

  @override
  String get predication_select_student => '生徒を選択';

  @override
  String get predication_no_student_found => '生徒が見つかりません';

  @override
  String get predication_select_people => '人を選択';

  @override
  String get predication_add_from_contacts => '連絡先から追加';

  @override
  String get predication_no_person_found => '人物が見つかりません';

  @override
  String predication_bible_study_with(Object name) {
    return '聖書レッスン: $name';
  }

  @override
  String get predication_bible_study_with_prefix => '聖書レッスン（対象：';

  @override
  String get predication_preaching_with => '宣教（同行：';

  @override
  String get predication_activity_comments => 'コメントまたは宣教のメモ';

  @override
  String get predication_edit_activity => '活動を編集';

  @override
  String get predication_new_activity => '新しい活動';

  @override
  String get predication_activity_date => '活動日';

  @override
  String get predication_ministry_time => '宣教の時間';

  @override
  String get predication_bible_studies_given => '行った聖書レッスン';

  @override
  String get predication_duration_minutes => '所要時間 (分)';

  @override
  String get predication_notes_optional => 'メモ (任意)';

  @override
  String get predication_visit_notes_hint => 'メモ (話題、感想など)';

  @override
  String get predication_delete_session_title => 'このセッションを削除しますか？';

  @override
  String get predication_delete_session_content =>
      'この生徒のこのセッションが削除されます。この操作は取り消せません。';

  @override
  String get predication_delete_bible_study_title => 'この聖書研究を削除しますか？';

  @override
  String predication_delete_bible_study_with_name_content(Object name) {
    return '$name との聖書研究およびすべてのセッションが完全に削除されます。';
  }

  @override
  String predication_delete_bible_study_content(
    Object firstName,
    Object lastName,
  ) {
    return '$firstName $lastName との聖書研究およびすべてのセッションが削除されます。この操作は取り消せません。';
  }

  @override
  String get predication_delete_visit_title => 'この訪問を削除しますか？';

  @override
  String get predication_delete_visit_file_title => 'この訪問記録ファイルを削除しますか？';

  @override
  String predication_delete_visit_file_with_name_content(Object name) {
    return '$name のファイルとすべての履歴が完全に削除されます。';
  }

  @override
  String predication_delete_visit_content(Object firstName, Object lastName) {
    return '$firstName $lastName のファイルとすべての履歴が削除されます。';
  }

  @override
  String predication_last_visit(Object count, Object date) {
    return '前回の訪問: $date ($count)';
  }

  @override
  String predication_sessions_total_one(Object duration) {
    return '合計: $duration (1 セッション)';
  }

  @override
  String predication_sessions_total_other(Object count, Object duration) {
    return '合計: $duration ($count セッション)';
  }

  @override
  String predication_marker_paragraph(Object number) {
    return '段落 $number';
  }

  @override
  String predication_marker_verse(Object number) {
    return '節 $number';
  }

  @override
  String predication_marker_paragraphs_range(Object end, Object start) {
    return '段落 $start ～ $end';
  }

  @override
  String predication_marker_verses_range(Object end, Object start) {
    return '節 $start ～ $end';
  }

  @override
  String predication_marker_todo(Object marker) {
    return 'やること: $marker';
  }

  @override
  String get predication_publication => '出版物';

  @override
  String get predication_publication_not_downloaded =>
      'この出版物はダウンロードされていないか、ドキュメントが含まれていません。';

  @override
  String predication_start_date_label(Object date) {
    return '開始: $date';
  }

  @override
  String predication_goal_remaining(Object remaining, Object target) {
    return '目標: $target — 残り: $remaining';
  }

  @override
  String predication_monthly_goal_remaining(Object remaining, Object target) {
    return '今月の目標: $target — 残り: $remaining';
  }

  @override
  String predication_annual_goal_remaining(Object remaining, Object target) {
    return '年間の目標: $target — 残り: $remaining';
  }

  @override
  String get predication_people_to_revisit_count_one => '再訪問する人 1人';

  @override
  String predication_people_to_revisit_count_other(Object count) {
    return '再訪問する人 $count人';
  }

  @override
  String get predication_active_bible_studies_count_one => 'アクティブな聖書研究 1件';

  @override
  String predication_active_bible_studies_count_other(Object count) {
    return 'アクティブな聖書研究 $count件';
  }

  @override
  String get predication_status => 'ステータス';

  @override
  String get predication_this_month => '今月';

  @override
  String get predication_no_hours_goal => 'このステータスの時間目標はありません。';

  @override
  String get predication_goal => '目標';

  @override
  String get predication_achieved => '達成';

  @override
  String get predication_exceeded => '超過';

  @override
  String get predication_remaining_for_me => '残り';

  @override
  String get predication_days_left => '残り日数';

  @override
  String get predication_per_day => '1日あたり';

  @override
  String get predication_per_month => '1月あたり';

  @override
  String get predication_no_name => '無名';

  @override
  String get predication_outing_count_one => '外出 1回';

  @override
  String predication_outing_count_other(Object count) {
    return '外出 $count回';
  }

  @override
  String predication_last_outing_suffix(Object date) {
    return ' · 前回: $date';
  }

  @override
  String get predication_delete_activity_title => 'このアクティビティを削除しますか？';

  @override
  String get predication_delete_activity_content =>
      'このアクティビティが削除されます。この操作は取り消せません。';

  @override
  String predication_month_total(Object month, Object total) {
    return '$month - 合計: $total';
  }

  @override
  String get predication_week_short => '週';

  @override
  String predication_total_value(Object value) {
    return '合計: $value';
  }

  @override
  String predication_entry_summary(Object credit, Object preaching) {
    return '伝道: $preaching | クレジット: $credit';
  }

  @override
  String predication_period_title(Object hours, Object number) {
    return '期間 $number: $hours';
  }

  @override
  String predication_credit_line(Object credit) {
    return 'クレジット: $credit';
  }

  @override
  String predication_credit_line_with_notes(Object credit, Object notes) {
    return 'クレジット: $credit | メモ: $notes';
  }

  @override
  String get predication_start_time => '開始時刻';

  @override
  String get predication_start_time_optional_uppercase => '開始時刻 (任意)';

  @override
  String get predication_all_day => '終日';

  @override
  String get predication_remove_time => '時刻を削除';

  @override
  String get predication_preaching_time_uppercase => '伝道時間';

  @override
  String get predication_hours => '時間';

  @override
  String get predication_minutes_short => '分';

  @override
  String get predication_credit_uppercase => '時間クレジット';

  @override
  String get predication_credit_hours => 'クレジット (時間)';

  @override
  String get predication_credit_minutes => 'クレジット (分)';

  @override
  String get predication_unknown => '不明';

  @override
  String predication_create_named(Object name) {
    return '「$name」を作成';
  }

  @override
  String get people_search_contact => '連絡先を検索';

  @override
  String get people_import_contacts => '連絡先をインポート';

  @override
  String get people_import_from_contacts => 'マイ連絡先からインポート';

  @override
  String get people_edit_contact => '連絡先を編集';

  @override
  String get people_no_contact_matches => 'この検索に一致する連絡先はありません。';

  @override
  String get people_new_manual_contact => '新しい手動の連絡先';

  @override
  String get people_search_name_hint => '名前を検索...';

  @override
  String get people_last_name => '姓';

  @override
  String get people_phone => '電話';

  @override
  String get people_email_optional => 'メール（任意）';

  @override
  String get people_address_optional => '住所（任意）';

  @override
  String get people_linked_contact => 'リンクされた連絡先 ✓';

  @override
  String get debug_page_title => 'デバッグページ';

  @override
  String get debug_databases => 'データベース';

  @override
  String get debug_detach_databases => 'すべてのデータベースをデタッチ';

  @override
  String get debug_delete_catalog_mediator => 'Catalog と Mediator を削除';

  @override
  String get debug_logs_diagnostics => 'ログと診断';

  @override
  String get debug_send_log_file => 'ログファイルを送信';

  @override
  String get debug_share_log_description => 'アプリのログを共有または送信';

  @override
  String get debug_copy_logs => 'ログをコピー';

  @override
  String get debug_copy_log_description => 'ログテキストをクリップボードにコピー';

  @override
  String get debug_backup_drive => 'バックアップとドライブ';

  @override
  String get debug_export_backup_description => 'ユーザーバックアップファイルを生成してエクスポート';

  @override
  String get debug_sync_drive => '同期 / ドライブに保存';

  @override
  String get debug_send_backup_cloud => 'バックアップを直接クラウドに送信';

  @override
  String get debug_databases_detached => 'すべてのデータベースがデタッチされ、閉じられました。';

  @override
  String get debug_databases_deleted =>
      'Catalog および Mediator データベースの削除に成功しました！';

  @override
  String get debug_logs_copied => 'ログがクリップボードにコピーされました。';

  @override
  String get person_status_bible_student => '聖書研究者';

  @override
  String get person_status_unbaptized_publisher => 'バプテスマを受けていない伝道者';

  @override
  String get person_status_baptized_publisher => 'バプテスマを受けた伝道者';

  @override
  String person_status_other(Object statusType) {
    return 'ステータス #$statusType';
  }

  @override
  String get person_role_ministerial_servant => '奉仕の僕';

  @override
  String get person_role_elder => '長老';

  @override
  String person_role_other(Object roleType) {
    return '役割 #$roleType';
  }

  @override
  String person_period_from_to(Object end, Object start) {
    return '$start から $end まで';
  }

  @override
  String person_period_since(Object date) {
    return '$date から';
  }

  @override
  String person_period_until(Object date) {
    return '$date まで';
  }

  @override
  String get person_dates_not_provided => '日付が未入力です';

  @override
  String get person_edit_role => '役割を編集';

  @override
  String get person_edit_status => 'ステータスを編集';

  @override
  String get person_add_role => '役割を追加';

  @override
  String get person_add_status => 'ステータスを追加';

  @override
  String get person_start_date => '開始日';

  @override
  String get person_end_date => '終了日';

  @override
  String get person_leave_empty_hint => '日付がわからない場合は空白にしてください。';

  @override
  String get person_delete_role_title => 'この役割を削除しますか？';

  @override
  String get person_delete_status_title => 'このステータスを削除しますか？';

  @override
  String get person_delete_contact_title => 'この連絡先を削除しますか？';

  @override
  String get person_delete_contact_content =>
      'この操作は取り消せません（関連する聖書研究や訪問は残りますが、どの連絡先にも紐付けられなくなります）。';

  @override
  String get person_call => '通話';

  @override
  String get person_message => 'メッセージ';

  @override
  String get person_contact_details => '連絡先詳細';

  @override
  String get person_congregation => '会衆';

  @override
  String get congregations_none => '地元の会衆はありません';

  @override
  String get person_no_congregation => '会衆なし';

  @override
  String get person_preaching_together => '一緒に伝道';

  @override
  String get person_no_outings_together => '一緒の外出なし';

  @override
  String get person_add_as_companion_hint => 'レポートに同行者としてこの人を追加する';

  @override
  String get person_hours_together_outings_one => '一緒に伝道 • 外出 1回';

  @override
  String person_hours_together_outings_other(Object count) {
    return '一緒に伝道 • 外出 $count回';
  }

  @override
  String get person_statuses => 'ステータス';

  @override
  String get person_no_status => 'ステータスなし';

  @override
  String get person_roles => '役割';

  @override
  String get person_no_role => '役割なし';

  @override
  String get person_end_today => '今日で終了';

  @override
  String get profile_title => 'マイプロフィール';

  @override
  String get profile_myself => '自分';

  @override
  String get profile_prompt => '情報を入力するには下をクリックしてください';

  @override
  String get profile_birth_date => '生年月日';

  @override
  String get profile_baptism_date => 'バプテスマ日';

  @override
  String get profile_not_provided => '未入力';

  @override
  String get profile_notes => '備考 / メモ';

  @override
  String get profile_email => 'メール';

  @override
  String get profile_address => '住所';

  @override
  String profile_baptism_info(Object date) {
    return 'バプテスマ: $date';
  }

  @override
  String get action_default_uppercase => 'デフォルト';

  @override
  String get settings_choose_display => '画面を選択';

  @override
  String get settings_open_source_licenses_description =>
      'アプリプラグインのオープンソースライセンスを表示';

  @override
  String get settings_log_file => 'ログファイル';

  @override
  String get settings_log_file_subtitle => 'ログファイルを送信';

  @override
  String get settings_webview_fast_subtitle =>
      'WebView Fastを使用してパフォーマンスを向上させますが、アプリの速度に問題が生じる場合があります。';

  @override
  String get settings_display_default_name => '画面';

  @override
  String get settings_display_selected => '選択済み';

  @override
  String get settings_cloud_send_delta => 'デルタを送信 (Drive)';

  @override
  String get settings_cloud_receive_deltas => 'デルタを取得 (Drive)';

  @override
  String get settings_import_delta_file => 'デルタをインポート (ファイル)';

  @override
  String get settings_export_delta_file => 'デルタをエクスポート (ファイル)';

  @override
  String get settings_userdata_export_to_jw_library => 'JW Library にエクスポート';

  @override
  String get settings_notifications_preaching_report => '伝道報告';

  @override
  String settings_notifications_preaching_report_subtitle(Object hour) {
    return '毎月1日、$hour';
  }

  @override
  String get notification_daily_text_title => '今日の聖句';

  @override
  String get notification_read_text => 'テキストを読む';

  @override
  String get notification_read_bible => '聖書を読む';

  @override
  String get notification_daily_text_body => 'ここをクリックして今日の聖句を読む';

  @override
  String get notification_bible_reading_title => '聖書通読';

  @override
  String get notification_bible_reading_body => 'ここをクリックして聖書を開く';

  @override
  String get notification_downloads_channel => 'ダウンロード';

  @override
  String get notification_download_progress_description => '進行状況付きのダウンロード通知';

  @override
  String get notification_downloads_complete_channel => 'ダウンロード完了';

  @override
  String get notification_download_complete_description => 'ダウンロード完了通知';

  @override
  String get cloud_update_from_cloud => 'クラウドから更新';

  @override
  String get cloud_less_recent_warning => 'クラウドのデータがデバイスよりも古いです。';

  @override
  String get cloud_this_device => 'このデバイス';

  @override
  String get cloud_importing_backup => 'Google Drive からバックアップをインポート中';

  @override
  String get cloud_sync_success => '同期に成功しました！';

  @override
  String get action_save_backup => 'バックアップを保存';

  @override
  String get releases_all_versions => 'すべてのバージョン';

  @override
  String get releases_title => 'アプリのアップデート';

  @override
  String get releases_filter_version => 'バージョンでフィルター:';

  @override
  String get label_commentary => '解説';

  @override
  String get label_medias => 'メディア';

  @override
  String get label_guide => 'リサーチガイド';

  @override
  String get label_footnotes => '脚注';

  @override
  String get label_versions => '圣书翻訳';

  @override
  String get predication_stats_title => '統計';

  @override
  String get predication_program_tab => 'プログラム';

  @override
  String get predication_status_stop_service => '伝道者 (奉仕を停止)';

  @override
  String get predication_hours_goal => '時間の目標';

  @override
  String get predication_goal_15h => '15時間';

  @override
  String get predication_goal_30h => '30時間';

  @override
  String get predication_until_further_notice => '追って通知するまで';

  @override
  String get predication_proportional_adjustment => '今年の時間を調整';

  @override
  String get predication_full_year_600h => '年間 (600時間)';

  @override
  String get predication_goal_monthly => '月間目標';

  @override
  String get predication_goal_annual => '年間目標';

  @override
  String get predication_goal_reached => '目標達成、おめでとうございます！';

  @override
  String get predication_goal_annual_reached => '年間目標達成、おめでとうございます！';

  @override
  String predication_service_year_title(Object end, Object start) {
    return '奉仕年度 $start-$end';
  }

  @override
  String get predication_total_preaching_credit => '合計 (伝道 + クレジット)';

  @override
  String get predication_monthly_average => '月平均';

  @override
  String get predication_outing_average => '出動ごとの平均';

  @override
  String get predication_outings_count => '出動回数';

  @override
  String get predication_preaching_days_count => '伝道日数';

  @override
  String get predication_annual_projection => '年間予測';

  @override
  String get predication_required_monthly_average => '必要な月平均';

  @override
  String get predication_monthly_hours_title => '月別時間';

  @override
  String get predication_companions_tab_year => '年';

  @override
  String get predication_companions_tab_total => '合計';

  @override
  String get predication_no_companions_recorded => '仲間と一緒に伝道した記録はありません。';

  @override
  String get predication_companions_title => '一緒に伝道した仲間';

  @override
  String get predication_bible_studies_and_visits_title => '聖書研究と再訪問';

  @override
  String get predication_active_bible_studies => '活発な聖書研究';

  @override
  String get predication_people_to_revisit => '再訪問するべき人々';

  @override
  String get predication_study_hours_annual => '研究子との時間 (年間)';

  @override
  String get predication_stats_menu_title => '統計';

  @override
  String get predication_stats_menu_subtitle => '時間、平均、一緒に伝道した仲間';

  @override
  String get predication_territories_menu_title => '区域';

  @override
  String get predication_letters_menu_title => '手紙 & QR';

  @override
  String get predication_letters_menu_subtitle => '手紙による伝道と JW.ORG のリンク';

  @override
  String get predication_forebears_menu_title => 'Forebears';

  @override
  String chronometer_lap(Object number) {
    return 'ラップ $number';
  }

  @override
  String get chronometer_lap_button => 'ラップ';

  @override
  String get chronometer_start => 'スタート';

  @override
  String get attendants_title => '集会の出席者数';

  @override
  String get attendants_count_label => '出席者数';

  @override
  String get action_attendants => '案内係';

  @override
  String get workship_no_program_convention => '地区大会のプログラムはありません';

  @override
  String get workship_no_program_circuit_br => '支部代表者を伴う巡回大会のプログラムはありません';

  @override
  String get workship_no_program_circuit_co => '巡回監督を伴う巡回大会のプログラムはありません';

  @override
  String get people_sort_and_filter => '並べ替えとフィルター';

  @override
  String get people_sort_name => '名前';

  @override
  String get people_congregation => '会衆';

  @override
  String get people_status => 'ステータス';

  @override
  String get people_role => '役割';

  @override
  String get people_sort_status_pioneers_first => 'ステータス（開拓者を先頭に）';

  @override
  String get people_sort_role_elders_first => '役割（長老、援助奉仕者…）';

  @override
  String get people_all_congregations => 'すべての会衆';

  @override
  String get people_all_statuses => 'すべてのステータス';

  @override
  String get people_all_pioneers => 'すべての開拓者';

  @override
  String get people_all_roles => 'すべての役割';

  @override
  String get people_pioneers => '開拓者';

  @override
  String get people_no_congregation => '会衆なし';

  @override
  String get people_no_status => 'ステータスなし';

  @override
  String get people_no_role => '役割なし';

  @override
  String get people_with_role => '役割あり';

  @override
  String get people_delete_contact => '連絡先を削除';

  @override
  String people_delete_contact_confirm(Object name) {
    return '$name を削除してもよろしいですか？';
  }

  @override
  String get people_contact_deleted => '連絡先を削除しました。';

  @override
  String get people_delete_multiple => '一括削除';

  @override
  String people_delete_multiple_confirm(Object count) {
    return '選択した $count 件の連絡先を削除しますか？';
  }

  @override
  String people_contacts_deleted(Object count) {
    return '$count 件の連絡先を削除しました。';
  }

  @override
  String people_congregation_of_contacts(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件の連絡先の会衆',
      one: '連絡先の会衆',
    );
    return '$_temp0';
  }

  @override
  String people_contacts_imported(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件の連絡先をインポートしました。',
      one: '1件の連絡先をインポートしました。',
    );
    return '$_temp0';
  }

  @override
  String people_selected_count(Object count) {
    return '$count 件選択中';
  }

  @override
  String get people_no_contact_matches_filters => 'これらのフィルターに一致する連絡先はありません。';

  @override
  String get people_empty_list =>
      '連絡先がありません。兄弟姉妹を手動で追加するか、\nスマートフォンの連絡先からインポートしてください。';

  @override
  String get pdf_import_title => 'Import PDF';

  @override
  String get pdf_import_replace_title => 'Replace PDF';

  @override
  String get pdf_import_label_title => 'Title';

  @override
  String get pdf_import_label_language => 'Language';

  @override
  String get pdf_import_label_category => 'Category';

  @override
  String get pdf_import_label_subcategory => 'Subcategory';

  @override
  String get pdf_import_subcategory_none => 'None';

  @override
  String get pdf_import_label_year => 'Year';

  @override
  String get pdf_import_year_helper => 'Used for sorting by year';

  @override
  String get pdf_import_choose_language => 'Choose a language';

  @override
  String get pdf_import_error => 'Error importing PDF';

  @override
  String get pdf_file_not_found => 'PDF file not found';

  @override
  String get pdf_delete_title => 'Delete PDF';

  @override
  String pdf_delete_confirm(Object title) {
    return 'Do you want to delete \"$title\"?';
  }

  @override
  String get note_editor_bold => '太字';

  @override
  String get note_editor_italic => '斜体';

  @override
  String get note_editor_underline => '下線';

  @override
  String get note_editor_spell => 'スペルチェック';

  @override
  String get note_editor_color => '文字色';

  @override
  String get note_editor_default_color => 'デフォルトの色';

  @override
  String get note_editor_left => '左揃え';

  @override
  String get note_editor_center => '中央揃え';

  @override
  String get note_editor_right => '右揃え';

  @override
  String get note_editor_ul => '箇条書き';

  @override
  String get note_editor_ol => '番号付きリスト';

  @override
  String get note_editor_checklist => 'チェックリスト';

  @override
  String get note_editor_quote => '引用';

  @override
  String get note_editor_undo => '元に戻す';

  @override
  String get note_editor_redo => 'やり直し';

  @override
  String get note_editor_caps => '大文字・小文字の切り替え (Aa → AA → aa)';

  @override
  String get note_editor_clear => '書式をクリア';

  @override
  String get note_editor_outdent => 'インデント解除';

  @override
  String get note_editor_indent => 'インデント';

  @override
  String get note_editor_link => 'リンク';

  @override
  String get note_editor_link_url => 'リンクのURL (https://…)';

  @override
  String get note_editor_remove_link => 'リンクを削除';

  @override
  String get note_editor_unlink => 'リンクを解除';

  @override
  String get note_editor_article => 'ドキュメントを挿入';

  @override
  String get note_editor_publication => '出版物を挿入';

  @override
  String get note_editor_media => '動画または音声を挿入';

  @override
  String get note_editor_image => '画像';

  @override
  String get note_editor_grid => '表';

  @override
  String get note_editor_columns => '列';

  @override
  String get note_editor_rows => '行';

  @override
  String get note_editor_insert => '挿入';

  @override
  String get note_editor_date => '日付';

  @override
  String get note_editor_today => '今日';

  @override
  String get note_editor_icon => 'アイコンを挿入';

  @override
  String get note_editor_icon_name => 'アイコン名 (例: puzzle-pieces)';

  @override
  String get note_editor_icon_none => 'アイコンなし';

  @override
  String get dialog_identification_title => '本人確認';

  @override
  String get dialog_identification_desc =>
      'この本人確認により、別のデバイスでもフィードバックを確認できるようになります。';

  @override
  String get dialog_identification_error_fields => '名、姓、生年月日を入力してください。';

  @override
  String get dialog_identification_error_save =>
      'プロフィールを保存できませんでした。接続を確認してもう一度お試しください。';

  @override
  String get delta_apply_title_one => '差分を適用';

  @override
  String delta_apply_title_many(Object count) {
    return '$count 件の差分を適用';
  }

  @override
  String get delta_device_default => 'デバイス';

  @override
  String get delta_full_label => '(完全)';

  @override
  String get delta_conflict_title => '競合が発生した場合：';

  @override
  String get delta_conflict_newest => '最新のものを保持';

  @override
  String get delta_conflict_mine => '自分のバージョンを保持';

  @override
  String get delta_conflict_theirs => '受信したバージョンを採用';

  @override
  String get delta_apply_button => '適用';

  @override
  String get delta_applying => '変更を適用中…';

  @override
  String get delta_applied_title => '差分が適用されました';

  @override
  String get delta_error_apply => '差分を適用できませんでした';

  @override
  String get pitch_plus_2 => '+2 半音上';

  @override
  String get pitch_plus_1 => '+1 半音上';

  @override
  String get pitch_normal => '標準ピッチ';

  @override
  String get pitch_minus_1 => '-1 半音下';

  @override
  String get pitch_minus_2 => '-2 半音下';

  @override
  String get territory_delete_confirm_title => 'この区域を削除しますか？';

  @override
  String get territory_delete_confirm_message => 'この区域は削除されます。この操作は元に戻せません。';

  @override
  String get html_editor_title => 'HTMLエディター';

  @override
  String get html_editor_placeholder => 'ここでHTMLを編集';

  @override
  String get rear_display_tooltip => '背面ディスプレイに表示';

  @override
  String get rear_display_sent => '背面ディスプレイに送信しました';

  @override
  String get rear_display_test_title => '背面ディスプレイのテスト';

  @override
  String get rear_display_test_subtitle => '背面ディスプレイに時計を表示';

  @override
  String get rear_display_clock_shown => '背面ディスプレイに時計を表示しました';

  @override
  String get congregation_optional => '会衆（任意）';

  @override
  String get congregation_none => 'なし';

  @override
  String get attribution_no_studies => '現在進行中の研究・訪問はありません。';

  @override
  String get congregation_not_found => '会衆が見つかりません';

  @override
  String get bible_chapters_unavailable => '章は利用できません。';

  @override
  String get feedback_priority_label => '優先度';

  @override
  String get error_generic => 'エラー';

  @override
  String get error_loading => '読み込みエラー';

  @override
  String get no_results => '結果なし';

  @override
  String no_definition_found(Object query) {
    return '「$query」の定義が見つかりませんでした。';
  }

  @override
  String no_wikipedia_found(Object query) {
    return '「$query」のWikipedia記事が見つかりませんでした。';
  }

  @override
  String publication_filename(Object name) {
    return 'ファイル名：$name';
  }

  @override
  String publication_filesize(Object size) {
    return 'サイズ：$size';
  }

  @override
  String publication_fileformat(Object format) {
    return '形式：$format';
  }

  @override
  String get widget_publication => '出版物';

  @override
  String get widget_publication_desc => 'ホーム画面に出版物を表示します';

  @override
  String get widget_daily_text => '今日の聖句';

  @override
  String get widget_daily_text_desc => '聖句付きの今日のテキスト';

  @override
  String get widget_meeting => '集会';

  @override
  String get widget_meeting_desc => '次の集会とカウントダウン';

  @override
  String get widget_meeting_next => '次の集会';

  @override
  String get widget_meeting_midweek => '平日の集会';

  @override
  String get widget_meeting_weekend => '週末の集会';

  @override
  String widget_meeting_countdown(Object days) {
    return 'あと$days日';
  }

  @override
  String get widget_meeting_today => '今日';

  @override
  String get widget_visits_desc =>
      'Les personnes à revoir et leur dernière visite';

  @override
  String get widget_studies_desc => 'Vos cours bibliques en cours';

  @override
  String get widget_reading_desc => '聖書朗読の進み具合';

  @override
  String get widget_ministry => '宣教';

  @override
  String get widget_ministry_desc => '宣教の統計';

  @override
  String get widget_ministry_hours => '時間';

  @override
  String get widget_ministry_studies => '研究';

  @override
  String get widget_ministry_add_time => '+ 時間を追加';

  @override
  String get widget_memorial => '記念式';

  @override
  String get widget_memorial_desc => '記念式までのカウントダウン';

  @override
  String widget_memorial_countdown(Object days) {
    return 'あと$days日';
  }

  @override
  String get widget_memorial_today => '今日です!';

  @override
  String get widget_yeartext => '年句';

  @override
  String get widget_yeartext_desc => '今年の年句';

  @override
  String get widget_quick_open => 'クイックアクセス';

  @override
  String get widget_quick_open_desc => '主な機能にすばやくアクセス';

  @override
  String get widget_quick_bible => '聖書';

  @override
  String get widget_quick_meetings => '集会';

  @override
  String get widget_quick_media => 'メディア';

  @override
  String get widget_quick_search => '検索';

  @override
  String get widget_add_to_home => 'ホーム画面に追加';

  @override
  String get widget_loading => '読み込み中...';

  @override
  String get widget_page_title => 'ウィジェット';

  @override
  String get widget_settings_subtitle => '今日のテキスト、集会、聖句、記念式…';

  @override
  String get widget_help_manual => 'ホーム画面を長押しして「ウィジェット」をタップすることもできます。';

  @override
  String get widget_unsupported => 'ウィジェットはモバイルでのみ利用できます。';

  @override
  String get widget_pin_failed => 'ウィジェットを追加できませんでした。';

  @override
  String get widget_memorial_unknown => '日付はまだ発表されていません';

  @override
  String get widget_meeting_none => '予定されている集会はありません';

  @override
  String get widget_meeting_none_hint => '「集会」タブで会衆を追加してください';

  @override
  String get widget_reading_none => '集会用のワークブックをダウンロードしてください';

  @override
  String get widget_yeartext_none => '年句は利用できません';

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
  String get study_empty => '個人研究はまだありません。';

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
