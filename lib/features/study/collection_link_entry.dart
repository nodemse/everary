import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/features/home/widgets/favorite_document_cover.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/features/library/widgets/rectangle_media_item_item.dart';
import 'package:everary/features/study/media_picker.dart';
import 'package:everary/features/library/widgets/rectangle_publication_item.dart';
import 'package:everary/shared/widgets/document_tile.dart';
import 'package:everary/shared/widgets/item_menu.dart';

/// Lien d'une collection affiché comme dans les menus de l'application (publication, document, vidéo).
/// Tant qu'il n'est pas reconnu, [fallback] est affiché.
class CollectionLinkEntry extends StatefulWidget {
  const CollectionLinkEntry({super.key, required this.url, required this.title, required this.menu, required this.fallback});

  final String url;
  final String title;

  /// Entrées de la collection (retirer, programmer), ajoutées au menu de l'élément.
  final List<PopupMenuEntry> menu;
  final Widget fallback;

  @override
  State<CollectionLinkEntry> createState() => _CollectionLinkEntryState();
}

class _CollectionLinkEntryState extends State<CollectionLinkEntry> {
  late Future<Widget?> _item = _resolve(widget.url);

  @override
  void didUpdateWidget(covariant CollectionLinkEntry oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) _item = _resolve(widget.url);
  }

  Future<Widget?> _resolve(String url) async {
    try {
      final uri = Uri.parse(url);
      if (uri.scheme == 'jwpub') {
        final s = uri.pathSegments;
        switch (uri.host) {
          case 'd':
            return await _document(int.parse(s[1]), int.parse(s[0]));
          case 'p':
            final publication = PublicationRepository().getAllPublications().firstWhereOrNull(
              (p) => p.keySymbol == s[0] && p.mepsLanguage.languageId == int.parse(s[1]) && p.issueTagNumber == int.parse(s[2]),
            );
            return publication == null ? null : RectanglePublicationItem(publication: publication);
          case 'm':
            final track = int.parse(s[3]), document = int.parse(s[4]);
            final media = await MediatorDatabase().getMediaItem(
              keySymbol: s[1] == '_' ? null : s[1],
              track: track == 0 ? null : track,
              documentId: document == 0 ? null : document,
              issueTagNumber: int.parse(s[5]),
              mepsLanguage: int.parse(s[2]),
              isVideo: s[0] == 'v',
            );
            return media == null ? null : RectangleMediaItemItem(media: media);
        }
        return null;
      }

      final link = JwOrgUri.parse(url);
      if (link.isPublication) {
        final publication = await CatalogDatabase().searchPub(link.pub!, link.issue ?? 0, link.wtlocale);
        return publication == null ? null : RectanglePublicationItem(publication: publication);
      }
      if (link.isDocument) {
        final language = MepsLanguages.fromSymbol(link.wtlocale)?.languageId;
        return language == null ? null : await _document(link.docid!, language);
      }
      if (link.isMediaItem) {
        final media = await resolveMediaLink(link.lank!, link.wtlocale);
        return media == null ? null : RectangleMediaItemItem(media: media);
      }
    } catch (e) {
      AppLogger.logger.w('Lien de collection non reconnu : $url ($e)');
    }
    return null;
  }

  Future<Widget?> _document(int documentId, int language) async {
    final publication = await CatalogDatabase().searchPubFromMepsDocumentId(documentId, language);
    if (publication == null) return null;
    // La même vignette que sur les favoris : image du document si la publication est là
    final size = AppDimensions.menuItemHeight();
    return DocumentTile(
      publication: publication,
      mepsDocumentId: documentId,
      title: widget.title,
      cover: FavoriteDocumentCover(
        width: size,
        height: size,
        item: {
          'KeySymbol': publication.keySymbol,
          'IssueTagNumber': publication.issueTagNumber,
          'MepsLanguage': publication.mepsLanguage.languageId,
          'DocumentId': documentId,
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Widget?>(
      future: _item,
      builder: (context, snapshot) {
        final item = snapshot.data;
        if (item == null) return widget.fallback;
        return Padding(
          padding: const EdgeInsetsDirectional.only(start: 16, end: 12, top: 4, bottom: 4),
          child: ExtraMenuItems(items: widget.menu, child: item),
        );
      },
    );
  }
}
