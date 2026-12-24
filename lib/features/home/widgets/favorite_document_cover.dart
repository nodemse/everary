import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/shared/actions/favorite_document_actions.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';

/// Vignette d'un document favori :
///  - publication téléchargée : l'image du DOCUMENT (si elle existe), sinon la couverture de la publication ;
///  - publication non téléchargée : la couverture de la publication (catalogue) ;
///  - publication inconnue : la même icône que sur la page d'une publication sans image.
class FavoriteDocumentCover extends StatefulWidget {
  final Map item;
  final double width;
  final double height;

  const FavoriteDocumentCover({super.key, required this.item, required this.width, required this.height});

  @override
  State<FavoriteDocumentCover> createState() => _FavoriteDocumentCoverState();
}

/// Chemins d'images de documents déjà résolus (clé : base + id du document). `null` = pas d'image de document.
final Map<String, String?> _documentImageCache = {};

/// Chemin complet de l'image propre au document [docId] (publication téléchargée), SANS ouvrir la publication.
/// `null` si la publication n'est pas téléchargée ou si le document n'a pas d'image.
Future<String?> resolveDocumentImagePath(Publication pub, int docId) async {
  if (!pub.isDownloadedNotifier.value) return null;
  final String? dbPath = pub.databasePath;
  if (dbPath == null) return null;

  String? relative;
  final String key = '$dbPath|$docId';
  if (_documentImageCache.containsKey(key)) {
    relative = _documentImageCache[key];
  } else {
    // 1) La publication est déjà ouverte : on réutilise ses documents
    try {
      relative = pub.documentsManager?.getDocumentFromMepsDocumentId(docId).imagePath;
    } catch (_) {/* pas encore chargé */}
    // 2) Sinon : requête légère, en lecture seule, directement sur la base de la publication
    if (relative == null) {
      Database? db;
      try {
        db = await openReadOnlyDatabase(dbPath, singleInstance: false);
        final rows = await db.rawQuery(
          '''
          SELECT MAX(m.FilePath) AS FilePath
          FROM Document d
          LEFT JOIN DocumentMultimedia dm
            ON dm.DocumentId = d.DocumentId AND dm.BeginParagraphOrdinal IS NULL AND dm.EndParagraphOrdinal IS NULL
          LEFT JOIN Multimedia m ON dm.MultimediaId = m.MultimediaId
          WHERE d.MepsDocumentId = ?
          ''',
          [docId],
        );
        if (rows.isNotEmpty) relative = rows.first['FilePath'] as String?;
      } catch (_) {
        // base sans table Multimedia, etc.
      } finally {
        try { await db?.close(); } catch (_) {/* déjà fermée */}
      }
    }
    _documentImageCache[key] = relative;
  }

  if (relative == null || relative.isEmpty) return null;
  final String full = pub.getFullPath(relative);
  if (full.isEmpty || !File(full).existsSync()) return null;
  return full;
}

class _FavoriteDocumentCoverState extends State<FavoriteDocumentCover> {
  double get width => widget.width;
  double get height => widget.height;
  Map get item => widget.item;

  /// Chemin de l'image du document, résolu SANS ouvrir la publication (avant, l'image n'apparaissait qu'après
  /// avoir ouvert la publication, car seul son DocumentsManager la connaissait).
  String? _documentImage;

  @override
  void initState() {
    super.initState();
    _resolveDocumentImage();
  }

  @override
  void didUpdateWidget(covariant FavoriteDocumentCover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item['DocumentId'] != widget.item['DocumentId'] ||
        oldWidget.item['KeySymbol'] != widget.item['KeySymbol'] ||
        oldWidget.item['MepsLanguage'] != widget.item['MepsLanguage']) {
      _documentImage = null;
      _resolveDocumentImage();
    }
  }

  Publication? _publication() => PublicationRepository().getPublicationWithMepsLanguageId(
        item['KeySymbol'] ?? '',
        item['IssueTagNumber'] ?? 0,
        item['MepsLanguage'] ?? 0,
      );

  Future<void> _resolveDocumentImage() async {
    final Publication? pub = _publication();
    final int? docId = item['DocumentId'] as int?;
    if (pub == null || docId == null) return;
    // Chapitre de la Bible : pas d'image propre au chapitre, on garde la couverture
    if (item['BookNumber'] != null && item['ChapterNumber'] != null) return;
    final String? full = await resolveDocumentImagePath(pub, docId);
    if (full == null || !mounted) return;
    setState(() => _documentImage = full);
  }

  @override
  Widget build(BuildContext context) {
    final Publication? pub = _publication();

    // Image enregistrée à l'ajout (article de « Nouveautés »)
    final String? savedImage = favoriteImageUrl(item);
    if (savedImage != null && (pub == null || !pub.isDownloadedNotifier.value)) {
      return ImageCachedWidget(imageUrl: savedImage, icon: JwIcons.document_text, width: width, height: height);
    }

    if (pub == null) {
      final bool isDark = Theme.of(context).brightness == Brightness.dark;
      return Container(
        width: width,
        height: height,
        color: isDark ? AppColors.grey4F4F4F : AppColors.grey8E8E8E,
        child: const Center(child: Icon(JwIcons.document_text, size: 40, color: AppColors.white)),
      );
    }

    // Publication téléchargée : l'image du document lui-même (dès l'affichage, sans ouvrir la publication)
    final String? path = _documentImage;
    if (path != null) {
      return SizedBox(
        width: width,
        height: height,
        child: Image.file(File(path), fit: BoxFit.cover, errorBuilder: (_, _, _) => _publicationCover(pub)),
      );
    }

    return _publicationCover(pub);
  }

  Widget _publicationCover(Publication pub) {
    return ImageCachedWidget(
      imageUrl: pub.imageSqr ?? pub.networkImageSqr,
      icon: pub.category.icon,
      width: width,
      height: height,
    );
  }
}
