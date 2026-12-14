import 'package:material_ui/material_ui.dart';

import 'package:everary/features/home/widgets/home_section_title.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/ui/theme_extensions.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/data/services/whats_new_service.dart';
import 'package:everary/features/home/tabs/whats_new_page.dart';
import 'package:everary/features/home/widgets/whats_new_item_widget.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/shared/widgets/skeleton_widgets.dart';

/// Nombre d'éléments affichés sur la Home (la page « Nouveautés » les contient tous).
const int kHomeWhatsNewCount = 10;

DateTime _mediaDate(Media media) =>
    media.firstPublished ??
    DateTime.tryParse(media.lastModified ?? '') ??
    DateTime.fromMillisecondsSinceEpoch(0);

/// Mélange les nouveautés jw.org ([WhatsNewItem]) et les dernières vidéos ([Media]) du plus récent
/// au plus ancien. À date égale, l'ordre d'arrivée est conservé (articles d'abord).
List<Object> buildWhatsNewFeed(
  List<WhatsNewItem> items,
  List<Media> medias, {
  int? limit,
}) {
  final entries = <MapEntry<DateTime, Object>>[
    for (final item in items)
      MapEntry(item.date ?? DateTime.fromMillisecondsSinceEpoch(0), item),
    for (final media in medias) MapEntry(_mediaDate(media), media),
  ];

  // Tri stable (List.sort ne l'est pas) : on départage par la position d'origine.
  final indexed = entries.asMap().entries.toList()
    ..sort((a, b) {
      final int byDate = b.value.key.compareTo(a.value.key);
      return byDate != 0 ? byDate : a.key.compareTo(b.key);
    });

  final feed = indexed.map((e) => e.value.value).toList();
  return limit == null || feed.length <= limit ? feed : feed.sublist(0, limit);
}

/// Largeur maximale de la liste sur la page « Nouveautés » (comme la page des articles, centrée).
const double kWhatsNewMaxWidth = 760;

/// Largeur maximale des lignes sur la Home : elles occupent toute la largeur disponible jusqu'à cette
/// limite (alignées à gauche avec le titre de la section).
const double kWhatsNewHomeMaxWidth = 900;

/// Langues choisies pour les nouveautés (au moins une).
List<MepsLanguage> currentWhatsNewLanguages() {
  final settings = EverarySettings();
  final languages = settings.latestLanguages.value;
  return languages.isNotEmpty ? languages : [settings.latestLanguage.value];
}

/// Ouvre le choix des langues des nouveautés (cases à cocher) ; si le choix change, il est enregistré
/// et la Home est rechargée : elle affiche alors les nouveautés de toutes les langues cochées.
Future<void> chooseWhatsNewLanguages(BuildContext context) async {
  final current = currentWhatsNewLanguages();

  final selected = await showMultiLanguageDialog(context, selected: current);
  if (selected.isEmpty) return;

  final before = current.map((l) => l.symbol).toSet();
  final after = selected.map((l) => l['Symbol'].toString()).toSet();
  if (before.length == after.length && before.containsAll(after)) return;

  await AppSharedPreferences().setLatestLanguages(selected);
  AppDataService().changeLatestLanguageAndRefresh();
}

/// Noms des langues choisies, séparés par « · ».
String whatsNewLanguagesLabel(List<MepsLanguage> languages) =>
    languages.map((l) => l.vernacularName).join(' · ');

/// Une ligne de la liste : vidéo → WhatsNewMediaItem, nouveauté jw.org → WhatsNewItemWidget.
///
/// Chaque ligne a sa propre couche de rendu (RepaintBoundary) : le défilement de l'accueil ne
/// repeint pas toutes les lignes (images, nuages de téléchargement, progressions) à chaque frame.
Widget buildWhatsNewRow(Object entry) {
  if (entry is Media) {
    return RepaintBoundary(
      key: ValueKey('media_${entry.keySymbol}_${entry.mepsLanguageSymbol}'),
      child: WhatsNewMediaItem(media: entry),
    );
  }
  final item = entry as WhatsNewItem;
  return RepaintBoundary(
    key: ValueKey('news_${item.languageSymbol}_${item.link}'),
    child: WhatsNewItemWidget(item: item),
  );
}

/// Section « Nouveautés » de la Home : en VERTICAL (plus de défilement horizontal), les nouveautés
/// jw.org et les dernières vidéos mélangées par date.
class WhatsNewSection extends StatefulWidget {
  const WhatsNewSection({super.key});

  @override
  State<WhatsNewSection> createState() => _WhatsNewSectionState();
}

class _WhatsNewSectionState extends State<WhatsNewSection> {
  // Dernier fil calculé : refait seulement si l'une des deux listes a changé.
  List<WhatsNewItem>? _feedItems;
  List<Media>? _feedMedias;
  List<Object> _feed = const [];

  List<Object> _feedFor(List<WhatsNewItem> items, List<Media> medias) {
    if (!identical(items, _feedItems) || !identical(medias, _feedMedias)) {
      _feedItems = items;
      _feedMedias = medias;
      _feed = buildWhatsNewFeed(items, medias, limit: kHomeWhatsNewCount);
    }
    return _feed;
  }

  @override
  Widget build(BuildContext context) {
    final data = AppDataService();

    return ListenableBuilder(
      listenable: Listenable.merge([
        data.whatsNewItems,
        data.whatsNewLoaded,
        data.latestMedias,
        data.latestMediasLoaded,
        debugForceSkeletons,
      ]),
      builder: (context, _) {
        final double contentPadding = AppDimensions.getContentPadding();

        final bool loaded =
            data.whatsNewLoaded.value && data.latestMediasLoaded.value;
        final feed = _feedFor(
          data.whatsNewItems.value,
          data.latestMedias.value,
        );

        final bool showSkeletons =
            debugForceSkeletons.value || (feed.isEmpty && !loaded);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(context, contentPadding),

            if (showSkeletons)
              // Squelette de cartes : rien ne bouge quand les données arrivent.
              for (int i = 0; i < kHomeWhatsNewCount; i++)
                _card(
                  contentPadding,
                  CardSkeleton(imageSize: whatsNewImageSize(), index: i),
                )
            else if (feed.isEmpty && loaded)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: contentPadding),
                child: SizedBox(
                  height: 30,
                  child: Center(
                    child: Text(
                      i18n().messages_no_new_publications,
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppColors.greyC0C0C0
                            : AppColors.grey5B5B5B,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              )
            else
              for (final entry in feed)
                _card(contentPadding, buildWhatsNewRow(entry)),
          ],
        );
      },
    );
  }

  /// Une ligne : toute la largeur disponible (plafonnée), alignée à gauche comme le titre de la section.
  Widget _card(double contentPadding, Widget child) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: kWhatsNewHomeMaxWidth),
        child: SizedBox(
          width: double.infinity,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: contentPadding),
            // Chaque ligne se repeint seule (progression de téléchargement, image qui arrive...)
            // sans repeindre toute la Home.
            child: RepaintBoundary(child: child),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, double contentPadding) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => showPage(const WhatsNewPage()),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: contentPadding),
            child: HomeSectionTitleRow(text: i18n().navigation_whats_new),
          ),
        ),
        // Langues choisies (plusieurs possibles) : un clic ouvre le choix avec cases à cocher.
        Flexible(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: contentPadding),
            child: ValueListenableBuilder<List<MepsLanguage>>(
              valueListenable: EverarySettings().latestLanguages,
              builder: (context, languages, child) {
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => chooseWhatsNewLanguages(context),
                  child: EverarySettings().isNewDesign
                      ? Icon(JwIcons.speech_balloon_language_plus, color: Theme.of(context).primaryColor)
                      : Text(
                          whatsNewLanguagesLabel(currentWhatsNewLanguages()),
                          style: TextStyle(color: Theme.of(context).primaryColor),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                        ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}