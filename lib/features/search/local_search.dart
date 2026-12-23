import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/everary/app_lock.dart';
import 'package:everary/data/everary/bible_ref.dart';
import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/data/models/publication/publication_category.dart';
import 'package:everary/data/repositories/predication_repository.dart';
import 'package:everary/features/library/pages/publications/publications_items_page.dart';
import 'package:everary/features/library/pages/publications/publications_subcategories_page.dart';
import 'package:everary/features/notes/pages/note_page.dart';
import 'package:everary/features/notes/pages/tag_page.dart';
import 'package:everary/features/predication/pages/person_detail_page.dart';
import 'package:everary/features/predication/pages/territory_detail_page.dart';
import 'package:everary/features/search/app_features.dart';
import 'package:everary/features/search/models/suggestion.dart';
import 'package:everary/features/study/collections_page.dart';
import 'package:everary/i18n/i18n.dart';

/// Une entrée des données de l'utilisateur, avec la page qu'elle ouvre.
typedef _Entry = ({String plain, String title, String subtitle, IconData icon, Widget Function() page});

/// Suggestions trouvées sur l'appareil. Les données sont lues une seule fois par champ de recherche,
/// puis filtrées en mémoire à chaque frappe.
class LocalSearch {
  static const int _perKind = 3;
  Future<List<List<_Entry>>>? _index;

  static _Entry _entry(String title, String subtitle, IconData icon, Widget Function() page) =>
      (plain: plainSearch(title), title: title, subtitle: subtitle, icon: icon, page: page);

  /// Une source en erreur ne prive pas des autres.
  static Future<List<_Entry>> _safe(Future<List<_Entry>> Function() load) async {
    try {
      return await load();
    } catch (e) {
      AppLogger.logger.w('Recherche locale : $e');
      return [];
    }
  }

  Future<List<List<_Entry>>> _load() {
    // Données verrouillées : elles n'apparaissent pas dans les suggestions
    final people = !AppLock.enabled || !AppLock.protectPredication || AppLock.unlocked.value;
    final notes = !AppLock.enabled || !AppLock.protectNotes || AppLock.unlocked.value;
    final language = EverarySettings().libraryLanguage.value;
    return Future.wait([
      _safe(() async => [
        for (final f in appFeatures()) _entry(f.label, i18n().qs_feature, f.icon, f.page),
      ]),
      _safe(() async => !people ? [] : [
        for (final p in await PredicationRepository().getPersonsDirectory())
          _entry('${p['FirstName'] ?? ''} ${p['LastName'] ?? ''}'.trim(), i18n().qs_person, JwIcons.person_circle,
              () => PersonDetailPage(personId: p['PersonId'] as int)),
      ]),
      _safe(() async => [
        for (final tag in await UserdataDatabase().fetchTags())
          _entry(tag.name, i18n().qs_tag, JwIcons.tag, () => TagPage(tag: tag)),
      ]),
      _safe(() async => !notes ? [] : [
        for (final note in await UserdataDatabase().fetchNotes(limit: 2000))
          if ((note.title ?? '').trim().isNotEmpty)
            _entry(note.title!.trim(), i18n().qs_note, JwIcons.note, () => NotePage(note: note)),
      ]),
      _safe(() async => [
        for (final c in await EveraryStore.instance.list(EveraryTypes.collection))
          _entry(c.text('name'), i18n().col_title, JwIcons.folder, () => CollectionPage(guid: c.guid)),
      ]),
      _safe(() async => !people ? [] : [
        for (final t in await EveraryStore.instance.list(EveraryTypes.territory))
          if (!t.locked)
            _entry('${t.text('number')} ${t.text('name')}'.trim(), i18n().predication_territories_menu_title,
                JwIcons.home, () => TerritoryDetailPage(guid: t.guid)),
      ]),
      _safe(() async => [
        for (final c in PublicationCategory.all)
          _entry(c.getName(), i18n().qs_category, c.icon, () => c.hasYears || c.type == 'Convention'
              ? PublicationSubcategoriesPage(category: c)
              : PublicationsItemsPage(category: c, mepsLanguage: language)),
      ]),
    ]);
  }

  static SuggestionItem _history(String query) =>
      SuggestionItem(type: 'history', query: query, title: query, subtitle: i18n().qs_recent, icon: JwIcons.arrow_circular_left_clock);

  /// Recherches précédentes, affichées tant que rien n'est tapé.
  Future<List<SuggestionItem>> recent() async {
    final history = await HistoryDatabase().searchHistory('');
    if (history.isEmpty) return [];
    return [
      for (final query in history) _history(query),
      SuggestionItem(type: 'clear', query: '', title: i18n().qs_clear, icon: JwIcons.trash),
    ];
  }

  Future<List<SuggestionItem>> search(String query) async {
    final plain = plainSearch(query.trim());
    if (plain.isEmpty) return recent();
    final ref = BibleRef.parse(query);
    final history = await HistoryDatabase().searchHistory(query.trim(), limit: _perKind);
    final index = await (_index ??= _load());
    final found = <SuggestionItem>[
      if (ref != null)
        SuggestionItem(type: 'verse', query: ref, title: ref.label, subtitle: i18n().qs_verse, icon: JwIcons.bible),
      for (final past in history) _history(past),
    ];
    if (plain.length < 2) return found;
    for (final group in index) {
      // Ceux qui commencent par le texte tapé passent devant
      final matches = group.where((e) => e.plain.contains(plain)).toList()
        ..sort((a, b) => (a.plain.startsWith(plain) ? 0 : 1).compareTo(b.plain.startsWith(plain) ? 0 : 1));
      for (final e in matches.take(_perKind)) {
        found.add(SuggestionItem(type: 'feature', query: e.page, title: e.title, subtitle: e.subtitle, icon: e.icon));
      }
    }
    return found;
  }
}
