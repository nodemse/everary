import 'dart:convert';

import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

import 'package:everary/app/services/config/settings_service.dart';

/// Une définition individuelle (avec exemple éventuel).
class DictionaryDefinition {
  final String definition;
  final String? example;

  DictionaryDefinition({
    required this.definition,
    this.example,
  });
}

/// Un "sens" du mot pour une nature grammaticale donnée (nom, verbe, etc.)
class DictionaryMeaning {
  final String partOfSpeech;
  final List<DictionaryDefinition> definitions;

  DictionaryMeaning({
    required this.partOfSpeech,
    required this.definitions,
  });
}

/// Une entrée de dictionnaire : toutes les significations d'un mot pour
/// une langue donnée.
class DictionaryEntry {
  final String word;
  final String lang;         // Code de l'édition Wiktionary (ex: "fr")
  final String languageName; // Nom de la section langue (ex: "Français")
  final List<DictionaryMeaning> meanings;
  final String sourceUrl;

  DictionaryEntry({
    required this.word,
    required this.lang,
    required this.languageName,
    required this.meanings,
    required this.sourceUrl,
  });
}

class DictionaryApi {
  static final RegExp _headingTag = RegExp(r'^h([2-4])$');

  /// Récupère les définitions d'un mot depuis Wiktionary.
  static Future<List<DictionaryEntry>> getDefinition(String word) async {
    final cleanWord = word.trim();
    if (cleanWord.isEmpty) return [];

    final libraryLanguage = EverarySettings().libraryLanguage.value;
    final primaryLang =
        (libraryLanguage.primaryIetfCode ?? libraryLanguage.isoAlpha2Code ?? 'en').toLowerCase();
    final primaryLangName = libraryLanguage.vernacularName ?? libraryLanguage.englishName ?? '';

    // Ordre des éditions Wiktionary à consulter : langue principale, puis fr, puis en
    final wikisToTry = <String>{primaryLang, 'fr', 'en'};

    for (final wiki in wikisToTry) {
      final entries = await _fetchFromWiktionary(
        cleanWord, 
        wiki, 
        primaryLang: primaryLang,
        primaryLangName: primaryLangName,
      );
      if (entries.isNotEmpty) return entries;
    }

    return [];
  }

  static Future<List<DictionaryEntry>> _fetchFromWiktionary(
    String word,
    String wikiLang, {
    required String primaryLang,
    required String primaryLangName,
  }) async {
    final variants = <String>{word, word.toLowerCase()};

    for (final variant in variants) {
      try {
        final uri = Uri.https('$wikiLang.wiktionary.org', '/w/api.php', {
          'action': 'parse',
          'page': variant,
          'format': 'json',
          'formatversion': '2',
          'prop': 'text',
          'redirects': 'true',
        });

        // Wikimedia exige un User-Agent identifiant l'application (pas un faux navigateur)
        final response = await http
            .get(uri, headers: {
              'User-Agent': 'Everary/1.0 (Flutter app; https://github.com/music-soul1-1/everary)',
              'Accept': 'application/json',
            })
            .timeout(const Duration(seconds: 8));

        if (response.statusCode != 200) continue;

        final Map<String, dynamic> data =
            jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;

        if (data.containsKey('error')) continue;

        final String? htmlText = data['parse']?['text'] as String?;
        if (htmlText == null || htmlText.isEmpty) continue;

        final entries = _parseHtml(
          htmlText,
          wikiLang,
          variant,
          primaryLang: primaryLang,
          primaryLangName: primaryLangName,
        );
        if (entries.isNotEmpty) return entries;
      } catch (_) {
        continue;
      }
    }

    return [];
  }

  /// Parcourt le HTML et regroupe les définitions par langue et nature grammaticale.
  static List<DictionaryEntry> _parseHtml(
    String htmlText,
    String wikiLang,
    String word, {
    required String primaryLang,
    required String primaryLangName,
  }) {
    final doc = html_parser.parse(htmlText);
    final container = doc.querySelector('div.mw-parser-output') ?? doc.body;
    if (container == null) return [];

    final Map<String, List<DictionaryMeaning>> byLang = {};

    String? currentLang;
    String? currentPOS;

    for (final node in container.children) {
      final heading = _extractHeading(node);

      if (heading != null) {
        final level = heading.$1;
        final text = heading.$2;

        if (level == 2) {
          currentLang = text.isEmpty ? null : text;
          currentPOS = null;
        } else if (currentLang != null) {
          currentPOS = text;
        }
        continue;
      }

      if (node.localName == 'ol' && currentLang != null && currentPOS != null) {
        final defs = _extractDefinitions(node);
        if (defs.isNotEmpty) {
          byLang.putIfAbsent(currentLang, () => []).add(
                DictionaryMeaning(partOfSpeech: currentPOS, definitions: defs),
              );
        }
      }
    }

    // Libellé de la langue recherchée selon la langue de l'application
    final targetLanguageName = primaryLang == 'fr' ? 'Français' : primaryLangName;

    return byLang.entries
        .where((e) => e.key.toLowerCase() == targetLanguageName.toLowerCase())
        .map((e) {
      return DictionaryEntry(
        word: word,
        lang: wikiLang,
        languageName: e.key,
        meanings: e.value,
        sourceUrl: 'https://$wikiLang.wiktionary.org/wiki/${Uri.encodeComponent(word)}',
      );
    }).toList();
  }

  /// Extrait le niveau (2-4) et le texte propre d'un titre de section.
  static (int, String)? _extractHeading(dom.Element node) {
    dom.Element? headingEl;

    if (node.localName != null && _headingTag.hasMatch(node.localName!)) {
      headingEl = node;
    } else if (node.localName == 'div' && node.classes.contains('mw-heading')) {
      for (final child in node.children) {
        if (child.localName != null && _headingTag.hasMatch(child.localName!)) {
          headingEl = child;
          break;
        }
      }
    }

    if (headingEl == null) return null;

    final match = _headingTag.firstMatch(headingEl.localName!);
    if (match == null) return null;

    final level = int.parse(match.group(1)!);

    // Supprimer les sections d'édition et spans techniques avant d'extraire le texte
    final clone = headingEl.clone(true);
    clone.querySelectorAll('.mw-editsection, .mw-headline-number').forEach((e) => e.remove());

    // Extraire le texte du span principal ou de l'id si disponible
    final headlineSpan = clone.querySelector('.mw-headline, .sectionlangue, .titredef');
    final text = _collapseWhitespace(
      headlineSpan?.text ?? clone.attributes['id']?.replaceAll('_', ' ') ?? clone.text
    );

    return (level, text);
  }

  static List<DictionaryDefinition> _extractDefinitions(dom.Element ol) {
    final defs = <DictionaryDefinition>[];

    for (final li in ol.children.where((c) => c.localName == 'li')) {
      String? example;

      // Nouvelle structure Wiktionary : <span class="example"><q><bdi>...</bdi></q></span>
      final quoteEl = li.querySelector('.example q bdi') ??
                      li.querySelector('.example q') ??
                      li.querySelector('ul li q bdi') ??
                      li.querySelector('ul li q');
      if (quoteEl != null) {
        final text = _collapseWhitespace(quoteEl.text);
        if (text.isNotEmpty) example = text;
      } else {
        final exampleLi = li.querySelector('ul li');
        if (exampleLi != null) {
          final text = _collapseWhitespace(exampleLi.text);
          if (text.isNotEmpty) example = text;
        }
      }

      final clone = li.clone(true);
      clone.querySelectorAll('ul, dl, table, sup, .mw-editsection, .sources').forEach((e) => e.remove());

      final defText = _collapseWhitespace(clone.text);
      if (defText.isEmpty) continue;

      defs.add(DictionaryDefinition(definition: defText, example: example));
    }

    return defs;
  }

  static String _collapseWhitespace(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim();
}
