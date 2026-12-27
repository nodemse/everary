import 'dart:convert';
import 'dart:io' hide Platform;
import 'package:everary/core/platform/platform.dart';
import 'dart:typed_data';

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:html/parser.dart' as html_parser;
import 'package:everary/data/jwpub/jwpub_decode.dart';
import 'package:everary/core/constants/bible_clues_info.dart' show BibleCluesInfo;

import 'package:collection/collection.dart';
import 'package:file_picker/file_picker.dart';
import 'package:webview_plus/webview_plus.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/import_actions.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/widgets/dialog_search_field.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/constants/bible_clues_info.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/database_paths.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/features/document/controllers/documents_manager.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';

/// Chapitres de chaque livre (n° de livre -> numéros de chapitres), lus comme dans BibleChapterController :
/// meps.BibleRange filtré sur BibleInfo.Name = Publication.BibleVersionForCitations de la Bible « lookup ».
/// Mis en cache par Bible (keySymbol + langue).
final Map<String, Map<int, List<int>>> _chaptersCache = {};

Future<Map<int, List<int>>> loadBibleChapters(Publication bible) async {
  final cacheKey = '${bible.keySymbol}_${bible.mepsLanguage.languageId}';
  final cached = _chaptersCache[cacheKey];
  if (cached != null) return cached;

  final result = <int, List<int>>{};
  Database? mepsDb;
  try {
    if (bible.documentsManager == null) {
      bible.documentsManager = DocumentsManager(publication: bible);
      await bible.documentsManager!.initializeDatabaseAndData();
    }
    final pubRows = await bible.documentsManager!.database.rawQuery('SELECT BibleVersionForCitations FROM Publication LIMIT 1');
    final version = pubRows.isNotEmpty ? pubRows.first['BibleVersionForCitations'] as String? : null;

    mepsDb = await openDatabase(getMepsUnitDatabasePath(), readOnly: true, singleInstance: false);   // base séparée : pas d'ATTACH concurrent
    final rows = await mepsDb.rawQuery('''
      SELECT br.BookNumber, br.ChapterNumber
      FROM BibleRange br
      INNER JOIN BibleInfo bi ON bi.BibleInfoId = br.BibleInfoId
      WHERE br.ChapterNumber IS NOT NULL ${version != null ? 'AND bi.Name = ?' : ''}
      ORDER BY br.BookNumber, br.ChapterNumber
    ''', version != null ? [version] : []);

    for (final r in rows) {
      final list = result.putIfAbsent(r['BookNumber'] as int, () => <int>[]);
      final ch = r['ChapterNumber'] as int;
      if (!list.contains(ch)) list.add(ch);
    }
    if (result.isNotEmpty) _chaptersCache[cacheKey] = result;
  } catch (e) {
    AppLogger.logger.e('loadBibleChapters: $e');
  } finally {
    await mepsDb?.close();
  }
  return result;
}

/// Livres de la Bible + chapitres + séparateurs de la langue, pour l'autocomplétion « Mt 24:14 » de NoteUI.
/// À envoyer à la WebView sous la clé 'bible' (initNote / initFromFlutter) : NoteUI.setBible(data.bible).
/// Les chapitres viennent de la Bible téléchargée (voir [findDownloadedBible]) ; sans Bible, NoteUI utilise ses valeurs standard.
Future<Map<String, dynamic>> buildNoteBibleConfig() async {
  final info = BibleCluesInfo();
  final bible = findDownloadedBible();
  final chapters = bible != null ? await loadBibleChapters(bible) : <int, List<int>>{};
  return {
    'chapterVerseSeparator': info.chapterVerseSeparator,
    'rangeSeparator': info.rangeSeparator,
    'books': info.bibleBookNames
        .map((b) => {
              'number': b.bookNumber,
              'name': b.standardBookName,
              'abbr': b.standardBookAbbreviation,
              'single': b.isSingleChapter,
              if (chapters[b.bookNumber] != null) 'chapters': chapters[b.bookNumber],
              'aliases': {
                b.standardBookName,
                b.standardBookAbbreviation,
                b.officialBookAbbreviation,
                b.standardSingularBookName,
                b.standardSingularBookAbbreviation,
                b.officialSingularBookAbbreviation,
                b.standardPluralBookName,
                b.standardPluralBookAbbreviation,
                b.officialPluralBookAbbreviation,
              }.where((s) => s.isNotEmpty).toList(),
            })
        .toList(),
  };
}

/// Bible téléchargée à ouvrir pour un lien de verset (de préférence dans la langue de la bibliothèque).
Publication? findDownloadedBible() {
  final bibles = PublicationRepository()
      .getAllPublications()
      .where((p) => p.isBible() && p.isDownloadedNotifier.value)
      .toList();
  if (bibles.isEmpty) return null;
  final langId = EverarySettings().libraryLanguage.value.languageId;
  return bibles.firstWhereOrNull((p) => p.mepsLanguage.languageId == langId) ?? bibles.first;
}

/// Handler JS 'openVerse' : lien jwpub://b/NWTR/43:11:55-43:11:55 (livre:chapitre:verset) cliqué dans une note.
Future<void> openNoteVerse(BuildContext context, Map<String, dynamic> d) async {
  final bible = findDownloadedBible();
  if (bible == null) {
    await showLanguagePubDialog(context, null, bookNumber: 1);
    return;
  }
  await showChapterView(
    context,
    bible.keySymbol,
    bible.mepsLanguage.languageId,
    d['book'] as int,
    d['chapter'] as int,
    lastBookNumber: d['lastBook'] as int,
    lastChapterNumber: d['lastChapter'] as int,
    firstVerseNumber: d['verse'] as int,
    lastVerseNumber: d['lastVerse'] as int,
  );
}

/// Handler JS 'openLink' : lien web / mail / téléphone cliqué dans une note.
Future<void> openNoteLink(BuildContext context, String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  if (uri.scheme == 'http' || uri.scheme == 'https') {
    if (!await hasInternetConnection(context: context)) return;
  }
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}


// ---------------------------------------------------------------------------------------------------------------
// Liens riches des notes : document, publication, média (NoteView.js : boutons jwi-article / jwi-publication-pile / jwi-video-music)
//
//   jwpub://d/{langId}/{mepsDocumentId}                                     document
//   jwpub://p/{keySymbol}/{langId}/{issueTagNumber}                        publication
//   jwpub://m/{v|a}/{keySymbol|_}/{langId}/{track}/{docId}/{issueTag}      vidéo (v) ou audio (a) ; 0 = absent
//
// ATTENTION : écrit sans pouvoir compiler. Hypothèses sur vos modèles, à ajuster si besoin :
//   - Publication.issueTagNumber (int), Publication.getPubVideos() sans argument, Publication.audiosNotifier.value
//   - Media.title / Media.track / Media.documentId (int?) ; Video / Audio sous-classes de Media
// ---------------------------------------------------------------------------------------------------------------

class _PickItem {
  final String label;
  final String subtitle;
  final String value;
  const _PickItem(this.label, this.subtitle, this.value);
}

/// Handler JS 'pickNoteLink' : {kind: 'article' | 'publication' | 'media'} -> {href, label} ou null.
///
/// [restoreWebViewFocus] : redonne le focus natif à la WebView une fois le flux terminé (clavier gardé ouvert).
Future<Map<String, dynamic>?> pickNoteLink(BuildContext context, String kind,
    {Future<void> Function()? restoreWebViewFocus}) async {
  // Le clavier était-il ouvert (sur la note) avant le dialogue ? Si oui, il ne doit jamais se fermer en chemin.
  final bool keyboardWasOpen = (GlobalKeyService.everaryAppKey.currentState?.globalFixedKeyboardHeight.value ?? 0) > 0;
  final _KeyboardKeeper? keeper = keyboardWasOpen ? _KeyboardKeeper.start(context) : null;
  keeper?.hold();

  try {
    return await _pickNoteLinkSteps(context, kind, keeper);
  } finally {
    if (keeper != null) {
      // On retire le champ invisible (Flutter ordonne alors la fermeture du clavier dans un microtask), puis on
      // demande aussitôt à la WebView de ré-afficher le clavier : les deux ordres partent à quelques ms d'écart
      keeper.release();
      await Future<void>.delayed(Duration.zero);
      try { await restoreWebViewFocus?.call(); } catch (_) {}
    }
  }
}

Future<Map<String, dynamic>?> _pickNoteLinkSteps(BuildContext context, String kind, _KeyboardKeeper? keeper) async {
  Map<String, dynamic>? result;
  switch (kind) {
    case 'publication':
      result = await _pickPublicationLink(context, keeper);
      break;
    case 'article':
      result = await _pickDocumentLink(context, keeper);
      break;
    case 'media':
      result = await _pickMediaLink(context, keeper);
      break;
  }
  keeper?.hold();
  if (result == null || !context.mounted) return null;

  final customLabel = await _editLinkLabelDialog(context, result['label'] as String);
  keeper?.hold();
  if (customLabel == null || customLabel.isEmpty) return null;

  return {'href': result['href'], 'label': customLabel};
}

/// Champ de texte invisible, posé dans l'Overlay racine, qui garde le focus (donc le clavier) entre deux dialogues :
/// sans lui, le champ du dialogue précédent est détruit pendant les chargements et le clavier se ferme puis se rouvre.
class _KeyboardKeeper {
  final OverlayEntry _entry;
  final FocusNode _node;
  _KeyboardKeeper._(this._entry, this._node);

  static _KeyboardKeeper? start(BuildContext context) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return null;
    final node = FocusNode(debugLabel: 'NoteLinkKeyboardKeeper');
    final controller = TextEditingController();
    final entry = OverlayEntry(
      builder: (_) => Positioned(
        left: 0,
        top: 0,
        width: 1,
        height: 1,
        child: IgnorePointer(
          child: ExcludeSemantics(
            child: Opacity(
              opacity: 0,
              child: EditableText(
                controller: controller,
                focusNode: node,
                style: const TextStyle(fontSize: 1),
                cursorColor: const Color(0x00000000),
                backgroundCursorColor: const Color(0x00000000),
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    return _KeyboardKeeper._(entry, node);
  }

  void hold() {
    if (_node.canRequestFocus && !_node.hasPrimaryFocus) _node.requestFocus();
  }

  void release() {
    _node.unfocus();
    _entry.remove();
    _entry.dispose();
    _node.dispose();
  }
}

List<Publication> _downloadedPublications() {
  final currentSymbol = EverarySettings().libraryLanguage.value.symbol;
  return PublicationRepository()
      .getAllPublications()
      .where((p) => p.isDownloadedNotifier.value && p.mepsLanguage.symbol == currentSymbol)
      .toList();
}

String _pubHref(Publication p) => 'jwpub://p/${p.keySymbol}/${p.mepsLanguage.languageId}/${p.issueTagNumber}';

Future<Map<String, dynamic>?> _pickPublicationLink(BuildContext context, _KeyboardKeeper? keeper) async {
  final pubs = _downloadedPublications();
  final items = pubs.map((p) => _PickItem(p.getShortTitle(), p.getSymbolAndIssue(), _pubHref(p))).toList();
  final r = await _showSearchPicker(context, title: 'Publication', items: items);
  keeper?.hold();
  return r == null ? null : {'href': r.value, 'label': r.label};
}

/// Choisir un article d'une publication téléchargée : {href: 'jwpub://d/…', label}.
Future<Map<String, dynamic>?> pickDocumentLink(BuildContext context) async =>
    (await _pickDocumentLink(context, null)) as Map<String, dynamic>?;

/// Choisir une vidéo ou un audio du catalogue : {href: 'jwpub://m/…', label}.
Future<Map<String, dynamic>?> pickMediaLink(BuildContext context) => _pickMediaLink(context, null);

Future _pickDocumentLink(BuildContext context, _KeyboardKeeper? keeper) async {
  final pubs = _downloadedPublications();
  final pubItems = [
    const _PickItem('Saisir un ID de document...', 'Entrer directement un MepsDocumentId', 'manual_doc_id'),
    for (var i = 0; i < pubs.length; i++)
      _PickItem(pubs[i].getShortTitle(), pubs[i].getSymbolAndIssue(), '$i'),
  ];

  final pr = await _showSearchPicker(context, title: 'Article / Document', items: pubItems);
  keeper?.hold();
  if (pr == null || !context.mounted) return null;

  String href;
  String defaultLabel;

  // Cas 1 : Ajout direct par docId
  if (pr.value == 'manual_doc_id') {
    final docId = await _askDocIdDialog(context);
    keeper?.hold();
    if (docId == null || !context.mounted) return null;

    final langId = EverarySettings().libraryLanguage.value.languageId;
    href = 'jwpub://d/$langId/$docId';

    final foundTitle = await _findDocumentTitleById(docId, langId);
    if (!context.mounted) return null;

    defaultLabel = foundTitle ?? 'Document $docId';
  }
  // Cas 2 : Sélection classique depuis une publication téléchargée
  else {
    final pub = pubs[int.parse(pr.value)];
    final docs = <_PickItem>[];
    try {
      if (pub.documentsManager == null) {
        pub.documentsManager = DocumentsManager(publication: pub);
        await pub.documentsManager!.initializeDatabaseAndData();
      }
      final rows = await pub.documentsManager!.database.rawQuery(
        "SELECT MepsDocumentId, Title FROM Document WHERE Title IS NOT NULL AND Title != '' ORDER BY DocumentId",
      );
      for (final r in rows) {
        docs.add(_PickItem(
          r['Title'] as String,
          pub.getShortTitle(),
          'jwpub://d/${pub.mepsLanguage.languageId}/${r['MepsDocumentId']}',
        ));
      }
    } catch (e) {
      AppLogger.logger.e('_pickDocumentLink: $e');
    }

    if (!context.mounted) return null;
    final dr = await _showSearchPicker(context, title: pub.getShortTitle(), items: docs);
    keeper?.hold();
    if (dr == null || !context.mounted) return null;

    href = dr.value;
    defaultLabel = dr.label;
  }

  // Étape finale : l'utilisateur garde la main sur le texte affiché
  final customLabel = await _editLinkLabelDialog(context, defaultLabel);
  keeper?.hold();
  if (customLabel == null || customLabel.isEmpty) return null;

  return {'href': href, 'label': customLabel};
}

Future<int?> _askDocIdDialog(BuildContext context) {
  final controller = TextEditingController();
  final isValid = ValueNotifier<bool>(false);

  controller.addListener(() {
    isValid.value = int.tryParse(controller.text.trim()) != null;
  });

  return showAppDialog<int>(
    context: context,
    titleText: 'ID du document',
    useHorizontalPadding: true,
    openKeyboard: true,
    content: TextField(
      controller: controller,
      autofocus: true,
      maxLines: 1,
      keyboardType: TextInputType.number,
      decoration: const InputDecoration(
        hintText: 'Ex: 202026120',
      ),
    ),
    buttons: [
      AppDialogButton(
        label: i18n().action_cancel_uppercase,
        closeDialog: true,
      ),
      AppDialogButton(
        label: i18n().action_ok,
        isPrimary: true,
        enabled: isValid,
        closeDialog: false,
        onPressed: (ctx) {
          final id = int.tryParse(controller.text.trim());
          if (id != null) Navigator.of(ctx).pop(id);
        },
      ),
    ],
  );
}

Future<Map<String, dynamic>?> _pickMediaLink(BuildContext context, _KeyboardKeeper? keeper) async {
  final items = <_PickItem>[];
  final languageSymbol = EverarySettings().libraryLanguage.value.symbol;
  final allMedias = await MediatorDatabase().getAllMedias(languageSymbol: languageSymbol);

  for (final m in allMedias) {
    final langId = m.mepsLanguage.languageId;

    final kind = m is Audio ? 'a' : 'v';
    final keySymbol = (m.keySymbol == null || m.keySymbol!.isEmpty) ? '_' : m.keySymbol!;
    final track = m.track ?? 0;
    final docId = m.documentId ?? 0;
    final issue = m.issueTagNumber ?? 0;

    final href = 'jwpub://m/$kind/$keySymbol/$langId/$track/$docId/$issue';

    final typeLabel = m is Audio ? 'Audio' : 'Vidéo';
    final subtitle = m.getCategoryName().isNotEmpty
        ? '$typeLabel · ${m.getCategoryName()}'
        : typeLabel;

    items.add(_PickItem(m.title, subtitle, href));
  }

  if (!context.mounted) return null;
  final r = await _showSearchPicker(context, title: 'Vidéos et audios', items: items);
  keeper?.hold();
  return r == null ? null : {'href': r.value, 'label': r.label};
}

Future<String?> _findDocumentTitleById(int docId, int langId) async {
  final pubs = PublicationRepository()
      .getAllPublications()
      .where((p) => p.isDownloadedNotifier.value && p.mepsLanguage.languageId == langId);

  for (final pub in pubs) {
    try {
      if (pub.documentsManager == null) {
        pub.documentsManager = DocumentsManager(publication: pub);
        await pub.documentsManager!.initializeDatabaseAndData();
      }
      final rows = await pub.documentsManager!.database.rawQuery(
        "SELECT Title FROM Document WHERE MepsDocumentId = ? AND Title IS NOT NULL AND Title != '' LIMIT 1",
        [docId],
      );
      if (rows.isNotEmpty) {
        return rows.first['Title'] as String;
      }
    } catch (_) {}
  }
  return null;
}

Future<String?> _editLinkLabelDialog(BuildContext context, String initialLabel) {
  final controller = TextEditingController(text: initialLabel);
  final hasText = ValueNotifier<bool>(initialLabel.trim().isNotEmpty);

  controller.addListener(() {
    hasText.value = controller.text.trim().isNotEmpty;
  });

  return showAppDialog<String>(
    context: context,
    titleText: 'Texte du lien',
    useHorizontalPadding: true,
    openKeyboard: true,
    content: TextField(
      controller: controller,
      autofocus: true,
      maxLines: 1,
      decoration: const InputDecoration(
        hintText: 'Texte à afficher dans la note',
      ),
    ),
    buttons: [
      AppDialogButton(
        label: i18n().action_cancel_uppercase,
        closeDialog: true,
      ),
      AppDialogButton(
        label: i18n().action_ok,
        isPrimary: true,
        enabled: hasText,
        closeDialog: false,
        onPressed: (ctx) {
          Navigator.of(ctx).pop(controller.text.trim());
        },
      ),
    ],
  );
}

Future<_PickItem?> _showSearchPicker(BuildContext context, {required String title, required List<_PickItem> items}) {
  return showAppDialog<_PickItem>(
    context: context,
    titleText: title,
    maxWidth: 520,
    openKeyboard: true,
    content: _SearchPickerDialog(items: items),
    buttons: [
      AppDialogButton(
        label: i18n().action_cancel_uppercase,
        closeDialog: true,
      ),
    ],
  );
}

class _SearchPickerDialog extends StatefulWidget {
  final List<_PickItem> items;
  const _SearchPickerDialog({required this.items});

  @override
  State<_SearchPickerDialog> createState() => _SearchPickerDialogState();
}

class _SearchPickerDialogState extends State<_SearchPickerDialog> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _norm(String s) => s.toLowerCase();

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color dividerColor = isDark ? AppColors.black : AppColors.greyF1F1F1;

    final q = _norm(_query.trim());
    final filtered = (q.isEmpty
            ? widget.items
            : widget.items.where((i) => _norm(i.label).contains(q) || _norm(i.subtitle).contains(q)))
        .take(200)
        .toList();

    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 500),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: DialogSearchField(
              controller: _searchController,
              hintText: i18n().search_hint,
              onChanged: (query) {
                setState(() => _query = query);
              },
            ),
          ),
          const SizedBox(height: AppSpacing.s10),
          Divider(color: dividerColor, height: 0),
          Flexible(
            child: filtered.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(i18n().no_results),
                  )
                : Material(
                    color: Colors.transparent,
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: filtered.length,
                      itemBuilder: (ctx, i) {
                        final it = filtered[i];
                        return ListTile(
                          dense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                          title: Text(it.label, maxLines: 2, overflow: TextOverflow.ellipsis),
                          subtitle: it.subtitle.isEmpty
                              ? null
                              : Text(it.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
                          onTap: () => Navigator.of(context).pop(it),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Handler JS 'openJwLink' : clic sur un lien document / publication / média d'une note.
Future<void> openNoteJwLink(BuildContext context, String href) async {
  final uri = Uri.tryParse(href);
  if (uri == null) return;
  final seg = uri.pathSegments;
  try {
    switch (uri.host) {
      case 'd': // jwpub://d/{langId}/{docId}
        await showDocumentPage(context, int.parse(seg[1]), int.parse(seg[0]), launchInWeb: false);
        break;
      case 'p': // jwpub://p/{keySymbol}/{langId}/{issue}
        final pub = PublicationRepository().getAllPublications().firstWhereOrNull((p) =>
            p.keySymbol == seg[0] && p.mepsLanguage.languageId == int.parse(seg[1]) && p.issueTagNumber == int.parse(seg[2]));
        if (pub != null) pub.showMenu(context);
        break;
      case 'm': // jwpub://m/{v|a}/{keySymbol|_}/{langId}/{track}/{docId}/{issue}
        final isVideo = seg[0] == 'v';
        final keySymbol = seg[1] == '_' ? null : seg[1];
        final langId = int.parse(seg[2]);
        final track = int.parse(seg[3]);
        final docId = int.parse(seg[4]);
        final issue = int.parse(seg[5]);
        final media = await MediatorDatabase().getMediaItem(
          keySymbol: keySymbol,
          track: track == 0 ? null : track,
          documentId: docId == 0 ? null : docId,
          issueTagNumber: issue,
          mepsLanguage: langId,
          isVideo: isVideo,
        );
        if (media != null) {
          media.showPlayer(context); // la vidéo / l'audio s'affiche directement
        } else {
          showImportMedia(context, keySymbol: keySymbol, documentId: docId == 0 ? null : docId, issueTagNumber: issue, mepsLanguageId: langId);
        }
        break;
    }
  } catch (e) {
    AppLogger.logger.e('openNoteJwLink($href): $e');
  }
}

// ---------------------------------------------------------------------------------------------------------------
// Images de notes (NoteView.js : bouton « image » + collage). Stockage : UserdataDatabase.addNoteImage (IndependentMedia)
// ---------------------------------------------------------------------------------------------------------------

const _noteImageExtensions = ['jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp', 'svg'];

/// Handler JS 'pickNoteImage' -> {file, src} ou null.
Future<Map<String, dynamic>?> pickNoteImage() async {
  try {
    final res = await (Platform.isWindows
        // Windows : le filtre « images » natif s'ouvre bien plus vite que la liste d'extensions personnalisée
        ? FilePicker.pickFiles(type: FileType.image)
        : FilePicker.pickFiles(type: FileType.custom, allowedExtensions: _noteImageExtensions));
    final f = (res.isEmpty) ? null : res.first;
    if (f == null || f.path == null) return null;
    return await saveNoteImage(await File(f.path!).readAsBytes(), f.name);
  } catch (e) {
    AppLogger.logger.e('pickNoteImage: $e');
    return null;
  }
}

/// Compresse et enregistre l'image dans IndependentMedia ; renvoie le nom de fichier + la data URL à afficher.
Future<Map<String, dynamic>?> saveNoteImage(Uint8List bytes, String name) async {
  try {
    final db = UserdataDatabase();
    final r = await db.addNoteImage(bytes, name);
    return {'file': r['file'], 'src': await db.getNoteImageDataUrl(r['file']!)};
  } catch (e) {
    AppLogger.logger.e('saveNoteImage: $e');
    return null;
  }
}

/// À appeler dans CHAQUE WebView qui affiche des notes (NotePage ET DocumentPage) : sans ces 3 handlers,
/// les images des notes ne s'affichent pas et on ne peut pas en ajouter.
void registerNoteImageHandlers(WebviewPlusController controller) {
  controller.addJavaScriptHandler(handlerName: 'pickNoteImage', callback: (args) async => pickNoteImage());
  controller.addJavaScriptHandler(
    handlerName: 'saveNoteImage',
    callback: (args) async => saveNoteImage(base64Decode(args[0]['data'] as String), args[0]['name'] as String),
  );
  controller.addJavaScriptHandler(
    handlerName: 'getNoteImage',
    callback: (args) async => UserdataDatabase().getNoteImageDataUrl(args[0]['file'] as String),
  );
}

// ---------------------------------------------------------------------------------------------------------------
// Choix du lien DANS la page (NoteView.js : pickRefLink)
//
// Les dialogues Flutter déplaçaient le focus clavier de la WebView vers Flutter (et inversement) : Android fermait puis
// rouvrait le clavier à chaque étape. La page affiche donc elle-même la recherche, la liste et le titre du lien avec UN
// seul champ de saisie qui ne perd jamais le focus ; Flutter ne fournit que les données.
//
//   noteLinkItems    {kind, step?: 'root' | 'docs', pub?: index}   -> {title, items: [{label, subtitle, value, final}]}
//                    final == true : value est le href du lien ; sinon value = 'pub:<index>' (publication à ouvrir) ou 'manual'
//   noteLinkDocument {docId}                                       -> {href, label}
// ---------------------------------------------------------------------------------------------------------------

Map<String, dynamic> _itemMap(String label, String subtitle, String value, {required bool isFinal}) =>
    {'label': label, 'subtitle': subtitle, 'value': value, 'final': isFinal};

/// À appeler dans chaque page qui héberge NoteView.js (à la place de l'ancien handler 'pickNoteLink').
void registerNoteLinkHandlers(WebviewPlusController controller) {
  controller.addJavaScriptHandler(
    handlerName: 'noteLinkItems',
    callback: (args) async => await noteLinkItems(Map<String, dynamic>.from(args[0] as Map)),
  );
  controller.addJavaScriptHandler(
    handlerName: 'noteVerseText',
    callback: (args) async => await noteVerseText(Map<String, dynamic>.from(args[0] as Map)),
  );
  controller.addJavaScriptHandler(
    handlerName: 'noteLinkDocument',
    callback: (args) async => await noteLinkDocument((args[0] as Map)['docId'] as int),
  );
}

Future<Map<String, dynamic>> noteLinkItems(Map<String, dynamic> a) async {
  final kind = a['kind'] as String;
  final step = (a['step'] as String?) ?? 'root';

  switch (kind) {
    case 'publication':
      final pubs = _downloadedPublications();
      return {
        'title': 'Publication',
        'items': [for (final p in pubs) _itemMap(p.getShortTitle(), p.getSymbolAndIssue(), _pubHref(p), isFinal: true)],
      };

    case 'media':
      final languageSymbol = EverarySettings().libraryLanguage.value.symbol;
      final allMedias = await MediatorDatabase().getAllMedias(languageSymbol: languageSymbol);
      final items = <Map<String, dynamic>>[];
      for (final m in allMedias) {
        final kindChar = m is Audio ? 'a' : 'v';
        final keySymbol = (m.keySymbol == null || m.keySymbol!.isEmpty) ? '_' : m.keySymbol!;
        final href = 'jwpub://m/$kindChar/$keySymbol/${m.mepsLanguage.languageId}/${m.track ?? 0}/${m.documentId ?? 0}/${m.issueTagNumber ?? 0}';
        final typeLabel = m is Audio ? 'Audio' : 'Vidéo';
        final subtitle = m.getCategoryName().isNotEmpty ? '$typeLabel · ${m.getCategoryName()}' : typeLabel;
        items.add(_itemMap(m.title, subtitle, href, isFinal: true));
      }
      return {'title': 'Vidéos et audios', 'items': items};

    case 'article':
      final pubs = _downloadedPublications();
      if (step == 'docs') {
        final index = a['pub'] as int;
        if (index < 0 || index >= pubs.length) return {'title': '', 'items': []};
        final pub = pubs[index];
        final items = <Map<String, dynamic>>[];
        try {
          if (pub.documentsManager == null) {
            pub.documentsManager = DocumentsManager(publication: pub);
            await pub.documentsManager!.initializeDatabaseAndData();
          }
          final rows = await pub.documentsManager!.database.rawQuery(
            "SELECT MepsDocumentId, Title FROM Document WHERE Title IS NOT NULL AND Title != '' ORDER BY DocumentId",
          );
          for (final r in rows) {
            items.add(_itemMap(
              r['Title'] as String,
              pub.getShortTitle(),
              'jwpub://d/${pub.mepsLanguage.languageId}/${r['MepsDocumentId']}',
              isFinal: true,
            ));
          }
        } catch (e) {
          AppLogger.logger.e('noteLinkItems(docs): $e');
        }
        return {'title': pub.getShortTitle(), 'items': items};
      }
      return {
        'title': 'Article / Document',
        'items': [
          _itemMap('Saisir un ID de document...', 'Entrer directement un MepsDocumentId', 'manual', isFinal: false),
          for (var i = 0; i < pubs.length; i++)
            _itemMap(pubs[i].getShortTitle(), pubs[i].getSymbolAndIssue(), 'pub:$i', isFinal: false),
        ],
      };
  }
  return {'title': '', 'items': []};
}

Future<Map<String, dynamic>> noteLinkDocument(int docId) async {
  final langId = EverarySettings().libraryLanguage.value.languageId;
  final title = await _findDocumentTitleById(docId, langId);
  return {'href': 'jwpub://d/$langId/$docId', 'label': title ?? 'Document $docId'};
}

/// Handler JS 'noteVerseText' : {href: 'jwpub://b/NWTR/43:3:16-43:3:16', copy?: bool} -> {label, text}.
/// Texte brut du ou des versets (première Bible de la liste de l'utilisateur) ; `copy: true` le place aussi dans le presse-papiers
/// sous la forme « Jean 3:16 Car Dieu a tant aimé… ».
Future<Map<String, dynamic>> noteVerseText(Map<String, dynamic> a) async {
  final href = a['href'] as String? ?? '';
  // Une ou plusieurs plages « livre:chap:verset-livre:chap:verset » séparées par des virgules (« Gn 3:15, 16 » = un seul lien)
  final m = RegExp(r'^jwpub://b/[^/]+/(.+)$').firstMatch(href);
  if (m == null) return {};
  final ranges = <List<int>>[];
  // Plages enchaînées par des tirets (« 1:3:15-1:3:15-1:3:16-1:3:16 » = deux plages) ; l'ancien format à virgules reste lu
  final pts = m.group(1)!.split(RegExp(r'[-,]'));
  if (pts.isEmpty || pts.length % 2 != 0) return {};
  for (var i = 0; i < pts.length; i += 2) {
    final n = '${pts[i]}:${pts[i + 1]}'.split(':').map(int.tryParse).toList();
    if (n.length != 6 || n.contains(null)) return {};
    ranges.add(n.cast<int>());
  }
  final v = ranges.first;
  final label = (a['label'] as String?)?.trim().isNotEmpty == true
      ? (a['label'] as String).trim()
      : BibleCluesInfo().getVerses(v[0], v[1], v[2], v[3], v[4], v[5], type: 'standardBookAbbreviation');

  final bibles = PublicationRepository().getOrderBibles();
  final bible = bibles.isNotEmpty ? bibles.first : findDownloadedBible();
  if (bible == null) return {'label': label, 'text': ''};

  final buffer = StringBuffer();
  Database? opened;
  try {
    final typeKey = bible.keySymbol.contains('nwt') ? 'NWTR' : 'NWT';
    for (final r in ranges) {
      final segments = await BibleCluesInfo().getBibleVerseId(r[0], r[1], r[2], book2: r[3], chapter2: r[4], verse2: r[5]);
      final seg = segments[typeKey] ?? const <String, int>{};
      final start = seg['start'] ?? -1, end = seg['end'] ?? -1;
      if (start == -1 && end == -1) continue;
      final db = bible.documentsManager?.database ?? (opened ??= await openReadOnlyDatabase(bible.databasePath!, singleInstance: false));
      final rows = await db.rawQuery(
        'SELECT Content FROM BibleVerse WHERE BibleVerseId BETWEEN ? AND ? ORDER BY BibleVerseId',
        [start, end],
      );
      for (final row in rows) {
        if (row['Content'] == null) continue;
        final frag = html_parser.parseFragment(decodeBlobContent(row['Content'] as Uint8List, bible.hash!));
        // Renvois (*, +) et notes de bas de page : pas dans le texte
        for (final e in frag.querySelectorAll('a.fn, a.b, a.m, sup')) {
          e.remove();
        }
        buffer.write('${frag.text} ');
      }
    }
  } catch (e) {
    AppLogger.logger.e('noteVerseText: $e');
  } finally {
    await opened?.close();
  }

  final text = buffer.toString().replaceAll(RegExp(r'[\s\u00a0]+'), ' ').trim();
  if (a['copy'] == true && text.isNotEmpty) {
    await Clipboard.setData(ClipboardData(text: '$label $text'));
  }
  return {'label': label, 'text': text};
}
