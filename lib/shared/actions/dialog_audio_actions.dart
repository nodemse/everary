import 'package:collection/collection.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/features/audio/controllers/media_player.dart';
import 'package:everary/shared/actions/audio_actions.dart';
import 'package:flutter/widgets.dart';
import 'package:webview_plus/webview_plus.dart';

/// Résultat de la recherche de l'audio d'un extrait ou d'un verset affiché dans un dialog.
class _DialogAudio {
  final Publication publication;
  final int index;
  final Duration start;
  final Duration? end;

  _DialogAudio(this.publication, this.index, this.start, this.end);
}

int? _asInt(dynamic v) => v is int ? v : int.tryParse('${v ?? ''}');

/// Cherche l'audio qui correspond à un extrait de publication ou à des versets (données du dialog).
/// Retourne `null` s'il n'existe pas d'audio (ou pas de marqueurs) pour cette partie.
Future<_DialogAudio?> _findDialogAudio(Map item) async {
  final String keySymbol = '${item['keySymbol'] ?? ''}';
  final int? languageId = _asInt(item['mepsLanguageId']);
  if (keySymbol.isEmpty || languageId == null) return null;

  final pub = PublicationRepository().getPublicationWithMepsLanguageId(
    keySymbol,
    _asInt(item['issueTagNumber']) ?? 0,
    languageId,
  );
  if (pub == null) return null;

  // Les audios (avec leurs marqueurs) viennent de pub-media : requête faite seulement maintenant.
  if (pub.audiosNotifier.value.isEmpty) await pub.fetchMedias();
  final audios = pub.audiosNotifier.value;
  if (audios.isEmpty) return null;

  final int? book = _asInt(item['bookNumber']);
  final int? chapter = _asInt(item['chapterNumber']);
  final int? docId = _asInt(item['mepsDocumentId']);

  Audio? audio;
  Duration? start;
  Duration? end;

  if (book != null && chapter != null) {
    // Versets de la Bible : plusieurs versets (voire plusieurs chapitres) possibles. L'audio est un fichier par
    // chapitre : on prend le premier chapitre du passage qui a un audio avec des marqueurs sur les versets
    // demandés (même si l'audio n'existe que pour une partie du passage).
    final int lastChapter = _asInt(item['lastChapterNumber']) ?? chapter;
    final int first = _asInt(item['firstVerseNumber']) ?? 1;
    final int? lastVerse = _asInt(item['lastVerseNumber']);

    for (int c = chapter; c <= lastChapter && audio == null; c++) {
      final candidate = audios.firstWhereOrNull((a) => a.bookNumber == book && a.track == c);
      if (candidate == null || candidate.markers.isEmpty) continue;

      // Bornes de versets pour ce chapitre : 1er chapitre = depuis le 1er verset ; dernier = jusqu'au dernier verset
      final int from = c == chapter ? first : 1;
      final int to = c == lastChapter ? (lastVerse ?? (c == chapter ? from : 1 << 30)) : 1 << 30;
      final inRange = candidate.markers.where((m) => m.verseNumber != null && m.verseNumber! >= from && m.verseNumber! <= to).toList();
      if (inRange.isEmpty) continue;

      audio = candidate;
      start = inRange.map((m) => m.startDuration).reduce((a, b) => a < b ? a : b);
      end = inRange.map((m) => m.endDuration).reduce((a, b) => a > b ? a : b);
    }
    if (audio == null) return null;
  } else if (docId != null) {
    audio = audios.firstWhereOrNull((a) => a.documentId == docId);
    if (audio == null) return null;

    final int? startP = _asInt(item['startParagraphId']);
    final int? endP = _asInt(item['endParagraphId']);
    if (startP == null && endP == null) {
      // Document entier
      start = Duration.zero;
    } else {
      final inRange = audio.markers.where((m) {
        final id = m.mepsParagraphId;
        return id != null && (startP == null || id >= startP) && (endP == null || id <= endP);
      }).toList();
      if (inRange.isEmpty) return null;
      start = inRange.map((m) => m.startDuration).reduce((a, b) => a < b ? a : b);
      end = inRange.map((m) => m.endDuration).reduce((a, b) => a > b ? a : b);
    }
  } else {
    return null;
  }

  return _DialogAudio(pub, audios.indexOf(audio), start!, end);
}

/// Handlers JS des dialogs d'extraits et de versets :
/// - `findDialogAudio` : vrai s'il existe un audio pour cette partie (l'icône casque n'apparaît qu'alors) ;
/// - `playDialogAudio` : lance l'audio à la bonne position, en pause à la fin de l'extrait.
void registerDialogAudioHandlers(WebviewPlusController controller, BuildContext Function() contextGetter) {
  controller.addJavaScriptHandler(
    handlerName: 'findDialogAudio',
    callback: (args) async {
      try {
        if (args.isEmpty || args[0] is! Map) return false;
        return await _findDialogAudio(args[0] as Map) != null;
      } catch (e) {
        AppLogger.logger.w('findDialogAudio : $e');
        return false;
      }
    },
  );

  controller.addJavaScriptHandler(
    handlerName: 'playDialogAudio',
    callback: (args) async {
      try {
        if (args.isEmpty || args[0] is! Map) return;
        final found = await _findDialogAudio(args[0] as Map);
        if (found == null || found.index < 0) return;
        final context = contextGetter();
        if (!context.mounted) return;
        showAudioPlayerPublicationLink(context, found.publication, found.index, start: found.start, end: found.end);
      } catch (e) {
        AppLogger.logger.e('playDialogAudio : $e');
      }
    },
  );
}
