import 'package:everary/features/study/collections_page.dart';
import 'package:everary/core/utils/debug_utils.dart';
import 'package:everary/app/startup/copy_assets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:everary/core/ui/jw_design_theme.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:webview_plus/webview_plus.dart';

import 'package:everary/core/ui/smooth_wheel_scroll.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/core/constants/bible_clues_info.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/core/webview/webview_utils.dart';
import 'package:everary/data/controllers/block_ranges_controller.dart';
import 'package:everary/data/controllers/notes_controller.dart';
import 'package:everary/data/controllers/tags_controller.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/userdata/block_range.dart';
import 'package:everary/data/models/userdata/note.dart';
import 'package:everary/data/models/userdata/tag.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/features/notes/controllers/note_controller.dart';
import 'package:everary/features/notes/pages/tag_page.dart';
import 'package:everary/features/notes/utils/tag_filter.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/main.dart';
import 'package:everary/shared/actions/note_webview_actions.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';

/// Page d'une note. TOUTE l'interface de la note (titre, texte riche + barre d'outils, catégories et leurs
/// suggestions) est dans la WebView : webapp/NoteView.html + NoteView.js (window.NoteUI), le même composant
/// que celui utilisé par DocumentView.js. Flutter ne garde que l'app bar et le lien vers la publication.
class NotePage extends StatefulWidget {
  final Note note;
  final String? searchQuery;

  /// true UNIQUEMENT pour une note qui vient d'être créée : place le curseur (et ouvre le clavier). Faux = ouverture d'une note existante.
  final bool autoFocus;

  const NotePage({super.key, required this.note, this.searchQuery, this.autoFocus = false});

  @override
  _NotePageState createState() => _NotePageState();
}

class _NotePageState extends State<NotePage> {
  late Note _note;
  late Future<Map<String, dynamic>> _dataFuture;

  late NotesController _notesController;
  late TagsController _tagsController;

  WebviewPlusController? _controller;
  bool _webReady = false;
  /// false tant que la note n'est pas dessinée : un cache à la couleur de la note masque la WebView
  /// (sinon elle apparaît blanche un instant avant son premier rendu).
  final ValueNotifier<bool> _revealed = ValueNotifier(false);

  // globalFixedKeyboardHeight (la page Flutter n'est jamais redimensionnée par le clavier) sert à deux choses :
  //  - remonter le widget « publication liée » posé par-dessus la WebView ;
  //  - dire à la WebView la hauteur du clavier : setBottomInset(hauteur du widget SANS clavier, hauteur du clavier).
  // Un seul appel JS par palier (globalFixedKeyboardHeight saute directement à la hauteur finale), jamais un par frame.
  final GlobalKey _footerKey = GlobalKey();
  Timer? _insetTimer;
  Timer? _revealTimer;
  double _sentFooter = -1;
  double _sentKeyboard = -1;

  void _scheduleInsets() {
    _insetTimer?.cancel();
    _insetTimer = Timer(const Duration(milliseconds: 16), _pushInsets);   // globalFixedKeyboardHeight change par paliers (pas image par image) : on prévient la WebView tout de suite
  }

  void _pushInsets({bool force = false}) {
    if (!mounted || !_webReady) return;
    final box = _footerKey.currentContext?.findRenderObject() as RenderBox?;
    final double footer = (box != null && box.hasSize) ? box.size.height : 0.0;
    final double kb = GlobalKeyService.everaryAppKey.currentState!.globalFixedKeyboardHeight.value.toDouble();
    if (!force && (footer - _sentFooter).abs() < 1 && (kb - _sentKeyboard).abs() < 1) return;
    _sentFooter = footer;
    _sentKeyboard = kb;
    _controller?.evaluateJavascript('setBottomInset(${footer.round()}, ${kb.round()});');
  }
  bool? _lastDark;
  String? _lastLang;

  @override
  void initState() {
    super.initState();

    _note = widget.note;

    _notesController = context.read<NotesController>();
    _tagsController = context.read<TagsController>();
    // Plus chargés au démarrage : demandés ici (idempotent, instantané s'ils sont déjà chargés).
    _notesController.loadNotes();
    _tagsController.loadTags();
    _tagsController.addListener(_pushTagsToWebView);

    _dataFuture = resolveDependenciesCached(widget.note);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Affiche le widget avec la note sur la page principale
      NoteController().show(widget.note);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (_lastDark != null && _lastDark != isDark && _webReady) {
      _eval('changeTheme($isDark);');
      _pushColorToWebView();
    }
    _lastDark = isDark;

    // Changement de langue de l'app : on renvoie les textes (infobulles, placeholders) au WebView
    final lang = Localizations.localeOf(context).toLanguageTag();
    if (_lastLang != null && _lastLang != lang && _webReady) {
      _eval('updateStrings(${jsonEncode(WebViewSettingsService().getWebViewStrings())});');
    }
    _lastLang = lang;
  }

  @override
  void dispose() {
    _tagsController.removeListener(_pushTagsToWebView);
    _insetTimer?.cancel();
    _revealTimer?.cancel();
    _revealed.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // WebView
  // ---------------------------------------------------------------------------
  String _hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  Future<void> _eval(String js) async {
    final c = _controller;
    if (c == null || !_webReady || !mounted) return;
    try {
      await c.evaluateJavascript(js);
    } catch (e) {
      AppLogger.logger.w('NotePage JS a échoué : $e');
    }
  }

  /// Le surlignage (block range) lié à la note prend la même couleur : on met à jour le
  /// BlockRangesController (mémoire + base) pour que le document / texte du jour ouvert
  /// dessous affiche la bonne couleur. Sans surlignage associé, rien à faire.
  void _syncBlockRangeColor(int colorIndex) {
    final String? userMarkGuid = _note.userMarkGuid;
    if (userMarkGuid == null || userMarkGuid.isEmpty) return;
    final BlockRangesController blockRanges = context.read<BlockRangesController>();
    final BlockRange? blockRange = blockRanges.blockRanges.firstWhereOrNull((b) => b.userMarkGuid == userMarkGuid);
    // On garde le style (surligné, souligné…) existant : seule la couleur change
    blockRanges.changeBlockRangeStyle(userMarkGuid, blockRange?.styleIndex ?? 0, colorIndex);
  }

  void _pushColorToWebView() {
    if (!mounted) return;
    _eval('setNoteColor(${jsonEncode(_hex(_note.getColor(context)))});');
  }

  void _pushTagsToWebView() {
    _eval('updateTags(${jsonEncode(_tagsController.tags.map((t) => t.toMap()).toList())});');
  }

  /// Force l'envoi immédiat de ce qui est en cours de saisie (avant de quitter la page).
  Future<void> _flushNote() => _eval('flushNote();');

  Future<void> _initWebView() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final data = {
      'guid': _note.guid,
      'title': _note.title ?? '',
      'content': _note.content ?? '',
      'tagsId': _note.tagsId.join(','),
      'colorIndex': _note.colorIndex,
      'colorHex': _hex(_note.getColor(context)),
      'isDark': isDark,
      'fontSize': WebViewSettingsService().fontSize,
      'searchQuery': widget.searchQuery,
      'scrollTop': noteController.scrollOffsets[_note.guid] ?? 0,
      'autoFocus': _shouldFocusContent,
      'tags': _tagsController.tags.map((t) => t.toMap()).toList(),
      'bible': await buildNoteBibleConfig(),
      'lang': Localizations.localeOf(context).languageCode,
      'isRtl': Directionality.of(context) == TextDirection.rtl,
      'strings': WebViewSettingsService().getWebViewStrings(),
    };
    await _controller?.evaluateJavascript('initNote(${jsonEncode(data)});');
    _webReady = true;
    _pushInsets(force: true);
    // Le cache de couleur n'est retiré que quand la page confirme qu'elle est dessinée (handler 'onNoteRendered').
    // Filet de sécurité : si le signal n'arrive pas, on révèle quand même après un délai.
    _revealTimer?.cancel();
    _revealTimer = Timer(const Duration(milliseconds: 1200), _reveal);
  }

  void _reveal() {
    _revealTimer?.cancel();
    if (!mounted) return;
    _revealed.value = true;
    _focusNewNote();
  }

  bool _focusDone = false;

  /// Focus dans le contenu : note qui vient d'être créée OU note dont le contenu est vide.
  bool get _shouldFocusContent => widget.autoFocus || (_note.content ?? '').trim().isEmpty;

  /// Note neuve : la WebView doit recevoir le focus natif (sinon, surtout sur Windows, le focus JS reste sans effet).
  /// Fait après le rendu ET la transition de page, avec plusieurs tentatives (le focus peut être repris ailleurs).
  void _focusNewNote() {
    if (!_shouldFocusContent || _focusDone) return;
    _focusDone = true;
    for (final ms in [150, 450, 900]) {
      Future.delayed(Duration(milliseconds: ms), () async {
        if (!mounted) return;
        try {
          FocusManager.instance.primaryFocus?.unfocus();
          await _controller?.requestFocus();
          await _controller?.evaluateJavascript('focusNoteContent();');
        } catch (_) {}
      });
    }
  }

  void _registerHandlers(WebviewPlusController controller) {
    // Enregistrement de la note (titre + HTML) : 150 ms après la dernière frappe
    controller.addJavaScriptHandler(
      handlerName: 'updateNote',
      callback: (args) {
        final m = args[0];
        _notesController.updateNote(m['Guid'] as String, m['Title'] as String, m['Content'] as String);
      },
    );

    // --- Catégories (mêmes handlers que DocumentPage) ---
    controller.addJavaScriptHandler(
      handlerName: 'getFilteredTags',
      callback: (args) {
        final String query = args[0] as String;
        final List<dynamic> dynamicTags = args[1] as List<dynamic>;
        final List<int> tagsId = dynamicTags.whereType<int>().cast<int>().toList();
        return getFilteredTags(query, tagsId).map((t) => t.toMap()).toList();
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'addTag',
      callback: (args) async {
        final Tag tag = await _tagsController.addTag(args[0]['Name'] as String);
        return {'Tag': tag.toMap()};
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'addTagIdToNote',
      callback: (args) {
        _notesController.addTagIdToNote(args[0]['Guid'] as String, args[0]['TagId'] as int);
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'removeTagIdFromNote',
      callback: (args) {
        _notesController.removeTagIdFromNote(args[0]['Guid'] as String, args[0]['TagId'] as int);
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'openTagPage',
      callback: (args) async {
        await _closeKeyboard();
        final tag = _tagsController.tags.firstWhereOrNull((t) => t.id == args[0]['TagId']);
        if (tag == null) return;
        await _flushNote();
        showPage(TagPage(tag: tag));
      },
    );

    // --- Liens dans la note ---
    controller.addJavaScriptHandler(
      handlerName: 'openVerse',
      callback: (args) async {
        await _closeKeyboard();
        if (!mounted) return;
        await openNoteVerse(context, Map<String, dynamic>.from(args[0]));
      },
    );

    registerNoteLinkHandlers(controller);

    controller.addJavaScriptHandler(
      handlerName: 'pickNoteLink',
      callback: (args) async {
        return await pickNoteLink(context, args[0]['kind'] as String);
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'openJwLink',
      callback: (args) async {
        await _closeKeyboard();
        if (!mounted) return;
        await openNoteJwLink(context, args[0]['href'] as String);
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'openLink',
      callback: (args) async {
        await _closeKeyboard();
        if (!mounted) return;
        await openNoteLink(context, args[0]['url'] as String);
      },
    );

    // --- Images des notes (IndependentMedia) : pickNoteImage / saveNoteImage / getNoteImage ---
    registerNoteImageHandlers(controller);

    // Redonne le focus natif à la WebView (après le sélecteur d'image, un menu, etc.) : sans lui, focus() JS reste sans
    // effet et le clavier ne revient pas. NoteView.js l'appelle (focusBelowImage / refocusAfterPicker) : sans ce handler,
    // après le choix d'une image le clavier disparaissait et le curseur n'était plus visible.
    controller.addJavaScriptHandler(
      handlerName: 'requestWebViewFocus',
      callback: (args) async {
        Future<void> give() async {
          if (!mounted) return;
          try {
            FocusManager.instance.primaryFocus?.unfocus();
            await _controller?.requestFocus();
          } catch (_) {}
        }

        await give();
        if (isDesktop()) {
          for (final ms in const [150, 350, 700]) {
            Future.delayed(Duration(milliseconds: ms), give);
          }
        }
      },
    );

    // Position de scroll de la note : mémorisée pour la retrouver quand on rouvre la note depuis le widget
    controller.addJavaScriptHandler(
      handlerName: 'onNoteScroll',
      callback: (args) {
        if (args.isEmpty) return;
        final double? top = double.tryParse(args[0].toString());
        if (top != null) noteController.scrollOffsets[_note.guid] = top;
      },
    );

    // La page a dessiné la note (double requestAnimationFrame côté JS) : on peut retirer le cache de couleur
    controller.addJavaScriptHandler(
      handlerName: 'onNoteRendered',
      callback: (args) => _reveal(),
    );

    // Un tap dans la WebView ne remonte pas à Flutter : on enlève le focus d'un éventuel champ Flutter
    controller.addJavaScriptHandler(
      handlerName: 'onWebTap',
      callback: (args) {
        if (mounted && FocusScope.of(context).hasFocus) FocusScope.of(context).unfocus();
      },
    );
  }

  /// Ferme le clavier, qu'il appartienne à la WebView (éditeur de la note) ou à un champ Flutter.
  Future<void> _closeKeyboard() async {
    if (mounted) FocusManager.instance.primaryFocus?.unfocus();
    try {
      await _controller?.evaluateJavascript(
          'if (document.activeElement) document.activeElement.blur(); var s = getSelection(); if (s) s.removeAllRanges();');
    } catch (_) {}
    await SystemChannels.textInput.invokeMethod('TextInput.hide');
  }

  /// Chemin de NoteView.html : à côté de DocumentView.html (même dossier d'assets copié par CopyAssets).
  String _noteViewFilePath() =>
      WebViewSettingsService().getDocumentViewFilePath().replaceFirst(RegExp(r'DocumentView\.html$'), 'NoteView.html');

  /// Cache de FUTURES : pas de requête dupliquée, pas de relance au rebuild.
  static final Map<String, Future<Map<String, dynamic>>> _cache = {};

  static Future<Map<String, dynamic>> resolveDependenciesCached(Note note) {
    return _cache.putIfAbsent(note.guid, () => _resolve(note));
  }

  static Future<Map<String, dynamic>> _resolve(Note note) async {
    final loc = note.location;

    Publication? pub;
    Media? media;
    String docTitle = '';

    try {
      if (loc.type == 1 || loc.type == 0) {
        if (loc.keySymbol != null && loc.issueTagNumber != null && loc.mepsLanguageId != null) {
          pub = PublicationRepository().getAllPublications().firstWhereOrNull((p) =>
              p.keySymbol == loc.keySymbol &&
              p.issueTagNumber == loc.issueTagNumber &&
              p.mepsLanguage.languageId == loc.mepsLanguageId);

          pub ??= await CatalogDatabase().searchPub(loc.keySymbol!, loc.issueTagNumber!, loc.mepsLanguageId!);
        }

        if (pub != null && pub.isDownloadedNotifier.value) {
          if (pub.isBible() &&
              loc.bookNumber != null &&
              loc.chapterNumber != null) {
            docTitle = BibleCluesInfo().getVerse(
              loc.bookNumber!,
              loc.chapterNumber!,
              note.blockIdentifier ?? 0,
            );
          }
          else {
            if (pub.documentsManager == null) {
              final db = await openReadOnlyDatabase(pub.databasePath!, singleInstance: false);
              try {
                final rows = await db.rawQuery(
                  'SELECT Title FROM Document WHERE MepsDocumentId = ?',
                  [loc.mepsDocumentId],
                );
                if (rows.isNotEmpty) docTitle = rows.first['Title'] as String;
              }
              finally {
                // IMPORTANT : fermer la connexion pour éviter la fuite
                await db.close();
              }
            }
            else {
              final doc = pub.documentsManager!.documents.firstWhereOrNull((d) => d.mepsDocumentId == loc.mepsDocumentId);
              docTitle = doc?.title ?? '';
            }
          }
        }
      }
      else if (loc.type == 2 || loc.type == 3) {
        media = await MediatorDatabase().getMediaItem(keySymbol: loc.keySymbol, track: loc.track, documentId: loc.mepsDocumentId, issueTagNumber: loc.issueTagNumber, mepsLanguage: loc.mepsLanguageId, isVideo: loc.type == 2);
      }
    }
    catch (_) {
      // On n'empêche pas l'affichage de la note si la résolution échoue
    }

    return {'pub': pub, 'media': media, 'docTitle': docTitle};
  }

  /// Debug (hot reload) : recopie les fichiers webapp depuis les assets puis recharge la WebView.
  @override
  void reassemble() {
    super.reassemble();
    if (kDebugMode) {
      CopyAssets.copyWebAppFolder().then((value) async {
        await _controller?.reload();
        printTime('Rechargement de la page terminée');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppPage(
      isNotePage: true,
      backgroundColor: _note.getColor(context),
      appBarBackgroundColor: _note.getColor(context),   // la zone de la barre d'état prend aussi la couleur de la note
      appBar: AppBar(
        backgroundColor: _note.getColor(context),
        titleSpacing: 0.0,
        leading: IconButton(
            icon: Icon(JwIcons.chevron_down, color: isDark ? AppColors.white : AppColors.grey5B5B5B),
            onPressed: () async {
              await _flushNote();
              // 2. Vérifie si un champ de texte a le focus (clavier ouvert) et le ferme
              if (FocusScope.of(context).hasFocus) {
                FocusScope.of(context).unfocus();
              }

              // 3. Effectue la navigation après avoir fermé tout ce qui est ouvert
              GlobalKeyService.mainPageKey.currentState?.handleBack(context);
            }
        ),
        actions: [
          PopupMenuButton(
            icon: Icon(JwIcons.three_dots_horizontal, color: jwIconColor(context, isDark ? AppColors.white : AppColors.grey5B5B5B)),
            itemBuilder: (context) => [
              // 1. Option Supprimer
              AppPopupMenuItem(
                child: ListTile(
                  leading: const Icon(JwIcons.trash),
                  title: Text(i18n().action_delete),
                  contentPadding: EdgeInsets.zero,
                  onTap: () {
                    Navigator.pop(context);
                    GlobalKeyService.mainPageKey.currentState?.handleBack(context);
                    _notesController.removeNote(_note.guid);
                  },
                ),
              ),
              
              AppPopupMenuItem(
                onTap: () async {
                  await _flushNote();
                  await collectEntry(() async => noteCollectionData(_note));
                },
                child: ListTile(leading: const Icon(JwIcons.folder), title: Text(i18n().va_collect), contentPadding: EdgeInsets.zero),
              ),

              // 2. Option Changer la couleur avec la grille intégrée
              AppPopupMenuItem<String>(
                enabled: false, // Empêche de fermer le menu au clic sur la grille
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12), // 8 en haut : décolle la grille de « Supprimer »
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 180, // Limite la largeur pour faire une jolie grille de carrés
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: List.generate(9, (index) {
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                widget.note.colorIndex = index;
                              });
                              _notesController.changeNoteColor(_note.guid, 0, index);
                              _syncBlockRangeColor(index);
                              Navigator.pop(context); // Ferme proprement le menu principal
                              _pushColorToWebView();
                            },
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: _note.getIndicatorColor(context, colorId: index),
                                border: Border.all(
                                  color: _note.colorIndex == index ? Colors.white : Colors.transparent,
                                  width: 2,
                                ),
                                borderRadius: BorderRadius.circular(0),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          IconButton(
            icon: Icon(JwIcons.x, color: isDark ? AppColors.white : AppColors.grey5B5B5B),
            onPressed: () async {
              await _flushNote();
              // 2. Vérifie si un champ de texte a le focus (clavier ouvert) et le ferme
              if (FocusScope.of(context).hasFocus) {
                FocusScope.of(context).unfocus();
              }

NoteController().hide();
              
              GlobalKeyService.mainPageKey.currentState?.handleBack(context);
            },
          ),
        ],
      ),
      // La WebView prend TOUT l'espace ; la publication liée est posée par-dessus (Stack) et la page garde une marge basse égale à sa hauteur.
      body: Stack(
        children: [
          // 1. NOTE COMPLÈTE : titre, texte riche + barre d'outils, catégories (tout est dans la WebView)
          Positioned.fill(
            child: NoSmoothWheel(child: WebviewWidget(
              key: ValueKey('note${_note.guid}'),
              webViewEnvironment: webViewEnvironment,
              initialSettings: getNoteWebviewSettings(_note.getColor(context)),   // fond = couleur de la note dès le démarrage
              contextMenuItems: const [],
              initialFile: _noteViewFilePath(),
              initialCss: getNoteWebviewCss(_note.getColor(context)),
              onWebViewCreated: (controller) {
                _controller = controller;
                _registerHandlers(controller);
              },
              onReceivedError: (controller, request, error, description) {
                AppLogger.logger.e('WebView (note) error: $error on $request, description: $description');
              },
              onNavigationRequest: (controller, uri) async {
                // Seuls les fichiers locaux de l'application se chargent ici ; les liens passent par les handlers JS.
                final url = uri.toString();
                return url.endsWith('.html') || url.endsWith('.css') || url.endsWith('.js') ||
                    url.endsWith('.woff2') || url.endsWith('.woff') || url.endsWith('.ttf') || url.endsWith('.otf') ||
                    url.endsWith('.svg') || url.endsWith('.png');
              },
              onDOMContentLoaded: (controller, url) async {
                await _initWebView();
              },
            )),
          ),

          // Cache à la couleur de la note jusqu'au premier rendu de la WebView
          Positioned.fill(
            child: IgnorePointer(
              child: ValueListenableBuilder<bool>(
                valueListenable: _revealed,
                builder: (context, revealed, _) => AnimatedOpacity(
                  opacity: revealed ? 0 : 1,
                  duration: const Duration(milliseconds: 120),
                  child: ColoredBox(color: _note.getColor(context)),
                ),
              ),
            ),
          ),

          // 2. ZONE FIXE EN BAS (PUBLICATION LIÉE) : décalée du clavier par un simple Padding (le contenu ne se reconstruit pas à chaque frame)
          // Bande à la couleur de la note sous la publication, derrière les boutons de navigation système
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: AppDimensions.getBottomPadding(),
            child: ColoredBox(color: _note.getColor(context)),
          ),

          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            // Remonté de globalFixedKeyboardHeight (son contenu n'est pas reconstruit à chaque changement)
            child: AnimatedBuilder(
              animation: GlobalKeyService.everaryAppKey.currentState!.globalFixedKeyboardHeight,
              builder: (context, child) {
                _scheduleInsets();   // le clavier a changé : la WebView est prévenue (debounce)
                // Clavier fermé : on remonte la publication au-dessus des boutons de navigation système.
                // Clavier ouvert : sa hauteur inclut déjà cette barre, donc pas de cumul.
                final double keyboard = GlobalKeyService.everaryAppKey.currentState!.globalFixedKeyboardHeight.value;
                return Padding(
                  padding: EdgeInsets.only(bottom: keyboard > 0 ? keyboard : AppDimensions.getBottomPadding()),
                  child: child,
                );
              },
              child: ColoredBox(
                key: _footerKey,
                color: _note.getColor(context),   // masque le texte qui défile sous la publication
                child: Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.s30, right: AppSpacing.s30, bottom: 20),
            child: FutureBuilder<Map<String, dynamic>>(
                  future: _dataFuture,
                    builder: (context, snapshot) {
                      _scheduleInsets();
                      if (!snapshot.hasData || snapshot.data == null) return const SizedBox.shrink();
            
                      final data = snapshot.data!;
                      final pub = data['pub'];
                      final media = data['media'];
                      final docTitle = data['docTitle'] ?? '';
            
                      if (pub != null || media != null) {
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(height: AppSpacing.s12),
                            const Divider(color: AppColors.greyC0C0C0, height: 1, thickness: 1),
                            const SizedBox(height: AppSpacing.s10),
                            InkWell(
                              onTap: () async {
                                // Ouverture de la publication liée : le clavier se ferme (WebView comprise)
                                await _closeKeyboard();
                                if (!context.mounted) return;

                                final loc = widget.note.location;
            
                                if (loc.mepsDocumentId != null) {
                                  showDocumentPage(
                                    context,
                                    loc.mepsDocumentId!,
                                    loc.mepsLanguageId!,
                                    startParagraphId: widget.note.blockIdentifier,
                                    endParagraphId: widget.note.blockIdentifier,
                                    launchInWeb: false,
                                  );
                                } else if (loc.bookNumber != null && loc.chapterNumber != null) {
                                  showChapterView(
                                    context,
                                    loc.keySymbol!,
                                    loc.mepsLanguageId!,
                                    loc.bookNumber!,
                                    loc.chapterNumber!,
                                    firstVerseNumber: widget.note.blockIdentifier,
                                    lastVerseNumber: widget.note.blockIdentifier,
                                  );
                                } 
                                else if (loc.type == 2) {
                                  Media? mediaItem = await MediatorDatabase().getMediaItem(
                                    keySymbol: loc.keySymbol,
                                    track: loc.track,
                                    documentId: loc.mepsDocumentId,
                                    issueTagNumber: loc.issueTagNumber,
                                    mepsLanguage: loc.mepsLanguageId,
                                    isVideo: false,
                                  );
                                  mediaItem?.showPlayer(context);
                                } 
                                else if (loc.type == 3) {
                                  Media? mediaItem = await MediatorDatabase().getMediaItem(
                                    keySymbol: loc.keySymbol,
                                    track: loc.track,
                                    documentId: loc.mepsDocumentId,
                                    issueTagNumber: loc.issueTagNumber,
                                    mepsLanguage: loc.mepsLanguageId,
                                    isVideo: true,
                                  );
            
                                  mediaItem?.showPlayer(context);
                                }
                              },
                              child: Row(
                                children: [
                                  ImageCachedWidget(
                                    imageUrl: pub?.imageSqr ?? (media?.images?.squareImageUrl ?? media?.images?.squareFullSizeImageUrl ?? media?.imagePath),
                                    icon: pub != null 
                                        ? pub.category.icon 
                                        : (media is Audio ? JwIcons.headphones__simple : JwIcons.video),
                                    height: 35,
                                    width: 35,
                                  ),
                                  const SizedBox(width: AppSpacing.s8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          pub != null 
                                              ? (docTitle.isEmpty ? pub.getShortTitle() : docTitle) 
                                              : (media?.title ?? ''),
                                          style: TextStyle(fontSize: 14, height: 1, color: isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          pub != null 
                                              ? (docTitle.isEmpty ? pub.getSymbolAndIssue() : pub.getShortTitle()) 
                                              : (media is Audio 
                                                  ? i18n().pub_type_audio_programs 
                                                  : (media is Video ? i18n().label_videos : media?.title ?? '')),
                                          style: TextStyle(fontSize: 11, height: 1, color: isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
          ),
          ),
                ),
              ),
        ],
      ),
    );
  }
}