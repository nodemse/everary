// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'localization.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get search_hint => '검색...';

  @override
  String get action_about => '정보';

  @override
  String get action_accept => '수락';

  @override
  String get action_accept_uppercase => '수락';

  @override
  String get action_add => '추가';

  @override
  String get action_add_a_note => '메모 추가';

  @override
  String get action_add_a_tag => '태그 추가';

  @override
  String get action_add_from_camera => '카메라에서 추가';

  @override
  String get action_add_from_files => '파일에서 추가';

  @override
  String get action_add_from_photos => '사진에서 추가';

  @override
  String get action_add_playlist => '재생 목록 추가';

  @override
  String get action_add_to_playlist => '재생 목록에 추가';

  @override
  String get action_add_to_playlist_uppercase => '재생 목록에 추가';

  @override
  String get action_add_uppercase => '추가';

  @override
  String get action_allow => '허용';

  @override
  String get action_ask_me_again_later => '나중에 다시 확인';

  @override
  String get action_ask_me_again_later_uppercase => '나중에 다시 확인';

  @override
  String get action_back => '뒤로';

  @override
  String get action_backup_and_restore => '백업 및 복구';

  @override
  String get action_backup_create => '백업 파일 만들기';

  @override
  String get action_bookmark => '책갈피';

  @override
  String get action_bookmark_replace => '현재 위치로 책갈피 옮김';

  @override
  String get action_bookmark_uppercase => '책갈피';

  @override
  String get action_bookmarks => '책갈피';

  @override
  String get action_books => '성경';

  @override
  String get action_cancel => '취소';

  @override
  String get action_cancel_uppercase => '취소';

  @override
  String get action_change_color => '색상 변경';

  @override
  String get action_chapters => '장';

  @override
  String get action_chapters_uppercase => '장';

  @override
  String get action_chronometer => '스톱워치';

  @override
  String get action_check => '확인';

  @override
  String get action_clear => '삭제';

  @override
  String get action_clear_cache => '캐시 지우기';

  @override
  String get action_clear_selection => '선택 해제';

  @override
  String get action_close => '닫기';

  @override
  String get action_close_upper => '닫기';

  @override
  String get action_collapse => '접기';

  @override
  String get action_contents => '차례';

  @override
  String get action_continue => '계속';

  @override
  String get action_continue_uppercase => '계속';

  @override
  String get action_copy => '복사';

  @override
  String get action_copy_uppercase => '복사';

  @override
  String get action_copy_lyrics => '가사 복사';

  @override
  String get action_copy_subtitles => '자막 복사';

  @override
  String get action_create => '만들기';

  @override
  String get action_create_a_playlist => '재생 목록 만들기';

  @override
  String get action_create_a_playlist_uppercase => '재생 목록 만들기';

  @override
  String get action_customize => '사용자 설정';

  @override
  String get action_customize_uppercase => '사용자 설정';

  @override
  String get action_decline => '거부';

  @override
  String get action_decline_uppercase => '거부';

  @override
  String get action_define => '정의';

  @override
  String get action_define_uppercase => '정의';

  @override
  String get action_delete => '삭제';

  @override
  String get action_delete_all => '모두 삭제';

  @override
  String get action_delete_all_media => '모든 미디어';

  @override
  String get action_delete_all_media_uppercase => '모든 미디어';

  @override
  String get action_delete_audio => '오디오 파일 삭제';

  @override
  String action_delete_item(Object name) {
    return '\"$name\" 삭제';
  }

  @override
  String get action_delete_media_from_this_publication => '이 출판물에 있는 미디어';

  @override
  String get action_delete_media_from_this_publication_uppercase =>
      '이 출판물에 있는 미디어';

  @override
  String get action_delete_note => '메모 삭제';

  @override
  String get action_delete_publication => '출판물 삭제';

  @override
  String get action_delete_publication_media => '출판물과 미디어 모두 삭제';

  @override
  String get action_delete_publication_media_uppercase => '출판물과 미디어 모두 삭제';

  @override
  String get action_delete_publication_only => '출판물만 삭제';

  @override
  String get action_delete_publication_only_uppercase => '출판물만 삭제';

  @override
  String action_delete_publications(Object count) {
    return '$count개 삭제';
  }

  @override
  String get action_delete_uppercase => '삭제';

  @override
  String get action_deselect_all => '전체 선택 해제';

  @override
  String get action_discard => '나가기';

  @override
  String get action_display_furigana => '후리가나 표시';

  @override
  String get action_display_pinyin => '병음 표시';

  @override
  String get action_display_menu => '메뉴 표시';

  @override
  String get action_display_yale => '예일 로마자 표시';

  @override
  String get action_do_not_show_again => '다시 보지 않기';

  @override
  String get action_done => '완료';

  @override
  String get action_done_uppercase => '완료';

  @override
  String get action_download => '다운로드';

  @override
  String get action_download_all => '전체 다운로드';

  @override
  String get action_download_all_uppercase => '모두 다운로드';

  @override
  String get action_download_audio => '오디오 파일 다운로드';

  @override
  String action_download_audio_size(Object size) {
    return '오디오 파일 다운로드 ($size)';
  }

  @override
  String get action_download_bible => '성서 다운로드';

  @override
  String get action_download_media => '미디어 다운로드';

  @override
  String action_download_publication(Object title) {
    return '$title 다운로드';
  }

  @override
  String get action_download_supplemental_videos => '참조 동영상 다운로드';

  @override
  String get action_download_uppercase => '다운로드';

  @override
  String action_download_video(Object option, Object size) {
    return '다운로드 $option ($size)';
  }

  @override
  String get action_download_videos => '동영상 다운로드';

  @override
  String get action_duplicate => '복사본 만들기';

  @override
  String get action_edit => '수정';

  @override
  String get action_edit_uppercase => '수정';

  @override
  String get action_enter => '확인';

  @override
  String get action_enter_uppercase => '확인';

  @override
  String get action_expand => '펼치기';

  @override
  String get action_export => '내보내기';

  @override
  String get action_favorites_add => '즐겨찾기에 추가';

  @override
  String get action_favorites_remove => '즐겨찾기에서 제거';

  @override
  String get action_full_screen => '전체 화면';

  @override
  String get action_full_screen_exit => '전체 화면 종료';

  @override
  String get action_keep_system_bars => 'Conserver les barres système';

  @override
  String get action_go_to_playlist => '재생 목록으로 이동';

  @override
  String get action_go_to_publication => '해당 출판물로 이동';

  @override
  String get action_got_it => '확인';

  @override
  String get action_got_it_uppercase => '확인';

  @override
  String get action_hide => '숨기기';

  @override
  String get action_highlight => '하이라이트';

  @override
  String get action_history => '사용 기록';

  @override
  String get action_import_anyway => '그래도 가져오기';

  @override
  String get action_import_file => '파일 가져오기';

  @override
  String get action_import_publication => '출판물 가져오기';

  @override
  String get action_import_playlist => '재생 목록 가져오기';

  @override
  String get action_just_once => '한 번만 허용';

  @override
  String get action_just_once_uppercase => '한 번만 허용';

  @override
  String get action_keep_editing => '계속 편집';

  @override
  String get action_languages => '언어';

  @override
  String get action_later => '나중에';

  @override
  String get action_learn_more => '더 알아보기';

  @override
  String get action_make_available_offline => '오프라인에서 사용';

  @override
  String get action_media_minimize => '화면 최소화';

  @override
  String get action_media_restore => '화면 원상태로 복원';

  @override
  String get action_more_songs => '다른 노래 보기';

  @override
  String get action_navigation_menu_close => '내비게이션 메뉴 닫기';

  @override
  String get action_navigation_menu_open => '내비게이션 메뉴 열기';

  @override
  String get action_new_note_in_this_tag => '메모 추가';

  @override
  String get action_new_tag => '태그 추가';

  @override
  String get action_next => '다음';

  @override
  String get action_no => '아니요';

  @override
  String get action_note_minimize => '노트 최소화';

  @override
  String get action_note_restore => '노트 원상태로 복원';

  @override
  String get action_ok => '확인';

  @override
  String get action_open => '열기';

  @override
  String get action_open_in => '열기…';

  @override
  String get action_open_in_jworg => 'JW.ORG에서 열기';

  @override
  String get action_open_in_online_library => '온라인 라이브러리에서 열기';

  @override
  String get action_open_in_share => '링크 공유';

  @override
  String get action_open_in_share_file => '파일 공유';

  @override
  String get action_open_uppercase => '열기';

  @override
  String get action_outline_of_contents => '개요';

  @override
  String get action_outline_of_contents_uppercase => '개요';

  @override
  String get action_pause => '일시 정지';

  @override
  String get action_personal_data_backup => '백업 파일 만들기';

  @override
  String get action_personal_data_backup_internal => '최근 업데이트 때 생성된 임시 백업 파일';

  @override
  String get action_personal_data_backup_internal_uppercase =>
      '최근 업데이트 때 생성된 임시 백업 파일';

  @override
  String get action_personal_data_backup_uppercase => '백업 파일 만들기';

  @override
  String get action_personal_data_backup_what_i_have_now =>
      '현재 기기에 있는 데이터의 백업 파일';

  @override
  String get action_personal_data_backup_what_i_have_now_uppercase =>
      '현재 기기에 있는 데이터의 백업 파일';

  @override
  String get action_personal_data_delete_backup => '임시 백업 파일 지우기';

  @override
  String get action_personal_data_delete_backup_uppercase => '임시 백업 파일 지우기';

  @override
  String get action_personal_data_do_not_backup => '백업 파일 만들지 않기';

  @override
  String get action_personal_data_do_not_backup_uppercase => '백업 파일 만들지 않기';

  @override
  String get action_personal_data_keep_current => '현재 데이터 유지';

  @override
  String get action_personal_data_keep_current_uppercase => '현재 데이터 유지';

  @override
  String get action_personal_data_restore_internal_backup => '백업 파일 복구하기';

  @override
  String get action_personal_data_restore_internal_backup_uppercase =>
      '백업 파일 복구하기';

  @override
  String get action_play => '재생';

  @override
  String get action_play_all => '전체 재생';

  @override
  String get action_play_audio => '오디오 파일 재생';

  @override
  String get action_play_downloaded => '다운로드된 파일만 재생';

  @override
  String get action_play_this_track_only => '한 곡 재생';

  @override
  String get action_playlist_end_continue => '다음 영상 재생';

  @override
  String get action_playlist_end_freeze => '일시 중지';

  @override
  String get action_playlist_end_stop => '중지';

  @override
  String get action_previous => '이전';

  @override
  String get action_reading_mode => '읽기 모드';

  @override
  String get action_hide_highlights => '하이라이트 숨기기';

  @override
  String get action_refresh => '새로 고침';

  @override
  String get action_refresh_uppercase => '새로 고침';

  @override
  String get action_remove => '삭제';

  @override
  String action_remove_audio_size(Object size) {
    return '오디오 파일 삭제 ($size)';
  }

  @override
  String get action_remove_from_device => '기기에서 제거';

  @override
  String get action_remove_supplemental_videos => '참조 동영상 삭제';

  @override
  String get action_remove_tag => '태그 삭제';

  @override
  String get action_remove_uppercase => '삭제';

  @override
  String action_remove_video_size(Object size) {
    return '동영상 삭제 ($size)';
  }

  @override
  String get action_remove_videos => '동영상 삭제';

  @override
  String get action_rename => '이름 바꾸기';

  @override
  String get action_rename_uppercase => '이름 바꾸기';

  @override
  String get action_reopen_second_window => '다시 열기';

  @override
  String get action_replace => '바꾸기';

  @override
  String get action_reset => '리셋';

  @override
  String get action_reset_uppercase => '리셋';

  @override
  String get action_reset_today_uppercase => '오늘';

  @override
  String get action_restore => '복구';

  @override
  String get action_restore_a_backup => '백업 파일 복구하기';

  @override
  String get action_restore_uppercase => '복구';

  @override
  String get action_retry => '재시도';

  @override
  String get action_retry_uppercase => '재시도';

  @override
  String get action_save_image => '이미지 저장';

  @override
  String get action_search => '검색';

  @override
  String get action_search_uppercase => '검색';

  @override
  String get action_see_all => '모두 보기';

  @override
  String get action_select => '선택';

  @override
  String get action_select_all => '전체 선택';

  @override
  String get action_settings => '설정';

  @override
  String get action_settings_uppercase => '설정';

  @override
  String get action_share => '공유';

  @override
  String get action_share_uppercase => '공유';

  @override
  String get action_share_image => '이미지 공유';

  @override
  String get action_shuffle => '임의 재생';

  @override
  String get action_show_lyrics => '가사 보기';

  @override
  String get action_show_subtitles => '자막 보기';

  @override
  String get action_sort_by => '정렬 기준';

  @override
  String get action_stop_download => '다운로드 중지';

  @override
  String get action_stop_trying => '중지';

  @override
  String get action_stop_trying_uppercase => '중지';

  @override
  String get action_stream => '스트리밍';

  @override
  String get action_text_settings => '글자 크기';

  @override
  String get action_translations => '번역판 선택';

  @override
  String get action_trim => '자르기';

  @override
  String get action_try_again => '재시도';

  @override
  String get action_try_again_uppercase => '재시도';

  @override
  String get action_ungroup => '분할하기';

  @override
  String get action_update => '업데이트';

  @override
  String get action_update_all => '모두 업데이트';

  @override
  String action_update_audio_size(Object size) {
    return '오디오 파일 업데이트 ($size)';
  }

  @override
  String action_update_video_size(Object size) {
    return '동영상 업데이트 ($size)';
  }

  @override
  String get action_view_mode_image => '인쇄판';

  @override
  String get action_view_mode_text => '디지털판';

  @override
  String get action_view_picture => '삽화 보기';

  @override
  String get action_view_source => '원본 보기';

  @override
  String get action_view_text => '텍스트 보기';

  @override
  String get action_volume_adjust => '음량 조절';

  @override
  String get action_volume_mute => '무음';

  @override
  String get action_volume_unmute => '무음 해제';

  @override
  String get action_yes => '예';

  @override
  String get label_additional_reading => '더 읽어 보기';

  @override
  String label_all_notes(Object count) {
    return '$count개의 메모';
  }

  @override
  String label_all_tags(Object count) {
    return '$count개의 태그';
  }

  @override
  String get label_all_types => '모든 종류';

  @override
  String get label_audio_available => '오디오 파일 있음';

  @override
  String get label_breaking_news => '속보';

  @override
  String label_breaking_news_count(Object count, Object total) {
    return '$total개 중 $count';
  }

  @override
  String get label_color_blue => '파랑';

  @override
  String get label_color_green => '초록';

  @override
  String get label_color_orange => '오렌지';

  @override
  String get label_color_pink => '분홍';

  @override
  String get label_color_purple => '보라';

  @override
  String get label_color_yellow => '노랑';

  @override
  String label_convention_day(Object number) {
    return '$number일째';
  }

  @override
  String get label_convention_releases => '대회 발표물';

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
  String get label_download_all_cloud_uppercase => '다운로드할 수 있는 파일';

  @override
  String get label_download_all_device_uppercase => '다운로드된 파일';

  @override
  String label_download_all_files(Object count) {
    return '$count개 파일';
  }

  @override
  String get label_download_all_one_file => '1 파일';

  @override
  String get label_download_all_up_to_date => '파일 없음';

  @override
  String get label_download_video => '동영상 다운로드';

  @override
  String get label_downloaded => '다운로드한 항목';

  @override
  String get label_downloaded_uppercase => '다운로드한 항목';

  @override
  String label_duration(Object time) {
    return '재생 시간 $time';
  }

  @override
  String get label_entire_video => '전체 동영상';

  @override
  String get label_home_frequently_used => '자주 찾는 출판물';

  @override
  String get label_icon_bookmark => '책갈피 리본';

  @override
  String get label_icon_bookmark_actions => '책갈피 메뉴 보기';

  @override
  String get label_icon_bookmark_delete => '책갈피 삭제';

  @override
  String get label_icon_download_publication => '출판물 다운로드';

  @override
  String get label_icon_extracted_content => '참조 출판물';

  @override
  String get label_icon_footnotes => '각주';

  @override
  String get label_icon_marginal_references => '상호 참조 성구';

  @override
  String get label_icon_parallel_translations => '다른 번역판';

  @override
  String get label_icon_scroll_down => '아래로 이동';

  @override
  String get label_icon_search_suggestion => '자동 완성';

  @override
  String get label_icon_supplementary_hide => '연구 창 숨기기';

  @override
  String get label_icon_supplementary_show => '연구 창 펼치기';

  @override
  String get label_import => '가져오기';

  @override
  String get label_import_jwpub => 'JWPUB 가져오기';

  @override
  String get label_import_playlists => '재생 목록 가져오기';

  @override
  String get label_import_uppercase => '가져오기';

  @override
  String label_languages_2(Object language1, Object language2) {
    return '$language1와 $language2';
  }

  @override
  String label_languages_3_or_more(Object count, Object language) {
    return '$language와 $count개의 다른 언어';
  }

  @override
  String get label_languages_more => '다른 언어';

  @override
  String get label_languages_more_uppercase => '다른 언어';

  @override
  String get label_languages_recommended => '추천';

  @override
  String get label_languages_recommended_uppercase => '추천';

  @override
  String label_last_updated(Object datetime) {
    return '최종 업데이트 $datetime';
  }

  @override
  String get label_marginal_general => '일반';

  @override
  String get label_marginal_parallel_account => '평행 기록';

  @override
  String get label_marginal_quotation => '인용';

  @override
  String get label_markers => '마커';

  @override
  String get label_media_gallery => '미디어 갤러리';

  @override
  String get label_memorial => '기념식';

  @override
  String get label_more => '더 보기';

  @override
  String get label_not_included => '포함되지 않은 번역판';

  @override
  String get label_not_included_uppercase => '포함되지 않은 번역판';

  @override
  String get label_note => '노트';

  @override
  String get label_note_title => '제목';

  @override
  String get label_notes => '메모';

  @override
  String get label_notes_uppercase => '메모';

  @override
  String get label_off => '끄기';

  @override
  String get label_on => '켜기';

  @override
  String get label_other_articles => '이번 호의 다른 기사들';

  @override
  String get label_other_meeting_publications => '집회 때 사용하는 다른 출판물';

  @override
  String get label_overview => '개요';

  @override
  String get label_paused => '일시 정지';

  @override
  String get label_pending_updates => '대기 중인 업데이트';

  @override
  String get label_pending_updates_uppercase => '대기 중인 업데이트';

  @override
  String get label_picture => '삽화';

  @override
  String get label_pictures => '삽화';

  @override
  String get label_pictures_videos_uppercase => '삽화와 동영상';

  @override
  String get label_playback_position => '재생 위치';

  @override
  String get label_playback_speed => '재생 속도';

  @override
  String label_playback_speed_colon(Object speed) {
    return '재생 속도: $speed';
  }

  @override
  String label_playback_speed_normal(Object speed) {
    return '$speed · 보통';
  }

  @override
  String get label_playing => '재생';

  @override
  String get label_playing_pip => '화면 속 화면 동영상 재생 중';

  @override
  String label_playlist_duration(Object number) {
    return '$number분';
  }

  @override
  String label_playlist_items(Object count) {
    return '$count개 항목';
  }

  @override
  String label_playlist_midweek_meeting(Object date) {
    return '생활과 봉사 · $date';
  }

  @override
  String get label_playlist_name => '재생 목록 이름';

  @override
  String label_playlist_watchtower_study(Object date) {
    return '파수대 연구 · $date';
  }

  @override
  String get label_playlist_when_done => '재생이 끝나면...';

  @override
  String get label_reference_works => '성구 색인';

  @override
  String get label_related_scriptures => '관련 성구:';

  @override
  String get label_repeat => '반복';

  @override
  String get label_repeat_all => '전체 반복';

  @override
  String get label_repeat_all_short => '전체';

  @override
  String get label_repeat_off => '반복 끄기';

  @override
  String get label_repeat_one => '한 곡 반복';

  @override
  String get label_repeat_one_short => '한 곡';

  @override
  String get label_research_guide => '연구 자료 찾아보기';

  @override
  String get label_search_jworg => 'JW.ORG에서 검색';

  @override
  String get label_search_playlists => '재생 목록 검색';

  @override
  String get label_seek_back_5 => '5초 뒤로';

  @override
  String get label_seek_forward_15 => '15초 앞으로';

  @override
  String get label_select_a_week => '날짜 선택';

  @override
  String get label_select_markers => '마커 선택';

  @override
  String get label_settings => '설정';

  @override
  String get label_settings_airplay => '에어플레이';

  @override
  String get label_settings_airplay_disconnect => '에어플레이 해제';

  @override
  String get label_settings_cast => '캐스트';

  @override
  String get label_settings_cast_disconnect => '캐스트 해제';

  @override
  String label_share_start_at(Object marker) {
    return '$marker에서 시작';
  }

  @override
  String get label_shuffle_off => '임의 재생 끄기';

  @override
  String get label_shuffle_on => '임의 재생';

  @override
  String get label_sort_frequently_used => '사용 빈도순';

  @override
  String get label_sort_largest_size => '큰 용량순';

  @override
  String get label_sort_publication_symbol => '약호';

  @override
  String get label_sort_rarely_used => '낮은 사용 빈도순';

  @override
  String get label_sort_title => '이름순';

  @override
  String get label_sort_year => '연도순';

  @override
  String label_streaming_media(Object title) {
    return '스트리밍 · $title';
  }

  @override
  String get label_study_bible_content_available => '연구 노트 있음';

  @override
  String get label_study_content => '연구 자료';

  @override
  String get label_supplemental_videos => '참조 동영상';

  @override
  String get label_support_code => '코드';

  @override
  String get label_support_code_uppercase => '코드';

  @override
  String get label_tags => '태그';

  @override
  String get label_tags_uppercase => '태그';

  @override
  String get label_text_size_slider => '글자 크기 조절 바';

  @override
  String get label_thumbnail_publication => '출판물 섬네일';

  @override
  String get label_topics_publications_media => '표제어, 출판물명, 동영상 제목';

  @override
  String label_trim_current(Object timecode) {
    return '현재 위치 $timecode';
  }

  @override
  String label_trim_end(Object timecode) {
    return '종료 위치 $timecode';
  }

  @override
  String label_trim_start(Object timecode) {
    return '시작 위치 $timecode';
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
  String get label_untagged => '기타';

  @override
  String get label_unused_bookmark => '사용하지 않은 책갈피';

  @override
  String get label_update_available => '업데이트 있음';

  @override
  String get label_videos => '동영상';

  @override
  String get label_view_original => '원본 보기';

  @override
  String get label_volume_level => '음량';

  @override
  String label_volume_percent(Object value) {
    return '$value 퍼센트';
  }

  @override
  String get label_weeks => '주 선택';

  @override
  String get label_whats_new_1_day_ago => '1일 전';

  @override
  String get label_whats_new_1_hour_ago => '1시간 전';

  @override
  String get label_whats_new_1_minute_ago => '1분 전';

  @override
  String get label_whats_new_1_month_ago => '1개월 전';

  @override
  String get label_whats_new_1_year_ago => '1년 전';

  @override
  String get label_whats_new_earlier => '오래전';

  @override
  String get label_whats_new_last_month => '지난 달';

  @override
  String label_whats_new_multiple_days_ago(Object count) {
    return '$count일 전';
  }

  @override
  String label_whats_new_multiple_hours_ago(Object count) {
    return '$count시간 전';
  }

  @override
  String label_whats_new_multiple_minutes_ago(Object count) {
    return '$count분 전';
  }

  @override
  String label_whats_new_multiple_months_ago(Object count) {
    return '$count개월 전';
  }

  @override
  String label_whats_new_multiple_year_ago(Object count) {
    return '$count년 전';
  }

  @override
  String get label_whats_new_multiple_seconds_ago => '몇 초 전';

  @override
  String get label_whats_new_this_month => '이번 달';

  @override
  String get label_whats_new_this_week => '이번 주';

  @override
  String get label_whats_new_today => '오늘';

  @override
  String label_yeartext_currently(Object language) {
    return '현재 언어: $language';
  }

  @override
  String get label_yeartext_language => '올해의 성구 언어';

  @override
  String get label_yeartext_meetings_tab => '집회 탭과 동일';

  @override
  String get label_yeartext_off => '올해의 성구 끄기';

  @override
  String labels_media_player_elapsed_time(
    Object time_elapsed,
    Object total_duration,
  ) {
    return '$total_duration 중의 $time_elapsed';
  }

  @override
  String get labels_pip_exit => '화면 속 화면 기능 해제';

  @override
  String get labels_pip_play => '화면 속 화면 기능';

  @override
  String get labels_this_week => '이번 주';

  @override
  String get message_access_file_permission_rationale_description =>
      '출판물과 미디어, 백업 파일을 앱으로 가져올 것입니다. 접근을 허용하려면 다음 메시지를 진행해 주시기 바랍니다.';

  @override
  String get message_access_file_permission_rationale_title =>
      'JW 라이브러리에서 사용자의 파일에 접근하려고 합니다';

  @override
  String get message_accessibility_narrator_enabled =>
      '내레이터 기능이 활성화되어 있으면 하이라이트 기능을 사용할 수 없습니다.';

  @override
  String get message_accessibility_talkback_enabled =>
      '토크백 기능이 활성화되어 있으면 하이라이트 기능을 사용할 수 없습니다.';

  @override
  String get message_accessibility_voiceover_enabled =>
      '보이스오버 기능이 활성화되어 있으면 하이라이트 기능을 사용할 수 없습니다.';

  @override
  String get message_added_to_playlist => '재생 목록에 추가됨';

  @override
  String message_added_to_playlist_name(Object playlistItem) {
    return '재생목록 “$playlistItem”에 추가됨';
  }

  @override
  String get message_auto_update_pubs => '앞으로 출판물을 자동으로 업데이트하시겠습니까?';

  @override
  String get message_backup_create_explanation =>
      '메모, 태그, 하이라이트, 즐겨찾기, 책갈피를 저장할 수 있습니다';

  @override
  String get message_clear_cache => '캐시 지우는 중...';

  @override
  String get message_catalog_downloading => '새로운 출판물 확인 중...';

  @override
  String get message_catalog_fail => '불러오지 못했습니다';

  @override
  String get message_catalog_new => '새로운 출판물이 있습니다';

  @override
  String get message_catalog_success => '확인 완료';

  @override
  String get message_catalog_up_to_date => '새로운 출판물이 없습니다';

  @override
  String get message_checking => '확인 중...';

  @override
  String get message_choose_playlist => '재생 목록 선택';

  @override
  String get message_coaching_change_speed => '속도 조절';

  @override
  String get message_coaching_change_speed_description => '위 또는 아래쪽으로 밉니다';

  @override
  String get message_coaching_more_button => '기타';

  @override
  String get message_coaching_more_button_description =>
      '\"삭제\"와 같은 추가 옵션을 볼 수 있습니다';

  @override
  String get message_coaching_next_prev_marker => '다음/이전 마커';

  @override
  String get message_coaching_next_prev_marker_description => '왼쪽 또는 오른쪽으로 밉니다';

  @override
  String get message_coaching_play_pause => '일시 중지/재생';

  @override
  String get message_coaching_play_pause_description => '두 손가락으로 두드립니다';

  @override
  String get message_coaching_playlists =>
      '동영상, 오디오 파일, 삽화를 재생 목록으로 생성하여 개인 연구 탭에서 사용하거나 편집할 수 있습니다.';

  @override
  String get message_coaching_publications_download =>
      '동영상을 보려면 출판물을 먼저 다운로드해야 합니다.';

  @override
  String get message_confirm_delete => '정말로 삭제하시겠습니까?';

  @override
  String get message_confirm_stop_download => '다운로드를 중지하시겠습니까?';

  @override
  String get message_content_not_available => '내용을 볼 수 없습니다.';

  @override
  String get message_content_not_available_in_selected_language =>
      '일부 뉴스는 선택한 언어로 볼 수 없습니다.';

  @override
  String get message_delete_failure_title => '삭제 실패';

  @override
  String get message_delete_publication_media =>
      '이 출판물에는 1개의 미디어가 포함되어 있습니다. 무엇을 삭제하시겠습니까?';

  @override
  String message_delete_publication_media_multiple(Object count) {
    return '이 출판물에는 $count개의 미디어가 포함되어 있습니다. 무엇을 삭제하시겠습니까?';
  }

  @override
  String get message_delete_publication_videos => '이 출판물의 동영상도 삭제됩니다.';

  @override
  String get message_discard_changes => '변경 사항이 저장되지 않았습니다.';

  @override
  String get message_discard_changes_title => '저장하지 않고 나가시겠습니까?';

  @override
  String get message_do_not_close_app => '앱을 종료하지 말아 주시기 바랍니다.';

  @override
  String get message_download_complete => '다운로드 완료';

  @override
  String get message_download_from_jworg => 'jw.org로 이동하여 파일을 다운로드할 수 있습니다.';

  @override
  String get message_download_from_jworg_title => 'JW.ORG에서 파일 다운로드하기';

  @override
  String get message_download_publications_for_meeting =>
      '집회에서 사용하는 위 출판물들을 다운로드하십시오.';

  @override
  String get message_download_research_guide =>
      '도움이 되는 참조 자료를 보려면 최신 연구 자료 찾아보기를 다운로드하십시오.';

  @override
  String get message_download_will_close_item => '다운로드를 하면 재생 창이 닫힙니다.';

  @override
  String get message_empty_audio => '오디오 자료가 없습니다.';

  @override
  String get message_empty_pictures_videos => '삽화와 동영상이 없습니다.';

  @override
  String get message_file_cannot_open => 'Everary에서 열 수 없는 파일입니다.';

  @override
  String message_file_corrupted(Object filename) {
    return '\"$filename\"에 문제가 있어서 JW 라이브러리 앱에 가져올 수 없습니다. 다시 다운로드하시기 바랍니다.';
  }

  @override
  String get message_file_corrupted_title => '손상된 파일';

  @override
  String message_file_fail_multiple(Object number) {
    return '$number개의 파일을 가져오지 못했습니다';
  }

  @override
  String get message_file_failed => '1개의 파일을 가져오지 못했습니다';

  @override
  String get message_file_found =>
      '이 경로에 JW 라이브러리 앱으로 가져올 수 있는 하나의 파일이 더 있습니다. 지금 불러오시겠습니까?';

  @override
  String message_file_found_multiple(Object number) {
    return '이 경로에 JW 라이브러리 앱으로 가져올 수 있는 $number개의 파일이 더 있습니다. 지금 불러오시겠습니까?';
  }

  @override
  String get message_file_found_title => '불러올 파일이 더 있음';

  @override
  String get message_file_import_complete => '가져오기 완료';

  @override
  String get message_file_import_fail => '이 파일은 불러올 수 없습니다.';

  @override
  String get message_file_importing => '1개의 파일 남음';

  @override
  String message_file_importing_multiple(Object number) {
    return '$number개의 파일 남음';
  }

  @override
  String get message_file_importing_title => '파일 가져오기';

  @override
  String message_file_importing_name(Object fileName) {
    return '파일 $fileName 가져오는 중...';
  }

  @override
  String message_file_missing_pub(Object symbol) {
    return '관련 출판물을 찾을 수 없습니다. \"$symbol\" 출판물을 설치하신 후 다시 시도해 주시기 바랍니다. 다른 출판물의 파일이라면 불러오기 기능을 사용하여 파일을 직접 선택하시기 바랍니다.';
  }

  @override
  String get message_file_missing_pub_title => '연결된 출판물 없음';

  @override
  String get message_file_not_recognized =>
      '이 파일은 JW 라이브러리 앱에 넣을 수 없습니다. 관련 출판물을 먼저 다운로드하거나 다른 미디어 파일로 시도해 주시기 바랍니다.';

  @override
  String get message_file_not_recognized_title => '파일 인식 실패';

  @override
  String get message_file_not_supported_title => '지원하지 않는 파일';

  @override
  String get message_file_success => '1개의 파일을 체크하고 JW 라이브러리 앱으로 가져왔습니다';

  @override
  String message_file_success_multiple(Object number) {
    return '$number개의 파일을 체크하고 JW 라이브러리 앱으로 가져왔습니다';
  }

  @override
  String get message_file_unknown_type => '파일을 열 수 없습니다.';

  @override
  String get message_file_wrong => '파일명이 올바르지 않습니다.';

  @override
  String get message_file_wrong_title => '잘못된 파일명';

  @override
  String get message_full_screen_left_swipe => '왼쪽에서 밀면 목차로 이동합니다.';

  @override
  String get message_full_screen_title => '전체 화면 모드입니다';

  @override
  String get message_full_screen_top_swipe => '맨 위에서 밀면 전체 화면을 종료합니다.';

  @override
  String get message_help_us_improve =>
      'JW 라이브러리가 최근에 갑자기 종료되었습니다. 개발자에게 진단 데이터를 보내시겠습니까? 이 정보는 앱을 관리하는 데 도움이 될 것입니다.';

  @override
  String get message_help_us_improve_title => '개선을 위한 요청';

  @override
  String get message_import_jwlsl_playlist =>
      '이 백업 파일에 JW 수어 라이브러리 앱의 재생 목록이 있습니다. 그래도 가져오시겠습니까?';

  @override
  String get message_install_failure => '설치가 완료되지 않았습니다.';

  @override
  String get message_install_failure_description =>
      '출판물을 설치할 수 없습니다. 다시 다운로드하여 설치하시기 바랍니다.';

  @override
  String get message_install_failure_title => '설치되지 않았습니다';

  @override
  String get message_install_latest =>
      '출판물을 불러오려면 최신 버전의 JW 라이브러리를 설치해 주시기 바랍니다.';

  @override
  String get message_install_media_extensions =>
      'Microsoft Store에서 HEIF Image Extensions와 HEVC Video Extensions를 설치하시기 바랍니다.';

  @override
  String get message_install_study_edition =>
      '연구용 성경을 설치하면 기존 신세계역 성경에서 책갈피, 하이라이트, 메모를 가져옵니다.';

  @override
  String get message_install_study_edition_title => '연구용 성경 설치';

  @override
  String get message_install_success_study_edition =>
      '신세계역 성경에 있는 메모와 하이라이트가 연구용 성경에 옮겨졌습니다.';

  @override
  String get message_install_success_title => '설치 완료';

  @override
  String get message_installing => '설치 중...';

  @override
  String get message_item_unavailable =>
      '지금은 다운로드할 수 없습니다. 나중에 다시 시도하시거나, 파일이 기기에 있다면 가져오시기 바랍니다.';

  @override
  String get message_item_unavailable_title => '다운로드할 수 없음';

  @override
  String message_large_file_warning(Object size) {
    return '이 파일의 용량은 $size이며 기기에서 많은 공간을 차지하게 됩니다. 파일을 가져오시겠습니까?';
  }

  @override
  String get message_large_file_warning_title => '대용량 파일';

  @override
  String get message_media_starting_may_2016 =>
      '2016년 5월 이후, 집회를 위한 미디어 자료를 사용할 수 있게 될 것입니다.';

  @override
  String message_media_up_next(Object title) {
    return '다음 곡: $title';
  }

  @override
  String get message_migration_failure_study_edition =>
      '신세계역 성경에 있는 메모와 하이라이트를 연구용 성경으로 가져오는 데 실패했습니다. 다시 설치하려면, 연구용 성경을 삭제하고 다시 다운로드해 보십시오.';

  @override
  String get message_migration_failure_title => '설치 실패';

  @override
  String get message_migration_study_edition =>
      '저장된 메모와 하이라이트를 연구용 성경으로 가져오는 중입니다. 잠시만 기다려 주시기 바랍니다.';

  @override
  String get message_missing_download_location => '설정으로 가서 다운로드할 위치를 선택하십시오.';

  @override
  String get message_missing_download_location_title => '다운로드 실패';

  @override
  String get message_missing_download_location_windows_n =>
      '다운로드 위치를 찾을 수 없습니다.';

  @override
  String get message_name_taken => '이미 같은 이름이 있습니다.';

  @override
  String get message_no_audio_programs => '해당 언어로 된 오디오 자료가 없습니다.';

  @override
  String get message_no_content => '자료가 없습니다';

  @override
  String get message_no_lyrics => '가사를 사용할 수 없습니다';

  @override
  String get message_no_footnotes => '각주가 없습니다.';

  @override
  String get message_no_internet_audio => '오디오 자료가 더 있는지 확인하려면 인터넷 연결이 필요합니다.';

  @override
  String get message_no_internet_audio_programs =>
      '오디오 자료를 보려면 인터넷 연결을 하시기 바랍니다.';

  @override
  String get message_no_internet_connection => '인터넷에 연결하십시오.';

  @override
  String get message_no_internet_connection_title => '인터넷에 연결되지 않았습니다';

  @override
  String get message_no_internet_language =>
      '이용할 수 있는 언어를 보려면 인터넷 연결을 하시기 바랍니다.';

  @override
  String get message_no_internet_media => '재생할 수 있는 미디어를 보려면 인터넷 연결을 하시기 바랍니다.';

  @override
  String get message_no_internet_meeting => '집회 프로그램을 보기 위해 인터넷에 연결하시기 바랍니다.';

  @override
  String get message_no_internet_publications => '출판물을 보기 위해 인터넷에 연결하시기 바랍니다.';

  @override
  String get message_no_internet_videos_media =>
      '동영상 자료를 보려면 인터넷 연결을 하시기 바랍니다.';

  @override
  String get message_no_items_audios => '이 언어로는 오디오를 이용할 수 없습니다.';

  @override
  String get message_no_items_publications => '이 언어로는 출판물을 이용할 수 없습니다.';

  @override
  String get message_no_items_videos => '이 언어로는 동영상을 이용할 수 없습니다.';

  @override
  String get message_no_marginal_references => '상호 참조 성구가 없습니다.';

  @override
  String get message_no_media => '오디오 자료나 동영상을 다운로드하십시오.';

  @override
  String get message_no_media_items => '해당 언어로 된 새로운 미디어가 없습니다.';

  @override
  String get message_no_media_title => '미디어가 없음';

  @override
  String get message_no_midweek_meeting_content => '이 날짜의 주중 집회 내용이 없습니다.';

  @override
  String get message_no_weekend_meeting_content => '이 날짜의 주말 집회 내용이 없습니다.';

  @override
  String get message_no_ministry_publications => '해당 언어는 야외 봉사를 위한 출판물이 없습니다.';

  @override
  String get message_no_notes => '개인 연구를 위해 메모를 추가할 수 있습니다';

  @override
  String get message_no_other_bibles => '다른 번역판에는 이 장의 내용이 없습니다.';

  @override
  String get message_no_playlist_items => '이 목록에 오디오 자료나 동영상이 없습니다';

  @override
  String get message_no_playlists => '재생 목록이 없습니다';

  @override
  String get message_no_study_content => '연구 자료가 없습니다';

  @override
  String message_no_tags(Object name) {
    return '\"$name\" 태그가 붙은 메모가 여기에 표시됩니다.';
  }

  @override
  String get message_no_topics_found => '표제어 없음.';

  @override
  String get message_no_verses_available => '이 성서에는 이용할 수 있는 성구가 없습니다.';

  @override
  String get message_no_videos => '해당 언어로 된 동영상이 없습니다.';

  @override
  String get message_no_wifi_connection =>
      '데이터 요금이 부과될 수 있습니다. 셀룰러 데이터를 항상 허용하려면 설정에서 변경할 수 있습니다. 계속 진행하시겠습니까?';

  @override
  String get message_no_wifi_connection_missing_items =>
      '모든 품목을 재생하려면, 다운로드하지 않은 일부 품목은 스트리밍될 것입니다. 데이터 요금이 부과될 수 있습니다. 계속 진행하시겠습니까?';

  @override
  String get message_not_enough_storage =>
      '출판물을 다운로드할 저장 공간이 부족합니다. 설정에서 저장 공간을 관리할 수 있습니다.';

  @override
  String get message_not_enough_storage_title => '저장 공간 부족';

  @override
  String get message_offline_mode_enabled => '오프라인 모드가 활성화되었습니다';

  @override
  String get message_offline_mode =>
      'JW 라이브러리 앱이 인터넷에 접근할 수 없도록 설정되어 있습니다. 그래도 다운로드를 진행하시겠습니까?';

  @override
  String get message_offline_mode_multiple_items =>
      'JW 라이브러리 앱이 인터넷에 접근할 수 없도록 설정되어 있습니다. 전체를 재생하기 위해 일부 품목은 인터넷 스트리밍이 될 것입니다. 계속 진행하시겠습니까?';

  @override
  String message_offline_terms(Object url) {
    return 'JW 라이브러리가 이용 약관을 불러오지 못했습니다. 동의하시기 전에 인터넷이 연결된 기기에서 $url에 접속하여 이용 약관을 읽어 주시기 바랍니다.';
  }

  @override
  String get message_permission_files =>
      '다른 앱에서 파일을 열려면, 기기의 폴더에 대한 접근 권한이 필요합니다.';

  @override
  String get message_permission_photos => '출판물에 있는 삽화를 다운로드 할 수 있습니다.';

  @override
  String get message_permission_title => '승인 필요';

  @override
  String get message_personal_data_backup_confirmation =>
      '정말 백업하지 않으시겠습니까? 백업 파일을 만들면 나중에 메모와 하이라이트를 복구할 수 있습니다.';

  @override
  String get message_personal_data_backup_found_description =>
      '최근 앱을 업데이트하면서 손실한 메모와 하이라이트의 임시 백업 파일이 존재합니다. 어떤 백업 파일을 저장하시겠습니까?';

  @override
  String get message_personal_data_backup_found_title => '백업 파일 발견';

  @override
  String get message_personal_data_delete_backup =>
      '임시 백업 파일이 필요하지 않다면, 이 파일을 지울 수 있습니다. 하지만 삭제한 메모와 하이라이트의 임시 백업 파일은 나중에 복구할 수 없습니다. 삭제하시겠습니까?';

  @override
  String get message_personal_data_not_enough_storage =>
      '문제가 생겨서 JW 라이브러리를 실행할 수 없습니다. 저장 공간이 충분한지 확인해 보시기 바랍니다.';

  @override
  String get message_personal_data_restore_internal_backup_description =>
      '최근 앱을 업데이트하면서 손실한 메모와 하이라이트의 임시 백업 파일이 존재합니다. 이 백업 파일로 복구하시겠습니까?';

  @override
  String get message_personal_data_update_fail_description =>
      '최근 앱을 업데이트하면서 손실한 메모와 하이라이트가 있습니다. 이 메모와 하이라이트를 백업 파일로 만드시기 바랍니다. 추후 JW 라이브러리가 업데이트되면 복구할 수도 있습니다.';

  @override
  String get message_personal_data_update_fail_title => '데이터 손실';

  @override
  String get message_playing_pip => '다른 화면에서 동영상이 재생 중입니다';

  @override
  String get message_please_select_a_bible => '시작하려면 성경을 다운로드하십시오';

  @override
  String get message_privacy_settings =>
      '앱의 원활한 작동을 위해 사용자의 기기와 개발자 사이에 일부 중요한 데이터가 전송될 것입니다. 또한, 최상의 사용자 경험을 위해 이 앱의 사용과 관련된 데이터가 수집될 것입니다. 사용자는 이러한 진단 데이터와 사용 데이터의 수집을 수락 혹은 거부할 수 있습니다. \"수락\"을 누르면, 사용자는 개발자가 더 나은 사용자 경험을 제공하고 앱을 더 잘 관리하는데 이 데이터를 사용하도록 동의하는 것입니다. 이 데이터는 결코 판매되거나 마케팅을 위해 사용되지 않을 것입니다. 더 자세한 점을 알고 싶거나 사용자 설정을 원하신다면, 아래에 \"사용자 설정\"을 클릭하거나 앱에 있는 설정 페이지로 들어가시기 바랍니다.';

  @override
  String get message_privacy_settings_title => '개인 정보 보호 설정';

  @override
  String get message_publication_no_videos =>
      '이 출판물에는 동영상이 없습니다. 이 출판물은 앱의 다른 기능을 지원하기 위한 용도일 수 있습니다.';

  @override
  String get message_publication_unavailable =>
      '현재 이 출판물을 사용할 수 없습니다. 나중에 다시 시도해 주십시오.';

  @override
  String get message_publication_unavailable_title => '출판물을 사용할 수 없음';

  @override
  String message_remove_tag(Object name) {
    return '모든 노트에 있는 \"$name\" 태그가 삭제됩니다. 노트는 지워지지 않을 것입니다.';
  }

  @override
  String get message_request_timed_out_title => '요청 시간을 초과했습니다';

  @override
  String get message_restore_a_backup_explanation =>
      '기기에 있는 개인 연구 자료가 백업한 자료로 대체됩니다';

  @override
  String get message_restore_confirm_explanation =>
      '기기에 있는 메모, 태그, 하이라이트, 즐겨찾기, 책갈피, 재생 목록이 백업한 자료로 대체됩니다.';

  @override
  String get message_restore_confirm_explanation_playlists =>
      '기기에 있는 재생 목록이 백업한 자료로 대체됩니다.';

  @override
  String get message_restore_confirm_explanation_updated =>
      '기기에 있는 메모, 태그, 하이라이트, 즐겨찾기, 책갈피, 재생 목록이 다음의 백업 자료로 대체됩니다.';

  @override
  String get message_restore_failed => '복구 실패';

  @override
  String get message_restore_failed_explanation => '저장된 파일에 문제가 있습니다.';

  @override
  String get message_restore_in_progress => '불러오는 중...';

  @override
  String get message_restore_successful => '복구 완료';

  @override
  String get message_ruby_coaching_tip =>
      '지원되는 출판물의 경우, 중국어 병음과 일본어 후리가나를 표시할 수 있습니다.';

  @override
  String get message_search_topics_publications => '표제어나 출판물 내용을 검색할 수 있습니다';

  @override
  String get message_second_window_closed => '세컨드 디스플레이 창이 닫혔습니다.';

  @override
  String get message_select_a_bible => '성경 번역판 선택';

  @override
  String get message_select_video_size_title => '화질';

  @override
  String message_selection_count(Object count) {
    return '$count개 선택됨';
  }

  @override
  String get message_setting_up => '설정 변경 중...';

  @override
  String get message_sideload_older_than_current =>
      '파일이 설치되지 않았습니다. 이미 설치된 파일과 같거나 그보다 더 이전 버전입니다.';

  @override
  String message_sideload_overwrite(Object title) {
    return '기존 \"$title\" 파일을 최신 버전으로 업데이트했습니다.';
  }

  @override
  String get message_sideload_unsupported_version =>
      '이 버전의 Everary에서는 지원하지 않습니다.';

  @override
  String get message_still_watching => '시청자가 없기 때문에 동영상 스트리밍을 중단합니다.';

  @override
  String get message_still_watching_title => '계속 시청 중이신가요?';

  @override
  String get message_support_code_invalid => '코드를 확인하여 다시 시도해 주시기 바랍니다.';

  @override
  String get message_support_code_invalid_title => '유효하지 않은 코드';

  @override
  String get message_support_enter_code =>
      '지원 모드를 활성화하기 위해 지원 코드를 입력해 주시기 바랍니다.';

  @override
  String get message_support_read_help =>
      'jw.org에서 JW 라이브러리에 관한 자주 하는 질문을 볼 수 있습니다.';

  @override
  String get message_support_reset_confirmation => '지원 모드를 중지하시겠습니까?';

  @override
  String get message_support_reset_confirmation_title => '지원 모드';

  @override
  String get message_tap_link => '링크를 누르십시오.';

  @override
  String get message_tap_verse_number => '절 숫자를 누르십시오.';

  @override
  String get message_terms_accept =>
      '\"동의\"를 클릭하면 이용 약관을 수락하는 것입니다. 이용 약관과 개인 정보 보호 정책은 이 앱의 설정 페이지에서 언제든지 읽을 수 있습니다.';

  @override
  String get message_terms_of_use =>
      '이용 약관을 검토해 주시기 바랍니다. 아래 내용을 끝까지 읽은 후에 동의해 주시기 바랍니다.';

  @override
  String get message_this_cannot_be_undone => '메모는 영구적으로 삭제됩니다.';

  @override
  String get message_try_again_later => '나중에 다시 시도해 주시기 바랍니다.';

  @override
  String message_unavailable_playlist_media(Object title) {
    return '\"$title\" 다운로드 후 다시 시도해 주십시오.';
  }

  @override
  String get message_uninstall_deletes_media => '앱을 삭제하면 미디어도 삭제될 것입니다.';

  @override
  String message_unrecognized_language_title(Object languageid) {
    return '인식할 수 없는 언어 ($languageid)';
  }

  @override
  String get message_update_android_webview =>
      '내용이 올바르게 표시되도록 최신 버전의 \"안드로이드 시스템 웹뷰\"와 \"구글 크롬\"을 구글 플레이에서 설치하시기 바랍니다.';

  @override
  String get message_update_app => '새로운 출판물을 사용하려면 Everary를 업데이트해야 합니다.';

  @override
  String get message_update_in_progress_title => '업데이트 중';

  @override
  String message_update_os(Object version) {
    return 'JW 라이브러리의 업데이트를 위해 $version 이상이 필요합니다.';
  }

  @override
  String get message_update_os_description =>
      'JW 라이브러리 앱의 보안과 신뢰성을 위해, 앱의 구동에 필요한 최소 사양이 변경될 수 있습니다. 가능하다면 기기를 최신 버전의 OS로 업데이트하시기 바랍니다. 요구되는 최소 사양으로 OS를 업데이트하지 않을 경우, 얼마간 앱을 사용할 수 있지만 더 이상 업데이트되지 않을 것입니다.';

  @override
  String get message_update_os_title => 'OS 업데이트 필요';

  @override
  String get message_updated_item => '이 품목에 설치 가능한 업데이트가 있습니다.';

  @override
  String get message_updated_publication => '이 출판물에 설치 가능한 업데이트가 있습니다.';

  @override
  String get message_updated_video => '이 동영상에 설치 가능한 업데이트가 있습니다.';

  @override
  String get message_updated_video_trim => '동영상 자르기 작업을 다시 해야 할 수도 있습니다.';

  @override
  String get message_updated_video_trim_title => '동영상이 업데이트됨';

  @override
  String get message_verse_not_present => '이 번역판에는 선택한 절이 없습니다';

  @override
  String get message_verses_not_present => '이 번역판에는 선택한 절이 없습니다';

  @override
  String get message_video_import_incomplete => '동영상 다운로드가 완료되지 않았습니다.';

  @override
  String get message_video_import_incomplete_titel => '동영상 가져오기 중단됨';

  @override
  String get message_video_playback_failed => '이 기기에서 지원하지 않는 형식입니다.';

  @override
  String get message_video_playback_failed_title => '동영상 재생에 실패했습니다';

  @override
  String get message_welcome_to_everary => 'Everary에 오신 것을 환영합니다';

  @override
  String get message_app_for_jehovah_witnesses => '여호와의 증인 생활을 위한 애플리케이션';

  @override
  String message_download_daily_text(Object year) {
    return '$year년도 일용할 성구 다운로드';
  }

  @override
  String get message_whatsnew_add_favorites => '더 보기 버튼을 누르면 즐겨찾기를 추가할 수 있습니다';

  @override
  String get message_whatsnew_audio_recordings => '성경과 출판물의 오디오 자료를 들을 수 있습니다';

  @override
  String get message_whatsnew_bible_gem =>
      '성경에서 각 성구의 메뉴에 있는 보물 아이콘을 누르면 그 성구에 대한 모든 연구 자료들을 볼 수 있습니다. 여기에는 연구 자료 찾아보기도 포함됩니다.';

  @override
  String get message_whatsnew_bookmarks => '원하는 곳에 책갈피를 할 수 있습니다.';

  @override
  String get message_whatsnew_create_tags => '태그를 만들어 메모를 분류할 수 있습니다';

  @override
  String get message_whatsnew_download_media =>
      '출판물에 있는 오디오와 동영상 자료를 다운로드할 수 있습니다.';

  @override
  String get message_whatsnew_download_sorting =>
      '다운로드한 출판물을 여러 방법으로 정렬할 수 있습니다';

  @override
  String get message_whatsnew_highlight => '길게 터치해 드래그하면 하이라이트를 할 수 있습니다.';

  @override
  String get message_whatsnew_highlight_textselection =>
      '연구할 때 하이라이트 기능을 사용할 수 있습니다.';

  @override
  String get message_whatsnew_home => '자주 사용하는 자료가 홈 섹션에 표시됩니다';

  @override
  String get message_whatsnew_many_sign_languages =>
      '이제 다양한 수화로 동영상을 다운로드할 수 있습니다!';

  @override
  String get message_whatsnew_media => '미디어 섹션에서 동영상과 오디오 자료를 볼 수 있습니다';

  @override
  String get message_whatsnew_meetings => '집회 때 필요한 출판물을 한눈에 볼 수 있습니다';

  @override
  String get message_whatsnew_noversion_title => 'JW 라이브러리의 새로운 기능';

  @override
  String get message_whatsnew_playlists => '원하는 영상들을 모아 재생 목록을 만드십시오.';

  @override
  String get message_whatsnew_research_guide =>
      '연구 자료 찾아보기를 다운로드하면 각 성구와 연결된 참조 출판물을 바로 볼 수 있습니다.';

  @override
  String get message_whatsnew_sign_language => '수어 출판물이 추가되었습니다.';

  @override
  String get message_whatsnew_sign_language_migration =>
      '이전 버전에서 다운로드한 동영상을 가져오고 있습니다. 시간이 다소 걸릴 수 있습니다.';

  @override
  String get message_whatsnew_stream => '동영상과 노래를 다운로드하거나 스트리밍으로 재생할 수도 있습니다.';

  @override
  String get message_whatsnew_stream_video =>
      '동영상을 다운로드하거나 스트리밍으로 재생할 수도 있습니다.';

  @override
  String get message_whatsnew_study_edition => '신세계역 성경 연구용을 다운로드할 수 있습니다!';

  @override
  String get message_whatsnew_take_notes => '연구할 때 메모를 추가할 수 있습니다';

  @override
  String get message_whatsnew_tap_longpress =>
      '스트리밍하려면 짧게 누르세요. 다운로드하려면 길게 누르거나 우클릭하세요.';

  @override
  String message_whatsnew_title(Object version) {
    return 'Everary $version의 새로운 기능';
  }

  @override
  String get messages_coaching_appearance_setting_description =>
      '설정에서 밝게 혹은 어둡게 화면을 조정할 수 있습니다.';

  @override
  String get messages_coaching_library_tab_description =>
      '출판물 탭과 미디어 탭이 새로운 라이브러리 탭으로 결합되었습니다.';

  @override
  String get messages_convention_releases_prompt => '올해 대회를 보셨습니까?';

  @override
  String get messages_convention_releases_prompt_watched => '올해 대회를 이미 보셨습니까?';

  @override
  String get messages_convention_theme_2015 => '예수를 본받으십시오!';

  @override
  String get messages_convention_theme_2016 => '여호와께 충성을 다하십시오!';

  @override
  String get messages_convention_theme_2017 => '포기하지 마십시오!';

  @override
  String get messages_convention_theme_2018 => '\"용기를 내십시오!\"';

  @override
  String get messages_empty_downloads => '다운로드한 출판물을 여기서 볼 수 있습니다.';

  @override
  String get messages_empty_favorites => '자주 사용하는 품목을 즐겨찾기에 추가할 수 있습니다';

  @override
  String get messages_help_download_bibles =>
      '더 많은 번역판을 다운로드하려면, 성경 항목으로 가서 언어 버튼을 누르십시오.';

  @override
  String get messages_internal_publication =>
      '이 출판물은 여호와의 증인 회중에서 사용하기 위한 용도로만 마련된 내부용 출판물로, 대중에게 배부할 용도로 마련된 것이 아닙니다.';

  @override
  String get messages_internal_publication_title => '다운로드를 계속하시겠습니까?';

  @override
  String get messages_locked_sd_card =>
      '이 기기는 Everary가 SD 카드에 저장하는 것을 허용하지 않습니다.';

  @override
  String get messages_no_new_publications => '이 언어로 나온 새로운 출판물이 없습니다.';

  @override
  String get messages_no_pending_updates => '다운로드한 출판물이 모두 최신 상태입니다.';

  @override
  String get messages_tap_publication_type => '원하는 출판물 종류를 선택하십시오.';

  @override
  String get messages_turn_on_pip =>
      '화면 속 화면 기능으로 동영상을 재생하려면 설정을 변경해 주시기 바랍니다.';

  @override
  String get navigation_home => '홈';

  @override
  String get navigation_bible => '성경';

  @override
  String get navigation_library => '라이브러리';

  @override
  String get navigation_workship => '숭배';

  @override
  String get navigation_predication => '전파 활동';

  @override
  String get navigation_personal => '개인';

  @override
  String get navigation_settings => '설정';

  @override
  String get navigation_favorites => '즐겨찾기';

  @override
  String get navigation_frequently_used => '자주 사용됨';

  @override
  String get navigation_ministry => '봉사 도구함';

  @override
  String get navigation_whats_new => '새로운 내용';

  @override
  String get navigation_online => '온라인';

  @override
  String get navigation_official_website => '공식 웹사이트';

  @override
  String get navigation_online_broadcasting => '방송';

  @override
  String get navigation_online_library => '온라인 라이브러리';

  @override
  String get navigation_online_donation => '기부';

  @override
  String get navigation_online_gitub => 'Everary Github';

  @override
  String get navigation_bible_reading => '나의 성서 읽기';

  @override
  String get navigation_workship_assembly_br => '지부 대표자와 함께하는 순회 대회';

  @override
  String get navigation_workship_assembly_co => '순회 감독자와 함께하는 순회 대회';

  @override
  String get navigation_workship_convention => '지역 대회';

  @override
  String get navigation_workship_life_and_ministry => '주중 집회';

  @override
  String get navigation_workship_watchtower_study => '주말 집회';

  @override
  String get navigation_workship_meetings => '집회';

  @override
  String get navigation_workship_conventions => '대회';

  @override
  String get navigation_drawer_content_description => '탐색 창';

  @override
  String get navigation_meetings_assembly => '순회 대회';

  @override
  String get navigation_meetings_assembly_uppercase => '순회 대회';

  @override
  String get navigation_meetings_convention => '지역 대회';

  @override
  String get navigation_meetings_convention_uppercase => '지역 대회';

  @override
  String get navigation_meetings_life_and_ministry => '생활과 봉사';

  @override
  String get navigation_meetings_life_and_ministry_uppercase => '생활과 봉사';

  @override
  String get navigation_meetings_show_media => '미디어 보기';

  @override
  String get navigation_meetings_watchtower_study => '파수대 연구';

  @override
  String get navigation_meetings_watchtower_study_uppercase => '파수대 연구';

  @override
  String get navigation_menu => '탐색 메뉴';

  @override
  String get navigation_notes_and_tag => '메모와 태그';

  @override
  String get navigation_personal_study => '개인 연구';

  @override
  String get navigation_playlists => '재생 목록';

  @override
  String get navigation_publications => '출판물';

  @override
  String get navigation_publications_uppercase => '출판물';

  @override
  String get navigation_pubs_by_type => '종류별';

  @override
  String get navigation_pubs_by_type_uppercase => '종류별';

  @override
  String get pub_attributes_archive => '오래된 출판물';

  @override
  String get pub_attributes_ao_form => 'AO 양식';

  @override
  String get pub_attributes_assembly_hall => '대회 회관';

  @override
  String get pub_attributes_assembly_convention => '대회';

  @override
  String get pub_attributes_b_form => 'B 양식';

  @override
  String get pub_attributes_bethel => '베델';

  @override
  String get pub_attributes_circuit_assembly => '순회 대회';

  @override
  String get pub_attributes_circuit_overseer => '순회 감독자';

  @override
  String get pub_attributes_congregation => '회중';

  @override
  String get pub_attributes_congregation_circuit_overseer => '회중 및 순회 감독자';

  @override
  String get pub_attributes_convention => '지역 대회';

  @override
  String get pub_attributes_convention_invitation => '지역 대회 초대장';

  @override
  String get pub_attributes_ca_form => 'CA 양식';

  @override
  String get pub_attributes_cn_form => 'CN 양식';

  @override
  String get pub_attributes_co_form => 'CO 양식';

  @override
  String get pub_attributes_dc_form => 'DC 양식';

  @override
  String get pub_attributes_design_construction => '설계/건축';

  @override
  String get pub_attributes_drama => '드라마';

  @override
  String get pub_attributes_dramatic_bible_reading => '성경 입체 낭독';

  @override
  String get pub_attributes_envelope => '봉투';

  @override
  String get pub_attributes_examining_the_scriptures => '성경을 검토함';

  @override
  String get pub_attributes_f_form => 'F 양식';

  @override
  String get pub_attributes_financial => '회계';

  @override
  String get pub_attributes_invitation => '초대장';

  @override
  String get pub_attributes_h_form => 'H 양식';

  @override
  String get pub_attributes_insert => '삽입물';

  @override
  String get pub_attributes_kingdom_news => '왕국 소식';

  @override
  String get pub_attributes_large_print => '큰글자판';

  @override
  String get pub_attributes_m_form => 'M 양식';

  @override
  String get pub_attributes_medical => '의료';

  @override
  String get pub_attributes_meetings => '집회';

  @override
  String get pub_attributes_ministry => '봉사';

  @override
  String get pub_attributes_music => '음악';

  @override
  String get pub_attributes_ost => '사운드트랙';

  @override
  String get pub_attributes_outline => '개요';

  @override
  String get pub_attributes_pd_form => 'PD 양식';

  @override
  String get pub_attributes_poster => '포스터';

  @override
  String get pub_attributes_public => '배부용';

  @override
  String get pub_attributes_reprint => '재인쇄';

  @override
  String get pub_attributes_purchasing => '구매';

  @override
  String get pub_attributes_safety => '안전';

  @override
  String get pub_attributes_s_form => 'S 양식';

  @override
  String get pub_attributes_sad => '특집 대회';

  @override
  String get pub_attributes_script => '대본';

  @override
  String get pub_attributes_schools => '학교';

  @override
  String get pub_attributes_sign_language => '수어';

  @override
  String get pub_attributes_simplified => '쉬운 말 출판물';

  @override
  String get pub_attributes_study => '연구용';

  @override
  String get pub_attributes_study_questions => '연구용 질문';

  @override
  String get pub_attributes_study_simplified => '연구용 (쉬운 말)';

  @override
  String get pub_attributes_t_form => 'T 양식';

  @override
  String get pub_attributes_to_form => 'TO 양식';

  @override
  String get pub_attributes_transcript => '대본';

  @override
  String get pub_attributes_vocal_rendition => '성악 앨범';

  @override
  String get pub_attributes_web => '웹';

  @override
  String get pub_attributes_writing_translation => '집필/번역';

  @override
  String get pub_attributes_yearbook => '연감/봉사 연도 보고';

  @override
  String get pub_type_audio_programs => '오디오 자료';

  @override
  String get pub_type_audio_programs_sign_language => '음악 및 드라마';

  @override
  String get pub_type_audio_programs_uppercase => '오디오 자료';

  @override
  String get pub_type_audio_programs_uppercase_sign_language => '음악 및 드라마';

  @override
  String get pub_type_awake => '깨어라!';

  @override
  String get pub_type_bibles => '성서';

  @override
  String get pub_type_books => '서책';

  @override
  String get pub_type_broadcast_programs => '방송 프로그램';

  @override
  String get pub_type_brochures_booklets => '팜플렛/소책자';

  @override
  String get pub_type_calendars => '달력';

  @override
  String get pub_type_curriculums => '커리큘럼';

  @override
  String get pub_type_forms => '양식';

  @override
  String get pub_type_index => '색인';

  @override
  String get pub_type_information_packets => '자료집';

  @override
  String get pub_type_kingdom_ministry => '왕국 봉사';

  @override
  String get pub_type_letters => '서신';

  @override
  String get pub_type_manuals_guidelines => '지침서';

  @override
  String get pub_type_meeting_workbook => '집회 교재';

  @override
  String get pub_type_other => '기타';

  @override
  String get pub_type_programs => '프로그램';

  @override
  String get pub_type_talks => '연설 골자';

  @override
  String get pub_type_tour_items => '견학 자료';

  @override
  String get pub_type_tracts => '전도지/초대장';

  @override
  String get pub_type_videos => '동영상';

  @override
  String get pub_type_videos_uppercase => '동영상';

  @override
  String get pub_type_watchtower => '파수대';

  @override
  String get pub_type_web => '연재 기사';

  @override
  String get search_all_results => '전체 검색 결과';

  @override
  String get search_bar_search => '검색';

  @override
  String get search_commonly_used => '많이 쓰는 성구';

  @override
  String get search_match_exact_phrase => '입력한 그대로 검색';

  @override
  String get search_menu_title => '검색';

  @override
  String get search_prompt => '검색어 또는 페이지를 입력하십시오';

  @override
  String search_prompt_languages(Object count) {
    return '언어 검색 ($count)';
  }

  @override
  String search_prompt_playlists(Object count) {
    return '재생 목록 검색 ($count)';
  }

  @override
  String get search_results_articles => '참고 자료';

  @override
  String get search_results_none => '검색 결과가 없습니다';

  @override
  String get search_results_occurence => '1개 검색됨';

  @override
  String search_results_occurences(Object count) {
    return '$count개 검색됨';
  }

  @override
  String get search_results_title => '검색 결과';

  @override
  String search_results_title_with_query(Object query) {
    return '\"$query\"에 대한 검색 결과';
  }

  @override
  String search_suggestion_page_number_title(Object number, Object title) {
    return '$number면, $title';
  }

  @override
  String get search_suggestions => '추천';

  @override
  String get search_suggestions_page_number => '페이지';

  @override
  String get search_results_per_chronological => '연대순';

  @override
  String get search_results_per_top_verses => '가장 많이 인용됨';

  @override
  String get search_results_per_occurences => '발생 횟수';

  @override
  String get search_show_less => '적게 보기';

  @override
  String get search_show_more => '더 보기';

  @override
  String get search_suggestions_recent => '최근';

  @override
  String get search_suggestions_topics => '표제어';

  @override
  String get search_suggestions_topics_uppercase => '표제어';

  @override
  String get searchview_clear_text_content_description => '텍스트 삭제';

  @override
  String get searchview_navigation_content_description => '뒤로';

  @override
  String get selected => '선택됨';

  @override
  String get settings_about => '앱 정보';

  @override
  String get settings_about_uppercase => '앱 정보';

  @override
  String get settings_acknowledgements => '승인서';

  @override
  String get settings_always => '항상';

  @override
  String get settings_always_uppercase => '항상';

  @override
  String get settings_appearance => '보기 설정';

  @override
  String get settings_appearance_dark => '어둡게';

  @override
  String get settings_appearance_display => '화면';

  @override
  String get settings_appearance_display_upper => '화면';

  @override
  String get settings_transparent_system_bars => '투명한 시스템 바';

  @override
  String get settings_transparent_system_bars_subtitle =>
      '상단 및 하단 시스템 바를 투명하게 만듭니다.';

  @override
  String get settings_appearance_light => '밝게';

  @override
  String get settings_appearance_system => '시스템';

  @override
  String get settings_application_version => '버전';

  @override
  String get settings_ask_every_time => '매번 묻기';

  @override
  String get settings_ask_every_time_uppercase => '매번 묻기';

  @override
  String get settings_audio_player_controls => '오디오 플레이어 컨트롤';

  @override
  String get settings_auto_update_pubs => '출판물 자동 업데이트';

  @override
  String get settings_auto_update_pubs_wifi_only => 'Wi-Fi에서만 허용';

  @override
  String get settings_bad_windows_music_library =>
      '윈도우 음악 라이브러리에 위치가 설정되어 있지 않습니다. 탐색기에서 라이브러리\\\\음악의 속성을 연 다음 저장 위치를 설정하십시오.';

  @override
  String get settings_bad_windows_video_library =>
      '윈도우 비디오 라이브러리에 위치가 설정되어 있지 않습니다. 탐색기에서 라이브러리\\\\비디오의 속성을 연 다음 저장 위치를 설정하십시오.';

  @override
  String get settings_cache => '캐시';

  @override
  String get settings_cache_upper => '캐시';

  @override
  String get settings_catalog_date => '출판물 목록 업데이트한 날짜';

  @override
  String get settings_library_date => '라이브러리 날짜';

  @override
  String get settings_category_app_uppercase => '앱';

  @override
  String get settings_category_download => '스트리밍 및 다운로드';

  @override
  String get settings_category_download_uppercase => '스트리밍 및 다운로드';

  @override
  String get settings_category_legal => '법적 고지';

  @override
  String get settings_category_legal_uppercase => '법적 고지';

  @override
  String get settings_category_playlists_uppercase => '재생 목록';

  @override
  String settings_category_privacy_subtitle(
    Object settings_how_jwl_uses_your_data,
  ) {
    return '앱의 원활한 작동을 위해 사용자의 기기와 개발자 사이에 일부 중요한 데이터가 전송될 것입니다. 이 데이터는 결코 판매되거나 마케팅을 위해 사용되지 않을 것입니다. 더 많은 정보를 얻기 원하신다면,$settings_how_jwl_uses_your_data를 읽어 주시기 바랍니다.';
  }

  @override
  String get settings_default_end_action => '재생 후 기본 동작';

  @override
  String get settings_download_over_cellular => '셀룰러 데이터로 다운로드';

  @override
  String get settings_download_over_cellular_subtitle => '데이터 요금이 부과될 수 있습니다.';

  @override
  String get settings_how_jwl_uses_your_data => 'JW 라이브러리의 사용자 정보 수집 목적';

  @override
  String get settings_languages => '언어';

  @override
  String get settings_languages_upper => '언어';

  @override
  String get settings_language_app => '응용 프로그램 언어';

  @override
  String get settings_language_library => '라이브러리 언어';

  @override
  String get settings_license => '라이선스 계약';

  @override
  String get settings_license_agreement => '사용권 계약';

  @override
  String get settings_main_color => '주요 색상';

  @override
  String get settings_main_books_color => '성서 책 색상';

  @override
  String get settings_never => '안 함';

  @override
  String get settings_never_uppercase => '안 함';

  @override
  String get settings_notifications => '알림 및 미리 알림';

  @override
  String get settings_notifications_upper => '알림 및 미리 알림';

  @override
  String get settings_notifications_daily_text => '일용할 성구 미리 알림';

  @override
  String settings_notifications_hour(Object hour) {
    return '미리 알림 시간: $hour';
  }

  @override
  String get settings_notifications_bible_reading => '성서 읽기 미리 알림';

  @override
  String get settings_notifications_download_file => '다운로드된 파일 알림';

  @override
  String get settings_notifications_download_file_subtitle =>
      '파일이 다운로드될 때마다 알림이 전송됩니다.';

  @override
  String get settings_offline_mode => '오프라인 모드';

  @override
  String get settings_offline_mode_subtitle =>
      '데이터를 절약하기 위해 JW 라이브러리에 연결된 인터넷을 차단합니다.';

  @override
  String get settings_open_source_licenses => '오픈소스 라이선스';

  @override
  String get settings_play_video_second_display => '세컨드 디스플레이에서 동영상 재생';

  @override
  String get settings_privacy => '개인 정보 보호';

  @override
  String get settings_privacy_policy => '개인 정보 보호 정책';

  @override
  String get settings_privacy_uppercase => '개인 정보 보호';

  @override
  String get settings_send_diagnostic_data => '진단 데이터 보내기';

  @override
  String get settings_send_diagnostic_data_subtitle =>
      '개발자는 앱이 갑자기 종료되거나 에러가 있을 때 정보를 수집하기 원합니다. 이 데이터는 오직 앱의 관리를 위해서만 사용됩니다.';

  @override
  String get settings_send_usage_data => '사용 데이터 보내기';

  @override
  String get settings_send_usage_data_subtitle =>
      '개발자는 이 앱을 어떻게 사용하는지에 관한 정보를 수집하기 원합니다. 이 데이터는 앱의 디자인, 성능, 안정성을 향상시키기 위해서만 사용될 것입니다.';

  @override
  String get settings_start_action => '재생 전 기본 동작';

  @override
  String get settings_stop_all_downloads => '모든 다운로드 중지';

  @override
  String get settings_storage_device => '기기';

  @override
  String get settings_storage_external => 'SD 카드';

  @override
  String get settings_storage_folder_title_audio_programs =>
      '다음 위치로 오디오 자료 다운로드';

  @override
  String get settings_storage_folder_title_media => '다음 위치로 미디어 다운로드';

  @override
  String get settings_storage_folder_title_videos => '다음 위치로 동영상 다운로드';

  @override
  String settings_storage_free_space(Object free, Object total) {
    return '총 $total 중 $free가 비어 있음';
  }

  @override
  String get settings_stream_over_cellular => '셀룰러 데이터로 스트리밍';

  @override
  String get settings_subtitles => '자막';

  @override
  String get settings_subtitles_not_available => '없음';

  @override
  String get settings_suggestions => '제안 및 버그';

  @override
  String get settings_suggestions_upper => '제안 및 버그';

  @override
  String get settings_suggestions_send => '제안 보내기';

  @override
  String get settings_suggestions_subtitle => '개발자에게 자동으로 전송될 필드에 제안을 작성하세요.';

  @override
  String get settings_bugs_send => '발견된 버그 설명';

  @override
  String get settings_bugs_subtitle => '개발자에게 자동으로 전송될 필드에 버그를 설명하세요.';

  @override
  String get settings_support => '지원';

  @override
  String get settings_terms_of_use => '이용 약관';

  @override
  String get settings_userdata => '백업';

  @override
  String get settings_userdata_upper => '백업';

  @override
  String get settings_userdata_import => '백업 가져오기';

  @override
  String get settings_userdata_export => '백업 내보내기';

  @override
  String get settings_userdata_reset => '이 백업 재설정';

  @override
  String get settings_userdata_export_jwlibrary => 'JW Library로 사용자 데이터 내보내기';

  @override
  String get settings_video_display => '동영상 재생';

  @override
  String get settings_video_display_uppercase => '동영상 재생';

  @override
  String message_download_publication(Object publicationTitle) {
    return '“$publicationTitle”을 다운로드하시겠습니까?';
  }

  @override
  String get message_import_data => '앱 데이터 가져오기 진행 중…';

  @override
  String get label_sort_title_asc => '제목 (A-Z)';

  @override
  String get label_sort_title_desc => '제목 (Z-A)';

  @override
  String get label_sort_year_asc => '연도 (가장 오래된)';

  @override
  String get label_sort_year_desc => '연도 (가장 최근)';

  @override
  String get label_sort_symbol_asc => '기호 (A-Z)';

  @override
  String get label_sort_symbol_desc => '기호 (Z-A)';

  @override
  String get message_delete_publication => '간행물 삭제됨';

  @override
  String get message_update_cancel => '업데이트 취소됨';

  @override
  String get message_download_cancel => '다운로드 취소됨';

  @override
  String message_item_download_title(Object title) {
    return '« $title »이(가) 다운로드되지 않았습니다';
  }

  @override
  String message_item_download(Object title) {
    return '« $title »을(를) 다운로드하시겠습니까?';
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
    return '« $title » 다운로드 중';
  }

  @override
  String get message_confirm_userdata_reset_title => '초기화 확인';

  @override
  String get message_confirm_userdata_reset =>
      '이 백업을 초기화하시겠습니까? 개별 연구의 모든 데이터를 잃게 됩니다. 이 작업은 되돌릴 수 없습니다.';

  @override
  String get message_exporting_userdata => '데이터 내보내기 중...';

  @override
  String get message_delete_userdata_title => '백업 삭제됨';

  @override
  String get message_delete_userdata => '백업이 성공적으로 삭제되었습니다.';

  @override
  String message_file_not_supported_1_extension(Object extention) {
    return '파일에는 $extention 확장자가 있어야 합니다.';
  }

  @override
  String message_file_not_supported_2_extensions(
    Object exention1,
    Object extention2,
  ) {
    return '파일에는 $exention1 또는 $extention2 확장자가 있어야 합니다.';
  }

  @override
  String message_file_not_supported_multiple_extensions(Object extensions) {
    return '파일에는 다음 확장자 중 하나가 있어야 합니다: $extensions.';
  }

  @override
  String get message_file_error_title => '파일 오류';

  @override
  String message_file_error(Object extension) {
    return '선택한 $extension 파일이 손상되었거나 유효하지 않습니다. 파일을 확인하고 다시 시도하십시오.';
  }

  @override
  String get message_publication_invalid_title => '잘못된 간행물';

  @override
  String message_publication_invalid(Object symbol) {
    return '선택한 .jwpub 파일이 필요한 간행물과 일치하지 않습니다. 기호 « $symbol »이(가) 있는 간행물을 선택하십시오.';
  }

  @override
  String get message_import_playlist_successful => '재생 목록 가져오기 성공.';

  @override
  String get message_userdata_reseting => '백업 초기화 중...';

  @override
  String get message_download_in_progress => '다운로드 진행 중...';

  @override
  String label_tag_notes(Object count) {
    return '메모 $count개';
  }

  @override
  String label_tags_and_notes(Object count1, Object count2) {
    return '$count1개 카테고리 및 $count2개 메모';
  }

  @override
  String get message_delete_playlist_title => '재생 목록 삭제';

  @override
  String message_delete_playlist(Object name) {
    return '이 작업은 재생 목록 \"$name\"을 영구적으로 삭제합니다.';
  }

  @override
  String message_delete_item(Object item) {
    return '“$item”이(가) 삭제되었습니다';
  }

  @override
  String message_app_up_to_date(Object currentVersion) {
    return '사용 가능한 업데이트가 없습니다 (현재 버전: $currentVersion)';
  }

  @override
  String get message_app_update_available => '새 버전 사용 가능';

  @override
  String message_whats_new(Object version) {
    return 'What\'s New in $version';
  }

  @override
  String get label_next_meeting => '다음 회의';

  @override
  String label_date_next_meeting(Object date, Object hour, Object minute) {
    return '$date $hour:$minute';
  }

  @override
  String get label_workship_public_talk_choosing => '여기에서 연설 번호 선택...';

  @override
  String get action_public_talk_replace => '연설 대체';

  @override
  String get action_public_talk_choose => '연설 선택';

  @override
  String get action_public_talk_remove => '연설 삭제';

  @override
  String get action_congregations => '지방회';

  @override
  String get congregations_edit_title => '지역 회중 수정';

  @override
  String get congregations_name => '이름';

  @override
  String congregations_midweek(Object day, Object time) {
    return '주중 집회: $day $time';
  }

  @override
  String congregations_weekend(Object day, Object time) {
    return '주말 집회: $day $time';
  }

  @override
  String get congregations_go_there => '거기로 가기';

  @override
  String get congregations_all_updated => '모든 회중이 업데이트되었습니다.';

  @override
  String get action_meeting_management => '집회 계획';

  @override
  String get action_brothers_and_sisters => '형제 자매';

  @override
  String get action_blocking_horizontally_mode => '수평 차단';

  @override
  String get action_qr_code => 'QR 코드 생성';

  @override
  String get action_scan_qr_code => 'QR 코드 스캔';

  @override
  String get settings_page_transition => '페이지 전환';

  @override
  String get settings_page_transition_bottom => '아래에서 전환';

  @override
  String get settings_page_transition_right => '오른쪽에서 전환';

  @override
  String get label_research_all => '전체';

  @override
  String get label_research_wol => 'WOL';

  @override
  String get label_research_bible => '성경';

  @override
  String get label_research_verses => '성구';

  @override
  String get label_research_images => '이미지';

  @override
  String get label_research_notes => '노트';

  @override
  String get label_research_inputs_fields => '필드';

  @override
  String get label_research_wikipedia => '위키백과';

  @override
  String get meps_language => 'KO';

  @override
  String get label_icon_commentary => '학습 노트';

  @override
  String get label_verses_side_by_side => '구절을 나란히';

  @override
  String get message_verses_side_by_side => '처음 두 번역을 나란히 표시';

  @override
  String get settings_menu_display_upper => '메뉴';

  @override
  String get settings_show_publication_description => '출판물 설명 표시';

  @override
  String get settings_show_publication_description_subtitle =>
      '웹사이트의 설명을 제목 아래에 표시합니다.';

  @override
  String get settings_show_document_description => '문서 설명 표시';

  @override
  String get settings_show_document_description_subtitle =>
      '웹사이트의 설명을 문서 아래에 표시합니다.';

  @override
  String get settings_menu_auto_open_single_document => '문서 직접 열기';

  @override
  String get settings_menu_auto_open_single_document_subtitle =>
      '문서가 하나만 있는 경우 메뉴를 표시하지 않고 엽니다.';

  @override
  String get settings_display_preferences_upper => '화면 표시';

  @override
  String get settings_show_preaching_tab => '전도 탭 표시';

  @override
  String get settings_show_preaching_tab_subtitle => '탐색 바에서 전도 탭을 표시하거나 숨깁니다.';

  @override
  String get settings_first_dialog_docked => '첫 번째 창을 아래에 고정';

  @override
  String get settings_first_dialog_docked_subtitle =>
      '세로 모드에서는 첫 번째 창(성구, 메모 등)이 화면 아래에 고정되어 위로 펼쳐집니다. 그렇지 않으면 떠 있는 창으로 유지됩니다. 적용하려면 다시 여세요.';

  @override
  String get settings_new_design => '새 디자인(베타)';

  @override
  String get settings_new_design_subtitle =>
      '새로운 앱 화면을 사용해 보세요. 1월에 기본으로 적용됩니다.';

  @override
  String get settings_appearance_frequently_used => '자주 사용하는 간행물';

  @override
  String get settings_appearance_frequently_used_subtitle =>
      '홈 페이지의 \"즐겨찾기\" 섹션 아래에 가장 많이 사용되는 간행물을 표시합니다';

  @override
  String get action_all_selection => '전체 선택';

  @override
  String get action_translate => '번역';

  @override
  String get action_open_in_everary => 'Everary에서 열기';

  @override
  String get action_open_document => '문서 열기';

  @override
  String get search_scope_article => '동일한 기사 내';

  @override
  String get search_scope_paragraph => '동일한 단락 내';

  @override
  String get search_scope_sentence => '동일한 문장 내';

  @override
  String get forebears_subtitle => '이름의 유래';

  @override
  String get forebears_search_hint => '이름 또는 성씨 검색...';

  @override
  String forebears_count_description(Object count) {
    return '약 $count명이 이 이름을 사용합니다';
  }

  @override
  String get forebears_prevalent_label => '가장 흔한 곳:';

  @override
  String get forebears_density_label => '가장 높은 밀도:';

  @override
  String get forebears_map_title => '분포 지도';

  @override
  String get forebears_table_title => '국가별 분포';

  @override
  String get forebears_external_link => 'Forebears에서 더 많은 정보 보기';

  @override
  String get forebears_incidence_label => '발생 수:';

  @override
  String get forebears_frequency_label => '빈도:';

  @override
  String get forebears_rank_label => '순위:';

  @override
  String get forebears_gender_stats_title => '성별 분포';

  @override
  String get forebears_table_header_place => '장소';

  @override
  String get forebears_table_header_incidence => '발생 수';

  @override
  String get forebears_table_header_rank => '순위';

  @override
  String get forebears_empty_state_text =>
      '전 세계 분포를 확인하려면 Forebears에서 이름 또는 성씨를 검색하세요.';

  @override
  String get forebears_type_surname => '성씨';

  @override
  String get forebears_type_firstname => '이름';

  @override
  String forebears_frequency_format(Object ratio, Object total) {
    return '$total명 중 $ratio명';
  }

  @override
  String get forebears_unknown => '알 수 없음';

  @override
  String get action_quit => '종료';

  @override
  String get message_quit_app => 'Everary 앱을 정말로 종료하시겠습니까?';

  @override
  String get sort_relevance => '관련성';

  @override
  String get sort_newest => '최신순';

  @override
  String get sort_oldest => '오래된순';

  @override
  String get settings_cloud_userdata_import => '클라우드 데이터 복구';

  @override
  String get settings_cloud_userdata_export => '클라우드에 저장';

  @override
  String get settings_cloud_userdata => '클라우드';

  @override
  String get settings_cloud_userdata_upper => '클라우드';

  @override
  String get message_file_format_title => '유효하지 않은 파일 형식';

  @override
  String message_file_format_error(Object wrongExtension) {
    return '선택한 파일($wrongExtension)이 올바른 형식이 아닙니다.';
  }

  @override
  String message_file_format_expected(Object expectedFormatsText) {
    return '지원되는 형식: $expectedFormatsText';
  }

  @override
  String message_export_playlist_failed_content(Object playlistName) {
    return '재생목록 \"$playlistName\"을(를) 내보낼 수 없습니다.';
  }

  @override
  String action_download_videos_label(Object label) {
    return '$label(으)로 동영상 다운로드';
  }

  @override
  String get message_tag_already_exist_title => '카테고리가 이미 존재합니다';

  @override
  String message_tag_already_exist_content(Object tagName) {
    return '\"$tagName\" 카테고리가 이미 존재합니다.';
  }

  @override
  String message_file_format_error_multiple(Object invalidFilesList) {
    return '다음 파일의 확장자가 허용되지 않습니다:\\n- $invalidFilesList';
  }

  @override
  String get label_research_dictionary => '사전';

  @override
  String get terms_title => '이용 약관';

  @override
  String get terms_last_update => '최종 업데이트: 2026년 10월 13일';

  @override
  String get terms_intro =>
      'Everary 애플리케이션에 오신 것을 환영합니다. 이 애플리케이션을 다운로드, 설치 또는 사용함으로써 귀하는 본 이용 약관에 이의 없이 동의하게 됩니다. 본 약관에 동의하지 않으시는 경우, 애플리케이션을 사용하지 마시기 바랍니다.';

  @override
  String get terms_scroll_to_accept => '동의하려면 문서 하단으로 스크롤하세요.';

  @override
  String get terms_must_accept => '애플리케이션을 사용하려면 본 약관에 동의해야 합니다.';

  @override
  String get terms_article_1_title => '제1조 – 서비스의 목적 및 설명';

  @override
  String get terms_article_1_p1 =>
      'Everary은 그리스도인 생활과 관련된 개인 데이터와 콘텐츠를 관리, 조회, 정리할 수 있도록 사용자를 돕기 위해 제작된 독립적인 제3자 애플리케이션입니다.';

  @override
  String get terms_article_1_notice_title => '제휴 관계 없음과 관련된 중요 공지';

  @override
  String get terms_article_1_notice_text =>
      'Everary은 엄격히 독립된 애플리케이션입니다. 펜실베이니아 워치타워 성서책자 협회(Watch Tower Bible and Tract Society of Pennsylvania), JW.ORG 웹사이트, 또는 Everary 애플리케이션과 관련된 기타 어떠한 단체나 공식 브랜드와도 제휴, 연관, 승인, 지지, 후원 또는 공식적으로 연결되어 있지 않습니다.';

  @override
  String get terms_article_2_title => '제2조 – 접근성 및 서비스 유지';

  @override
  String get terms_article_2_p1 =>
      '발행인은 애플리케이션을 이용 가능하고 정상 작동하도록 유지하기 위해 노력합니다. 다만,';

  @override
  String get terms_article_2_p1_highlight =>
      '발행인은 애플리케이션의 평생 유지보수, 연속성 또는 중단 없는 가용성을 어떠한 형태 로든 보장하지 않습니다.';

  @override
  String get terms_article_2_p2_intro =>
      '발행인은 언제든지, 사전 통지 없이 보상 없이 다음을 수행할 권리를 보유합니다.';

  @override
  String get terms_article_2_p2_item1 =>
      '애플리케이션의 전부 또는 일부에 대한 접근을 수정, 일시 중단, 중단 또는 영구적으로 중지하는 것;';

  @override
  String get terms_article_2_p2_item2 => '업데이트, 버그 수정 또는 유지보수 작업을 수행하는 것.';

  @override
  String get terms_article_3_title => '제3조 – 재배포 및 공유 금지 (설치 파일)';

  @override
  String get terms_article_3_p1_label => '개인용 라이선스:';

  @override
  String get terms_article_3_p1_text =>
      '본 애플리케이션은 엄격히 개인적이고 사적인 비상업적 용도로만 제공됩니다.';

  @override
  String get terms_article_3_p2_label => '공유 금지:';

  @override
  String get terms_article_3_p2_text =>
      '발행인의 사전 명시적인 서면 허가 없이 Everary 애플리케이션의 설치 파일(APK 또는 기타 형식)을 어떠한 형태든 제3자에게 재배포, 공유, 재호스팅, 판매, 대여, 재라이선스 부여 또는 배포하는 것은 엄격히 금지됩니다.';

  @override
  String get terms_article_3_p3 =>
      '설치 파일의 무단 공유 또는 배포는 본 이용 약관의 위반에 해당하며, 애플리케이션을 사용할 권리의 즉각적인 박탈을 초래할 수 있습니다.';

  @override
  String get terms_article_4_title => '제4조 – 사용자 데이터 관리 및 백업';

  @override
  String get terms_article_4_p1_label => '사용자의 책임:';

  @override
  String get terms_article_4_p1_text =>
      '사용자는 애플리케이션에서 입력, 가져오기, 백업, 수정 또는 조작하는 데이터, 파일 및 콘텐츠(특히 .jwlibrary 파일)에 대해 전적으로 책임을 집니다.';

  @override
  String get terms_article_4_p2_intro =>
      '면책 조항: 발행인은 다음의 경우 어떠한 경우에도 책임을 지지 않습니다.';

  @override
  String get terms_article_4_p2_item1 =>
      '데이터베이스 또는 개인 파일의 부분적 또는 전체적 손실, 손상, 변조, 삭제 또는 악화;';

  @override
  String get terms_article_4_p2_item2 => '백업 파일 가져오기 또는 내보내기 중 발생한 오작동 또는 오류;';

  @override
  String get terms_article_4_p2_item3 =>
      '운영 체제, 사용자 하드웨어 또는 애플리케이션의 업데이트 결과로 발생하는 데이터베이스 비호환성 또는 손상.';

  @override
  String get terms_article_4_p3 =>
      '사용자는 안전한 외부 매체에 자신의 데이터에 대한 정기적이고 독립적인 백업을 수행할 것을 강력히 권장합니다.';

  @override
  String get terms_article_5_title => '제5조 – 개인정보 및 기밀성';

  @override
  String get terms_article_5_p1 =>
      '발행인은 어떠한 사용 데이터도 수집하지 않습니다. 애플리케이션에는 시청률 측정 도구, 광고 또는 추적 기능이 통합되어 있지 않습니다. 귀하의 개인 데이터(.jwlibrary 파일, 메모 등)는 귀하의 기기에 유지되며 발행인에게 전송되지 않습니다.';

  @override
  String get terms_article_5_p2_intro =>
      '다음 정보만 처리되며, 피드백 기능을 사용하는 경우에만 해당됩니다.';

  @override
  String get terms_article_5_p2_item1 => '이름, 성 및 생년월일;';

  @override
  String get terms_article_5_p2_item2 => '작성하시는 피드백의 내용.';

  @override
  String get terms_article_5_p3 =>
      '이 정보는 피드백을 보내고 조회할 수 있도록 귀하의 «계정»을 찾는 데만 사용됩니다. 판매되거나 대여되지 않으며 광고 또는 상업적 목적으로 사용되지 않습니다.';

  @override
  String get terms_article_5_p4 =>
      '이 처리는 귀하의 동의에 기반하며, 이 정보를 자발적으로 입력함으로써 동의하게 됩니다. 피드백 기능은 선택 사항이며, 없이도 애플리케이션을 사용할 수 있습니다. 데이터는 이 서비스 운영에 필요한 시간 동안 보관된 후 간단한 요청에 따라 삭제됩니다.';

  @override
  String get terms_article_5_p5 =>
      'GDPR 및 개인정보 보호법에 따라 귀하는 데이터에 대한 열람, 정정, 삭제, 거부, 제한 및 이동권이 있습니다. 이러한 권리를 행사하려면 다음 주소로 발행인에게 문의하십시오: nodemse.bourmault@gmail.com. 또한 CNIL(www.cnil.fr)에 진정을 제기할 수 있습니다.';

  @override
  String get terms_article_6_title => '제6조 – 제3자 콘텐츠';

  @override
  String get terms_article_6_p1 =>
      '애플리케이션은 제3자에 속하는 콘텐츠(텍스트, 간행물, 미디어 등)를 표시하거나 이에 대한 접근을 제공할 수 있습니다. 이러한 콘텐츠는 소유자의 독점적 재산으로 남아 있으며 자체 이용 약관의 적용을 받습니다. 발행인은 그 가용성, 정확성 또는 내용에 대해 책임지지 않습니다.';

  @override
  String get terms_article_7_title => '제7조 – 지식재산권';

  @override
  String get terms_article_7_p1 =>
      'Everary 애플리케이션의 아키텍처, 구조, 디자인, 그래픽 인터페이스 및 소스 코드는 오픈 소스 요소 및 제3자 구성 요소를 제외하고 발행인의 독점적 자산입니다.';

  @override
  String get terms_article_7_p2 =>
      '제3자에게 속한 모든 상표, 로고, 도메인 이름 및 기타 지식재산권 요소(Everary 및 JW.ORG 포함)는 해당 소유자의 독점적 자산으로 남습니다.';

  @override
  String get terms_article_8_title => '제8조 – 책임 제한';

  @override
  String get terms_article_8_p1 =>
      '애플리케이션은 명시적이든 묵시적이든 어떠한 종류의 보증 없이 «있는 그대로»(«as is») 및 «사용 가능한 대로» 제공됩니다.';

  @override
  String get terms_article_8_p2 =>
      '법이 허용하는 한도 내에서 발행인은 애플리케이션의 사용 또는 사용 불능으로 인해 발생하는 직간접적, 부수적, 특별적 또는 결과적 손해(데이터 손실, 시간 손실, 업무 중단 또는 기기 오작동을 포함하되 이에 국한되지 않음)에 대해 어떠한 경우에도 책임을 지지 않습니다.';

  @override
  String get terms_article_9_title => '제9조 – 이용 약관의 변경';

  @override
  String get terms_article_9_p1 =>
      '발행인은 본 이용 약관을 언제든지 수정할 권리를 보유합니다. 변경 사항은 애플리케이션 또는 서비스의 공식 지원 채널에 게시되는 즉시 효력이 발생합니다. 중요한 변경 후 이용 약관에 다시 동의해야 할 수 있습니다. 변경 사항 게시 후 애플리케이션을 계속 사용하는 것은 새로운 약관에 대한 완전하고 전적인 수락을 의미합니다.';

  @override
  String get terms_article_10_title => '제10조 – 준거법 및 관할 법원';

  @override
  String get terms_article_10_p1 =>
      '본 이용 약관은 프랑스 법률의 지배를 받습니다. 그 해석, 유효성 또는 이행과 관련된 모든 분쟁은 소비자에게 적용되는 강행 규정적 관할 규칙에 따라 관할 프랑스 법원의 관할에 속합니다.';

  @override
  String get feedback_title => '사용자 피드백';

  @override
  String get feedback_empty_matching => '조건과 일치하는 피드백이 없습니다.';

  @override
  String get feedback_empty => '아직 피드백이 없습니다';

  @override
  String get feedback_comment_hint => '댓글 추가...';

  @override
  String get feedback_edit => '피드백 수정';

  @override
  String get feedback_new => '새 피드백';

  @override
  String get feedback_add_image => '이미지 추가';

  @override
  String get feedback_sort => '정렬';

  @override
  String get feedback_sort_popular => '인기순';

  @override
  String get feedback_sort_recent => '최신순';

  @override
  String get feedback_sort_updated => '최근 활동';

  @override
  String get feedback_sort_comments => '댓글 많은 순';

  @override
  String get feedback_admin_banner => '관리자 모드 — 모든 것을 편집, 삭제 및 상태를 변경할 수 있습니다.';

  @override
  String feedback_admin_banner_named(Object name) {
    return '관리자 모드 · $name — 모든 것을 편집, 삭제 및 상태를 변경할 수 있습니다.';
  }

  @override
  String get feedback_stat_feedbacks => '피드백';

  @override
  String get feedback_stat_in_progress => '진행 중';

  @override
  String get feedback_stat_resolved => '해결됨';

  @override
  String get feedback_stat_mine => '내 항목';

  @override
  String get feedback_filter_all => '전체';

  @override
  String get feedback_filter_mine => '내 피드백';

  @override
  String get feedback_filter_all_statuses => '모든 상태';

  @override
  String get feedback_answered_uppercase => '답변됨';

  @override
  String get feedback_admin_actions => '관리자 작업';

  @override
  String get feedback_change_status => '상태 변경';

  @override
  String get feedback_change_priority => '우선순위 변경';

  @override
  String get feedback_official_response => '공식 답변';

  @override
  String get feedback_pin => '고정';

  @override
  String get feedback_unpin => '고정 해제';

  @override
  String get feedback_lock_comments => '댓글 잠금';

  @override
  String get feedback_unlock_comments => '잠금 해제';

  @override
  String get feedback_detail_title => '상세 정보';

  @override
  String get feedback_not_found => '이 피드백은 더 이상 존재하지 않습니다.';

  @override
  String get feedback_pinned_uppercase => '고정됨';

  @override
  String feedback_edited_suffix(Object date) {
    return ' · 수정됨 $date';
  }

  @override
  String get feedback_no_description => '설명이 없습니다.';

  @override
  String get feedback_copied => '복사됨';

  @override
  String get feedback_admin_panel => '관리자 패널';

  @override
  String get feedback_status => '상태';

  @override
  String get feedback_priority => '우선순위';

  @override
  String get feedback_pin_to_top => '목록 맨 위에 고정';

  @override
  String get feedback_team_response => '팀 응답';

  @override
  String get feedback_technical_info => '기술 정보';

  @override
  String get feedback_system => '시스템';

  @override
  String get feedback_device => '기기';

  @override
  String get feedback_created_on => '작성일';

  @override
  String get feedback_updated_on => '업데이트일';

  @override
  String get feedback_history => '기록';

  @override
  String feedback_created_by(Object name) {
    return '작성자: $name';
  }

  @override
  String feedback_status_changed(Object status) {
    return '상태 → $status';
  }

  @override
  String feedback_status_changed_by(Object name, Object status) {
    return '상태 → $status ($name)';
  }

  @override
  String feedback_comments_count(Object count) {
    return '댓글 ($count)';
  }

  @override
  String get feedback_sort_comments_tooltip => '댓글 정렬';

  @override
  String get feedback_comments_oldest => '오래된 순';

  @override
  String get feedback_comments_newest => '최신 순';

  @override
  String get feedback_comments_top => '좋아요 많은 순';

  @override
  String get feedback_no_comments => '댓글이 없습니다. 첫 번째로 반응해 보세요!';

  @override
  String get feedback_official_uppercase => '공식';

  @override
  String get feedback_edited => '(수정됨)';

  @override
  String get feedback_reply => '답글';

  @override
  String get feedback_edit_comment => '댓글 수정';

  @override
  String get feedback_comment => '댓글';

  @override
  String get feedback_delete_confirm_title => '삭제하시겠습니까?';

  @override
  String get feedback_delete_reply_confirm => '이 댓글을 삭제하시겠습니까?';

  @override
  String get feedback_delete_comment_confirm => '이 댓글을 삭제하시겠습니까? 답글도 함께 삭제됩니다.';

  @override
  String get feedback_comments_locked => '댓글이 잠겼습니다.';

  @override
  String feedback_reply_to(Object name) {
    return '$name님에게 답글';
  }

  @override
  String get feedback_post_as_official => '공식 답변으로 게시';

  @override
  String get transfer_title => '빠른 전송';

  @override
  String get transfer_ready => '전송 준비 완료';

  @override
  String get transfer_unknown_device => '알 수 없는 기기';

  @override
  String get transfer_receive => '받기';

  @override
  String get transfer_waiting_for_send => '보내기 대기 중';

  @override
  String get transfer_send => '보내기';

  @override
  String get transfer_search_for_device => '기기 검색';

  @override
  String get transfer_searching_devices => '근처 기기 검색 중...';

  @override
  String get transfer_waiting_for_connection => '연결 대기 중...';

  @override
  String get transfer_tap_receive_or_send => '받기 또는 보내기를 탭하세요';

  @override
  String transfer_devices_detected(Object count) {
    return '감지된 기기 ($count)';
  }

  @override
  String get transfer_device => '기기';

  @override
  String get transfer_waiting_for_send_status => '보내기 대기 중...';

  @override
  String get transfer_searching_devices_status => '기기 검색 중...';

  @override
  String get transfer_receiving => '받는 중...';

  @override
  String get transfer_file_sent => '파일이 성공적으로 전송되었습니다!';

  @override
  String get transfer_preparing_file => '파일 준비 중...';

  @override
  String get transfer_imported_successfully => '백업을 성공적으로 가져왔습니다!';

  @override
  String get transfer_finished => '전송 완료';

  @override
  String get transfer_backup_installed => '이 기기에 백업이 성공적으로 설치되었습니다.';

  @override
  String get transfer_receiving_status => '받는 중';

  @override
  String get transfer_stopped => '전송 중단됨';

  @override
  String get predication_choose_existing_contact => '기존 연락처 선택';

  @override
  String get predication_new_contact => '새 연락처';

  @override
  String get predication_bible_studies => '성서 연구';

  @override
  String get predication_no_bible_studies => '성서 연구 없음';

  @override
  String get predication_no_sessions_recorded => '기록된 세션 없음';

  @override
  String get predication_last_study => '마지막 연구:';

  @override
  String get predication_next_study => '다음 연구:';

  @override
  String get predication_edit_session => '세션 수정';

  @override
  String get predication_add_session_manually => '수동으로 세션 추가';

  @override
  String get predication_date_and_time => '날짜 및 시간';

  @override
  String get predication_no_session => '세션 없음';

  @override
  String get predication_new_visits => '새 방문';

  @override
  String get predication_no_visits => '방문 없음';

  @override
  String get predication_no_visits_recorded => '기록된 방문 없음';

  @override
  String get predication_edit_visit => '방문 수정';

  @override
  String get predication_add_visit_manually => '수동으로 방문 추가';

  @override
  String get predication_choose_contact => '연락처 선택';

  @override
  String get predication_no_contact_found => '연락처를 찾을 수 없습니다.';

  @override
  String get predication_search_name => '이름 검색';

  @override
  String get predication_future_statuses => '향후 상태';

  @override
  String get predication_auxiliary_pioneer => '보조 파이오니아';

  @override
  String get predication_permanent_pioneer => '정규 파이오니아';

  @override
  String get predication_special_pioneer => '특별 파이오니아';

  @override
  String get predication_start_month => '시작 월';

  @override
  String get predication_keep_status => '다음 달에도 상태 유지';

  @override
  String get predication_calculate_prorata => '비례하여 계산';

  @override
  String get predication_no_service_scheduled => '현재 예정된 봉사가 없습니다.';

  @override
  String get predication_no_visits_in_progress => '진행 중인 방문 없음';

  @override
  String get predication_service_year => '봉사 연도';

  @override
  String get predication_cancel_service => '이 봉사 취소';

  @override
  String get predication_add_or_edit_territories => '내 구역 추가 또는 수정';

  @override
  String get predication_territories => '구역';

  @override
  String get predication_no_territory_created => '생성된 구역 없음';

  @override
  String get predication_letters_and_qr => '편지 및 QR';

  @override
  String get predication_no_letters_created => '생성된 편지 없음';

  @override
  String get predication_delete_letter_qr_title => '이 편지 또는 QR 코드를 삭제하시겠습니까?';

  @override
  String predication_delete_letter_qr_content(
    Object firstName,
    Object lastName,
  ) {
    return '$firstName $lastName(으)로 된 편지 또는 QR 코드와 모든 세션이 삭제됩니다. 이 작업은 되돌릴 수 없습니다.';
  }

  @override
  String get predication_choose_publication => '출판물 선택';

  @override
  String get predication_document_chapter => '문서 / 장';

  @override
  String get predication_activity_title => '봉사 활동';

  @override
  String get predication_no_activity_today => '오늘 활동 없음';

  @override
  String get predication_no_period_today => '이 날에 기록된 기간 없음';

  @override
  String get predication_select_student_hint => '학생 선택...';

  @override
  String get predication_no_student_selected => '선택된 학생 없음';

  @override
  String get predication_companions_uppercase => '봉사 짝';

  @override
  String get predication_add_companion => '짝 추가...';

  @override
  String get predication_no_companion_selected => '선택된 짝 없음';

  @override
  String get predication_notes_remarks => '메모 / 참고 사항';

  @override
  String get transfer_local_between_devices => '기기 간 로컬 전송';

  @override
  String get playlist_no_downloaded_items => '이 재생 목록에 다운로드된 항목이 없습니다.';

  @override
  String get predication_select_student => '학생 선택';

  @override
  String get predication_no_student_found => '학생을 찾을 수 없음';

  @override
  String get predication_select_people => '사람 선택';

  @override
  String get predication_add_from_contacts => '내 연락처에서 추가';

  @override
  String get predication_no_person_found => '사람을 찾을 수 없음';

  @override
  String predication_bible_study_with(Object name) {
    return '성서 연구 (대상: $name)';
  }

  @override
  String get predication_bible_study_with_prefix => '성서 연구 (대상:';

  @override
  String get predication_preaching_with => '봉사 짝:';

  @override
  String get predication_activity_comments => '의견 또는 봉사 메모';

  @override
  String get predication_edit_activity => '활동 수정';

  @override
  String get predication_new_activity => '새 활동';

  @override
  String get predication_activity_date => '활동 날짜';

  @override
  String get predication_ministry_time => '봉사 시간';

  @override
  String get predication_bible_studies_given => '사회한 성서 연구';

  @override
  String get predication_duration_minutes => '소요 시간 (분)';

  @override
  String get predication_notes_optional => '메모 (선택 사항)';

  @override
  String get predication_visit_notes_hint => '메모 (논의된 주제, 느낌 등)';

  @override
  String get predication_delete_session_title => '이 세션을 삭제하시겠습니까?';

  @override
  String get predication_delete_session_content =>
      '이 작업은 이 학생의 이 세션을 삭제합니다. 이 작업은 되돌릴 수 없습니다.';

  @override
  String get predication_delete_bible_study_title => '이 성서 연구를 삭제하시겠습니까?';

  @override
  String predication_delete_bible_study_with_name_content(Object name) {
    return '$name와의 연구 및 모든 세션이 영구적으로 삭제됩니다.';
  }

  @override
  String predication_delete_bible_study_content(
    Object firstName,
    Object lastName,
  ) {
    return '$firstName $lastName와의 성서 연구 및 모든 세션이 삭제됩니다. 이 작업은 되돌릴 수 없습니다.';
  }

  @override
  String get predication_delete_visit_title => '이 방문을 삭제하시겠습니까?';

  @override
  String get predication_delete_visit_file_title => '이 방문 기록 파일을 삭제하시겠습니까?';

  @override
  String predication_delete_visit_file_with_name_content(Object name) {
    return '$name의 파일 및 모든 기록이 영구적으로 삭제됩니다.';
  }

  @override
  String predication_delete_visit_content(Object firstName, Object lastName) {
    return '$firstName $lastName의 파일 및 모든 기록이 삭제됩니다.';
  }

  @override
  String predication_last_visit(Object count, Object date) {
    return '마지막 방문: $date ($count)';
  }

  @override
  String predication_sessions_total_one(Object duration) {
    return '총계: 1개 세션에서 $duration';
  }

  @override
  String predication_sessions_total_other(Object count, Object duration) {
    return '총계: $count개 세션에서 $duration';
  }

  @override
  String predication_marker_paragraph(Object number) {
    return '단락 $number';
  }

  @override
  String predication_marker_verse(Object number) {
    return '절 $number';
  }

  @override
  String predication_marker_paragraphs_range(Object end, Object start) {
    return '단락 $start ~ $end';
  }

  @override
  String predication_marker_verses_range(Object end, Object start) {
    return '절 $start ~ $end';
  }

  @override
  String predication_marker_todo(Object marker) {
    return '할 일: $marker';
  }

  @override
  String get predication_publication => '출판물';

  @override
  String get predication_publication_not_downloaded =>
      '이 출판물이 다운로드되지 않았거나 문서가 포함되어 있지 않습니다.';

  @override
  String predication_start_date_label(Object date) {
    return '시작: $date';
  }

  @override
  String predication_goal_remaining(Object remaining, Object target) {
    return '목표: $target — 남은 시간/수량: $remaining';
  }

  @override
  String predication_monthly_goal_remaining(Object remaining, Object target) {
    return '이달의 목표: $target — 남은 양: $remaining';
  }

  @override
  String predication_annual_goal_remaining(Object remaining, Object target) {
    return '연간 목표: $target — 남은 양: $remaining';
  }

  @override
  String get predication_people_to_revisit_count_one => '재방문할 사람 1명';

  @override
  String predication_people_to_revisit_count_other(Object count) {
    return '재방문할 사람 $count명';
  }

  @override
  String get predication_active_bible_studies_count_one => '활성 성서 연구 1개';

  @override
  String predication_active_bible_studies_count_other(Object count) {
    return '활성 성서 연구 $count개';
  }

  @override
  String get predication_status => '상태';

  @override
  String get predication_this_month => '이번 달';

  @override
  String get predication_no_hours_goal => '이 상태에 대한 시간 목표가 없습니다.';

  @override
  String get predication_goal => '목표';

  @override
  String get predication_achieved => '달성';

  @override
  String get predication_exceeded => '초과';

  @override
  String get predication_remaining_for_me => '남은 시간';

  @override
  String get predication_days_left => '남은 일수';

  @override
  String get predication_per_day => '하루 할 양';

  @override
  String get predication_per_month => '한 달 할 양';

  @override
  String get predication_no_name => '이름 없음';

  @override
  String get predication_outing_count_one => '외출 1회';

  @override
  String predication_outing_count_other(Object count) {
    return '외출 $count회';
  }

  @override
  String predication_last_outing_suffix(Object date) {
    return ' · 마지막: $date';
  }

  @override
  String get predication_delete_activity_title => '이 활동을 삭제하시겠습니까?';

  @override
  String get predication_delete_activity_content =>
      '이 작업은 이 활동을 삭제합니다. 이 작업은 되돌릴 수 없습니다.';

  @override
  String predication_month_total(Object month, Object total) {
    return '$month - 총계: $total';
  }

  @override
  String get predication_week_short => '주';

  @override
  String predication_total_value(Object value) {
    return '총계: $value';
  }

  @override
  String predication_entry_summary(Object credit, Object preaching) {
    return '봉사: $preaching | 크레딧: $credit';
  }

  @override
  String predication_period_title(Object hours, Object number) {
    return '기간 $number: $hours';
  }

  @override
  String predication_credit_line(Object credit) {
    return '크레딧: $credit';
  }

  @override
  String predication_credit_line_with_notes(Object credit, Object notes) {
    return '크레딧: $credit | 메모: $notes';
  }

  @override
  String get predication_start_time => '시작 시간';

  @override
  String get predication_start_time_optional_uppercase => '시작 시간 (선택 사항)';

  @override
  String get predication_all_day => '하루 종일';

  @override
  String get predication_remove_time => '시간 제거';

  @override
  String get predication_preaching_time_uppercase => '봉사 시간';

  @override
  String get predication_hours => '시간';

  @override
  String get predication_minutes_short => '분';

  @override
  String get predication_credit_uppercase => '시간 크레딧';

  @override
  String get predication_credit_hours => '크레딧 (시간)';

  @override
  String get predication_credit_minutes => '크레딧 (분)';

  @override
  String get predication_unknown => '알 수 없음';

  @override
  String predication_create_named(Object name) {
    return '「$name」 만들기';
  }

  @override
  String get people_search_contact => '연락처 검색';

  @override
  String get people_import_contacts => '연락처 가져오기';

  @override
  String get people_import_from_contacts => '내 연락처에서 가져오기';

  @override
  String get people_edit_contact => '연락처 수정';

  @override
  String get people_no_contact_matches => '이 검색과 일치하는 연락처가 없습니다.';

  @override
  String get people_new_manual_contact => '새 수동 연락처';

  @override
  String get people_search_name_hint => '이름 검색...';

  @override
  String get people_last_name => '성';

  @override
  String get people_phone => '전화번호';

  @override
  String get people_email_optional => '이메일 (선택 사항)';

  @override
  String get people_address_optional => '주소 (선택 사항)';

  @override
  String get people_linked_contact => '연결된 연락처 ✓';

  @override
  String get debug_page_title => '디버그 페이지';

  @override
  String get debug_databases => '데이터베이스';

  @override
  String get debug_detach_databases => '모든 데이터베이스 분리';

  @override
  String get debug_delete_catalog_mediator => '카탈로그 및 중재자 삭제';

  @override
  String get debug_logs_diagnostics => '로그 및 진단';

  @override
  String get debug_send_log_file => '로그 파일 전송';

  @override
  String get debug_share_log_description => '앱 로그 공유 또는 전송';

  @override
  String get debug_copy_logs => '로그 복사';

  @override
  String get debug_copy_log_description => '로그 텍스트를 클립보드에 복사';

  @override
  String get debug_backup_drive => '백업 및 드라이브';

  @override
  String get debug_export_backup_description => '사용자 백업 파일 생성 및 내보내기';

  @override
  String get debug_sync_drive => '동기화 / 드라이브에 업로드';

  @override
  String get debug_send_backup_cloud => '클라우드로 백업 직접 전송';

  @override
  String get debug_databases_detached => '모든 데이터베이스가 분리되고 닫혔습니다.';

  @override
  String get debug_databases_deleted => '카탈로그 및 중재자 데이터베이스가 성공적으로 삭제되었습니다!';

  @override
  String get debug_logs_copied => '로그가 클립보드에 복사되었습니다.';

  @override
  String get person_status_bible_student => '성서 연구생';

  @override
  String get person_status_unbaptized_publisher => '침례받지 않은 전도인';

  @override
  String get person_status_baptized_publisher => '침례받은 전도인';

  @override
  String person_status_other(Object statusType) {
    return '상태 #$statusType';
  }

  @override
  String get person_role_ministerial_servant => '봉사의 종';

  @override
  String get person_role_elder => '장로';

  @override
  String person_role_other(Object roleType) {
    return '역할 #$roleType';
  }

  @override
  String person_period_from_to(Object end, Object start) {
    return '$start ~ $end';
  }

  @override
  String person_period_since(Object date) {
    return '$date부터';
  }

  @override
  String person_period_until(Object date) {
    return '$date까지';
  }

  @override
  String get person_dates_not_provided => '날짜가 제공되지 않음';

  @override
  String get person_edit_role => '역할 수정';

  @override
  String get person_edit_status => '상태 수정';

  @override
  String get person_add_role => '역할 추가';

  @override
  String get person_add_status => '상태 추가';

  @override
  String get person_start_date => '시작일';

  @override
  String get person_end_date => '종료일';

  @override
  String get person_leave_empty_hint => '날짜를 모르는 경우 비워 두세요.';

  @override
  String get person_delete_role_title => '이 역할을 삭제하시겠습니까?';

  @override
  String get person_delete_status_title => '이 상태를 삭제하시겠습니까?';

  @override
  String get person_delete_contact_title => '이 연락처를 삭제하시겠습니까?';

  @override
  String get person_delete_contact_content =>
      '이 작업은 되돌릴 수 없습니다 (관련된 성서 연구와 방문은 유지되지만 더 이상 누구에게도 연결되지 않습니다).';

  @override
  String get person_call => '전화 걸기';

  @override
  String get person_message => '메시지';

  @override
  String get person_contact_details => '연락처 세부 정보';

  @override
  String get person_congregation => '회중';

  @override
  String get congregations_none => '지역 회중 없음';

  @override
  String get person_no_congregation => '회중 없음';

  @override
  String get person_preaching_together => '함께 봉사';

  @override
  String get person_no_outings_together => '함께 외출함 없음';

  @override
  String get person_add_as_companion_hint => '보고서에 이 사람을 동반자로 추가하세요';

  @override
  String get person_hours_together_outings_one => '함께 봉사 • 외출 1회';

  @override
  String person_hours_together_outings_other(Object count) {
    return '함께 봉사 • 외출 $count회';
  }

  @override
  String get person_statuses => '상태';

  @override
  String get person_no_status => '상태 없음';

  @override
  String get person_roles => '역할';

  @override
  String get person_no_role => '역할 없음';

  @override
  String get person_end_today => '오늘 종료';

  @override
  String get profile_title => '내 프로필';

  @override
  String get profile_myself => '나';

  @override
  String get profile_prompt => '정보를 입력하려면 아래를 클릭하세요';

  @override
  String get profile_birth_date => '생년월일';

  @override
  String get profile_baptism_date => '침례일';

  @override
  String get profile_not_provided => '제공되지 않음';

  @override
  String get profile_notes => '참고 사항 / 메모';

  @override
  String get profile_email => '이메일';

  @override
  String get profile_address => '주소';

  @override
  String profile_baptism_info(Object date) {
    return '침례: $date';
  }

  @override
  String get action_default_uppercase => '기본값';

  @override
  String get settings_choose_display => '디스플레이 화면 선택';

  @override
  String get settings_open_source_licenses_description =>
      '앱 플러그인의 오픈소스 라이선스 표시';

  @override
  String get settings_log_file => '로그 파일';

  @override
  String get settings_log_file_subtitle => '로그 파일 전송';

  @override
  String get settings_webview_fast_subtitle =>
      'WebView Fast를 사용하여 웹뷰 성능을 향상시키지만 앱 속도 저하를 유발할 수 있습니다.';

  @override
  String get settings_display_default_name => '화면';

  @override
  String get settings_display_selected => '선택됨';

  @override
  String get settings_cloud_send_delta => '델타 전송 (Drive)';

  @override
  String get settings_cloud_receive_deltas => '델타 가져오기 (Drive)';

  @override
  String get settings_import_delta_file => '델타 가져오기 (파일)';

  @override
  String get settings_export_delta_file => '델타 내보내기 (파일)';

  @override
  String get settings_userdata_export_to_jw_library => 'JW Library로 내보내기';

  @override
  String get settings_notifications_preaching_report => '봉사 보고서';

  @override
  String settings_notifications_preaching_report_subtitle(Object hour) {
    return '매월 1일, $hour';
  }

  @override
  String get notification_daily_text_title => '오늘의 텍스트';

  @override
  String get notification_read_text => '텍스트 읽기';

  @override
  String get notification_read_bible => '성경 읽기';

  @override
  String get notification_daily_text_body => '오늘의 텍스트를 읽으려면 여기를 클릭하세요';

  @override
  String get notification_bible_reading_title => '성경 읽기';

  @override
  String get notification_bible_reading_body => '성경을 열려면 여기를 클릭하세요';

  @override
  String get notification_downloads_channel => '다운로드';

  @override
  String get notification_download_progress_description => '진행률이 표시되는 다운로드 알림';

  @override
  String get notification_downloads_complete_channel => '다운로드 완료';

  @override
  String get notification_download_complete_description => '다운로드 완료 알림';

  @override
  String get cloud_update_from_cloud => '클라우드에서 업데이트';

  @override
  String get cloud_less_recent_warning => '클라우드가 기기보다 최신이 아닙니다.';

  @override
  String get cloud_this_device => '이 기기';

  @override
  String get cloud_importing_backup => 'Google Drive에서 백업 가져오는 중';

  @override
  String get cloud_sync_success => '동기화 성공!';

  @override
  String get action_save_backup => '백업 저장';

  @override
  String get releases_all_versions => '모든 버전';

  @override
  String get releases_title => '앱 업데이트';

  @override
  String get releases_filter_version => '버전별 필터링:';

  @override
  String get label_commentary => '주석';

  @override
  String get label_medias => '미디어';

  @override
  String get label_guide => '연구 가이드';

  @override
  String get label_footnotes => '각주';

  @override
  String get label_versions => '성경 번역본';

  @override
  String get predication_stats_title => '통계';

  @override
  String get predication_program_tab => '프로그램';

  @override
  String get predication_status_stop_service => '전파자 (봉사 중단)';

  @override
  String get predication_hours_goal => '시간 목표';

  @override
  String get predication_goal_15h => '15시간';

  @override
  String get predication_goal_30h => '30시간';

  @override
  String get predication_until_further_notice => '추후 통지 시까지';

  @override
  String get predication_proportional_adjustment => '현재 연도 시간 조정';

  @override
  String get predication_full_year_600h => '전체 연도 (600시간)';

  @override
  String get predication_goal_monthly => '월간 목표';

  @override
  String get predication_goal_annual => '연간 목표';

  @override
  String get predication_goal_reached => '목표 달성, 잘 하셨습니다!';

  @override
  String get predication_goal_annual_reached => '연간 목표 달성, 잘 하셨습니다!';

  @override
  String predication_service_year_title(Object end, Object start) {
    return '봉사 연도 $start-$end';
  }

  @override
  String get predication_total_preaching_credit => '합계 (봉사 + 크레딧)';

  @override
  String get predication_monthly_average => '월 평균';

  @override
  String get predication_outing_average => '출동당 평균';

  @override
  String get predication_outings_count => '출동 횟수';

  @override
  String get predication_preaching_days_count => '봉사 일수';

  @override
  String get predication_annual_projection => '연간 예상치';

  @override
  String get predication_required_monthly_average => '필요한 월 평균';

  @override
  String get predication_monthly_hours_title => '월별 시간';

  @override
  String get predication_companions_tab_year => '연도';

  @override
  String get predication_companions_tab_total => '합계';

  @override
  String get predication_no_companions_recorded => '동반자와 함께한 봉사 기록이 없습니다.';

  @override
  String get predication_companions_title => '함께 봉사한 동반자';

  @override
  String get predication_bible_studies_and_visits_title => '성서 연구 및 재방문';

  @override
  String get predication_active_bible_studies => '활동적인 성서 연구';

  @override
  String get predication_people_to_revisit => '재방문할 사람들';

  @override
  String get predication_study_hours_annual => '연구생과 함께한 시간 (연간)';

  @override
  String get predication_stats_menu_title => '통계';

  @override
  String get predication_stats_menu_subtitle => '시간, 평균, 봉사 동반자';

  @override
  String get predication_territories_menu_title => '구역';

  @override
  String get predication_letters_menu_title => '편지 & QR';

  @override
  String get predication_letters_menu_subtitle => '편지 봉사 및 JW.ORG 링크';

  @override
  String get predication_forebears_menu_title => 'Forebears';

  @override
  String chronometer_lap(Object number) {
    return '랩 $number';
  }

  @override
  String get chronometer_lap_button => '랩';

  @override
  String get chronometer_start => '시작';

  @override
  String get attendants_title => '집회 참석자 수';

  @override
  String get attendants_count_label => '참석자 수';

  @override
  String get action_attendants => '안내인';

  @override
  String get workship_no_program_convention => '지역 대회 프로그램이 없습니다';

  @override
  String get workship_no_program_circuit_br => '지부 대표자가 참석하는 순회 대회 프로그램이 없습니다';

  @override
  String get workship_no_program_circuit_co => '순회 감독자가 참석하는 순회 대회 프로그램이 없습니다';

  @override
  String get people_sort_and_filter => '정렬 및 필터';

  @override
  String get people_sort_name => '이름';

  @override
  String get people_congregation => '회중';

  @override
  String get people_status => '상태';

  @override
  String get people_role => '역할';

  @override
  String get people_sort_status_pioneers_first => '상태 (파이오니아 우선)';

  @override
  String get people_sort_role_elders_first => '역할 (장로, 봉사의 종…)';

  @override
  String get people_all_congregations => '모든 회중';

  @override
  String get people_all_statuses => '모든 상태';

  @override
  String get people_all_pioneers => '모든 파이오니아';

  @override
  String get people_all_roles => '모든 역할';

  @override
  String get people_pioneers => '파이오니아';

  @override
  String get people_no_congregation => '회중 없음';

  @override
  String get people_no_status => '상태 없음';

  @override
  String get people_no_role => '역할 없음';

  @override
  String get people_with_role => '역할 있음';

  @override
  String get people_delete_contact => '연락처 삭제';

  @override
  String people_delete_contact_confirm(Object name) {
    return '$name 님을 삭제하시겠습니까?';
  }

  @override
  String get people_contact_deleted => '연락처가 삭제되었습니다.';

  @override
  String get people_delete_multiple => '다중 삭제';

  @override
  String people_delete_multiple_confirm(Object count) {
    return '선택한 $count개의 연락처를 삭제하시겠습니까?';
  }

  @override
  String people_contacts_deleted(Object count) {
    return '$count개의 연락처가 삭제되었습니다.';
  }

  @override
  String people_congregation_of_contacts(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 연락처의 회중',
      one: '연락처의 회중',
    );
    return '$_temp0';
  }

  @override
  String people_contacts_imported(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '연락처 $count개를 가져왔습니다.',
      one: '연락처 1개를 가져왔습니다.',
    );
    return '$_temp0';
  }

  @override
  String people_selected_count(Object count) {
    return '$count개 선택됨';
  }

  @override
  String get people_no_contact_matches_filters => '이 필터와 일치하는 연락처가 없습니다.';

  @override
  String get people_empty_list =>
      '연락처가 없습니다. 형제나 자매를 수동으로 추가하거나,\n휴대폰 연락처에서 가져오세요.';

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
  String get note_editor_bold => '굵게';

  @override
  String get note_editor_italic => '기울임꼴';

  @override
  String get note_editor_underline => '밑줄';

  @override
  String get note_editor_spell => '맞춤법 검사';

  @override
  String get note_editor_color => '텍스트 색상';

  @override
  String get note_editor_default_color => '기본 색상';

  @override
  String get note_editor_left => '왼쪽 정렬';

  @override
  String get note_editor_center => '가운데 정렬';

  @override
  String get note_editor_right => '오른쪽 정렬';

  @override
  String get note_editor_ul => '글머리 기호 목록';

  @override
  String get note_editor_ol => '번호 매기기 목록';

  @override
  String get note_editor_checklist => '체크리스트';

  @override
  String get note_editor_quote => '인용';

  @override
  String get note_editor_undo => '실행 취소';

  @override
  String get note_editor_redo => '다시 실행';

  @override
  String get note_editor_caps => '대소문자 변환 (Aa → AA → aa)';

  @override
  String get note_editor_clear => '서식 지우기';

  @override
  String get note_editor_outdent => '내어쓰기';

  @override
  String get note_editor_indent => '들여쓰기';

  @override
  String get note_editor_link => '링크';

  @override
  String get note_editor_link_url => '링크 주소 (https://…)';

  @override
  String get note_editor_remove_link => '링크 제거';

  @override
  String get note_editor_unlink => '링크 해제';

  @override
  String get note_editor_article => '문서 삽입';

  @override
  String get note_editor_publication => '게시물 삽입';

  @override
  String get note_editor_media => '동영상 또는 오디오 삽입';

  @override
  String get note_editor_image => '이미지';

  @override
  String get note_editor_grid => '표';

  @override
  String get note_editor_columns => '열';

  @override
  String get note_editor_rows => '행';

  @override
  String get note_editor_insert => '삽입';

  @override
  String get note_editor_date => '날짜';

  @override
  String get note_editor_today => '오늘';

  @override
  String get note_editor_icon => '아이콘 삽입';

  @override
  String get note_editor_icon_name => '아이콘 이름 (예: puzzle-pieces)';

  @override
  String get note_editor_icon_none => '아이콘 없음';

  @override
  String get dialog_identification_title => '식별';

  @override
  String get dialog_identification_desc =>
      '이 식별 정보를 통해 다른 기기에서도 피드백을 찾을 수 있습니다.';

  @override
  String get dialog_identification_error_fields => '이름, 성 및 생년월일을 입력해 주세요.';

  @override
  String get dialog_identification_error_save =>
      '프로필을 저장할 수 없습니다. 연결 상태를 확인하고 다시 시도해 주세요.';

  @override
  String get delta_apply_title_one => '델타 적용';

  @override
  String delta_apply_title_many(Object count) {
    return '$count개의 델타 적용';
  }

  @override
  String get delta_device_default => '기기';

  @override
  String get delta_full_label => '(전체)';

  @override
  String get delta_conflict_title => '충돌 시:';

  @override
  String get delta_conflict_newest => '최신 버전 유지';

  @override
  String get delta_conflict_mine => '내 버전 유지';

  @override
  String get delta_conflict_theirs => '수신된 버전 사용';

  @override
  String get delta_apply_button => '적용';

  @override
  String get delta_applying => '변경 사항 적용 중…';

  @override
  String get delta_applied_title => '델타 적용됨';

  @override
  String get delta_error_apply => '델타를 적용할 수 없습니다';

  @override
  String get pitch_plus_2 => '+2 반음 위';

  @override
  String get pitch_plus_1 => '+1 반음 위';

  @override
  String get pitch_normal => '기본 피치';

  @override
  String get pitch_minus_1 => '-1 반음 아래';

  @override
  String get pitch_minus_2 => '-2 반음 아래';

  @override
  String get territory_delete_confirm_title => '이 구역을 삭제하시겠습니까?';

  @override
  String get territory_delete_confirm_message =>
      '이 구역이 삭제됩니다. 이 작업은 되돌릴 수 없습니다.';

  @override
  String get html_editor_title => 'HTML 편집기';

  @override
  String get html_editor_placeholder => '여기에서 HTML 편집';

  @override
  String get rear_display_tooltip => '후면 화면에 표시';

  @override
  String get rear_display_sent => '후면 화면으로 전송됨';

  @override
  String get rear_display_test_title => '후면 화면 테스트';

  @override
  String get rear_display_test_subtitle => '후면 화면에 시계 표시';

  @override
  String get rear_display_clock_shown => '후면 화면에 시계가 표시됨';

  @override
  String get congregation_optional => '회중(선택 사항)';

  @override
  String get congregation_none => '없음';

  @override
  String get attribution_no_studies => '현재 진행 중인 연구/방문이 없습니다.';

  @override
  String get congregation_not_found => '회중을 찾을 수 없습니다';

  @override
  String get bible_chapters_unavailable => '장을 사용할 수 없습니다.';

  @override
  String get feedback_priority_label => '우선순위';

  @override
  String get error_generic => '오류';

  @override
  String get error_loading => '로딩 오류';

  @override
  String get no_results => '결과 없음';

  @override
  String no_definition_found(Object query) {
    return '\'$query\'에 대한 정의를 찾을 수 없습니다.';
  }

  @override
  String no_wikipedia_found(Object query) {
    return '\'$query\'에 대한 위키백과 문서를 찾을 수 없습니다.';
  }

  @override
  String publication_filename(Object name) {
    return '파일 이름: $name';
  }

  @override
  String publication_filesize(Object size) {
    return '크기: $size';
  }

  @override
  String publication_fileformat(Object format) {
    return '형식: $format';
  }

  @override
  String get widget_publication => '출판물';

  @override
  String get widget_publication_desc => '홈 화면에 출판물을 표시합니다';

  @override
  String get widget_daily_text => '오늘의 성구';

  @override
  String get widget_daily_text_desc => '성구가 포함된 오늘의 텍스트';

  @override
  String get widget_meeting => '집회';

  @override
  String get widget_meeting_desc => '다음 집회 및 카운트다운';

  @override
  String get widget_meeting_next => '다음 집회';

  @override
  String get widget_meeting_midweek => '주중 집회';

  @override
  String get widget_meeting_weekend => '주말 집회';

  @override
  String widget_meeting_countdown(Object days) {
    return '$days일 후';
  }

  @override
  String get widget_meeting_today => '오늘';

  @override
  String get widget_visits_desc =>
      'Les personnes à revoir et leur dernière visite';

  @override
  String get widget_studies_desc => 'Vos cours bibliques en cours';

  @override
  String get widget_reading_desc => '성경 읽기 진행 상황';

  @override
  String get widget_ministry => '봉사';

  @override
  String get widget_ministry_desc => '봉사 통계';

  @override
  String get widget_ministry_hours => '시간';

  @override
  String get widget_ministry_studies => '연구';

  @override
  String get widget_ministry_add_time => '+ 시간 추가';

  @override
  String get widget_memorial => '기념식';

  @override
  String get widget_memorial_desc => '기념식까지 카운트다운';

  @override
  String widget_memorial_countdown(Object days) {
    return '$days일 후';
  }

  @override
  String get widget_memorial_today => '오늘입니다!';

  @override
  String get widget_yeartext => '연간 성구';

  @override
  String get widget_yeartext_desc => '올해의 연간 성구';

  @override
  String get widget_quick_open => '빠른 실행';

  @override
  String get widget_quick_open_desc => '주요 기능에 빠르게 접근';

  @override
  String get widget_quick_bible => '성경';

  @override
  String get widget_quick_meetings => '집회';

  @override
  String get widget_quick_media => '미디어';

  @override
  String get widget_quick_search => '검색';

  @override
  String get widget_add_to_home => '홈 화면에 추가';

  @override
  String get widget_loading => '불러오는 중...';

  @override
  String get widget_page_title => '위젯';

  @override
  String get widget_settings_subtitle => '오늘의 텍스트, 집회, 성구, 기념식…';

  @override
  String get widget_help_manual => '홈 화면을 길게 누른 다음 \"위젯\"을 탭할 수도 있습니다.';

  @override
  String get widget_unsupported => '위젯은 모바일에서만 사용할 수 있습니다.';

  @override
  String get widget_pin_failed => '위젯을 추가할 수 없습니다.';

  @override
  String get widget_memorial_unknown => '아직 날짜가 발표되지 않았습니다';

  @override
  String get widget_meeting_none => '예정된 집회가 없습니다';

  @override
  String get widget_meeting_none_hint => '집회 탭에서 회중을 추가하세요';

  @override
  String get widget_reading_none => '집회 워크북을 다운로드하세요';

  @override
  String get widget_yeartext_none => '연간 성구를 사용할 수 없습니다';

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
  String get study_empty => '아직 개인 연구가 없습니다.';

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
