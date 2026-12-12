import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:sqflite/sqflite.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/data/services/app_data_service.dart';

void refreshPublicTalks() {
  String keySymbol = 'S-34';
  String mepsLanguageSymbol = EverarySettings().workshipLanguage.value.symbol;

  AppDataService().publicTalkPub.value = PublicationRepository().getPublicationWithSymbol(keySymbol, 0, mepsLanguageSymbol);
}

// Variable globale ou dans ton service pour suivre la dernière date demandée
DateTime? _lastRequestedDate;

/// Semaine pour laquelle AppDataService().midweekMeeting / weekendMeeting sont actuellement chargés
/// (la page Réunions peut afficher une autre semaine que la semaine en cours).
DateTime? get lastRequestedMeetingsDate => _lastRequestedDate;

// Clé (publications + jour) de la dernière récupération COMPLÈTE : évite de refaire
// les mêmes requêtes quand la page Culte s'ouvre après le préchargement.
String? _lastLoadedKey;

Future<void> refreshMeetingsPubs({List<Publication>? pubs, DateTime? date}) async {
  final targetDate = date ?? DateTime.now();

  Publication? midweekMeetingPub = pubs?.firstWhereOrNull((pub) => pub.keySymbol.contains('mwb'));
  Publication? weekendMeetingPub = pubs?.firstWhereOrNull((pub) => pub.keySymbol.contains(RegExp(r'(?<!m)w')));

  final String key = '${midweekMeetingPub?.getUniqueKey()}:${midweekMeetingPub?.isDownloadedNotifier.value}|'
      '${weekendMeetingPub?.getUniqueKey()}:${weekendMeetingPub?.isDownloadedNotifier.value}|'
      '${DateFormat('yyyyMMdd').format(targetDate)}';
  final bool alreadyLoaded = key == _lastLoadedKey &&
      (midweekMeetingPub == null || !midweekMeetingPub.isDownloadedNotifier.value || AppDataService().midweekMeeting.value != null) &&
      (weekendMeetingPub == null || !weekendMeetingPub.isDownloadedNotifier.value || AppDataService().weekendMeeting.value != null);
  if (alreadyLoaded) return;

  _lastRequestedDate = targetDate; // On enregistre la date de cette requête

  // On met à jour les pubs immédiatement
  AppDataService().midweekMeetingPub.value = midweekMeetingPub;
  AppDataService().weekendMeetingPub.value = weekendMeetingPub;

  // Les deux réunions sont récupérées EN PARALLÈLE (avant : l'une après l'autre,
  // donc le 2e spinner attendait la fin du 1er).
  Future<void> loadMidweek() async {
    if (midweekMeetingPub == null) return;
    if (midweekMeetingPub.isDownloadedNotifier.value) {
      final data = await fetchMidWeekMeeting(midweekMeetingPub, targetDate);

      // VERIFICATION : Est-ce qu'on est toujours sur la même semaine ?
      if (_lastRequestedDate == targetDate) {
        AppDataService().midweekMeeting.value = data;
        midweekMeetingPub.fetchMedias();
      }
    } else {
      AppDataService().midweekMeeting.value = null;
      // Ajout d'un listener unique pour quand le téléchargement finit
      late VoidCallback l;
      final pub = midweekMeetingPub;
      l = () {
        pub.isDownloadedNotifier.removeListener(l);
        refreshMeetingsPubs(pubs: pubs, date: targetDate);
      };
      pub.isDownloadedNotifier.addListener(l);
    }
  }

  Future<void> loadWeekend() async {
    if (weekendMeetingPub == null) return;
    if (weekendMeetingPub.isDownloadedNotifier.value) {
      final data = await fetchWeekendMeeting(weekendMeetingPub, targetDate);

      if (_lastRequestedDate == targetDate) {
        AppDataService().weekendMeeting.value = data;
        weekendMeetingPub.fetchMedias();
      }
    }
    else {
      AppDataService().weekendMeeting.value = null;
      late VoidCallback l;
      final pub = weekendMeetingPub;
      l = () {
        pub.isDownloadedNotifier.removeListener(l);
        refreshMeetingsPubs(pubs: pubs, date: targetDate);
      };
      pub.isDownloadedNotifier.addListener(l);
    }
  }

  await Future.wait([loadMidweek(), loadWeekend()]);

  // Récupération complète pour cette semaine : la prochaine demande identique sera ignorée.
  if (_lastRequestedDate == targetDate) _lastLoadedKey = key;
}

Future<Map<String, dynamic>?> fetchMidWeekMeeting(Publication? publication, DateTime dateOfMeetings) async {
  if (publication == null || !publication.isDownloadedNotifier.value) return null;

  Database? db;
  try {
    // singleInstance: false permet d'ouvrir plusieurs connexions indépendantes sans conflit
    db = await openDatabase(publication.databasePath!, readOnly: true, singleInstance: false);
    String weekRange = DateFormat('yyyyMMdd').format(dateOfMeetings);

    final List<Map<String, dynamic>> result = await db.rawQuery('''
      SELECT Document.MepsDocumentId, Document.Title, Document.Subtitle, Multimedia.FilePath
      FROM Document
      LEFT JOIN DatedText ON DatedText.DocumentId = Document.DocumentId
      LEFT JOIN DocumentMultimedia ON DocumentMultimedia.DocumentId = Document.DocumentId
      LEFT JOIN Multimedia ON Multimedia.MultimediaId = DocumentMultimedia.MultimediaId
      WHERE Multimedia.CategoryType = ? AND DatedText.FirstDateOffset <= ? AND DatedText.LastDateOffset >= ?
      ORDER BY Multimedia.MultimediaId
      LIMIT 1
    ''', [9, weekRange, weekRange]);

    return result.isNotEmpty ? result.first : null;
  } 
  catch (e) {
    AppLogger.logger.e('Erreur SQL Midweek', error: e);
    return null;
  } 
  finally {
    await db?.close();
  }
}

Future<Map<String, dynamic>?> fetchWeekendMeeting(Publication? publication, DateTime dateOfMeetings) async {
  if (publication == null || !publication.isDownloadedNotifier.value) return null;

  Database? db;
  try {
    db = await openDatabase(publication.databasePath!, readOnly: true, singleInstance: false);
    String weekRange = DateFormat('yyyyMMdd').format(dateOfMeetings);

    final List<Map<String, dynamic>> result = await db.rawQuery('''
        SELECT doc.MepsDocumentId, doc.Title, doc.ContextTitle, m.FilePath
        FROM DatedText d
        JOIN DocumentInternalLink dil
            ON d.DocumentId = dil.DocumentId
           AND (
                d.BeginParagraphOrdinal = dil.BeginParagraphOrdinal
                OR d.BeginParagraphOrdinal = dil.EndParagraphOrdinal
                OR d.EndParagraphOrdinal = dil.BeginParagraphOrdinal
                OR d.EndParagraphOrdinal = dil.EndParagraphOrdinal
           )
        JOIN InternalLink il ON dil.InternalLinkId = il.InternalLinkId
        JOIN Document doc ON il.MepsDocumentId = doc.MepsDocumentId
        LEFT JOIN DocumentMultimedia dm ON dm.DocumentId = doc.DocumentId
        LEFT JOIN Multimedia m ON m.MultimediaId = dm.MultimediaId
        WHERE m.CategoryType = ? AND d.FirstDateOffset <= ? AND d.LastDateOffset >= ?
        ORDER BY d.FirstDateOffset DESC
      ''', [9, weekRange, weekRange]);

    if (result.isEmpty) return null;

    // Certaines semaines, la jointure remonte aussi un document "générique"
    // (couverture / page de titre : "Édition d'étude", titre de la revue...)
    // au lieu de l'article d'étude. On l'écarte tant qu'un vrai article existe.
    final Set<String> genericTitles = {
      publication.title,
      publication.issueTitle,
      publication.coverTitle,
      publication.shortTitle,
    }.map((t) => t.trim().toLowerCase()).where((t) => t.isNotEmpty).toSet();

    for (final row in result) {
      final title = (row['Title'] ?? '').toString().trim().toLowerCase();
      if (title.isNotEmpty && !genericTitles.contains(title)) return row;
    }
    return result.first;
  } 
  catch (e) {
    AppLogger.logger.e('Erreur SQL Weekend', error: e);
    return null;
  } 
  finally {
    await db?.close();
  }
}