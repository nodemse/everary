import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/foundation.dart' show compute;
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';

import 'package:html/parser.dart' as html_parser;
import 'package:intl/intl.dart';
import 'package:everary/data/jwpub/jwpub_decode.dart';
import 'package:sqflite/sqflite.dart';

import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/services/app_data_service.dart';

Future<Map<String, dynamic>?> getDatedDocumentForToday(Publication publication) async {
  final manager = publication.datedTextManager;

  Database db;
  bool shouldClose = false;

  if (manager != null && manager.isReady) {
    // La connexion partagée est rouverte si elle a été fermée (avant, ce test
    // était fait APRÈS avoir utilisé la base fermée).
    if (!manager.database.isOpen) {
      manager.database = await openReadOnlyDatabase(publication.databasePath!, singleInstance: false);
    }
    db = manager.database;
  }
  else {
    db = await openReadOnlyDatabase(publication.databasePath!, singleInstance: false);
    shouldClose = true;
  }

  try {
    String today = DateFormat('yyyyMMdd').format(DateTime.now());

    List<Map<String, dynamic>> response = await db.rawQuery('''
        SELECT 
          D.Content,
          DP.ParagraphIndex,
          DP.BeginPosition,
          DP.EndPosition
      
      FROM DatedText DT
      JOIN DocumentParagraph DP
          ON DP.DocumentId = DT.DocumentId
          AND DP.ParagraphIndex = ((DT.BeginParagraphOrdinal + DT.EndParagraphOrdinal) / 2)
      JOIN Document D
          ON D.DocumentId = DT.DocumentId    
      
      WHERE DT.FirstDateOffset <= ? AND DT.LastDateOffset >= ?;
      ''', [today, today]);

    // firstOrNull : avant, `response.first` levait une exception si aucun texte pour aujourd'hui.
    return response.firstOrNull;
  }
  finally {
    if (shouldClose) await db.close();
  }
}

/// Textes des [days] prochains jours (aujourd'hui compris), tels que le widget de l'écran d'accueil les affiche :
/// clé `yyyyMMdd` → texte. Les jours sans texte dans la publication sont simplement absents.
///
/// Sert à ce que le widget change tout seul à minuit, SANS ouvrir l'app (il choisit le texte de la date du jour dans
/// ce lot). Lecture hors ligne dans la base de la publication, déchiffrement dans un isolate.
Future<Map<String, String>> fetchDailyTextsAhead(Publication publication, {int days = 14}) async {
  if (!publication.isDownloadedNotifier.value || publication.databasePath == null || publication.hash == null) {
    return {};
  }

  // Connexion dédiée : la connexion partagée du datedTextManager peut être fermée par ailleurs
  // (changement de jour, fermeture de la publication…) pendant la boucle → `database_closed`.
  // singleInstance: false est indispensable : sinon sqflite renvoie la MÊME instance native que celle du manager
  // (même chemin), et sa fermeture ailleurs ferme aussi la nôtre.
  final Database db = await openReadOnlyDatabase(publication.databasePath!, singleInstance: false);
  const bool shouldClose = true;

  try {
    final DateTime now = DateTime.now();
    final Map<String, List<Object>> jobs = {};
    for (int i = 0; i < days; i++) {
      final String day = DateFormat('yyyyMMdd').format(DateTime(now.year, now.month, now.day + i));
      final rows = await db.rawQuery('''
          SELECT D.Content, DP.BeginPosition, DP.EndPosition
          FROM DatedText DT
          JOIN DocumentParagraph DP
              ON DP.DocumentId = DT.DocumentId
              AND DP.ParagraphIndex = ((DT.BeginParagraphOrdinal + DT.EndParagraphOrdinal) / 2)
          JOIN Document D
              ON D.DocumentId = DT.DocumentId
          WHERE DT.FirstDateOffset <= ? AND DT.LastDateOffset >= ?;
          ''', [day, day]);
      final row = rows.firstOrNull;
      if (row == null || row['Content'] == null || row['BeginPosition'] == null || row['EndPosition'] == null) continue;
      jobs[day] = <Object>[row['Content'] as Uint8List, publication.hash!, row['BeginPosition'] as int, row['EndPosition'] as int];
    }
    if (jobs.isEmpty) return {};
    return await compute(_extractParagraphTexts, jobs);
  } finally {
    if (shouldClose) await db.close();
  }
}

/// Exécuté dans un isolate : n'utilise aucun singleton de l'app.
Map<String, String> _extractParagraphTexts(Map<String, List<Object>> jobs) =>
    {for (final e in jobs.entries) e.key: _extractParagraphText(e.value)};

Future<void> fetchVerseOfTheDay(Publication pub) async {
  // 2) Attendre la fin du téléchargement
  if (!pub.isDownloadedNotifier.value) {
    late VoidCallback listener;

    listener = () async {
      if (pub.isDownloadedNotifier.value) {
        pub.isDownloadedNotifier.removeListener(listener);
        await fetchVerseOfTheDay(pub); // relance propre
      }
    };

    pub.isDownloadedNotifier.addListener(listener);
    return;
  }

  final document = await getDatedDocumentForToday(pub);

  final beginPosition = document?['BeginPosition'];
  final endPosition = document?['EndPosition'];

  if (beginPosition != null && endPosition != null) {
    // Déchiffrement + décompression + parsing HTML dans un isolate : sur le
    // thread UI ils bloquaient le démarrage (et donc l'animation de l'accueil).
    final paragraphText = await compute(_extractParagraphText, <Object>[
      document!['Content'] as Uint8List,
      pub.hash!,
      beginPosition as int,
      endPosition as int,
    ]);

    // 3) Texte = mis dans le second ValueNotifier + cache pour le prochain lancement
    AppDataService().dailyTextHtml.value = paragraphText;
    saveDailyTextCache(paragraphText);

  }
}

/// Exécuté dans un isolate : n'utilise aucun singleton de l'app.
String _extractParagraphText(List<Object> args) {
  final documentBlob = decodeBlobParagraph(args[0] as Uint8List, args[1] as String);
  final paragraphBlob = documentBlob.sublist(args[2] as int, args[3] as int);
  final paragraphHtml = utf8.decode(paragraphBlob);
  return html_parser.parse(paragraphHtml).body?.text ?? '';
}

// ─────────────────────────────────────────────
//  Cache du texte du jour : affiché dès la 1re frame au lancement suivant
// ─────────────────────────────────────────────

String _dailyTextCacheKey() {
  final String today = DateFormat('yyyyMMdd').format(DateTime.now());
  return '$today|${EverarySettings().dailyTextLanguage.value.symbol}';
}

/// Texte du jour mémorisé pour AUJOURD'HUI et la langue courante, sinon ''.
String loadDailyTextCache() {
  try {
    final prefs = AppSharedPreferences().sharedPreferences;
    if (prefs.getString('dailyTextCacheKey') != _dailyTextCacheKey()) return '';
    return prefs.getString('dailyTextCacheValue') ?? '';
  } catch (_) {
    return '';
  }
}

/// Efface le texte mémorisé (la langue choisie n'a pas de texte du jour).
void clearDailyTextCache() {
  try {
    final prefs = AppSharedPreferences().sharedPreferences;
    prefs.remove('dailyTextCacheKey');
    prefs.remove('dailyTextCacheValue');
  } catch (_) {}
}

void saveDailyTextCache(String text) {
  try {
    final prefs = AppSharedPreferences().sharedPreferences;
    prefs.setString('dailyTextCacheKey', _dailyTextCacheKey());
    prefs.setString('dailyTextCacheValue', text);
  } catch (_) {}
}
