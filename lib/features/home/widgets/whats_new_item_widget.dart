import 'package:everary/features/settings/personalization.dart';
import 'package:everary/features/jwhub/jwhub_docs_api.dart' show jwDocsShareLink;
import 'package:everary/features/study/collections_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:everary/features/widgets/services/home_widget_service.dart';
import 'package:everary/core/ui/jw_design_theme.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/services/whats_new_service.dart';
import 'package:everary/features/document/widgets/document_dialogs.dart';
import 'package:everary/features/home/widgets/whats_new_section.dart';
import 'package:everary/features/library/widgets/rectangle_media_item_item.dart';
import 'package:everary/features/library/widgets/rectangle_publication_item.dart';
import 'package:everary/features/home/widgets/square_publication_item.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/favorite_document_actions.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/actions/publication_actions.dart';
import 'package:everary/shared/dialogs/share_dialog.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';

/// Liste d'articles jw.org : mêmes lignes et même mise en page que les « Nouveautés ».
class WhatsNewList extends StatelessWidget {
  final List<WhatsNewItem> items;
  final bool isRtl;

  const WhatsNewList({super.key, required this.items, this.isRtl = false});

  /// Vignettes rectangulaires (16:9), comme sur « Récemment en page d'accueil ».

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kWhatsNewMaxWidth),
            child: SizedBox(
              width: double.infinity,
              child: ListView.builder(
                padding: EdgeInsets.all(AppDimensions.getContentPadding()),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  return WhatsNewItemWidget(
                    key: ValueKey('${item.languageSymbol}|${item.mepsDocumentId}|${item.title}'),
                    item: item,
                    wideImage: true,
                  );
                },
              ),
            ),
          ),
        ),
      );
}

/// Côté de la vignette (carrée) : la même que celle des résultats de recherche.
double whatsNewImageSize() => AppDimensions.menuItemHeight();

/// « Il y a 3 heures », « Il y a 2 jours »... comme sur les media items.
/// Une nouveauté n'a qu'une date (sans heure) : aujourd'hui → « Aujourd'hui ».
String _agoText(DateTime? date) {
  if (date == null) return '';
  final now = DateTime.now();
  if (date.year == now.year && date.month == now.month && date.day == now.day) {
    return i18n().label_whats_new_today;
  }
  return timeAgo(date);
}

/// Ligne commune (même mise en page que les articles des résultats de recherche) : SANS fond,
/// vignette carrée arrondie de `menuItemHeight` à gauche, texte à droite, menu « … » en haut à droite.
///
/// [overlays] (menu, bouton de téléchargement, progression...) sont placés dans une zone de la taille
/// EXACTE de la ligne : certains (ex. le bouton dynamique des médias) renvoient un Stack qui a besoin
/// de contraintes bornées, alors que la hauteur de la ligne dépend de son texte.
///
/// [overlayShift] décale horizontalement les overlays (en pixels, vers le bord de fin de la ligne) :
/// sert à aligner le menu « … » des vidéos sur celui des articles.
class _FeedRow extends StatelessWidget {
  final Widget imageContent;
  final List<Widget> imageOverlays;
  final List<Widget> textChildren;
  final List<Widget> overlays;
  final List<Widget> actions;
  /// Éléments à positionner en bas de la ligne entière (ex. barre de progression).
  final List<Widget> bottomOverlays;
  final double overlayShift;
  /// Hauteur de la zone du nuage (par défaut : vignette + 15). Plus petite = nuage plus haut.
  final double? actionsHeight;
  final VoidCallback? onTap;
  /// Taille de la vignette ; carrée par défaut.
  final Size? imageBox;

  const _FeedRow({
    required this.imageContent,
    this.imageOverlays = const [],
    required this.textChildren,
    this.overlays = const [],
    this.actions = const [],
    this.bottomOverlays = const [],
    this.overlayShift = 0,
    this.actionsHeight,
    this.imageBox,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool isRtl = Directionality.of(context) == TextDirection.rtl;
    final Size imageSize = imageBox ?? Size.square(whatsNewImageSize());

    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.s4,
        bottom: AppSpacing.s10,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          // Pas de découpage : le menu « … » dépasse légèrement de la ligne (comme sur les résultats).
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: imageSize.width,
                    height: imageSize.height,
                    margin: const EdgeInsetsDirectional.only(end: 10, start: 5),
                    decoration: BoxDecoration(
                      color: AppColors.coverPlaceholder,
                      borderRadius: BorderRadius.circular(kRoundedBorderRadius),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(kRoundedBorderRadius),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [imageContent, ...imageOverlays],
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(
                        end: 30,
                        top: 2,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: textChildren,
                      ),
                    ),
                  ),
                ],
              ),
              // Menu « … » : accroché en haut à droite, décalé si besoin pour s'aligner.
              if (overlays.isNotEmpty)
                Positioned.fill(
                  child: Transform.translate(
                    offset: Offset(isRtl ? -overlayShift : overlayShift, 0),
                    child: Stack(clipBehavior: Clip.none, children: overlays),
                  ),
                ),
              // Nuage : zone de hauteur FIXE (celle de la vignette), donc au même
              // endroit sur chaque ligne, quelle que soit la hauteur du texte.
              if (actions.isNotEmpty)
                PositionedDirectional(
                  top: 0,
                  start: 0,
                  end: 0,
                  height: actionsHeight ?? imageSize.height + 15,
                  child: Stack(clipBehavior: Clip.none, children: actions),
                ),
              // Barre de progression : positionnée en bas de la ligne entière.
              if (bottomOverlays.isNotEmpty)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: -6, // Sous la dernière ligne de texte, sans la toucher
                  height: 2, // Hauteur de la barre de progression
                  child: Stack(clipBehavior: Clip.none, children: bottomOverlays),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Nouveauté jw.org dans la liste « Nouveautés » : même ligne pour tous les types.
///
///  - **PublicationArticle** : document associé à sa publication ([getPublication]) ; menu « … » avec
///    actions de publication, marque-page du document et partage. Le clic ouvre directement l'article en ligne.
///  - **NewsArticlePage** (actualités) : même ligne, ouverture en ligne ; menu partager et marque-page.
///  - **PublicationIssue** (clé + numéro + langue) et **Publication** (clé + langue) : publication
///    retrouvée dans le catalogue → MÊME ligne, mais avec l'image de la publication et son menu
///    (favori, télécharger, langues, partager). Le clic ouvre toujours l'article en ligne ; le nuage sert
///    à télécharger ou mettre à jour la publication sans dialogue intermédiaire. Absente du catalogue →
///    ouverture directe en ligne.
class WhatsNewItemWidget extends StatefulWidget {
  final WhatsNewItem item;

  /// Vignette rectangulaire (16:9) au lieu de la vignette carrée.
  final bool wideImage;

  /// Non null : tuile verticale (image de cette taille, titre dessous), comme les favoris.
  final Size? tileSize;

  /// Remplacent l'ouverture et la date de la nouveauté (lignes de l'historique).
  final VoidCallback? onTap;
  final String? ago;

  const WhatsNewItemWidget({super.key, required this.item, this.wideImage = false, this.tileSize, this.onTap, this.ago});

  @override
  State<WhatsNewItemWidget> createState() => _WhatsNewItemWidgetState();
}

class _WhatsNewItemWidgetState extends State<WhatsNewItemWidget> {
  /// Publications déjà associées aux nouveautés (clé : [_resolveKey]) : quand la liste est
  /// reconstruite (rafraîchissement, changement de langue, page « Nouveautés »...), la ligne
  /// s'affiche tout de suite dans son état final, sans nouvelle requête au catalogue ni « saut »
  /// de l'image et du nuage.
  static final Map<String, Publication?> _resolved = {};
  static final Map<String, Future<Publication?>> _pending = {};

  late Future<Publication?> _publicationFuture;
  Publication? _initialPublication;

  WhatsNewItem get _item => widget.item;

  /// Id de langue MEPS (le catalogue travaille avec l'id) : conversion du symbole avec [MepsLanguages].
  int get _languageId =>
      MepsLanguages.fromSymbol(_item.languageSymbol)?.languageId ??
      EverarySettings().latestLanguage.value.languageId;

  @override
  void initState() {
    super.initState();
    _resolvePublication();
    CatalogDatabase().ready.addListener(_onCatalogReady);
  }

  @override
  void dispose() {
    CatalogDatabase().ready.removeListener(_onCatalogReady);
    super.dispose();
  }

  /// 1er lancement : le catalogue arrive après les nouveautés. Les lignes restées sans
  /// publication (non mises en cache) relancent alors leur recherche.
  void _onCatalogReady() {
    if (!mounted || !CatalogDatabase().ready.value || _resolved.containsKey(_resolveKey)) return;
    _pending.remove(_resolveKey); // requête lancée sans catalogue : on n'attend pas son résultat
    setState(_resolvePublication);
  }

  @override
  void didUpdateWidget(covariant WhatsNewItemWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_resolveKeyOf(oldWidget.item) != _resolveKey) _resolvePublication();
  }

  static String _resolveKeyOf(WhatsNewItem item) =>
      '${item.type}|${item.languageSymbol}|${item.keySymbol}|${item.issueTagNumber}|${item.mepsDocumentId}';

  String get _resolveKey => _resolveKeyOf(_item);

  void _resolvePublication() {
    final key = _resolveKey;
    if (_resolved.containsKey(key)) {
      _initialPublication = _resolved[key];
      _publicationFuture = Future<Publication?>.value(_initialPublication);
      return;
    }
    _initialPublication = null;
    // Catalogue pas encore ouvert (1er lancement) : on cherche quand même (la publication peut être
    // téléchargée), mais un « introuvable » n'est pas mis en cache : _onCatalogReady relancera.
    final bool catalogReady = CatalogDatabase().isReady;
    final pending = _pending[key];
    if (pending != null) {
      _publicationFuture = pending;
      return;
    }
    late final Future<Publication?> query;
    query = _queryPublication().then((publication) {
      if (publication != null || catalogReady) _resolved[key] = publication;
      if (identical(_pending[key], query)) _pending.remove(key);
      return publication;
    });
    _publicationFuture = _pending[key] = query;
  }

  /// Associe l'élément à sa publication du catalogue (numéro de revue, publication classique ou document).
  Future<Publication?> _queryPublication() {
    final int languageId = _languageId;
    final int? issue = _item.issueTagNumber == 0 ? null : _item.issueTagNumber;

    if (_item.isIssue) {
      // Numéro : clé + numéro (format du catalogue : 20260100) + langue.
      return (_item.keySymbol.isEmpty || issue == null)
          ? Future<Publication?>.value(null)
          : CatalogDatabase()
                .searchPub(_item.keySymbol, issue, languageId)
                .catchError((_) => null);
    } else if (_item.isPublication) {
      // Publication classique : clé + langue seulement.
      return _item.keySymbol.isEmpty
          ? Future<Publication?>.value(null)
          : CatalogDatabase()
                .searchPublicationByKeySymbol(_item.keySymbol, languageId)
                .catchError((_) => null);
    } else if (_item.mepsDocumentId != null) {
      return getPublication(
        _item.mepsDocumentId!,
        languageId,
      ).catchError((_) => null);
    }
    return Future<Publication?>.value(null);
  }

  /// Priorité au téléchargé : si la publication est téléchargée et à jour, on l'ouvre hors ligne
  /// (menu pour un numéro / une publication, lecteur pour un document). Sinon : lecture en ligne.
  Future<void> _open(BuildContext context, Publication? publication) async {
    if (publication != null &&
        publication.isDownloadedNotifier.value &&
        !publication.hasUpdateNotifier.value &&
        _item.type != 'NewsArticlePage') {
      await showWhatsNewItem(context, _item);
      return;
    }
    await _openOnline(context, publication: publication);
  }

  Future<void> _openOnline(
    BuildContext context, {
    Publication? publication,
  }) async {
    // type: 'stream' pour afficher le dialogue des données cellulaires (comme pour vidéos/audios)
    if (await hasInternetConnection(context: context, type: 'stream')) {
      await showWhatsNewOnlineItem(
        _item,
        publication: publication,
      );
    }
  }

  Widget _menuButton(
    BuildContext context,
    List<PopupMenuEntry> Function(BuildContext) itemBuilder,
  ) {
    final Size? tile = widget.tileSize;
    if (tile != null) {
      // Tuile : « ⋯ » à côté du titre (nouveau design) ou sur l'image, comme les favoris.
      final bool inline = EverarySettings().isNewDesign;
      return PopupMenuButton(
        useRootNavigator: true,
        padding: inline ? EdgeInsets.zero : const EdgeInsets.all(8),
        iconSize: inline ? 20 : 24,
        icon: Icon(
          JwIcons.three_dots_horizontal,
          color: inline ? Theme.of(context).primaryColor : AppColors.white,
          shadows: inline ? null : const [Shadow(color: AppColors.black, blurRadius: 5)],
        ),
        itemBuilder: itemBuilder,
      );
    }
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return PositionedDirectional(
      top: -5,
      end: 0,
      child: RepaintBoundary(
        child: PopupMenuButton(
          useRootNavigator: true,
          padding: EdgeInsets.zero,
          icon: Icon(
            JwIcons.three_dots_horizontal,
            color: jwIconColor(context, isDark ? AppColors.grey8E8E8E : AppColors.grey757575),
          ),
          itemBuilder: itemBuilder,
        ),
      ),
    );
  }

  /// Menu d'un document : actions de sa publication, marque-page du document et partage.
  Widget _buildDocumentMenu(BuildContext context, Publication? publication) {
    return _menuButton(context, (context) {
      final List<PopupMenuEntry> menuItems = [];
      final int? docId = _item.mepsDocumentId;

      if (publication != null) {
        menuItems.addAll([
          getPubDownloadItem(context, publication),
          getPubLanguagesItem(
            context,
            i18n().label_languages_more,
            publication,
          ),
        ]);
      }

      // Favori du DOCUMENT : un seul libellé « Ajouter aux favoris » (un document est ajouté comme document)
      if (docId != null && _item.keySymbol.isNotEmpty) {
        menuItems.add(documentFavoriteMenuItem(favoriteRowForDocument(
          keySymbol: _item.keySymbol,
          issueTagNumber: _item.issueTagNumber,
          mepsLanguageId: _languageId,
          languageSymbol: _item.languageSymbol,
          mepsDocumentId: docId,
          title: _item.title,
        ), imageUrl: _item.imageLink));
      }

      // Marque-page : il suffit d'un id de document, d'une clé de publication et d'une langue.
      if (docId != null && _item.keySymbol.isNotEmpty) {
        menuItems.add(
          AppPopupMenuItem(
            child: Row(
              children: [
                const Icon(JwIcons.bookmark),
                const SizedBox(width: AppSpacing.s8),
                Text(i18n().action_bookmarks),
              ],
            ),
            onTap: () => showBookmarkDialogForDocument(
              context,
              mepsDocumentId: docId,
              keySymbol: _item.keySymbol,
              issueTagNumber: _item.issueTagNumber,
              mepsLanguageId: _languageId,
              title: _item.title,
              snippet: '',
            ),
          ),
        );
      }

      menuItems.add(
        AppPopupMenuItem(
          child: Row(
            children: [
              const Icon(JwIcons.share),
              const SizedBox(width: AppSpacing.s8),
              Text(i18n().action_share),
            ],
          ),
          onTap: () {
            final String link = _item.keySymbol == 'jwdocs' && docId != null
                ? jwDocsShareLink(docId, _item.languageSymbol) ?? _item.link
                : docId != null
                ? JwOrgUri.document(
                    wtlocale: _item.languageSymbol,
                    docid: docId,
                    par: null,
                  ).toString()
                : _item.link;

            showShareDialog(
              context,
              title: _item.title,
              subtitle: publication?.getTitle() ?? _item.contextTitle,
              imageUrl: _item.imageLink,
              // Un document sans image : icône de document ; une publication entière : icône de sa catégorie
              icon: docId != null ? JwIcons.document_text : (publication?.category.icon ?? JwIcons.document_text),
              link: link,
            );
          },
        ),
      );

      return menuItems;
    });
  }

  /// Menu d'une publication : celui du rectangle des publications.
  Widget _buildPublicationMenu(BuildContext context, Publication publication) {
    return _menuButton(
      context,
      (context) => [
        getPubFavoriteItem(publication),
        getPubCollectionItem(publication),
        getPubDownloadItem(context, publication),
        getPubLanguagesItem(context, i18n().label_languages_more, publication),
        getPubShareItem(context, publication),
        if (HomeWidgetService().canPin) getPubAddToHomeItem(context, publication),
      ],
    );
  }

  Widget _buildTile(BuildContext context, Publication? publication, Size size) {
    final bool jw = EverarySettings().isNewDesign;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isWholePublication = _item.isWholePublication && publication != null;
    final Widget menu = isWholePublication
        ? _buildPublicationMenu(context, publication)
        : _buildDocumentMenu(context, publication);
    // Nuage, annulation et progression : ceux des tuiles de publications
    final square = publication == null ? null : HomeSquarePublicationItem(publication: publication, favorite: true);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _open(context, publication),
        child: SizedBox(
          width: size.width,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(jw ? kRoundedBorderRadius : AppRadius.r2),
                    child: ImageCachedWidget(
                      imageUrl: _item.imageLink.isNotEmpty ? _item.imageLink : publication?.imageSqr,
                      icon: publication?.category.icon ?? JwIcons.document_text,
                      width: size.width,
                      height: size.height,
                      fit: BoxFit.cover,
                    ),
                  ),
                  if (_item.hasVideo)
                    const PositionedDirectional(
                      start: 4,
                      bottom: 4,
                      child: Icon(JwIcons.video, size: 18, color: AppColors.white, shadows: [Shadow(color: AppColors.black, blurRadius: 5)]),
                    ),
                  PositionedDirectional(
                    top: 4,
                    start: 0,
                    child: _NewsMarks(
                      publication: isWholePublication ? publication : null,
                      row: _favoriteRow,
                      color: AppColors.white,
                    ),
                  ),
                  if (!jw) PositionedDirectional(top: -5, end: -8, child: menu),
                  if (square != null) ...[
                    square.buildDynamicButton(),
                    square.buildProgressBar(size.width),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.s4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      _item.title,
                      maxLines: Personalization.tileTitleLines,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: jw ? 15 : 12,
                        height: 1.2,
                        color: jw ? (isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight) : null,
                      ),
                    ),
                  ),
                  if (jw) SizedBox(width: 24, height: 24, child: menu),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Ligne « favori » du document, pour l'étoile et le marque-page.
  Map<String, dynamic>? get _favoriteRow => _item.mepsDocumentId == null || _item.keySymbol.isEmpty
      ? null
      : favoriteRowForDocument(
          keySymbol: _item.keySymbol,
          issueTagNumber: _item.issueTagNumber,
          mepsLanguageId: _languageId,
          languageSymbol: _item.languageSymbol,
          mepsDocumentId: _item.mepsDocumentId!,
          title: _item.title,
        );

  Widget _buildRow(BuildContext context, Publication? publication) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Size imageSize = widget.wideImage ? const Size(112, 63) : Size.square(whatsNewImageSize());
    final Color subtitleColor = isDark
        ? AppColors.greyC0C0C0
        : AppColors.grey5B5B5B;
    final Color greyColor = isDark
        ? AppColors.grey8E8E8E
        : AppColors.grey757575;
    final String ago = widget.ago ?? _agoText(_item.date);

    final bool hasPublication = publication != null;
    final bool isWholePublicationRow =
        _item.isWholePublication && publication != null;

    // Image : celle de la publication pour un numéro / une publication, sinon celle de la nouveauté.
    final Widget image;
    // En rectangle, l'image large de l'article est préférée à la couverture carrée.
    if (isWholePublicationRow && !(widget.wideImage && _item.imageLink.isNotEmpty)) {
      image = ImageCachedWidget(
        imageUrl: publication.imageSqr,
        icon: publication.category.icon,
        width: imageSize.width,
        height: imageSize.height,
        fit: BoxFit.cover,
      );
    } else if (_item.imageLink.isNotEmpty) {
      image = ImageCachedWidget(
        imageUrl: _item.imageLink,
        width: imageSize.width,
        height: imageSize.height,
        fit: BoxFit.cover,
      );
    } else {
      image = const Center(
        child: Icon(JwIcons.document_text, color: AppColors.white, size: 32),
      );
    }

    return _FeedRow(
      imageBox: imageSize,
      imageContent: image,
      imageOverlays: [
        if (_item.hasVideo)
          const PositionedDirectional(
            start: 4,
            bottom: 4,
            child: Icon(JwIcons.video, size: 18, color: AppColors.white, shadows: [Shadow(color: AppColors.black, blurRadius: 5)]),
          ),
      ],
      textChildren: [
        if (_item.contextTitle.isNotEmpty)
          Text(
            _item.contextTitle,
            style: TextStyle(color: subtitleColor, fontSize: 12),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        const SizedBox(height: AppSpacing.s4),
        Text(
          _item.title,
          style: TextStyle(
            color: isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight,
            fontSize: 16.5,
            height: 1.1,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        if (_item.description.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s4),
          Text(
            _item.description,
            style: TextStyle(
              color: isDark ? AppColors.white : AppColors.black,
              fontSize: 12,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
        const SizedBox(height: AppSpacing.s4),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (ago.isNotEmpty) Text(ago, style: TextStyle(color: subtitleColor, fontSize: 11)),
            _NewsMarks(
              publication: isWholePublicationRow ? publication : null,
              row: _favoriteRow,
              color: subtitleColor,
            ),
          ],
        ),
      ],
      overlays: [
        if (isWholePublicationRow)
          _buildPublicationMenu(context, publication)
        // Rien à proposer (chapitre, texte du jour) : pas de menu
        else if (publication != null || _item.mepsDocumentId != null || _item.link.isNotEmpty)
          _buildDocumentMenu(context, publication),
      ],
      actions: [
        if (hasPublication)
          PublicationDynamicButton(
            publication: publication,
            showSize: false,
            greyColor: greyColor,
            // Ligne d'un DOCUMENT : pas d'étoile même si sa publication est en favoris (le nuage reste si non téléchargée)
            favorite: !isWholePublicationRow,
          ),
        // Petite étoile quand le DOCUMENT est dans les favoris (comme sur les rectangles de publications)
        // Comme sur le rectangle des publications : le nuage de téléchargement a la priorité sur l'étoile
        // Ni étoile ni marque-page si la publication (donc le document) n'est pas téléchargée.
        if (!isWholePublicationRow && _item.mepsDocumentId != null && _item.keySymbol.isNotEmpty && hasPublication)
          ValueListenableBuilder<bool>(
            valueListenable: publication.isDownloadedNotifier,
            builder: (context, downloaded, _) {
              if (!downloaded) return const SizedBox.shrink();
              return DocumentMarkers(
                keySymbol: _item.keySymbol,
                issueTagNumber: _item.issueTagNumber,
                mepsLanguageId: _languageId,
                languageSymbol: _item.languageSymbol,
                mepsDocumentId: _item.mepsDocumentId!,
                title: _item.title,
                color: greyColor,
                // Même position que l'étoile / le nuage du rectangle de publication
                bottom: 5,
                end: 3,
                size: 22,
              );
            },
          ),
      ],
      bottomOverlays: hasPublication
          ? [
              PublicationProgressBar(
                publication: publication,
                // Début de la barre = début du texte (vignette + ses marges de 5 et 10).
                itemHeight: imageSize.width + 15,
                greyColor: greyColor,
              ),
            ]
          : const [],
      onTap: widget.onTap ?? () => _open(context, publication),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Publication?>(
      future: _publicationFuture,
      initialData: _initialPublication,
      builder: (context, snapshot) {
        final Size? tile = widget.tileSize;
        return tile == null ? _buildRow(context, snapshot.data) : _buildTile(context, snapshot.data, tile);
      },
    );
  }
}

/// Catégorie d'une vidéo / d'un audio (« Diffusion », « Programmes »...) : elle joue le rôle du
/// contextTitle des articles et s'affiche au même endroit.
/// À ADAPTER : remplace `categoryName` par le vrai champ de [Media] qui contient la catégorie.
String _mediaCategory(Media media) => media.primaryCategoryName;

/// Dernière vidéo / audio : le contenu de [RectangleMediaItemItem] (durée, note, menu contextuel,
/// bouton de téléchargement / favori, progression) mais à la MÊME place que les articles et les
/// actualités : vignette `menuItemHeight` à gauche, texte à droite, sans fond.
class WhatsNewMediaItem extends StatelessWidget {
  final Media media;

  final VoidCallback? onTap;
  final String? ago;

  const WhatsNewMediaItem({super.key, required this.media, this.onTap, this.ago});

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color greyColor = isDark
        ? AppColors.grey8E8E8E
        : AppColors.grey757575;
    final Color subtitleColor = isDark
        ? AppColors.greyC0C0C0
        : AppColors.grey5B5B5B;
    final double imageSize = whatsNewImageSize();

    // Les briques (menu, note, bouton, progression) viennent directement du widget rectangle.
    final rectangle = RectangleMediaItemItem(media: media);

    final String imageUrl =
        media.imagePath ??
        media.images?.squareImageUrl ??
        media.images?.squareFullSizeImageUrl ??
        media.images?.wideImageUrl ??
        media.images?.wideFullSizeImageUrl ??
        '';

    final DateTime? published = media.firstPublished;
    final String ago = this.ago ?? (published != null ? timeAgo(published) : '');
    final String category = _mediaCategory(media);

    return _FeedRow(
      // Nuage des médias remonté de 15 px pour rester dans la ligne (texte court).
      actionsHeight: imageSize,
      // Le menu « … » du rectangle est déjà à end:0, comme celui des articles (donc dans la zone de survol).
      imageContent: ImageCachedWidget(
        imageUrl: imageUrl,
        icon: media is Audio ? JwIcons.headphones__simple : JwIcons.video,
        width: imageSize,
        height: imageSize,
        fit: BoxFit.cover,
      ),
      imageOverlays: [
        // Durée (bandeau en haut à gauche, comme sur le rectangle)
        PositionedDirectional(
          top: 0,
          start: 0,
          child: Container(
            color: AppColors.black.withValues(alpha: 0.8),
            padding: const EdgeInsets.only(
              left: AppSpacing.s2,
              right: AppSpacing.s4,
              top: AppSpacing.s2,
              bottom: AppSpacing.s2,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                media is Audio
                    ? const Icon(
                        JwIcons.headphones__simple,
                        size: 8,
                        color: AppColors.white,
                      )
                    : const Icon(
                        Icons.play_arrow,
                        size: 8,
                        color: AppColors.white,
                      ),
                const SizedBox(width: AppSpacing.s5),
                Text(
                  formatDuration(media.duration),
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 10.5,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
        ),
        // Indicateur de note : dans son propre Builder, pour que seule cette pastille (et non toute
        // la ligne) se reconstruise quand les notes changent.
        Builder(builder: rectangle.buildNoteIndicator),
      ],
      textChildren: [
        // Catégorie : même place et même style que le contextTitle des articles.
        if (category.isNotEmpty)
          Text(
            category.toUpperCase(),
            style: TextStyle(color: subtitleColor, fontSize: 12),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        const SizedBox(height: AppSpacing.s4),
        Text(
          media.title,
          style: TextStyle(
            height: 1.1,
            fontSize: 16.5, // même taille que le titre des articles
            color: isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        if (ago.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s4),
          Text(ago, style: TextStyle(color: subtitleColor, fontSize: 11)),
        ],
      ],
      overlays: [rectangle.buildPopupMenu(context, greyColor)],
      actions: [
        rectangle.buildDynamicButton(greyColor, showSizeLabel: false),
      ],
      bottomOverlays: [
        rectangle.buildProgressBar(imageSize + 15, greyColor),
      ],
      onTap: onTap ?? () => media.showPlayer(context),
    );
  }
}

/// Étoile et marque-page d'une nouveauté déjà en favori ou marquée.
class _NewsMarks extends StatelessWidget {
  const _NewsMarks({required this.publication, required this.row, required this.color});

  /// Ligne « publication entière » : son favori est celui de la publication.
  final Publication? publication;
  final Map<String, dynamic>? row;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        AppDataService().favorites,
        AppDataService().bookmarksVersion,
        if (publication != null) publication!.isFavoriteNotifier,
      ]),
      builder: (context, _) {
        final document = publication == null ? row : null;
        final favorite = publication?.isFavoriteNotifier.value ??
            (document != null && UserdataDatabase().isDocumentRowFavorite(document));
        return FutureBuilder<List<Map<String, dynamic>>>(
          future: document == null
              ? null
              : UserdataDatabase().getBookmarksFromDocumentId(document['DocumentId'] as int, document['MepsLanguage'] as int),
          builder: (context, bookmarks) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (favorite) ...[const SizedBox(width: AppSpacing.s8), Icon(JwIcons.star__fill, size: 14, color: color)],
              if (bookmarks.data?.isNotEmpty ?? false) ...[const SizedBox(width: AppSpacing.s8), Icon(JwIcons.bookmark__fill, size: 14, color: color)],
            ],
          ),
        );
      },
    );
  }
}
