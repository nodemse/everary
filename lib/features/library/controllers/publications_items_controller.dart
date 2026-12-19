import 'dart:collection';

import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/utils/string_utils.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/pdf_publications_database.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/models/publication/pdf_publication.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/publication/publication_attribute.dart';
import 'package:everary/data/models/publication/publication_category.dart';
import 'package:everary/data/repositories/publication_repository.dart';

class PublicationsItemsController with ChangeNotifier {
  static final RegExp _specialStart = RegExp(r'^[^a-zA-Z]');

  // Données complètes (groupées par attribut, ordre des sections stable)
  Map<PublicationAttribute, List<Publication>> _publications = {};
  // Données affichées (filtrées + triées)
  Map<PublicationAttribute, List<Publication>> _filteredPublications = {};
  // PDF importés (groupés par sous-catégorie)
  Map<PublicationAttribute, List<PdfPublication>> _pdfs = {};
  Map<PublicationAttribute, List<PdfPublication>> _filteredPdfs = {};

  // Caches calculés une seule fois au chargement
  final Map<Publication, String> _normTitle = HashMap.identity();
  final Map<Publication, String> _normSymbol = HashMap.identity();
  final Map<int, String> _attributeNames = {};
  List<ValueNotifier<bool>> _volatileNotifiers = const [];
  // Clés des publications téléchargées ABSENTES du catalogue (jwpub importés...) : elles disparaissent de la liste
  // dès qu'on les supprime. On utilise une clé plutôt que l'identité d'objet pour éviter les problèmes de cache.
  final Set<String> _notInCatalogKeys = {};

  bool isInCatalog(Publication pub) => !_notInCatalogKeys.contains(_pubKey(pub));

  /// Faut-il afficher la publication ? Toujours si elle est téléchargée ; sinon seulement si elle est
  /// réellement téléchargeable : présente au catalogue ET avec une taille (une entrée de catalogue sans fichier,
  /// 0 octet, ne sert à rien : par ex. une édition annoncée mais pas encore publiée dans cette langue).
  bool isVisible(Publication pub) =>
      pub.isDownloadedNotifier.value || (isInCatalog(pub) && pub.size > 0);

  bool _isSearching = false;
  bool _isLoading = true;
  bool _disposed = false;
  int _loadToken = 0;
  String _query = '';

  String _currentSortCriterion = 'title_asc';

  final PublicationCategory category;
  final int? year;
  MepsLanguage? mepsLanguage;

  // Attribut générique pour le regroupement lors des tris à plat (année / symbole)
  static final genericAttribute = PublicationAttribute.all.first;

  PublicationsItemsController({required this.category, this.year, this.mepsLanguage});

  // --- Getters publics ---
  MepsLanguage? get currentMepsLanguage => mepsLanguage;
  Map<PublicationAttribute, List<Publication>> get filteredPublications => _filteredPublications;
  Map<PublicationAttribute, List<PdfPublication>> get filteredPdfs => _filteredPdfs;
  bool get isSearching => _isSearching;
  bool get isLoading => _isLoading;
  String get currentSortCriterion => _currentSortCriterion;

  /// Notifiers des seules publications dont la visibilité dépend de l'état de téléchargement
  /// (non cataloguées). Évite d'écouter des centaines de notifiers inutilement.
  Listenable get volatileListenable => Listenable.merge(_volatileNotifiers);

  /// Le contrôleur écoute lui-même ces notifiers (et se re-notifie) : la page, construite avant la fin du
  /// chargement, n'a donc pas besoin de reconstruire sa liste d'écoute.
  void _onVolatileChanged() => _notify();

  /// Nom d'attribut déjà résolu (synchrone), avec repli sur le nom par défaut.
  String attributeName(PublicationAttribute attribute) => _attributeNames[attribute.id] ?? attribute.getName();

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final n in _volatileNotifiers) {
      n.removeListener(_onVolatileChanged);
    }
    super.dispose();
  }

  void setIsSearching(bool value) {
    if (_isSearching == value) return;
    _isSearching = value;
    _notify();
  }

  // --- LOGIQUE DE DONNÉES ---

  static PublicationAttribute _attributeById(int id) => PublicationAttribute.all.firstWhere((a) => a.id == id);

  PublicationAttribute _resolveAttribute(Publication pub, {required bool fromDownloads}) {
    final attrs = pub.attributes;
    PublicationAttribute attribute = attrs.first;

    if (attrs.length > 1) {
      bool has(int id) => attrs.any((a) => a.id == id);

      if (fromDownloads && has(2) && has(3)) {
        attribute = _attributeById(1);
      }
      if (has(3) && has(9)) {
        attribute = _attributeById(58);
      }
    }
    return attribute;
  }

  static String _pubKey(Publication p) => '${p.keySymbol}|${p.issueTagNumber}';

  Future<void> loadItems({Map<String, dynamic>? mepsLanguageMap}) async {
    final int token = ++_loadToken;

    final MepsLanguage language = mepsLanguageMap != null
        ? MepsLanguages.fromJson(mepsLanguageMap) ?? EverarySettings().libraryLanguage.value
        : currentMepsLanguage ?? EverarySettings().libraryLanguage.value;
    mepsLanguage = language;

    final rawPublications = await CatalogDatabase().getPublicationsFromCategory(
      category.id,
      language,
      year: year,
    );
    final pdfs = await PdfPublicationsDatabase().getFromCategory(category.id, language, year: year);
    if (_disposed || token != _loadToken) return;

    final Map<PublicationAttribute, List<Publication>> grouped = {};
    final Set<String> seen = {};
    final Set<String> notInCatalogKeys = {};

    // 1. Publications du catalogue
    for (final list in rawPublications.values) {
      for (final pub in list) {
        if (pub.attributes.isEmpty) continue;
        seen.add(_pubKey(pub));
        grouped.putIfAbsent(_resolveAttribute(pub, fromDownloads: false), () => []).add(pub);
      }
    }

    // 2. Publications téléchargées absentes du catalogue (lookup O(1) via Set)
    for (final pub in PublicationRepository().getAllDownloadedPublications()) {
      if (pub.category.id != category.id) continue;
      if (pub.mepsLanguage.languageId != language.languageId) continue;
      if (year != null && pub.year != year) continue;
      if (pub.attributes.isEmpty) continue;
      if (!seen.add(_pubKey(pub))) continue;

      notInCatalogKeys.add(_pubKey(pub));
      grouped.putIfAbsent(_resolveAttribute(pub, fromDownloads: true), () => []).add(pub);
    }

    // Laisse respirer le thread UI entre deux phases de calcul
    await Future<void>.delayed(Duration.zero);
    if (_disposed || token != _loadToken) return;

    final Map<PublicationAttribute, List<PdfPublication>> groupedPdfs = {};
    for (final pdf in pdfs) {
      groupedPdfs.putIfAbsent(pdf.attribute, () => []).add(pdf);
    }

    // Ordre des sections stable (sections des publications + des PDF)
    final keys = {...grouped.keys, ...groupedPdfs.keys}.toList()..sort((a, b) => a.id.compareTo(b.id));

    // Noms d'attributs résolus en parallèle, une seule fois
    final Locale locale = language.getSafeLocale();
    final names = await Future.wait(
      keys.map((a) => a.getNameAsync(locale).catchError((_) => a.getName())),
    );
    if (_disposed || token != _loadToken) return;

    _attributeNames
      ..clear()
      ..addEntries([for (int i = 0; i < keys.length; i++) MapEntry(keys[i].id, names[i])]);

    _publications = {for (final k in keys) if (grouped[k] != null) k: grouped[k]!};
    _pdfs = groupedPdfs;
    _notInCatalogKeys
      ..clear()
      ..addAll(notInCatalogKeys);

    // Caches de recherche / tri
    _normTitle.clear();
    _normSymbol.clear();
    final List<ValueNotifier<bool>> volatile = [];
    for (final list in _publications.values) {
      for (final pub in list) {
        _normTitle[pub] = normalize(pub.title);
        // Une publication téléchargée peut être supprimée (donc devenir invisible) pendant que la page est ouverte :
        // on écoute aussi celles-là, sinon la liste ne se met pas à jour après la suppression.
        if (pub.isDownloadedNotifier.value || !isInCatalog(pub) || pub.size <= 0) {
          volatile.add(pub.isDownloadedNotifier);
        }
      }
    }
    for (final n in _volatileNotifiers) {
      n.removeListener(_onVolatileChanged);
    }
    for (final n in volatile) {
      n.addListener(_onVolatileChanged);
    }
    _volatileNotifiers = volatile;

    _rebuildFiltered();

    _isLoading = false;
    _notify();
  }

  void filterPublications(String query) {
    if (query == _query) return;
    _query = query;
    _rebuildFiltered();
    _notify();
  }

  void sortPublications(String newCriterion) {
    if (_currentSortCriterion == newCriterion) return;
    _currentSortCriterion = newCriterion;
    _rebuildFiltered();
    _notify();
  }

  /// Reconstruit toujours depuis la structure complète : plus besoin de "restaurer"
  /// la structure après un tri à plat, et les listes d'origine ne sont jamais mutées.
  void _rebuildFiltered() {
    final String q = _query.isEmpty ? '' : normalize(_query);
    final Map<PublicationAttribute, List<Publication>> result = {};

    _publications.forEach((attribute, list) {
      final List<Publication> filtered = q.isEmpty
          ? List<Publication>.of(list)
          : list.where((pub) {
              return (_normTitle[pub] ?? '').contains(q) || (_normSymbol[pub] ??= normalize(pub.keySymbol)).contains(q);
            }).toList();

      if (filtered.isNotEmpty) result[attribute] = filtered;
    });

    _applySorting(result);
    _filteredPublications = result;

    final Map<PublicationAttribute, List<PdfPublication>> pdfResult = {};
    _pdfs.forEach((attribute, list) {
      final filtered = q.isEmpty
          ? list
          : list.where((pdf) => normalize(pdf.title).contains(q) || normalize(pdf.keySymbol).contains(q)).toList();
      if (filtered.isNotEmpty) pdfResult[attribute] = filtered;
    });
    _filteredPdfs = pdfResult;
  }

  void _applySorting(Map<PublicationAttribute, List<Publication>> mapToSort) {
    String field;
    String order;

    final parts = _currentSortCriterion.split('_');
    if (parts.length == 2) {
      field = parts[0];
      order = parts[1];
    } else {
      field = _currentSortCriterion;
      order = 'asc';
    }
    final bool desc = order == 'desc';

    // --- Tri par année (fusion) ---
    if (field == 'year') {
      final all = mapToSort.values.expand((l) => l).toList();
      final bool useIssue = all.every((p) => p.issueTagNumber != 0);

      all.sort((a, b) {
        final int c = useIssue ? a.issueTagNumber.compareTo(b.issueTagNumber) : a.year.compareTo(b.year);
        return desc ? -c : c;
      });

      mapToSort
        ..clear()
        ..[genericAttribute] = all;
      return;
    }

    // --- Tri par symbole (fusion) ---
    if (field == 'symbol') {
      final all = mapToSort.values.expand((l) => l).toList();

      all.sort((a, b) {
        final int c = (_normSymbol[a] ?? a.keySymbol.toLowerCase()).compareTo(_normSymbol[b] ?? b.keySymbol.toLowerCase());
        return desc ? -c : c;
      });

      mapToSort
        ..clear()
        ..[genericAttribute] = all;
      return;
    }

    // --- Tri par titre / ordre interne de chaque section ---
    mapToSort.forEach((attribute, list) {
      if (category.hasYears) {
        list.sort((a, b) => a.issueTagNumber.compareTo(b.issueTagNumber));
        return;
      }

      final bool sortByYearInternal = attribute.id != -1 && attribute.order == 1;

      list.sort((a, b) {
        if (sortByYearInternal) {
          if (a.issueTagNumber != 0 && b.issueTagNumber != 0) {
            return a.issueTagNumber.compareTo(b.issueTagNumber);
          }
          return b.year.compareTo(a.year);
        }

        final String titleA = _normTitle[a] ?? normalize(a.title);
        final String titleB = _normTitle[b] ?? normalize(b.title);

        final bool specialA = _specialStart.hasMatch(titleA);
        final bool specialB = _specialStart.hasMatch(titleB);

        final int c = specialA == specialB ? titleA.compareTo(titleB) : (specialA ? -1 : 1);
        return desc ? -c : c;
      });
    });
    // L'ordre des sections est déjà stable (clés triées par id au chargement).
  }
}
