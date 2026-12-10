import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:uuid/uuid.dart';
import 'package:provider/provider.dart';
import 'package:webview_plus/webview_plus.dart';

import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/data/controllers/block_ranges_controller.dart';
import 'package:everary/data/controllers/notes_controller.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/notes/pages/note_page.dart';
import 'package:everary/features/search/pages/search_page.dart';

/// Surlignage dans la WebView légère ContentView (aperçu d'un livre de la Bible, hors ligne et en ligne).
///
/// Côté JS : ContentHighlight.js. Les surlignages sont enregistrés sur l'emplacement du document affiché
/// (MepsDocumentId + langue + publication), le même que celui utilisé par le dialog de base et par DocumentView :
/// ils sont donc partagés partout.
class ContentHighlightBridge {
  ContentHighlightBridge({
    required this.context,
    required this.publication,
    required this.mepsDocumentId,
  });

  final BuildContext context;
  final Publication publication;
  final int mepsDocumentId;

  BlockRangesController get _controller => context.read<BlockRangesController>();

  /// À appeler dans onWebViewCreated : les handlers que ContentHighlight.js utilise pour enregistrer.
  void registerHandlers(WebviewPlusController controller) {
    controller.addJavaScriptHandler(
      handlerName: 'addBlockRanges',
      callback: (args) async {
        await _controller.addBlockRanges(
          args[0] as String,
          args[1] as int,
          args[2] as int,
          args[3] as List<dynamic>,
          location: locationFromJs(args[4]),
        );
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'removeBlockRange',
      callback: (args) async {
        await _controller.removeBlockRange(args[0]['UserMarkGuid'] as String);
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'changeBlockRangeStyle',
      callback: (args) async {
        await _controller.changeBlockRangeStyle(
          args[0]['UserMarkGuid'] as String,
          args[0]['StyleIndex'] as int,
          args[0]['ColorIndex'] as int,
        );
      },
    );

    // Boutons « copier » et « rechercher » de la toolbar (mêmes handlers que DocumentView)
    controller.addJavaScriptHandler(
      handlerName: 'copyText',
      callback: (args) async {
        Clipboard.setData(ClipboardData(text: args[0]['text'] as String));
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'search',
      callback: (args) async {
        showPage(SearchPage(query: args[0]['query'] as String));
      },
    );

    // Note sur un paragraphe / un surlignage / une sélection : crée la note (même emplacement que les surlignages)
    // puis l'ouvre en plein écran pour la saisie
    controller.addJavaScriptHandler(
      handlerName: 'addNote',
      callback: (args) async {
        final arg = args[0];
        final note = await context.read<NotesController>().addNoteWithGuid(
          const Uuid().v4(),
          (arg['Title'] as String?) ?? '',
          arg['UserMarkGuid'] as String?,
          arg['BlockType'] as int,
          arg['BlockIdentifier'] as int,
          0,
          (arg['ColorIndex'] as int?) ?? 0,
          location: locationFromJs(arg['Location']),
        );
        // Note neuve : curseur et clavier directement dans le contenu
        if (context.mounted) await showPage(NotePage(note: note, autoFocus: true));
        return note.toMap();
      },
    );

    // Toucher l'icône d'une note : ouvre la note en plein écran
    controller.addJavaScriptHandler(
      handlerName: 'openNote',
      callback: (args) async {
        final note = context.read<NotesController>().getNoteByGuid(args[0]['Guid'] as String);
        if (note != null && context.mounted) await showPage(NotePage(note: note));
      },
    );
  }

  WebviewPlusController? _webController;
  Timer? _refreshTimer;
  bool _started = false;
  bool _disposed = false;
  BlockRangesController? _blockRanges;
  NotesController? _notes;

  Future<Map<String, dynamic>> _buildConfig() async {
    final languageId = publication.mepsLanguage.languageId;
    final blockRanges = await UserdataDatabase().getBlockRangesFromDocumentId(mepsDocumentId, languageId);
    final notes = await UserdataDatabase().getNotesFromDocumentId(mepsDocumentId, languageId);

    return {
      'location': {
        'mepsDocumentId': mepsDocumentId,
        'mepsLanguageId': languageId,
        'keySymbol': publication.keySymbol,
        'issueTagNumber': publication.issueTagNumber,
      },
      'blockRanges': blockRanges.map((b) => b.toMap()).toList(),
      'notes': notes
          .map((n) => {
                'guid': n['Guid'],
                'blockIdentifier': n['BlockIdentifier'],
                'userMarkGuid': n['UserMarkGuid'],
                'colorIndex': n['ColorIndex'] ?? 0,
              })
          .toList(),
      'styleIndex': WebViewSettingsService().styleIndex,
      'colorIndex': WebViewSettingsService().colorIndex,
    };
  }

  /// À appeler une fois le HTML injecté : relit les surlignages et les notes enregistrés et active le surlignage.
  /// Ensuite, tout changement (ici ou dans une autre page, par ex. au retour d'un chapitre) rafraîchit l'aperçu.
  Future<void> start(WebviewPlusController controller) async {
    if (_disposed) return;
    _webController = controller;

    // Les contrôleurs sont gardés ICI (le context n'est plus utilisable dans dispose : widget déjà désactivé)
    if (!_started) {
      _started = true;
      _blockRanges = context.read<BlockRangesController>()..addListener(_scheduleRefresh);
      _notes = context.read<NotesController>()..addListener(_scheduleRefresh);
    }

    final config = await _buildConfig();
    if (_disposed) return;
    await controller.evaluateJavascript(
      'if (window.ContentHighlight) ContentHighlight.init(${jsonEncode(config)});',
    );
  }

  void _scheduleRefresh() {
    if (_disposed) return;
    _refreshTimer?.cancel();
    _refreshTimer = Timer(const Duration(milliseconds: 200), refresh);
  }

  /// Relit surlignages et notes depuis la base et redessine l'aperçu.
  Future<void> refresh() async {
    final controller = _webController;
    if (_disposed || controller == null) return;
    try {
      final config = await _buildConfig();
      // La page a pu être fermée pendant la lecture : on ne touche plus à une WebView détruite
      if (_disposed) return;
      await controller.evaluateJavascript(
        'if (window.ContentHighlight) ContentHighlight.refresh(${jsonEncode(config)});',
      );
    } catch (_) {
      // WebView déjà détruite / rechargée : rien à rafraîchir
    }
  }

  void dispose() {
    _disposed = true;
    _refreshTimer?.cancel();
    _blockRanges?.removeListener(_scheduleRefresh);
    _notes?.removeListener(_scheduleRefresh);
    _blockRanges = null;
    _notes = null;
    _webController = null;
  }
}
