import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/app_search_bar.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/ui/theme_extensions.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/string_utils.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/services/whats_new_service.dart';
import 'package:everary/features/home/widgets/whats_new_item_widget.dart';
import 'package:everary/features/home/widgets/whats_new_section.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/skeleton_widgets.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

/// Page « Nouveautés » : TOUTES les nouveautés jw.org enregistrées (historique complet, pas
/// seulement les 10 de la Home) mélangées avec les dernières vidéos, du plus récent au plus ancien.
class WhatsNewPage extends StatefulWidget {
  const WhatsNewPage({super.key});

  @override
  State<WhatsNewPage> createState() => _WhatsNewPageState();
}

class _WhatsNewPageState extends State<WhatsNewPage> {
  List<WhatsNewItem> _items = const [];
  bool _loading = true;
  String _query = '';
  int _token = 0;

  /// Filtre par type : 'all', 'media', 'publication' ou 'document'.
  String _typeFilter = 'all';

  bool _matchesType(Object e) {
    switch (_typeFilter) {
      case 'media':
        return e is Media;
      case 'publication':
        return e is WhatsNewItem && e.isWholePublication;
      case 'document':
        return e is WhatsNewItem && !e.isWholePublication;
      default:
        return true;
    }
  }

  Future<void> _chooseType(BuildContext context) async {
    final isFr = getSafeLocale().startsWith('fr');
    final options = <String, String>{
      'all': isFr ? 'Tout' : 'All',
      'media': isFr ? 'Médias' : 'Media',
      'publication': isFr ? 'Publications' : 'Publications',
      'document': isFr ? 'Documents' : 'Documents',
    };
    final picked = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(isFr ? 'Trier par type' : 'Filter by type'),
        children: options.entries
            .map((e) => ListTile(
                  dense: true,
                  title: Text(e.value),
                  trailing: e.key == _typeFilter ? Icon(JwIcons.check, color: Theme.of(ctx).primaryColor) : null,
                  onTap: () => Navigator.of(ctx).pop(e.key),
                ))
            .toList(),
      ),
    );
    if (picked != null && mounted) setState(() => _typeFilter = picked);
  }

  @override
  void initState() {
    super.initState();
    // La Home republie whatsNewItems après un téléchargement ou un changement de langue → on recharge.
    AppDataService().whatsNewItems.addListener(_reload);
    _reload();
  }

  @override
  void dispose() {
    AppDataService().whatsNewItems.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    final int token = ++_token;
    final all = await loadAllWhatsNew(currentWhatsNewLanguages());
    if (!mounted || token != _token) return;

    setState(() {
      _items = all;
      _loading = false;
    });
  }

  String _titleOf(Object entry) {
    if (entry is Media) return entry.title;
    final item = entry as WhatsNewItem;
    return '${item.title} ${item.contextTitle} ${item.description}';
  }

  Widget _buildBody(BuildContext context, List<Media> latestMedias) {
    final all = buildWhatsNewFeed(_items, latestMedias);
    final String q = normalize(_query.trim());
    final feed = all
        .where((e) => _matchesType(e) && (q.isEmpty || normalize(_titleOf(e)).contains(q)))
        .toList();

    final double contentPadding = AppDimensions.getContentPadding();

    if (feed.isEmpty) {
      if (_loading) {
        return ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.all(contentPadding),
          children: [
            for (int i = 0; i < 8; i++)
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: kWhatsNewMaxWidth),
                  child: CardSkeleton(imageSize: whatsNewImageSize()),
                ),
              ),
          ],
        );
      }
      return all.isEmpty
          ? emptyStateWidget(i18n().messages_no_new_publications, JwIcons.publication_video_music)
          : emptyStateWidget(i18n().search_results_none, JwIcons.magnifying_glass);
    }

    // Même mise en page que la page des articles : liste centrée (largeur max 760) avec du padding
    // tout autour, y compris EN HAUT.
    return Directionality(
      textDirection: currentWhatsNewLanguages().first.isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kWhatsNewMaxWidth),
          // Toute la largeur disponible jusqu'à 760 px, centré au-delà.
          child: SizedBox(
            width: double.infinity,
            child: ListView.builder(
              padding: EdgeInsets.all(contentPadding),
              itemCount: feed.length,
              itemBuilder: (context, index) => buildWhatsNewRow(feed[index]),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      appBar: AppSearchBar(
        title: i18n().navigation_whats_new,
        subTitleWidget: ValueListenableBuilder<List<MepsLanguage>>(
          valueListenable: EverarySettings().latestLanguages,
          builder: (context, languages, _) => Text(
            whatsNewLanguagesLabel(currentWhatsNewLanguages()),
            style: context.appStyles.appBarSubTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        onSearchTextChanged: (text) => setState(() => _query = text),
        onSubmit: (text) => setState(() => _query = text),
        onReset: () => setState(() => _query = ''),
        additionalActions: [
          IconTextButton(
            icon: const Icon(JwIcons.funnel),
            text: getSafeLocale().startsWith('fr') ? 'Trier par type' : 'Filter by type',
            onPressed: (context) => _chooseType(context),
          ),
          IconTextButton(
            icon: const Icon(JwIcons.language),
            text: i18n().action_languages,
            onPressed: (context) => chooseWhatsNewLanguages(context),
          ),
          IconTextButton(
            icon: const Icon(JwIcons.arrow_circular_left_clock),
            text: i18n().action_history,
            onPressed: (context) => HistoryDatabase().showHistoryDialog(context),
          ),
        ],
      ),
      body: ValueListenableBuilder<List<Media>>(
        valueListenable: AppDataService().latestMedias,
        builder: (context, latestMedias, _) => _buildBody(context, latestMedias),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  ANCIENNE VERSION (conservée en commentaire) : dernières publications du
//  catalogue + dernières vidéos, via HomeItemsPage. Remplacée par les
//  nouveautés jw.org (whatsNewItems) ci-dessus.
// ═══════════════════════════════════════════════════════════════════════════
/*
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

/// Nouveautés sur une période plus large que la Home (365 jours).
class WhatsNewPage extends StatefulWidget {
  const WhatsNewPage({super.key});

  @override
  State<WhatsNewPage> createState() => _WhatsNewPageState();
}

class _WhatsNewPageState extends State<WhatsNewPage> {
  List<Publication> _pubs = List<Publication>.from(AppDataService().latestPublications.value);
  int _token = 0;

  @override
  void initState() {
    super.initState();
    // La Home republie latestPublications après un changement de langue → on recharge.
    AppDataService().latestPublications.addListener(_reload);
    _reload();
  }

  @override
  void dispose() {
    AppDataService().latestPublications.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    final int token = ++_token;
    final language = EverarySettings().latestLanguage.value;
    final all = await AppDataService().loadAllLatestPublications(language);
    if (!mounted || token != _token) return;

    setState(() {
      _pubs = all.isNotEmpty ? all : List<Publication>.from(AppDataService().latestPublications.value);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<Media>>(
      valueListenable: AppDataService().latestMedias,
      builder: (context, latestMedias, _) {
        final items = <Object>[..._pubs, ...latestMedias];

        return HomeItemsPage(
          title: i18n().navigation_whats_new,
          subTitleWidget: ValueListenableBuilder(
            valueListenable: EverarySettings().latestLanguage,
            builder: (context, mepsLanguage, _) => Text(
              mepsLanguage.vernacular,
              style: context.appStyles.appBarSubTitle,
            ),
          ),
          isRtl: EverarySettings().latestLanguage.value.isRtl,
          items: items,
          emptyMessage: i18n().messages_no_new_publications,
          onLanguagePressed: (context) {
            final current = EverarySettings().latestLanguage.value;
            showLanguageDialog(context, firstSelectedLanguage: current.symbol).then((language) async {
              if (language != null && language['Symbol'] != current.symbol) {
                await AppSharedPreferences().setLatestLanguage(language);
                AppDataService().changeLatestLanguageAndRefresh();
              }
            });
          },
          itemBuilder: (context, item) {
            if (item is Publication) {
              return RectanglePublicationItem(
                key: ValueKey('p|${item.keySymbol}|${item.issueTagNumber}|${item.mepsLanguage.id}'),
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
*/
