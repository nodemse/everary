import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/theme_extensions.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/features/home/tabs/home_items_page.dart';
import 'package:everary/features/library/widgets/rectangle_media_item_item.dart';
import 'package:everary/features/library/widgets/rectangle_publication_item.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';

/// Toutes les publications de la panoplie d'enseignement (pas seulement
/// celles sélectionnées pour la Home).
class TeachingToolboxPage extends StatefulWidget {
  const TeachingToolboxPage({super.key});

  @override
  State<TeachingToolboxPage> createState() => _TeachingToolboxPageState();
}

class _TeachingToolboxPageState extends State<TeachingToolboxPage> {
  late List<Publication> _pubs = _homePublications();
  int _token = 0;

  List<Publication> _homePublications() {
    final data = AppDataService();
    return [
      ...data.teachingToolboxPublications.value.whereType<Publication>(),
      ...data.teachingToolboxTractsPublications.value.whereType<Publication>(),
    ];
  }

  @override
  void initState() {
    super.initState();
    // La Home republie ces listes après un changement de langue → on recharge.
    AppDataService().teachingToolboxPublications.addListener(_reload);
    _reload();
  }

  @override
  void dispose() {
    AppDataService().teachingToolboxPublications.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    final int token = ++_token;
    final language = EverarySettings().teachingToolboxLanguage.value;
    final all = await AppDataService().loadAllToolboxPublications(language);
    if (!mounted || token != _token) return;

    setState(() => _pubs = all.isNotEmpty ? all : _homePublications());
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<Media>>(
      valueListenable: AppDataService().teachingToolboxMedias,
      builder: (context, medias, _) {
        final items = <Object>[..._pubs, ...medias];

        return HomeItemsPage(
          title: i18n().navigation_ministry,
          subTitleWidget: ValueListenableBuilder(
            valueListenable: EverarySettings().teachingToolboxLanguage,
            builder: (context, mepsLanguage, _) => Text(
              mepsLanguage.vernacularName ?? mepsLanguage.englishName ?? '',
              style: context.appStyles.appBarSubTitle,
            ),
          ),
          isRtl: EverarySettings().teachingToolboxLanguage.value.isRtl,
          items: items,
          emptyMessage: i18n().message_no_ministry_publications,
          onLanguagePressed: (context) {
            final current = EverarySettings().teachingToolboxLanguage.value;
            showLanguageDialog(context, firstSelectedLanguage: current.symbol).then((language) async {
              if (language != null && language['Symbol'] != current.symbol) {
                await AppSharedPreferences().setTeachingToolboxLanguage(language);
                AppDataService().changeTeachingToolboxLanguageAndRefresh();
              }
            });
          },
          itemBuilder: (context, item) {
            if (item is Publication) {
              return RectanglePublicationItem(
                key: ValueKey('p|${item.keySymbol}|${item.issueTagNumber}|${item.mepsLanguage.languageId}'),
                publication: item,
              );
            }
            if (item is Media) return RectangleMediaItemItem(media: item);
            return const SizedBox.shrink();
          },
        );
      },
    );
  }
}
