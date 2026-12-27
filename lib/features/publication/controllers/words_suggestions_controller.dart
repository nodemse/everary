// Ajout ou maintien de l'import pour la fonction log()

import 'package:flutter/foundation.dart';

import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/utils/string_utils.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/search/models/suggestion.dart';

class WordsSuggestionsController {
  Publication publication;

  // Cache pour stocker tous les mots de la base de données
  List<String> _cachedWords = [];

  // ValueNotifier pour notifier les changements à l'UI. Il contient des SuggestionItem.
  final ValueNotifier<List<SuggestionItem>> suggestionsNotifier = ValueNotifier([]);

  int _latestRequestId = 0;

  WordsSuggestionsController(this.publication) {
    _loadAllWords();
  }

  // -------------------------------------------------------------------
  // MÉTHODE : Charger tous les mots dans le cache une seule fois
  // -------------------------------------------------------------------
  Future<void> _loadAllWords() async {
    if (publication.documentsManager == null || publication.documentsManager?.database == null) {
      debugPrint('Erreur: Publication Documents Manager ou Database est null. Impossible de charger les mots.');
      return;
    }

    try {
      final List<Map<String, dynamic>> allWordsResult = await publication.documentsManager!.database.rawQuery(
        '''
        SELECT Word
        FROM Word
        LEFT JOIN SearchIndexDocument d ON d.WordId = Word.WordId
        LEFT JOIN SearchIndexBibleVerse v ON v.WordId = Word.WordId
        ORDER BY IFNULL(d.WordOccurrenceCount, 0) + IFNULL(v.WordOccurrenceCount, 0) DESC
        ''',
      );

      _cachedWords = allWordsResult.map<String>((row) => row['Word'] as String).toList();
    } 
    catch (e, stackTrace) {
      AppLogger.logger.e('Erreur lors du chargement des mots', error: e, stackTrace: stackTrace);
    }
  }

  Future<void> fetchSuggestions(String text) async {
    final int requestId = ++_latestRequestId;

    // Si texte vide → pas de suggestion
    if (text.trim().isEmpty) {
      if (requestId == _latestRequestId) {
        suggestionsNotifier.value = [];
      }
      return;
    }

    // Charger le cache si nécessaire
    if (_cachedWords.isEmpty) {
      await _loadAllWords();
      if (requestId != _latestRequestId) return;
      if (_cachedWords.isEmpty) return;
    }

    // ------------------------------------------------------------
    // 🧠 1. EXTRAIRE LES MOTS PRÉCÉDENTS + LE DERNIER MOT À CHERCHER
    // ------------------------------------------------------------
    List<String> parts = text.trim().split(" ");
    String lastWord = parts.last;
    // Comme JW Library : un mot précédent inconnu est complété par le plus fréquent qui commence ainsi
    final previous = [
      for (final part in parts.sublist(0, parts.length - 1))
        _cachedWords.contains(part.toLowerCase())
            ? part
            : _cachedWords.firstWhere((w) => w.startsWith(part.toLowerCase()), orElse: () => part),
    ];
    String prefix = previous.isEmpty ? "" : "${previous.join(" ")} ";

    // Si dernier mot vide (l’utilisateur vient d'appuyer espace)
    if (lastWord.trim().isEmpty) {
      suggestionsNotifier.value = [];
      return;
    }

    String normalizedSearch = normalize(lastWord);

    // ------------------------------------------------------------
    // 🔍 2. CHERCHER UNIQUEMENT SUR LE DERNIER MOT
    // ------------------------------------------------------------
    final matches = _cachedWords.where((word) {
      return normalize(word).contains(normalizedSearch);
    }).toList();

    if (requestId != _latestRequestId) return;

    // Comme JW Library : d'abord les mots qui commencent ainsi, les plus fréquents en tête
    // (le cache est déjà dans cet ordre), puis ceux qui contiennent la saisie.
    final starting = matches.where((word) => normalize(word).startsWith(normalizedSearch)).toList();
    final containing = matches.where((word) => !normalize(word).startsWith(normalizedSearch));
    matches
      ..clear()
      ..addAll([...starting, ...containing]);

    if (requestId != _latestRequestId) return;

    // ------------------------------------------------------------
    // 🔗 3. RECONSTRUIRE LES SUGGESTIONS AVEC LE PRÉFIXE
    // ------------------------------------------------------------
    List<SuggestionItem> newSuggestions = [];

    for (String word in matches.take(15)) {
      newSuggestions.add(
        SuggestionItem(
          type: 'word',
          query: prefix + word, // 👉 le mot complet
          title: prefix + word,
          image: 'magnifying_glass',
        ),
      );
    }

    if (requestId != _latestRequestId) return;

    suggestionsNotifier.value = newSuggestions;
  }
}
