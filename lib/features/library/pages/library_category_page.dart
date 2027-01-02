import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/theme_extensions.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/models/media/media_category.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/features/library/pages/audios/audios_categories_widget.dart';
import 'package:everary/features/library/pages/publications/publications_categories_widget.dart';
import 'package:everary/features/library/pages/videos/videos_categories_widget.dart';
import 'package:everary/features/settings/pages/settings_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';
import 'package:everary/shared/widgets/everary_ui.dart';
import 'package:everary/shared/widgets/state_widgets.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';

/// Une des trois vignettes « Parcourir par type » de la bibliothèque : Publications,
/// Vidéos ou Enregistrements audio, dans leur propre page (même barre que l'ancienne
/// bibliothèque à onglets : recherche, langue, historique).
class LibraryCategoryPage extends StatelessWidget {
  final String title;
  final Widget body;

  const LibraryCategoryPage({super.key, required this.title, required this.body});

  static LibraryCategoryPage publications() => LibraryCategoryPage(
        title: i18n().navigation_publications,
        body: const PublicationsCategoriesWidget(),
      );

  static LibraryCategoryPage videos() => LibraryCategoryPage(
        title: i18n().pub_type_videos,
        body: _MediaCategoryTab(
          notifier: AppDataService().videoCategories,
          builder: (category) => VideosCategoriesWidget(categories: category),
        ),
      );

  static LibraryCategoryPage audios() => LibraryCategoryPage(
        title: i18n().pub_type_audio_programs,
        body: _MediaCategoryTab(
          notifier: AppDataService().audioCategories,
          builder: (category) => AudiosCategoriesWidget(categories: category),
        ),
      );

  void _onLanguagePressed(BuildContext context) async {
    final language = await showLanguageDialog(context);
    if (language != null) {
      await AppSharedPreferences().setLibraryLanguage(language);
      AppDataService().changeLibraryLanguageAndRefresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      appBar: MainAppBar(
        title: title,
        subTitleWidget: ValueListenableBuilder(
          valueListenable: EverarySettings().libraryLanguage,
          builder: (context, value, child) => Text(
            value.vernacularName ?? value.englishName ?? '',
            style: context.appStyles.appBarSubTitle,
          ),
        ),
        actions: [
          IconTextButton(alsoInMenu: true, icon: const Icon(JwIcons.language), text: i18n().action_languages, onPressed: _onLanguagePressed),
          if (IconTextButton.canOpenWindow) IconTextButton.newWindow(),
          IconTextButton(inMenu: true, dividerBefore: true, icon: const Icon(JwIcons.arrow_circular_left_clock), text: 'Consultés récemment', onPressed: HistoryDatabase().showHistoryDialog),
          IconTextButton(inMenu: true, icon: const Icon(JwIcons.gear), text: i18n().action_settings, onPressed: (_) => showPage(const SettingsPage())),
        ],
      ),
      body: CenteredMaxWidth(child: body),
    );
  }
}

/// Contenu d'une page vidéo / audio : getLoadingWidget() tant que la catégorie
/// n'est pas chargée, puis la vraie liste dès qu'elle arrive.
///
/// C'est ici qu'on déclenche le chargement (ensureMediaCategoriesLoaded) : avec l'ancien
/// design c'était fait par le initState de l'onglet Bibliothèque, qui n'existe plus.
/// Sans cet appel, videoCategories/audioCategories restent à null pour toujours.
class _MediaCategoryTab extends StatefulWidget {
  final ValueListenable<MediaCategory?> notifier;
  final Widget Function(MediaCategory category) builder;

  const _MediaCategoryTab({required this.notifier, required this.builder});

  @override
  State<_MediaCategoryTab> createState() => _MediaCategoryTabState();
}

class _MediaCategoryTabState extends State<_MediaCategoryTab> {
  @override
  void initState() {
    super.initState();
    AppDataService().ensureMediaCategoriesLoaded();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<MediaCategory?>(
      valueListenable: widget.notifier,
      builder: (context, category, _) {
        if (category == null) return getLoadingWidget(Theme.of(context).primaryColor);
        return KeyedSubtree(key: ObjectKey(category), child: widget.builder(category));
      },
    );
  }
}
