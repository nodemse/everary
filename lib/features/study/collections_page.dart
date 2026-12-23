import 'package:everary/shared/widgets/app_popup_menu_item.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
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

Future<EveraryItem?> _editCollection(BuildContext context, [EveraryItem? item]) async {
  final values = await showEveraryForm(
    context,
    title: i18n().col_new,
    fields: [
      FormFieldSpec('name', i18n().col_name, initial: item?.text('name'), required: true),
      FormFieldSpec('description', i18n().col_description, kind: FieldKind.multiline, initial: item?.text('description')),
    ],
  );
  if (values == null) return null;
  final collection = item ?? EveraryItem(type: EveraryTypes.collection, date: DateTime.now().toIso8601String());
  collection.data.addAll(values);
  return EveraryStore.instance.save(collection);
}

Future<void> _addEntry(String collection, Map<String, dynamic> data) async {
  final position = await EveraryStore.instance.count(EveraryTypes.collectionEntry, parent: collection);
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
            for (final c in collections) ListTile(title: Text(c.text('name')), onTap: () => Navigator.pop(dialogContext, c.guid)),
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

AppPopupMenuItem _collectionItem(Future<Map<String, dynamic>> Function() data) => AppPopupMenuItem(
  child: Row(
    children: [const Icon(JwIcons.folder), const SizedBox(width: AppSpacing.s8), Text(i18n().va_collect)],
  ),
  onTap: () async {
    final entry = await data();
    final context = GlobalKeyService.mainPageKey.currentContext;
    if (context != null && context.mounted) await addToCollection(context, entry);
  },
);

AppPopupMenuItem getPubCollectionItem(Publication pub) =>
    _collectionItem(() async => {'kind': 'link', 'title': pub.getTitle(), 'url': pub.shareLink(hide: true)});

AppPopupMenuItem getMediaCollectionItem(Media media) => _collectionItem(() async {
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

class CollectionsPage extends StatelessWidget {
  const CollectionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return EveraryPage(
      title: i18n().col_title,
      subTitle: i18n().col_subtitle,
      onAdd: () => _editCollection(context),
      body: EveraryListBuilder<List<EveraryItem>>(
        load: () => EveraryStore.instance.list(EveraryTypes.collection),
        builder: (context, collections) => collections.isEmpty
            ? Center(child: Text(i18n().col_empty, style: TextStyle(color: subduedColor(context))))
            : ListView(
                padding: const EdgeInsets.only(bottom: 90),
                children: [
                  for (final c in collections)
                    EveraryTile(
                      title: c.text('name'),
                      subtitle: c.text('description'),
                      icon: JwIcons.folder,
                      onTap: () => showPage(CollectionPage(guid: c.guid)),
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
        [_entryTitle(e), e.text('text'), e.text('url')].where((s) => s.isNotEmpty).join('\n'),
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
              ('verse', i18n().col_add_verse, JwIcons.bible_quote),
              ('text', i18n().col_add_text, JwIcons.text_pencil),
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

    if (kind == 'note') {
      final notes = context.read<NotesController>().getNotes(limit: 100);
      final note = await showAppDialog<int>(
        context: context,
        titleText: i18n().col_add_note,
        content: Builder(
          builder: (dialogContext) => SizedBox(
            width: 400,
            height: 350,
            child: ListView(
              children: [
                for (var i = 0; i < notes.length; i++)
                  ListTile(
                    title: Text(notes[i].title ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(notes[i].content ?? '', maxLines: 2, overflow: TextOverflow.ellipsis),
                    onTap: () => Navigator.pop(dialogContext, i),
                  ),
              ],
            ),
          ),
        ),
        buttons: [AppDialogButton(label: i18n().action_cancel_uppercase)],
      );
      if (note == null) return;
      await _addEntry(guid, {'kind': 'note', 'title': notes[note].title ?? '', 'text': notes[note].content ?? ''});
      return;
    }

    final values = await showEveraryForm(
      context,
      title: i18n().action_add,
      fields: [
        if (kind == 'verse') FormFieldSpec('ref', i18n().mem_reference, required: true),
        if (kind == 'text') ...[
          FormFieldSpec('title', i18n().col_source),
          FormFieldSpec('text', i18n().col_text, kind: FieldKind.multiline, required: true),
        ],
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
      default:
        if (entry.text('url').isNotEmpty) DeeplinkService().processJwOrgUrl(entry.text('url'));
    }
  }

  @override
  Widget build(BuildContext context) {
    return EveraryPage(
      title: i18n().col_title,
      onAdd: () => _add(context),
      actions: [
        IconTextButton(
          text: i18n().col_export,
          icon: const Icon(JwIcons.share),
          onPressed: (_) async {
            final data = await _load();
            final title = data.collection?.text('name') ?? '';
            await Printing.sharePdf(bytes: await buildTextPdf(body: await _asText(), title: title), filename: 'collection.pdf');
          },
        ),
        IconTextButton(
          text: i18n().col_copy,
          icon: const Icon(JwIcons.text_pencil),
          onPressed: (_) async => Clipboard.setData(ClipboardData(text: await _asText())),
        ),
      ],
      body: EveraryListBuilder<({EveraryItem? collection, List<EveraryItem> entries})>(
        load: _load,
        builder: (context, data) {
          final collection = data.collection;
          if (collection == null) return const SizedBox.shrink();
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
              if (data.entries.isEmpty)
                Padding(padding: const EdgeInsets.all(20), child: Text(i18n().col_entry_empty, textAlign: TextAlign.center)),
              for (final entry in data.entries)
                EveraryCard(
                  onTap: () => _open(entry),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_entryTitle(entry).isNotEmpty)
                              Text(_entryTitle(entry), style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).primaryColor)),
                            if (entry.text('text').isNotEmpty) Text(entry.text('text'), style: const TextStyle(height: 1.4)),
                            if (entry.text('url').isNotEmpty)
                              Text(entry.text('url'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: subduedColor(context), fontSize: 12)),
                          ],
                        ),
                      ),
                      EveraryMenu(entries: {i18n().action_delete: () => EveraryStore.instance.delete(entry.guid)}),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
