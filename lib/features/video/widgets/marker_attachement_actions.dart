import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/data/models/media/video.dart' as v;
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/features/document/models/multimedia.dart';
import 'package:everary/features/document/models/video_marker.dart';
import 'package:everary/features/document/pages/sign_language_document_page.dart';
import 'package:everary/features/image/pages/full_screen_image_page.dart';
import 'package:everary/shared/actions/page_navigation.dart';

/// Bible de la langue de la publication (sinon la première Bible disponible).
Publication? _bibleForPublication(Publication publication) {
  final repository = PublicationRepository();
  final bibles = repository.getAllBibles();
  return bibles.firstWhereOrNull((b) => b.mepsLanguage.languageId == publication.mepsLanguage.languageId) ??
      repository.getOrderBibles().firstOrNull ??
      bibles.firstOrNull;
}

/// Ouvre la page langue des signes d'un extrait.
/// Tout est résolu AVANT la transition (pas d'écran de chargement qui se referme),
/// et internet n'est exigé que si la vidéo n'est pas téléchargée (comme Video.showPlayer).
Future<void> showPageSignLanguageExtract(
  BuildContext context, {
  required Publication publication,
  required int mepsDocumentId,
  int? bookNumber,
  int? chapterNumber,
  required MarkerAttachment extract,
}) async {
  final bool isBible = bookNumber != null && chapterNumber != null;

  SignLanguageVideoInfo? info;
  v.Video? video;

  final dm = publication.documentsManager;
  if (dm != null) {
    final int index = isBible
        ? dm.getIndexFromBookNumberAndChapterNumber(bookNumber, chapterNumber)
        : dm.getIndexFromMepsDocumentId(mepsDocumentId);

    if (index >= 0) {
      try {
        // Marqueurs de l'extrait : jwpub si la publication est téléchargée, sinon l'API en ligne
        final markers = await SignLanguageRepository.loadExtractMarkers(publication, extract);
        info = SignLanguageVideoInfo.fromExtract(publication, dm.getDocumentAt(index), extract, markers: markers);
        if (info.multimedia.isNotEmpty) {
          video = await SignLanguageRepository.resolveVideo(
            publication,
            info.multimedia,
            title: info.displayTitle ?? info.label,
            duration: info.totalDuration,
          );
        }
      } catch (e) {
        debugPrint('Résolution de l\'extrait impossible : $e');
      }
    }
  }

  if (!context.mounted) return;

  if (video != null && !video.isDownloadedNotifier.value) {
    if (!await hasInternetConnection(context: context, type: 'stream')) return;
    if (!context.mounted) return;
  }

  await showPage(SignLanguageDocumentPage(
    publication: publication,
    mepsDocumentId: mepsDocumentId,
    bookNumber: bookNumber,
    chapterNumber: chapterNumber,
    extract: extract,
    preloadedInfo: info,
    preloadedVideo: video,
  ));
}

/// Action d'un élément rattaché à un marqueur (extrait, citation, image / vidéo).
/// Partagée par la page langue des signes et le panneau des marqueurs du lecteur de playlist.
/// [pause] met en pause la vidéo en cours avant d'ouvrir l'élément.
Future<void> openMarkerAttachment(
  BuildContext context, {
  required Publication publication,
  required SignLanguageVideoInfo info,
  required MarkerAttachment attachment,
  required Future<void> Function() pause,
}) async {
  switch (attachment.kind) {
    // Citation : ouvre le chapitre de la Bible (la vidéo du chapitre au bon verset en langue des signes,
    // le texte si le verset n'a pas de marqueur)
    case MarkerAttachmentKind.citation:
      final first = attachment.first;
      final last = attachment.last;
      final bible = _bibleForPublication(publication);
      if (first == null || last == null || bible == null || !context.mounted) return;

      await pause();
      if (!context.mounted) return;
      await showChapterView(
        context,
        bible.keySymbol,
        bible.mepsLanguage.languageId,
        first.book,
        first.chapter,
        lastBookNumber: last.book,
        lastChapterNumber: last.chapter,
        firstVerseNumber: first.verse,
        lastVerseNumber: last.verse,
      );
      break;

    // Extrait : le média de l'extrait s'ouvre dans une page langue des signes (ses marqueurs)
    case MarkerAttachmentKind.extract:
      if (!attachment.isPlayableExtract) return;
      await pause();
      if (!context.mounted) return;

      final document = info.document;
      await showPageSignLanguageExtract(
        context,
        publication: publication,
        mepsDocumentId: document.mepsDocumentId,
        bookNumber: document.isBibleChapter() ? document.bookNumber : null,
        chapterNumber: document.isBibleChapter() ? document.chapterNumberBible : null,
        extract: attachment,
      );
      break;

    case MarkerAttachmentKind.multimedia:
      final media = attachment.media;
      if (media == null) return;

      if (attachment.isVideo) {
        await pause();
        if (!context.mounted) return;
        final v.Video video = await SignLanguageRepository.resolveVideo(publication, media);
        if (!context.mounted) return;
        await video.showPlayer(context);
      } else if (attachment.isImage) {
        final List<Multimedia> images = [];
        for (final m in info.markers) {
          for (final a in m.attachments) {
            if (a.kind == MarkerAttachmentKind.multimedia && a.isImage && a.media != null) {
              final image = Multimedia.fromMap(a.media!);
              if (!images.any((e) => e.id == image.id)) images.add(image);
            }
          }
        }
        final selected = Multimedia.fromMap(media);
        final Multimedia current = images.firstWhere((e) => e.id == selected.id, orElse: () => selected);
        if (!images.contains(current)) images.add(current);

        await pause();
        if (!context.mounted) return;
        await showPage(FullScreenImagePage(publication: publication, multimedias: images, multimedia: current));
      }
      break;
  }
}