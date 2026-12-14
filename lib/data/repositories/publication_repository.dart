import 'package:collection/collection.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/models/publication/publication.dart';

class PublicationRepository {
  static final PublicationRepository _instance = PublicationRepository._internal();

  factory PublicationRepository() => _instance;

  PublicationRepository._internal();

  final Map<String, Publication> _publications = {};

  void addPublication(Publication publication) {
    _publications[publication.getUniqueKey()] = publication;
  }

  void removePublication(Publication publication) {
      _publications.remove(publication.getUniqueKey());
    }

  /// Retourne toutes les publications centralisées
  List<Publication> getAllPublications() {
    return _publications.values.toList();
  }

  List<Publication> getAllDownloadedPublications() {
    return _publications.values.where((p) => p.isDownloadedNotifier.value).toList();
  }

  Publication? getByCompositeKeyForDownloadWithMepsLanguageId(String keySymbol, int issueTagNumber, int mepsLanguageId) {
    return getAllDownloadedPublications().firstWhereOrNull((p) => p.keySymbol == keySymbol || p.symbol == keySymbol && p.issueTagNumber == issueTagNumber && p.mepsLanguage.languageId == mepsLanguageId);
  }

  /// Retourne toutes les bibles
  List<Publication> getAllBibles() {
    return _publications.values.where((p) => p.category.id == 1 && p.isDownloadedNotifier.value && !p.isDownloadingNotifier.value).toList();
  }

  List<Publication> getOrderBibles() {
    List<String> biblesSet = WebViewSettingsService().biblesSet;

    // On filtre d'abord pour ne garder que celles présentes dans biblesSet
    final filteredBibles = getAllBibles().where((bible) {
      final key = '${bible.keySymbol}_${bible.mepsLanguage.symbol}';
      return biblesSet.contains(key);
    }).toList();

    // Puis on trie selon l’ordre défini dans biblesSet
    filteredBibles.sort((a, b) {
      final keyA = '${a.keySymbol}_${a.mepsLanguage.symbol}';
      final keyB = '${b.keySymbol}_${b.mepsLanguage.symbol}';

      final indexA = biblesSet.indexOf(keyA);
      final indexB = biblesSet.indexOf(keyB);

      return indexA.compareTo(indexB);
    });

    return filteredBibles;
  }

  Publication? getLookUpBible({String? bibleKey}) {
    bibleKey ??= EverarySettings().lookupBible.value;

    List<String> parts = bibleKey.split('_');
    if(parts.length < 2) return null;
    String keySymbol = parts[0];
    String mepsLanguageSymbol = parts[1];

    return _publications.values.firstWhereOrNull(
          (p) =>
              p.category.id == 1 &&
              p.keySymbol == keySymbol &&
              p.mepsLanguage.symbol == mepsLanguageSymbol,
        ) ??
        getAllBibles().firstOrNull;
  }

  Publication? getPublicationWithMepsLanguageId(String keySymbol, int issueTagNumber, int mepsLanguageId) {
    // Accès direct (O(1)) : la clé de la map est `keySymbol_issue_langue` (voir Publication.getUniqueKey).
    // Appelé à chaque build des favoris de l'accueil ; le balayage de tout le catalogue (milliers de
    // publications) n'est plus qu'un repli, pour les correspondances par `symbol`.
    final direct = _publications['${keySymbol}_${issueTagNumber}_$mepsLanguageId'];
    if (direct != null) return direct;
    return _publications.values.firstWhereOrNull((p) => (p.symbol == keySymbol || p.keySymbol == keySymbol) && p.issueTagNumber == issueTagNumber && p.mepsLanguage.languageId == mepsLanguageId);
  }

  Publication? getPublicationWithSymbol(String keySymbol, int issueTagNumber, String mepsLanguageSymbol) {
    return _publications.values.firstWhereOrNull((p) => (p.symbol == keySymbol || p.keySymbol == keySymbol) && p.issueTagNumber == issueTagNumber && p.mepsLanguage.symbol == mepsLanguageSymbol);
  }

  /// (Optionnel) Vérifie si une publication est déjà enregistrée
  bool contains(Publication pub) {
    return _publications.containsKey(pub.getUniqueKey());
  }

  List<Publication> getPublicationsFromLanguage(MepsLanguage currentLanguage) {
    return _publications.values.where((p) => p.mepsLanguage.languageId == currentLanguage.languageId && p.isDownloadedNotifier.value).toList();
  }

  Publication? getStudyBible(MepsLanguage mepsLanguage) {
    return getAllBibles().firstWhereOrNull(
      (p) => p.isStudyBible() && p.mepsLanguage.languageId == mepsLanguage.languageId,
    );
  }
}
