import 'package:everary/shared/widgets/dialog_search_field.dart';
import 'package:everary/features/study/media_picker.dart';
import 'package:everary/shared/widgets/item_menu.dart';
import 'package:everary/core/ui/fluent_theme.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/features/study/collection_link_entry.dart';
import 'package:everary/features/study/collection_share.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'dart:io';
import 'package:intl/intl.dart' show DateFormat;
import 'package:everary/shared/actions/note_webview_actions.dart';
import 'package:everary/shared/dialogs/app_date_picker.dart';
import 'package:collection/collection.dart';
import 'package:everary/core/utils/note_rich_text.dart';
import 'package:everary/data/controllers/tags_controller.dart';
import 'package:everary/data/models/userdata/note.dart';
import 'package:everary/data/models/userdata/playlist.dart';
import 'package:everary/data/models/userdata/tag.dart';
import 'package:everary/features/notes/pages/tag_page.dart';
import 'package:everary/features/notes/widgets/note_item_widget.dart';
import 'package:everary/features/notes/widgets/note_rich_preview.dart';
import 'package:everary/features/playlists/pages/playlist_page.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import 'package:everary/app/services/system/deeplink_service.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/controllers/notes_controller.dart';
import 'package:everary/data/everary/bible_ref.dart';
import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/data/everary/pdf_export.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/everary_form.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/everary_ui.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';

/// Un plan d'étude est une collection dont chaque élément se coche (et peut avoir une date).
bool _isPlan(EveraryItem collection) => collection.data['plan'] == true;

Future<EveraryItem?> _editCollection(BuildContext context, [EveraryItem? item, bool plan = false]) async {
  final values = await showEveraryForm(
    context,
    title: plan || (item != null && _isPlan(item)) ? i18n().plan_new : i18n().col_new,
    fields: [
      FormFieldSpec('name', i18n().col_name, initial: item?.text('name'), required: true),
      FormFieldSpec('description', i18n().col_description, kind: FieldKind.multiline, initial: item?.text('description')),
    ],
  );
  if (values == null) return null;
  final collection = item ?? EveraryItem(type: EveraryTypes.collection, date: DateTime.now().toIso8601String(), data: {if (plan) 'plan': true});
  collection.data.addAll(values);
  return EveraryStore.instance.save(collection);
}

Future<void> createCollection(BuildContext context) => _editCollection(context);

/// Collection présentée comme une catégorie de notes, avec un dossier devant.
class CollectionChip extends StatelessWidget {
  const CollectionChip(this.collection, {super.key});
  final EveraryItem collection;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color color = isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight;
    return ElevatedButton.icon(
      onPressed: () => showPage(CollectionPage(guid: collection.guid)),
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(0, 16),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s15, vertical: 13),
        backgroundColor: isDark ? AppColors.grey3C3C3C : AppColors.greyD8D8D8,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r16)),
      ),
      icon: Icon(JwIcons.folder, size: 18, color: color),
      label: Text(collection.text('name'), style: TextStyle(fontSize: 14, color: color)),
    );
  }
}

/// Toutes les collections, avec une recherche dans leurs noms et leur contenu.
class _CollectionSearch extends StatefulWidget {
  const _CollectionSearch(this.collections);
  final List<EveraryItem> collections;

  @override
  State<_CollectionSearch> createState() => _CollectionSearchState();
}

class _CollectionSearchState extends State<_CollectionSearch> {
  String _query = '';

  /// Texte cherché dans chaque collection.
  Map<String, String> _content = {};

  @override
  void initState() {
    super.initState();
    _index();
  }

  @override
  void didUpdateWidget(covariant _CollectionSearch oldWidget) {
    super.didUpdateWidget(oldWidget);
    _index();
  }

  Future<void> _index() async {
    final content = <String, String>{};
    for (final collection in widget.collections) {
      final entries = await EveraryStore.instance.list(EveraryTypes.collectionEntry, parent: collection.guid);
      content[collection.guid] = [
        collection.text('name'),
        collection.text('description'),
        for (final e in entries) '${_entryTitle(e)} ${richNoteToPlainText(e.text('text'))}',
      ].join(' ').toLowerCase();
    }
    if (mounted) setState(() => _content = content);
  }

  @override
  Widget build(BuildContext context) {
    final Color grey = Theme.of(context).brightness == Brightness.dark ? AppColors.grey8E8E8E : AppColors.grey757575;
    final underline = UnderlineInputBorder(borderSide: BorderSide(color: grey));
    final query = _query.trim().toLowerCase();
    final found = widget.collections
        .where((c) => query.isEmpty || (_content[c.guid] ?? c.text('name').toLowerCase()).contains(query))
        .toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
      children: [
        TextField(
          style: isDesktop() ? const TextStyle(fontSize: 14) : null,
          cursorColor: Theme.of(context).primaryColor,
          decoration: isDesktop()
              ? fluentSearchDecoration(context, hint: i18n().search_bar_search, icon: JwIcons.magnifying_glass)
              : InputDecoration(
                  isDense: true,
                  hintText: i18n().search_bar_search,
                  hintStyle: TextStyle(color: grey),
                  prefixIcon: Icon(JwIcons.magnifying_glass, color: grey),
                  contentPadding: const EdgeInsets.all(AppSpacing.s10),
                  visualDensity: VisualDensity.compact,
                  border: underline,
                  enabledBorder: underline,
                  focusedBorder: underline,
                ),
          onChanged: (value) => setState(() => _query = value),
        ),
        const SizedBox(height: AppSpacing.s15),
        Wrap(spacing: 6, runSpacing: 6, children: [for (final c in found) CollectionChip(c)]),
      ],
    );
  }
}

/// Glisser les éléments d'une collection pour les mettre dans l'ordre voulu.
class _ReorderPage extends StatefulWidget {
  const _ReorderPage(this.entries);
  final List<EveraryItem> entries;

  @override
  State<_ReorderPage> createState() => _ReorderPageState();
}

class _ReorderPageState extends State<_ReorderPage> {
  late final List<EveraryItem> _entries = [...widget.entries];

  Future<void> _move(int from, int to) async {
    setState(() => _entries.insert(to, _entries.removeAt(from)));
    for (var i = 0; i < _entries.length; i++) {
      _entries[i].position = i;
      await EveraryStore.instance.save(_entries[i], notify: false);
    }
    EveraryStore.instance.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return EveraryPage(
      title: i18n().col_reorder,
      body: ReorderableListView.builder(
        padding: const EdgeInsets.only(bottom: 90),
        itemCount: _entries.length,
        buildDefaultDragHandles: false,
        onReorderItem: _move,
        itemBuilder: (context, i) {
          final entry = _entries[i];
          final title = _entryTitle(entry).isNotEmpty ? _entryTitle(entry) : richNoteToPlainText(entry.text('text'));
          return ReorderableDelayedDragStartListener(
            key: ValueKey(entry.guid),
            index: i,
            child: ListTile(
              title: Text(title.isEmpty ? entry.text('url') : title, maxLines: 2, overflow: TextOverflow.ellipsis),
              trailing: ReorderableDragStartListener(index: i, child: const Icon(JwIcons.arrows_up_down)),
            ),
          );
        },
      ),
    );
  }
}

Future<void> _addEntry(String collection, Map<String, dynamic> data) async {
  final entries = await EveraryStore.instance.list(EveraryTypes.collectionEntry, parent: collection);
  final position = entries.fold<int>(0, (next, e) => e.position >= next ? e.position + 1 : next);
  await EveraryStore.instance.save(
    EveraryItem(type: EveraryTypes.collectionEntry, parentGuid: collection, position: position, data: data),
  );
}

/// Ajoute un élément (verset, paragraphe, publication, vidéo…) à une collection choisie par l'utilisateur.
Future<void> addToCollection(BuildContext context, Map<String, dynamic> data) async {
  final collections = await EveraryStore.instance.list(EveraryTypes.collection);
  if (!context.mounted) return;
  final choice = await showAppDialog<String>(
    context: context,
    titleText: i18n().col_choose,
    content: Builder(
      builder: (dialogContext) => SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final c in collections)
              ListTile(
                leading: Icon(_isPlan(c) ? JwIcons.checklist : JwIcons.folder),
                title: Text(c.text('name')),
                onTap: () => Navigator.pop(dialogContext, c.guid),
              ),
            ListTile(leading: const Icon(JwIcons.plus), title: Text(i18n().col_new), onTap: () => Navigator.pop(dialogContext, '')),
          ],
        ),
      ),
    ),
    buttons: [AppDialogButton(label: i18n().action_cancel_uppercase)],
  );
  if (choice == null || !context.mounted) return;
  final guid = choice.isEmpty ? (await _editCollection(context))?.guid : choice;
  if (guid == null) return;
  await _addEntry(guid, data);
  showBottomMessage(i18n().col_added);
}

Future<void> addVerseToCollection(BuildContext context, BibleRef ref) async {
  final text = await ref.text();
  if (!context.mounted) return;
  await addToCollection(context, {'kind': 'verse', 'ref': ref.key, 'text': text});
}

/// Ajoute à une collection depuis un menu : le menu est déjà fermé, on repart de la page principale.
Future<void> collectEntry(Future<Map<String, dynamic>> Function() data) async {
  final entry = await data();
  final context = GlobalKeyService.mainPageKey.currentContext;
  if (context != null && context.mounted) await addToCollection(context, entry);
}

/// Entrée « Ajouter à une collection » d'un menu.
AppPopupMenuItem getCollectionItem(Future<Map<String, dynamic>> Function() data) => AppPopupMenuItem(
  onTap: () => collectEntry(data),
  child: Row(
    children: [const Icon(JwIcons.folder), const SizedBox(width: AppSpacing.s8), Text(i18n().va_collect)],
  ),
);

Map<String, dynamic> noteCollectionData(Note note) => {
  'kind': 'note',
  'guid': note.guid,
  'title': note.title ?? '',
  'text': note.content ?? '',
  'color': note.colorIndex,
};

/// Catégorie (étiquette) ou liste de lecture.
Map<String, dynamic> tagCollectionData(Tag tag) => {'kind': 'tag', 'tagId': tag.id, 'tagType': tag.type, 'title': tag.name};

AppPopupMenuItem getPubCollectionItem(Publication pub) =>
    getCollectionItem(() async => {'kind': 'link', 'title': pub.getTitle(), 'url': pub.shareLink(hide: true)});

AppPopupMenuItem getMediaCollectionItem(Media media) => getCollectionItem(() async {
  final key = await media.getNaturalKey();
  return {
    'kind': 'link',
    'title': media.title,
    'url': key.isEmpty ? '' : JwOrgUri.mediaItem(wtlocale: media.mepsLanguage.symbol, lank: key).toString(),
  };
});

String _entryTitle(EveraryItem entry) => entry.text('kind') == 'verse'
    ? (BibleRef.fromKey(entry.text('ref'))?.label ?? entry.text('ref'))
    : entry.text('title');

/// La note d'origine, si elle existe encore : elle s'affiche alors avec sa couleur et ses modifications.
Note? _noteOf(EveraryItem entry, List<Note> notes) =>
    notes.firstWhereOrNull((n) => n.guid == entry.text('guid')) ??
    // Ajouts faits avant que l'identifiant de la note soit enregistré
    notes.firstWhereOrNull((n) => entry.text('guid').isEmpty && (n.title ?? '') == entry.text('title') && (n.content ?? '') == entry.text('text'));

class CollectionsPage extends StatelessWidget {
  const CollectionsPage({super.key, this.plans = false});

  /// Vrai : la page des plans d'étude.
  final bool plans;

  /// Nom et avancement (« 2/5 ») de chaque collection de la page.
  Future<List<({EveraryItem item, int done, int total})>> _load() async => [
    for (final c in await EveraryStore.instance.list(EveraryTypes.collection))
      if (_isPlan(c) == plans) await _progress(c),
  ];

  Future<({EveraryItem item, int done, int total})> _progress(EveraryItem collection) async {
    if (!plans) return (item: collection, done: 0, total: 0);
    final entries = await EveraryStore.instance.list(EveraryTypes.collectionEntry, parent: collection.guid);
    return (item: collection, done: entries.where((e) => e.data['done'] == true).length, total: entries.length);
  }

  @override
  Widget build(BuildContext context) {
    return EveraryPage(
      title: plans ? i18n().plan_title : i18n().col_title,
      subTitle: plans ? i18n().plan_subtitle : i18n().col_subtitle,
      onAdd: () => _editCollection(context, null, plans),
      actions: [
        IconTextButton(text: i18n().col_import, icon: const Icon(JwIcons.cloud_arrow_down), onPressed: (_) => pickAndImportCollection()),
      ],
      body: EveraryListBuilder<List<({EveraryItem item, int done, int total})>>(
        load: _load,
        builder: (context, collections) => collections.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(plans ? i18n().plan_empty : i18n().col_empty, textAlign: TextAlign.center, style: TextStyle(color: subduedColor(context))),
                ),
              )
            : !plans
            ? _CollectionSearch([for (final c in collections) c.item])
            : ListView(
                padding: const EdgeInsets.only(bottom: 90),
                children: [
                  for (final (:item, :done, :total) in collections)
                    EveraryTile(
                      title: item.text('name'),
                      subtitle: plans ? '$done/$total' : item.text('description'),
                      icon: plans ? JwIcons.checklist : JwIcons.folder,
                      onTap: () => showPage(CollectionPage(guid: item.guid)),
                    ),
                ],
              ),
      ),
    );
  }
}

class CollectionPage extends StatelessWidget {
  const CollectionPage({super.key, required this.guid});
  final String guid;

  Future<({EveraryItem? collection, List<EveraryItem> entries})> _load() async => (
    collection: await EveraryStore.instance.get(guid),
    entries: await EveraryStore.instance.list(EveraryTypes.collectionEntry, parent: guid),
  );

  Future<String> _asText() async {
    final data = await _load();
    return [
      data.collection?.text('description') ?? '',
      for (final e in data.entries)
        [_entryTitle(e), richNoteToPlainText(e.text('text')), e.text('url')].where((s) => s.isNotEmpty).join('\n'),
    ].where((s) => s.isNotEmpty).join('\n\n');
  }

  Future<void> _add(BuildContext context) async {
    final kind = await showAppDialog<String>(
      context: context,
      titleText: i18n().action_add,
      content: Builder(
        builder: (dialogContext) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (value, label, icon) in [
              ('article', i18n().plan_add_article, JwIcons.document_text),
              ('media', i18n().plan_add_media, JwIcons.video),
              ('verse', i18n().col_add_verse, JwIcons.bible_quote),
              ('link', i18n().col_add_link, JwIcons.link),
              ('note', i18n().col_add_note, JwIcons.note),
            ])
              ListTile(leading: Icon(icon), title: Text(label), onTap: () => Navigator.pop(dialogContext, value)),
          ],
        ),
      ),
      buttons: [AppDialogButton(label: i18n().action_cancel_uppercase)],
    );
    if (kind == null || !context.mounted) return;

    if (kind == 'article' || kind == 'media') {
      if (kind == 'media') {
        final media = await pickCollectionMedia(context);
        if (media != null) await _addEntry(guid, {'kind': 'link', 'title': media.title, 'url': media.url});
        return;
      }
      final link = await pickDocumentLink(context);
      if (link != null) await _addEntry(guid, {'kind': 'link', 'title': link['label'], 'url': link['href']});
      return;
    }

    if (kind == 'note') {
      final note = await showAppDialog<Note>(
        context: context,
        titleText: i18n().col_add_note,
        content: _NotePicker(notes: context.read<NotesController>().getNotes()),
        buttons: [AppDialogButton(label: i18n().action_cancel_uppercase)],
      );
      if (note == null) return;
      await _addEntry(guid, noteCollectionData(note));
      return;
    }

    final values = await showEveraryForm(
      context,
      title: i18n().action_add,
      fields: [
        if (kind == 'verse') FormFieldSpec('ref', i18n().mem_reference, required: true),
        if (kind == 'link') ...[
          FormFieldSpec('title', i18n().col_link_title, required: true),
          FormFieldSpec('url', i18n().col_link, required: true),
        ],
      ],
    );
    if (values == null) return;
    if (kind == 'verse') {
      final ref = BibleRef.parse('${values['ref']}');
      if (ref == null) {
        showBottomMessage(i18n().mem_bad_reference);
        return;
      }
      await _addEntry(guid, {'kind': 'verse', 'ref': ref.key, 'text': await ref.text()});
    } else {
      await _addEntry(guid, {'kind': kind, ...values});
    }
  }

  void _open(EveraryItem entry) {
    switch (entry.text('kind')) {
      case 'verse':
        BibleRef.fromKey(entry.text('ref'))?.open();
      case 'tag':
        _openTag(entry);
      default:
        final url = entry.text('url');
        final context = GlobalKeyService.mainPageKey.currentContext;
        if (url.startsWith('jwpub://') && context != null) {
          openNoteLink(context, url);
        } else if (url.isNotEmpty) {
          DeeplinkService().processJwOrgUrl(url, openInCurrentContext: true);
        }
    }
  }

  void _openTag(EveraryItem entry) {
    final context = GlobalKeyService.mainPageKey.currentContext;
    if (context == null) return;
    final id = entry.data['tagId'];
    final tag = context.read<TagsController>().tags.firstWhereOrNull((t) => t.id == id);
    if (tag == null) {
      showBottomMessage(i18n().col_missing);
      return;
    }
    showPage(tag.type == 2 ? PlaylistPage(playlist: Playlist(id: tag.id, type: tag.type, name: tag.name)) : TagPage(tag: tag));
  }

  Future<void> _showImage(BuildContext context, EveraryItem entry) => showAppDialog<void>(
    context: context,
    titleText: entry.text('title'),
    content: InteractiveViewer(child: Image.file(File(entry.text('path')))),
    buttons: [AppDialogButton(label: i18n().action_close_upper)],
  );

  Future<List<PdfBlock>> _asBlocks(BuildContext context, List<EveraryItem> entries) async {
    final notes = context.read<NotesController>().getNotes();
    return [
      for (final e in entries)
        if (e.text('kind') == 'note')
          (
            title: _noteOf(e, notes)?.title ?? e.text('title'),
            text: _noteOf(e, notes)?.content ?? e.text('text'),
            color: _noteOf(e, notes)?.getColor(context).toARGB32(),
          )
        else
          (title: _entryTitle(e), text: [e.text('text'), e.text('url')].where((s) => s.isNotEmpty).join('\n'), color: null),
    ];
  }

  Future<void> _setDone(EveraryItem entry, bool done) {
    entry.data['done'] = done;
    return EveraryStore.instance.save(entry);
  }

  Future<void> _plan(BuildContext context, EveraryItem entry) async {
    final now = DateTime.now();
    final picked = await showAppDatePicker(
      context: context,
      initialDate: DateTime.tryParse(entry.text('planned')) ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked == null) return;
    entry.data['planned'] = picked.toIso8601String().substring(0, 10);
    await EveraryStore.instance.save(entry);
  }

  /// Élément d'un plan : la case à cocher et la date prévue entourent la carte habituelle.
  Widget _planRow(BuildContext context, EveraryItem entry) {
    final planned = DateTime.tryParse(entry.text('planned'));
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 4, top: 8),
          child: Checkbox(value: entry.data['done'] == true, onChanged: (value) => _setDone(entry, value ?? false)),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _entryCard(context, entry, plan: true),
              if (planned != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 16, bottom: 4),
                  child: Text(
                    i18n().plan_planned(DateFormat.yMMMEd(Localizations.localeOf(context).toLanguageTag()).format(planned)),
                    style: TextStyle(fontSize: 12, color: subduedColor(context)),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _entryCard(BuildContext context, EveraryItem entry, {bool plan = false}) {
    AppPopupMenuItem<String> item(IconData icon, String title, VoidCallback onTap) => AppPopupMenuItem<String>(
      onTap: onTap,
      child: Row(children: [Icon(icon), const SizedBox(width: AppSpacing.s8), Text(title)]),
    );
    final menu = <PopupMenuEntry<String>>[
      if (plan) item(JwIcons.calendar, i18n().plan_schedule, () => _plan(context, entry)),
      item(JwIcons.x, i18n().col_remove, () => EveraryStore.instance.delete(entry.guid)),
    ];
    if (entry.text('kind') == 'note') {
      final note = _noteOf(entry, context.watch<NotesController>().notes);
      if (note != null) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: NoteItemWidget(key: ValueKey(entry.guid), note: note, tag: null, extraMenuItems: menu),
        );
      }
    }
    final image = entry.text('kind') == 'image' ? File(entry.text('path')) : null;
    final menuButton = ItemMenuButton(itemBuilder: (context) => menu);
    if (image != null && image.existsSync()) {
      // Une image s'affiche telle quelle, sur toute la largeur, sans carte ni texte autour
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Stack(
          children: [
            GestureDetector(
              onTap: () => _showImage(context, entry),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(kRoundedBorderRadius),
                child: Image.file(image, width: double.infinity, fit: BoxFit.fitWidth),
              ),
            ),
            PositionedDirectional(
              top: 0,
              end: 0,
              child: ItemMenuButton(onImage: true, itemBuilder: (context) => menu),
            ),
          ],
        ),
      );
    }
    final card = EveraryCard(
      onTap: () => _open(entry),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (entry.text('kind') == 'tag')
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 10),
              child: Icon(entry.data['tagType'] == 2 ? JwIcons.list_play : JwIcons.tag),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_entryTitle(entry).isNotEmpty)
                  Text(_entryTitle(entry), style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).primaryColor)),
                if (entry.text('kind') == 'note')
                  NoteRichPreview(content: entry.text('text'), style: const TextStyle(fontSize: 14, height: 1.4))
                else if (entry.text('text').isNotEmpty)
                  Text(entry.text('text'), style: const TextStyle(height: 1.4)),
                if (entry.text('url').isNotEmpty && !entry.text('url').startsWith('jwpub://'))
                  Text(entry.text('url'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: subduedColor(context), fontSize: 12)),
              ],
            ),
          ),
          menuButton,
        ],
      ),
    );
    if (entry.text('kind') != 'link') return card;
    return CollectionLinkEntry(
      key: ValueKey(entry.guid),
      url: entry.text('url'),
      title: _entryTitle(entry),
      menu: menu,
      fallback: card,
    );
  }

  @override
  Widget build(BuildContext context) {
    return EveraryPage(
      title: i18n().col_title,
      onAdd: () => _add(context),
      actions: [
        IconTextButton(
          text: i18n().col_reorder,
          icon: const Icon(JwIcons.arrows_up_down),
          onPressed: (_) async {
            final data = await _load();
            if (data.entries.length > 1) await showPage(_ReorderPage(data.entries));
          },
        ),
        IconTextButton(
          text: i18n().col_share_file,
          icon: const Icon(JwIcons.persons_bible_study),
          onPressed: (_) async {
            final data = await _load();
            final collection = data.collection;
            if (collection == null || !context.mounted) return;
            final notes = context.read<NotesController>().getNotes();
            await shareCollection(collection, [
              for (final e in data.entries)
                if (e.text('kind') == 'note' && _noteOf(e, notes) != null)
                  noteCollectionData(_noteOf(e, notes)!)
                else
                  e.data,
            ]);
          },
        ),
        IconTextButton(
          text: i18n().col_export,
          icon: const Icon(JwIcons.share),
          onPressed: (_) async {
            final data = await _load();
            final title = data.collection?.text('name') ?? '';
            if (!context.mounted) return;
            final blocks = await _asBlocks(context, data.entries);
            await Printing.sharePdf(
              bytes: await buildBlocksPdf(title: title, description: data.collection?.text('description') ?? '', blocks: blocks),
              filename: 'collection.pdf',
            );
          },
        ),
        IconTextButton(
          text: i18n().col_copy,
          icon: const Icon(JwIcons.document_stack),
          onPressed: (_) async {
            await Clipboard.setData(ClipboardData(text: await _asText()));
            // Sans message, on croit que le bouton ne fait rien
            showBottomMessage(i18n().col_copied);
          },
        ),
      ],
      body: EveraryListBuilder<({EveraryItem? collection, List<EveraryItem> entries})>(
        load: _load,
        builder: (context, data) {
          final collection = data.collection;
          if (collection == null) return const SizedBox.shrink();
          final plan = _isPlan(collection);
          final done = data.entries.where((e) => e.data['done'] == true).length;
          return ListView(
            padding: const EdgeInsets.only(bottom: 90),
            children: [
              EverarySectionTitle(
                collection.text('name'),
                trailing: EveraryMenu(
                  entries: {
                    i18n().action_edit: () => _editCollection(context, collection),
                    i18n().action_delete: () async {
                      if (!await confirmDeletion(context, collection.text('name'))) return;
                      if (context.mounted) Navigator.of(context).maybePop();
                      await EveraryStore.instance.delete(guid);
                    },
                  },
                ),
              ),
              if (collection.text('description').isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(collection.text('description'), style: TextStyle(color: subduedColor(context))),
                ),
              if (plan && data.entries.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: EveraryProgress(value: done / data.entries.length, label: '$done/${data.entries.length}'),
                ),
              if (data.entries.isEmpty)
                Padding(padding: const EdgeInsets.all(20), child: Text(i18n().col_entry_empty, textAlign: TextAlign.center)),
              for (final entry in data.entries) plan ? _planRow(context, entry) : _entryCard(context, entry),
            ],
          );
        },
      ),
    );
  }
}

/// Une note dans la liste de choix : sa couleur et son texte mis en forme.
/// Choix d'une note, avec la même barre de recherche que l'historique et les langues.
class _NotePicker extends StatefulWidget {
  const _NotePicker({required this.notes});
  final List<Note> notes;

  @override
  State<_NotePicker> createState() => _NotePickerState();
}

class _NotePickerState extends State<_NotePicker> {
  final TextEditingController _controller = TextEditingController();

  /// Texte cherché de chaque note, préparé une seule fois.
  late final List<(Note, String)> _notes = [
    for (final n in widget.notes) (n, '${n.title} ${richNoteToPlainText(n.content ?? '')}'.toLowerCase()),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _controller.text.trim().toLowerCase();
    final found = [for (final (note, text) in _notes) if (text.contains(query)) note];
    return SizedBox(
      height: 420,
      child: Column(
        children: [
          DialogSearchField(controller: _controller, hintText: i18n().search_hint, onChanged: (_) => setState(() {})),
          const SizedBox(height: AppSpacing.s4),
          Expanded(
            child: found.isEmpty
                ? Center(child: Text(i18n().no_results))
                : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: found.length,
              itemBuilder: (context, i) => Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
                child: _NotePreview(note: found[i], onTap: () => Navigator.of(context).pop(found[i])),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotePreview extends StatelessWidget {
  const _NotePreview({required this.note, required this.onTap});
  final Note note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black;
    return Material(
      color: note.getColor(context),
      borderRadius: BorderRadius.circular(kRoundedBorderRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NoteRichTitle(title: note.title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: color)),
              const SizedBox(height: 4),
              SizedBox(
                height: 54,
                width: double.infinity,
                child: NoteRichPreview(content: note.content, style: TextStyle(fontSize: 13, height: 1.3, color: color), fitToHeight: true),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
