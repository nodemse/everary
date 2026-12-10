import 'package:material_ui/material_ui.dart';

import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/ui/text_styles.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/publication/publication_category.dart';
import 'package:everary/features/library/widgets/rectangle_media_item_item.dart';
import 'package:everary/features/library/widgets/rectangle_publication_item.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

class ConventionItemsView extends StatefulWidget {
  final int indexDay;
  final PublicationCategory category;
  final MepsLanguage mepsLanguage;
  final List<Publication> publications;
  final List<String> medias;

  /// Titre déjà formaté par la page précédente (évite de recharger la localisation).
  final String? title;

  const ConventionItemsView({
    super.key,
    required this.category,
    required this.mepsLanguage,
    required this.indexDay,
    required this.publications,
    required this.medias,
    this.title,
  });

  @override
  State<ConventionItemsView> createState() => _ConventionItemsViewState();
}

class _ConventionItemsViewState extends State<ConventionItemsView> {
  late MepsLanguage _language = widget.mepsLanguage;
  late String _title = widget.title ?? '';

  List<Publication> _publications = const [];
  List<Media> _medias = const [];

  // Liste unique affichée (publications puis médias), reconstruite seulement quand les données changent
  List<Object> _items = const [];

  bool _isLoading = false; // chargement bloquant (changement de langue)
  bool _isLoadingMedias = false; // chargement discret des médias (n'empêche pas l'affichage)
  int _loadId = 0;

  @override
  void initState() {
    super.initState();

    // Les publications viennent de la page précédente : affichage immédiat, sans spinner
    _publications = widget.publications;
    _rebuildItems();

    if (widget.title == null) _loadTitle();

    if (widget.medias.isNotEmpty) {
      _isLoadingMedias = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadInitialMedias());
    }
  }

  void _rebuildItems() {
    _items = [..._publications, ..._medias];
  }

  Future<void> _loadInitialMedias() async {
    final int loadId = ++_loadId;

    final medias = await MediatorDatabase().getMediaItemsByIds(widget.medias);
    if (!mounted || loadId != _loadId) return;

    setState(() {
      _medias = medias;
      _isLoadingMedias = false;
      _rebuildItems();
    });
  }

  Future<void> _loadTitle() async {
    final locale = _language.getSafeLocale();
    final title = (await i18nLocale(locale)).label_convention_day(
      formatNumber(widget.indexDay, localeCode: locale.languageCode),
    );
    if (mounted) setState(() => _title = title);
  }

  Future<void> _changeLanguage(Map<String, dynamic> languageJson) async {
    final int loadId = ++_loadId;
    final MepsLanguage language =
        MepsLanguages.fromJson(languageJson) ?? EverarySettings().libraryLanguage.value;

    setState(() {
      _isLoading = true;
      _isLoadingMedias = false;
    });

    final pubsFuture = CatalogDatabase().fetchPubsFromConventionsDays(language);
    final mediasFuture = MediatorDatabase().loadMediasFromCategory(language, 'ConvDay${widget.indexDay}');

    final pubs = await pubsFuture;
    final medias = await mediasFuture;
    if (!mounted || loadId != _loadId) return;

    setState(() {
      _language = language;
      _publications = pubs.where((e) => e.conventionReleaseDayNumber == widget.indexDay).toList(growable: false);
      _medias = medias;
      _isLoading = false;
      _rebuildItems();
    });

    _loadTitle();
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoading) {
      return getLoadingWidget(Theme.of(context).primaryColor);
    }

    if (_items.isEmpty) {
      return _isLoadingMedias
          ? getLoadingWidget(Theme.of(context).primaryColor)
          : emptyStateWidget(i18n().message_no_items_publications, widget.category.icon);
    }

    return Directionality(
      textDirection: _language.isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double contentPadding = AppDimensions.getContentPadding();
          final double itemSpacing = AppDimensions.itemSpacing();
          final double itemHeight = AppDimensions.itemHeight();

          final int rawCount = (constraints.maxWidth / (kMinItemWidth + itemSpacing)).floor();
          final int crossAxisCount = rawCount > 0 ? rawCount : 1;

          final items = _items;

          // Grille paresseuse : seuls les items visibles sont construits
          // (avant : un Wrap construisait TOUS les items d'un coup, d'où le gel).
          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: EdgeInsets.all(contentPadding),
                sliver: SliverGrid.builder(
                  itemCount: items.length,
                  addAutomaticKeepAlives: false,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    mainAxisSpacing: itemSpacing,
                    crossAxisSpacing: itemSpacing,
                    mainAxisExtent: itemHeight,
                  ),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    if (item is Publication) {
                      return RectanglePublicationItem(
                        key: ValueKey('p|${item.keySymbol}|${item.issueTagNumber}|${item.mepsLanguage.languageId}'),
                        publication: item,
                      );
                    }
                    if (item is Media) {
                      return RectangleMediaItemItem(media: item);
                    }
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      appBar: MainAppBar(
        title: _title,
        subTitleWidget: Text(
          _language.vernacularName ?? _language.englishName ?? '',
          style: Theme.of(context).extension<EveraryThemeStyles>()!.appBarSubTitle,
        ),
        actions: [
          IconTextButton(
            icon: const Icon(JwIcons.language),
            onPressed: (BuildContext context) {
              showLanguageDialog(context, firstSelectedLanguage: _language.symbol).then((language) {
                if (language != null) _changeLanguage(language);
              });
            },
          ),
          IconTextButton(
            icon: const Icon(JwIcons.arrow_circular_left_clock),
            text: i18n().action_history,
            onPressed: (anchorContext) => HistoryDatabase().showHistoryDialog(context),
          ),
        ],
      ),
      body: _buildBody(context),
    );
  }
}
