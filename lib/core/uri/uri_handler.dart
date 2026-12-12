import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:everary/data/services/meetings_pubs_service.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/features/bible/pages/bible_chapter_page.dart';
import 'package:everary/shared/actions/page_navigation.dart';

Future<void> handleUri(JwOrgUri uri, {BuildContext? currentContext, bool openInCurrentContext = false}) async {
  final context = currentContext ?? GlobalKeyService.mainPageKey.currentContext;
  if (context == null) {
    AppLogger.logger.e('handleUri: UI non prête, lien ignoré: $uri');
    return;
  }

  try {
    if (uri.isPublication) {
      Publication? publication = await CatalogDatabase().searchPub(uri.pub!, uri.issue!, uri.wtlocale);
      if (publication != null) {
        if (!openInCurrentContext) {
          GlobalKeyService.mainPageKey.currentState!.changeNavBarIndex(0);
        }
        // showMenu ouvre directement le document pour une publication à document unique
        publication.showMenu(context);
      }
    }
    else if (uri.isDocument) {
      int? mepsLanguageId = MepsLanguages.fromSymbol(uri.wtlocale)?.languageId;
      if (mepsLanguageId == null) return;

      int? startParagraphId;
      int? endParagraphId;

      String? parStr = uri.par; // ex: "4" ou "4-6"

      if(parStr != null) {
        if (parStr.contains('-')) {
          final parts = parStr.split('-');
          startParagraphId = int.parse(parts[0]);
          endParagraphId = int.parse(parts[1]);
        } else {
          startParagraphId = int.parse(parStr);
          endParagraphId = startParagraphId;
        }
      }

      if (!openInCurrentContext) {
        GlobalKeyService.mainPageKey.currentState!.changeNavBarIndex(0);
      }

      showDocumentPage(
        context,
        uri.docid!,
        mepsLanguageId,
        startParagraphId: startParagraphId,
        endParagraphId: endParagraphId,
      );
    }
    else if (uri.isBibleBook) {
      Publication? biblePub = PublicationRepository().getLookUpBible();
      if (biblePub == null) return;

      if (!openInCurrentContext) {
        GlobalKeyService.mainPageKey.currentState!.changeNavBarIndex(1, goToFirstPage: true);
      }

      showPage(
          BibleChapterPage(
              bible: biblePub,
              book: uri.book!
          ));
    }
    else if (uri.isBibleChapter) {
      String bibleStr = uri.bible!; // ex: "01003015" ou "01003000-01003999"

      int bibleBook;
      int bibleChapter;
      int firstVerse;
      int lastVerse;

      if (bibleStr.contains('-')) {
        // Plage de versets
        final parts = bibleStr.split('-');
        final start = int.parse(parts[0]);
        final end = int.parse(parts[1]);

        bibleBook = start ~/ 1000000;
        bibleChapter = (start ~/ 1000) % 1000;
        firstVerse = start % 1000;
        lastVerse = end % 1000;
      }
      else {
        // Verset unique
        final value = int.parse(bibleStr);
        bibleBook = value ~/ 1000000;
        bibleChapter = (value ~/ 1000) % 1000;
        firstVerse = value % 1000;
        lastVerse = firstVerse;
      }

      Publication? biblePub = PublicationRepository().getLookUpBible();
      if (biblePub == null) return;

      if (!openInCurrentContext) {
        GlobalKeyService.mainPageKey.currentState!.changeNavBarIndex(1, goToFirstPage: true);
      }

      showPageBibleChapter(
        biblePub,
        bibleBook,
        bibleChapter,
        firstVerse: firstVerse,
        lastVerse: lastVerse,
      );
    }
    else if (uri.isMediaItem) {
      Duration startTime = Duration.zero;
      Duration? endTime;

      if (uri.ts != null && uri.ts!.isNotEmpty) {
        final parts = uri.ts!.split('-');
        
        if (parts.isNotEmpty) {
          startTime = JwOrgUri.parseDuration(parts[0]) ?? Duration.zero;
        }
        
        if (parts.length > 1) {
          // On parse la fin de l'intervalle ici
          endTime = JwOrgUri.parseDuration(parts[1]);
        }
      }

      Media? media = await MediatorDatabase().getMediaItemFromLank(uri.lank!, uri.wtlocale);

      if (media == null) return;

      if(media is Audio) {
        media.showPlayer(context, initialPosition: startTime);
      }
      else {
        if (!openInCurrentContext) {
          GlobalKeyService.mainPageKey.currentState!.changeNavBarIndex(0, goToFirstPage: true);
        }
        media.showPlayer(context, initialPosition: startTime);
      }
    }
    else if (uri.isDailyText) {
      final date = (uri.date == null || uri.date == 'today') ? DateTime.now() : DateTime.parse(uri.date!);

      List<Publication> dayPubs = await CatalogDatabase().getPublicationsForTheDay(EverarySettings().dailyTextLanguage.value, date: date);

      // Si Publication a un champ 'id' ou 'symbol' à tester
      Publication? dailyTextPub = dayPubs.firstWhereOrNull((p) => p.keySymbol.contains('es')); // ou p.symbol, p.title, etc.

      if (dailyTextPub == null) return;

      if (!openInCurrentContext) {
        GlobalKeyService.mainPageKey.currentState!.changeNavBarIndex(0, goToFirstPage: true);
      }
      showPageDailyText(dailyTextPub, date: date);
    }
    else if (uri.isMeetings) {
      final date = (uri.date == null) ? DateTime.now() : DateTime.parse(uri.date!);

      List<Publication> dayPubs = await CatalogDatabase().getPublicationsForTheDay(EverarySettings().dailyTextLanguage.value, date: date);

      refreshMeetingsPubs(pubs: dayPubs);
      GlobalKeyService.workShipKey.currentState!.refreshSelectedDay(date);

      if (!openInCurrentContext) {
        GlobalKeyService.mainPageKey.currentState!.changeNavBarIndex(3, goToFirstPage: true);
      }
    }
    else {
      // ouvrir le lien
      await launchUrl(Uri.parse(uri.toString()));
    }
  }
  catch (e) {
    AppLogger.logger.e('Erreur lors du traitement de l\'URI: $uri -> $e');
  }
}
