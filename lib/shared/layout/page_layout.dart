import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/everary_ui.dart';

/// Ordre et visibilité des sections d'une page, réglés par l'utilisateur.
class PageLayout {
  PageLayout._(this._key, this._title, this._sections);

  final String _key;
  final String Function() _title;

  /// Identifiant de section → libellé, dans l'ordre par défaut.
  final Map<String, String Function()> _sections;

  /// Incrémenté à chaque modification.
  final ValueNotifier<int> changes = ValueNotifier<int>(0);

  String get title => _title();
  String label(String id) => _sections[id]!();

  static final PageLayout home = PageLayout._('everary_home_layout_jw', () => i18n().navigation_home, {
    'banner': () => i18n().home_banner,
    'daily': () => i18n().home_daily,
    'meetings': () => i18n().pub_attributes_meetings,
    'articles': () => i18n().home_articles,
    'featured': () => i18n().featured_title,
    'lastRead': () => i18n().resume_title,
    'week': () => i18n().home_week,
    'favorites': () => i18n().home_favorites,
    'frequent': () => i18n().home_frequent,
    'toolbox': () => i18n().home_toolbox,
    'news': () => i18n().home_news,
    'online': () => i18n().home_online,
  });

  /// Liens de la section « En ligne » de l'accueil.
  static final PageLayout online = PageLayout._('everary_online_layout', () => i18n().navigation_online, {
    'jworg': () => i18n().navigation_official_website,
    'broadcasting': () => i18n().navigation_online_broadcasting,
    'library': () => i18n().navigation_online_library,
    'hub': () => 'JW Hub',
    'documents': () => 'JW Documents',
    'stream': () => 'JW Stream',
    'donation': () => i18n().navigation_online_donation,
    'everary': () => 'Everary',
    'github': () => i18n().navigation_online_gitub,
  });

  static final PageLayout personal = PageLayout._('everary_personal_layout_jw', () => i18n().navigation_personal, {
    'status': () => i18n().layout_status,
    'notes': () => i18n().layout_notes,
    'collections': () => i18n().col_title,
    'playlists': () => i18n().navigation_playlists,
    'study': () => i18n().layout_study,
  });

  /// Onglets de la page Bibliothèque.
  static final PageLayout library = PageLayout._('everary_library_layout', () => i18n().navigation_library, {
    'publications': () => i18n().navigation_publications,
    'videos': () => i18n().pub_type_videos,
    'audios': () => i18n().pub_type_audio_programs,
    'downloads': () => i18n().label_downloaded,
    'pendingUpdates': () => i18n().label_pending_updates,
  });

  static final PageLayout predication = PageLayout._('everary_predication_layout', () => i18n().navigation_predication, {
    'summary': () => i18n().layout_summary,
    'visits': () => i18n().predication_new_visits,
    'studies': () => i18n().predication_bible_studies,
    'stats': () => i18n().predication_stats_menu_title,
    'timer': () => i18n().tm_title,
    'agenda': () => i18n().ag_title,
    'presentations': () => i18n().pr_title,
    'territories': () => i18n().predication_territories_menu_title,
    'letters': () => i18n().predication_letters_menu_title,
    'forebears': () => i18n().predication_forebears_menu_title,
  });

  static final PageLayout worship = PageLayout._('everary_worship_layout', () => i18n().navigation_workship, {
    'congregation': () => i18n().layout_congregation,
    'midweek': () => i18n().navigation_workship_life_and_ministry,
    'weekend': () => i18n().navigation_workship_watchtower_study,
    'prep': () => i18n().prep_title,
    'publications': () => i18n().label_other_meeting_publications,
  });

  /// Rubriques d'une catégorie de publications (connues seulement une fois chargées).
  /// [sections] est dans l'ordre par défaut, celui de JW Library.
  static PageLayout publications(int categoryId, String title, Map<String, String> sections) {
    final layout = _publications.putIfAbsent(
      categoryId,
      () => PageLayout._('everary_pub_sections_$categoryId', () => title, {}),
    );
    layout._sections
      ..clear()
      ..addAll({for (final entry in sections.entries) entry.key: () => entry.value});
    return layout;
  }

  static final Map<int, PageLayout> _publications = {};

  ({List<String> order, Set<String> hidden}) load() {
    final ids = _sections.keys.toList();
    var order = <String>[];
    var hidden = <String>{};
    try {
      final raw = AppSharedPreferences().sharedPreferences.getString(_key);
      if (raw != null) {
        final json = jsonDecode(raw) as Map<String, dynamic>;
        order = (json['order'] as List).cast<String>().where(ids.contains).toList();
        hidden = (json['hidden'] as List).cast<String>().toSet();
      }
    } catch (_) {}
    // Les sections ajoutées par une mise à jour gardent leur place par défaut
    for (var i = 0; i < ids.length; i++) {
      if (order.contains(ids[i])) continue;
      // Juste après la section qui la précède par défaut, même si l'utilisateur a réordonné la page
      final previous = i == 0 ? -1 : order.indexOf(ids[i - 1]);
      order.insert(previous >= 0 ? previous + 1 : i.clamp(0, order.length), ids[i]);
      if (_hiddenByDefault.contains(ids[i])) hidden.add(ids[i]);
    }
    return (order: order, hidden: hidden);
  }

  /// Sections proposées mais masquées tant que l'utilisateur ne les active pas.
  static const Set<String> _hiddenByDefault = {'featured', 'lastRead', 'week', 'frequent'};

  Future<void> save(List<String> order, Set<String> hidden) async {
    await AppSharedPreferences().sharedPreferences.setString(_key, jsonEncode({'order': order, 'hidden': hidden.toList()}));
    changes.value++;
  }

  /// Revient à l'ordre et aux sections d'origine.
  Future<void> reset() async {
    await AppSharedPreferences().sharedPreferences.remove(_key);
    changes.value++;
  }

  /// Les widgets des sections visibles, dans l'ordre choisi.
  List<Widget> arrange(Map<String, List<Widget>> sections, {Widget? separator}) {
    final layout = load();
    final children = <Widget>[];
    for (final id in layout.order) {
      if (layout.hidden.contains(id) || (sections[id]?.isEmpty ?? true)) continue;
      if (children.isNotEmpty && separator != null) children.add(separator);
      children.addAll(sections[id]!);
    }
    return children;
  }
}

/// Bouton « Personnaliser » en bas d'une page.
class CustomizeLayoutButton extends StatelessWidget {
  const CustomizeLayoutButton(this.layout, {super.key});
  final PageLayout layout;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: Center(
    child: TextButton.icon(
      icon: const Icon(JwIcons.gear),
      label: Text(i18n().layout_customize),
      onPressed: () => showPage(CustomizeLayoutPage(layout)),
    ),
    ),
  );
}

class CustomizeLayoutPage extends StatefulWidget {
  const CustomizeLayoutPage(this.layout, {super.key});
  final PageLayout layout;

  @override
  State<CustomizeLayoutPage> createState() => _CustomizeLayoutPageState();
}

class _CustomizeLayoutPageState extends State<CustomizeLayoutPage> {
  late List<String> _order = widget.layout.load().order;
  late Set<String> _hidden = widget.layout.load().hidden;

  Future<void> _reset() async {
    await widget.layout.reset();
    if (!mounted) return;
    final layout = widget.layout.load();
    setState(() {
      _order = layout.order;
      _hidden = layout.hidden;
    });
  }

  @override
  Widget build(BuildContext context) {
    return EveraryPage(
      title: i18n().layout_customize,
      subTitle: '${widget.layout.title} · ${i18n().home_customize_hint}',
      actions: [
        IconTextButton(text: i18n().common_reset, icon: const Icon(JwIcons.arrows_circular), onPressed: (_) => _reset()),
      ],
      body: ReorderableListView(
        buildDefaultDragHandles: false,
        onReorderItem: (from, to) {
          setState(() => _order.insert(to, _order.removeAt(from)));
          widget.layout.save(_order, _hidden);
        },
        children: [
          for (var i = 0; i < _order.length; i++)
            SwitchListTile(
              key: ValueKey(_order[i]),
              title: Text(widget.layout.label(_order[i])),
              secondary: ReorderableDragStartListener(index: i, child: const Icon(JwIcons.six_dots_vertical)),
              value: !_hidden.contains(_order[i]),
              onChanged: (value) {
                setState(() => value ? _hidden.remove(_order[i]) : _hidden.add(_order[i]));
                widget.layout.save(_order, _hidden);
              },
            ),
        ],
      ),
    );
  }
}
