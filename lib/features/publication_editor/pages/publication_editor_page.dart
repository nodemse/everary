import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:jwpub_builder/jwpub_builder.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';
import 'package:webview_plus/webview_plus.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/core/webview/webview_utils.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/jwpub/jwpub_import.dart';
import 'package:everary/features/publication/pages/publication_menu_page.dart';
import 'package:everary/features/publication_editor/models/editor_project.dart';
import 'package:everary/features/publication_editor/pages/publication_meta_dialog.dart';
import 'package:everary/features/publication_editor/services/editor_export_service.dart';
import 'package:everary/main.dart';
import 'package:everary/shared/actions/page_navigation.dart';

/// Éditeur visuel d'une publication : la WebView (EditorView.html/js) affiche le document avec collector.css,
/// exactement comme le lecteur ; Flutter gère les documents, les images, l'enregistrement et la génération du .jwpub.
class PublicationEditorPage extends StatefulWidget {
  final EditorProject project;
  const PublicationEditorPage({super.key, required this.project});

  @override
  State<PublicationEditorPage> createState() => _PublicationEditorPageState();
}

class _PublicationEditorPageState extends State<PublicationEditorPage> {
  late final EditorProject project = widget.project;
  WebviewPlusController? _controller;
  bool _ready = false;
  int _index = 0;
  Timer? _saveTimer;
  Completer<void>? _flushWait;

  DocumentDraft get _doc => project.docs[_index];

  @override
  void dispose() {
    _saveTimer?.cancel();
    // dernier enregistrement (le HTML courant est déjà dans le modèle grâce à edOnChange)
    project.save();
    super.dispose();
  }

  String _editorFilePath() => WebViewSettingsService().getDocumentViewFilePath().replaceFirst(RegExp(r'DocumentView\.html$'), 'EditorView.html');

  void _registerHandlers(WebviewPlusController c) {
    c.addJavaScriptHandler(
      handlerName: 'edReady',
      callback: (args) {
        _ready = true;
        _loadCurrent();
      },
    );
    c.addJavaScriptHandler(
      handlerName: 'edOnChange',
      callback: (args) {
        if (args.isNotEmpty && args[0] is String) {
          _doc.html = args[0] as String;
          _scheduleSave();
        }
        final w = _flushWait;
        if (w != null && !w.isCompleted) w.complete();
      },
    );
    c.addJavaScriptHandler(
      handlerName: 'edPickImage',
      callback: (args) async {
        try {
          final res = await FilePicker.pickFiles(type: FileType.image);
          final f = res.isEmpty ? null : res.first;
          if (f == null || f.path == null) return null;
          return await project.addImage(File(f.path!));
        } catch (e) {
          AppLogger.logger.e('edPickImage: $e');
          return null;
        }
      },
    );
    c.addJavaScriptHandler(
      handlerName: 'edLinkBible',
      callback: (args) async {
        final html = args[0] as String;
        return HtmlProcessor(bibleParser: buildBibleParser()).autoLinkOnly(html);
      },
    );
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(seconds: 1), () => project.save());
  }

  String get _mediaBase => '${normalizeMediaUri(project.imagesDir.path)}/';

  Future<void> _loadCurrent() async {
    if (!_ready || _controller == null) return;
    final payload = {
      'html': _doc.html,
      'docClass': _doc.kind.docClass,
      'symbol': project.meta.symbol,
      'lang': project.meta.languageSymbol,
      'mediaBase': _mediaBase,
      'dark': Theme.of(context).brightness == Brightness.dark,
    };
    await _controller!.evaluateJavascript('EditorUI.load(${jsonEncode(payload)});');
  }

  /// Demande à la page de renvoyer son HTML maintenant, puis enregistre le projet.
  Future<void> _flush() async {
    if (_ready && _controller != null) {
      _flushWait = Completer<void>();
      await _controller!.evaluateJavascript('EditorUI.flush();');
      await _flushWait!.future.timeout(const Duration(seconds: 3), onTimeout: () {});
    }
    _saveTimer?.cancel();
    await project.save();
  }

  Future<void> _switchTo(int i) async {
    if (i == _index) return;
    await _flush();
    setState(() => _index = i);
    await _loadCurrent();
  }

  // ------------------------------------------------------------------------------------------ documents

  Future<void> _openDocuments() async {
    await _flush();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (c) => StatefulBuilder(
        builder: (c, setSheet) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(c).size.height * 0.8),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              ListTile(
                title: const Text('Documents', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Maintenez et glissez pour réordonner'),
                trailing: TextButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Ajouter'),
                  onPressed: () async {
                    final kind = await _askKind(c);
                    if (kind == null) return;
                    final d = DocumentDraft(
                      id: const Uuid().v4(),
                      title: kind.label,
                      kind: kind,
                      inToc: kind != DocKind.titlePage,
                      html: documentTemplate(kind, title: kind.label, publicationTitle: project.meta.title),
                    );
                    project.docs.add(d);
                    await project.save();
                    setSheet(() {});
                  },
                ),
              ),
              Flexible(
                child: ReorderableListView.builder(
                  shrinkWrap: true,
                  itemCount: project.docs.length,
                  onReorderItem: (a, b) async {
                    final current = _doc;
                    final d = project.docs.removeAt(a);
                    project.docs.insert(b, d);
                    _index = project.docs.indexOf(current);
                    await project.save();
                    setSheet(() {});
                  },
                  itemBuilder: (c, i) {
                    final d = project.docs[i];
                    return ListTile(
                      key: ValueKey(d.id),
                      selected: i == _index,
                      leading: Text('${i + 1}'),
                      title: Text(d.title),
                      subtitle: Text('${d.kind.label}${d.inToc ? '' : ' · hors sommaire'}${d.tocGroup == null ? '' : ' · ${d.tocGroup}'}'),
                      trailing: PopupMenuButton<String>(
                        onSelected: (v) async {
                          if (v == 'edit') {
                            await _editDocument(c, d);
                            setSheet(() {});
                          } else if (v == 'delete') {
                            if (project.docs.length <= 1) return;
                            final wasCurrent = i == _index;
                            project.docs.removeAt(i);
                            if (wasCurrent || _index >= project.docs.length) _index = 0;
                            await project.save();
                            setSheet(() {});
                            if (wasCurrent) _loadCurrent();
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('Propriétés du document')),
                          PopupMenuItem(value: 'delete', child: Text('Supprimer')),
                        ],
                      ),
                      onTap: () {
                        Navigator.pop(c);
                        _switchTo(i);
                      },
                    );
                  },
                ),
              ),
            ]),
          ),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<DocKind?> _askKind(BuildContext c) => showDialog<DocKind>(
        context: c,
        builder: (c) => SimpleDialog(
          title: const Text('Type de document'),
          children: [for (final k in DocKind.values) SimpleDialogOption(onPressed: () => Navigator.pop(c, k), child: Text(k.label))],
        ),
      );

  Future<void> _editDocument(BuildContext c, DocumentDraft d) async {
    final title = TextEditingController(text: d.title);
    final toc = TextEditingController(text: d.tocTitle ?? '');
    final group = TextEditingController(text: d.tocGroup ?? '');
    final ctx = TextEditingController(text: d.contextTitle ?? '');
    var inToc = d.inToc;
    var kind = d.kind;
    await showDialog<void>(
      context: c,
      builder: (c) => StatefulBuilder(
        builder: (c, setState) => AlertDialog(
          title: const Text('Propriétés du document'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: title, decoration: const InputDecoration(labelText: 'Titre')),
              TextField(controller: toc, decoration: const InputDecoration(labelText: 'Titre dans le sommaire (facultatif)')),
              TextField(controller: ctx, decoration: const InputDecoration(labelText: 'Sur-titre (facultatif)')),
              TextField(controller: group, decoration: const InputDecoration(labelText: 'Regroupement du sommaire (facultatif)', helperText: 'Les documents qui se suivent avec le même nom sont groupés.')),
              DropdownButtonFormField<DocKind>(
                initialValue: kind,
                decoration: const InputDecoration(labelText: 'Type'),
                items: [for (final k in DocKind.values) DropdownMenuItem(value: k, child: Text(k.label))],
                onChanged: (v) => setState(() => kind = v ?? kind),
              ),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Afficher dans le sommaire'), value: inToc, onChanged: (v) => setState(() => inToc = v)),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('Annuler')),
            TextButton(
              onPressed: () {
                d.title = title.text.trim().isEmpty ? d.title : title.text.trim();
                d.tocTitle = toc.text.trim().isEmpty ? null : toc.text.trim();
                d.tocGroup = group.text.trim().isEmpty ? null : group.text.trim();
                d.contextTitle = ctx.text.trim().isEmpty ? null : ctx.text.trim();
                d.inToc = inToc;
                d.kind = kind;
                Navigator.pop(c);
              },
              child: const Text('OK'),
            ),
          ],
        ),
      ),
    );
    await project.save();
  }

  Future<void> _editMeta() async {
    await _flush();
    if (!mounted) return;
    final m = await showPublicationMetaDialog(context, project.meta, isNew: false);
    if (m == null) return;
    project.meta = m;
    await project.save();
    setState(() {});
  }

  Future<void> _setCover() async {
    final res = await FilePicker.pickFiles(type: FileType.image);
    final f = res.isEmpty ? null : res.first;
    if (f == null || f.path == null) return;
    await project.addImage(File(f.path!), role: 'cvr');
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Image de couverture enregistrée.')));
  }

  // ------------------------------------------------------------------------------------------ génération

  Future<void> _generate() async {
    await _flush();
    if (!mounted) return;
    showDialog<void>(context: context, barrierDismissible: false, builder: (_) => const AlertDialog(content: Row(children: [CircularProgressIndicator(), SizedBox(width: 20), Text('Génération du .jwpub…')])));
    ({File file, BuildResult result})? built;
    Object? error;
    try {
      built = await buildProjectJwpub(project);
    } catch (e, st) {
      error = e;
      AppLogger.logger.e('Génération jwpub', error: e, stackTrace: st);
    }
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pop();

    if (built == null) {
      await showDialog<void>(context: context, builder: (c) => AlertDialog(title: const Text('Échec de la génération'), content: Text('$error'), actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Fermer'))]));
      return;
    }
    final b = built;
    final exports = Directory(p.join(project.dir.path, 'exports'));
    await exports.create(recursive: true);
    final saved = await b.file.copy(p.join(exports.path, b.result.fileName));

    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(b.result.hasErrors ? 'Généré avec des erreurs' : 'Publication générée'),
        content: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text('${b.result.fileName} · ${(b.result.jwpub.length / 1024).round()} Ko'),
            const SizedBox(height: 4),
            SelectableText(saved.path, style: const TextStyle(fontSize: 12)),
            if (b.result.issues.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text('Remarques :', style: TextStyle(fontWeight: FontWeight.bold)),
              for (final i in b.result.issues) Padding(padding: const EdgeInsets.only(top: 4), child: Text('• ${i.toString()}', style: TextStyle(color: i.error ? Colors.red : null, fontSize: 13))),
            ],
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Fermer')),
          TextButton(
            onPressed: () async {
              await SharePlus.instance.share(ShareParams(files: [XFile(saved.path)]));
            },
            child: const Text('Partager / enregistrer'),
          ),
          if (!b.result.hasErrors)
            TextButton(
              onPressed: () async {
                Navigator.pop(c);
                await _install(saved);
              },
              child: const Text('Ouvrir dans Everary'),
            ),
        ],
      ),
    );
  }

  Future<void> _install(File f) async {
    try {
      final pub = await jwpubUnzip(await f.readAsBytes(), update: true);
      if (pub == null) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Everary n’a pas pu importer ce fichier.')));
        return;
      }
      CatalogDatabase().updateCatalogCategories(EverarySettings().libraryLanguage.value);
      showPage(PublicationMenuPage(publication: pub));
    } catch (e, st) {
      AppLogger.logger.e('Import jwpub généré', error: e, stackTrace: st);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Import impossible : $e')));
    }
  }

  // ------------------------------------------------------------------------------------------ UI

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _flush();
      },
      child: AppPage(
        isWebview: true,
        appBar: AppBar(
          title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(project.meta.title, style: const TextStyle(fontSize: 16), overflow: TextOverflow.ellipsis),
            Text(_doc.title, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis),
          ]),
          actions: [
            IconButton(tooltip: 'Documents', icon: const Icon(Icons.list_alt), onPressed: _openDocuments),
            IconButton(tooltip: 'Générer le .jwpub', icon: const Icon(Icons.publish), onPressed: _generate),
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'meta') _editMeta();
                if (v == 'cover') _setCover();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'meta', child: Text('Propriétés de la publication')),
                PopupMenuItem(value: 'cover', child: Text('Image de couverture…')),
              ],
            ),
          ],
        ),
        body: WebviewWidget(
          key: ValueKey('editor${project.id}'),
          webViewEnvironment: webViewEnvironment,
          initialSettings: getWebViewSettings(isDark: dark),
          contextMenuItems: const [],
          initialFile: _editorFilePath(),
          onWebViewCreated: (c) {
            _controller = c;
            _registerHandlers(c);
          },
          onReceivedError: (controller, request, error, description) {
            AppLogger.logger.e('WebView (éditeur) error: $error on $request, description: $description');
          },
          onNavigationRequest: (controller, uri) async {
            final url = uri.toString();
            return url.endsWith('.html') || url.endsWith('.css') || url.endsWith('.js') || url.endsWith('.woff2') || url.endsWith('.woff');
          },
        ),
      ),
    );
  }
}
