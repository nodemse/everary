import 'package:everary/core/ui/everary_theme.dart';
import 'package:everary/features/study/read_aloud.dart';
import 'package:everary/features/widgets/services/home_widget_service.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/core/utils/string_utils.dart';
import 'package:everary/features/settings/pages/settings_page.dart';
import 'package:everary/features/settings/personalization_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/everary_ui.dart';
import 'package:everary/shared/widgets/settings_widget.dart';

/// Recherche d'un réglage par son nom, dans toutes les rubriques.
class SettingsSearchPage extends StatelessWidget {
  const SettingsSearchPage({super.key});

  /// Titre affiché, rubrique, et vrai s'il se trouve dans la page Personnalisation.
  List<(String, SettingsCategory, bool)> _entries() {
    final t = i18n();
    List<(String, SettingsCategory, bool)> of(SettingsCategory category, List<String> titles, {bool perso = false}) =>
        [for (final title in titles) (title, category, perso)];

    return [
      ...of(SettingsCategory.appearance, [
        t.theme_label, t.settings_appearance, t.settings_main_books_color, t.perso_title,
        // Imposée par certains thèmes
        if (!EveraryThemes.current.newDesign && EveraryThemes.current.light.accent == null) t.settings_main_color,
        t.settings_page_transition,
      ]),
      ...of(SettingsCategory.appearance, perso: true, [
        t.set_accent, t.perso_text_size, t.perso_reduce_motion, t.perso_thumbnail_size,
        t.perso_file_size, t.perso_year_symbol, t.set_greeting, t.perso_tile_title_lines, t.perso_resume_count,
        t.perso_notes_count, t.perso_tags_count, t.perso_reset,
        if (EverarySettings().isNewDesign) ...[t.perso_tile_size, t.perso_home_dividers],
      ]),
      ...of(SettingsCategory.navigation, [
        t.perso_start_tab, t.perso_nav_labels, t.settings_show_preaching_tab, t.settings_show_search_tab,
        t.set_keep_screen_on,
        if (isMobile()) ...[t.set_orientation, t.set_confirm_quit],
      ]),
      ...of(SettingsCategory.reading, [
        t.set_meeting_times, 
        t.set_hide_par_numbers, t.set_hide_images, t.set_dim_images,
        t.set_text_size, t.action_reading_mode, t.action_hide_highlights,
        if (isMobile()) ...[t.action_full_screen, t.action_keep_system_bars, t.action_blocking_horizontally_mode],
        t.settings_show_publication_description, t.settings_show_document_description,
        t.settings_menu_auto_open_single_document,
        if (ReadAloud.supported) t.tts_voice,
      ]),
      ...of(SettingsCategory.media, [
        t.set_video_speed, t.set_audio_speed, t.set_seek_back, t.set_seek_forward, t.set_sleep_timer, t.set_subtitles,
        t.set_video_loop, t.set_audio_loop, t.set_video_volume, t.set_audio_volume,
        t.settings_start_action, t.settings_default_end_action,
      ]),
      ...of(SettingsCategory.languages, [t.settings_language_app, t.settings_language_library]),
      ...of(SettingsCategory.notifications, [
        t.settings_notifications_daily_text, t.settings_notifications_bible_reading,
        t.settings_notifications_preaching_report, t.prep_reminder_title, t.settings_notifications_download_file,
      ]),
      ...of(SettingsCategory.network,
          [t.settings_stream_over_cellular, t.settings_download_over_cellular, t.settings_offline_mode]),
      ...of(SettingsCategory.data, [
        t.settings_cloud_userdata_import, t.settings_cloud_userdata_export, t.settings_userdata_import,
        t.settings_userdata_export, t.settings_userdata_export_to_jw_library, t.settings_userdata_reset, t.bk_title,
      ]),
      ...of(SettingsCategory.tools, [t.lock_title, if (HomeWidgetService().isSupported) t.widget_add_to_home]),
      ...of(SettingsCategory.storage, [t.action_clear_cache, t.settings_log_file]),
      ...of(SettingsCategory.about, [
        t.settings_application_version, t.settings_catalog_date, t.settings_library_date, t.terms_title,
        t.settings_open_source_licenses,
      ]),
    ];
  }

  @override
  Widget build(BuildContext context) => SearchablePage(
        title: i18n().set_search,
        body: (context, query) {
          final results = [
            for (final entry in _entries())
              if (query.isEmpty || normalize('${entry.$1} ${entry.$2.title}').contains(query)) entry,
          ];
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: results.length,
            itemBuilder: (context, index) {
              final (title, category, perso) = results[index];
              return SettingsTile(
                title: title,
                subtitle: perso ? '${category.title} › ${i18n().perso_title}' : category.title,
                onTap: () => showPage(perso ? PersonalizationPage(highlight: title) : SettingsPage(category: category, highlight: title)),
              );
            },
          );
        },
      );
}
