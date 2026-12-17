import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/document/models/document.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:material_ui/material_ui.dart';

/// Destination choisie dans le sélecteur : un document (semaine, chapitre) et, pour la Bible, un verset.
class DocumentNavigatorResult {
  final int documentIndex;
  final int? verse;
  const DocumentNavigatorResult(this.documentIndex, {this.verse});
}

/// Le titre de la barre d'app propose-t-il un sélecteur (chevron vers le bas) ?
/// - Bible : livre -> chapitre -> verset
/// - Cahiers / Tour de Garde d'étude (réunions) : liste des semaines / articles
bool documentNavigatorAvailable(Publication publication) {
  final dm = publication.documentsManager;
  if (dm == null || dm.documents.length < 2) return false;
  if (dm.documents.any((d) => d.isBibleChapter())) return true;
  final String key = publication.keySymbol.toLowerCase();
  return key.startsWith('mwb') || RegExp(r'^w[a-z]?(_|\d|$)').hasMatch(key);
}

/// Ouvre le sélecteur adapté (Bible ou semaines) ; null si l'utilisateur annule.
Future<DocumentNavigatorResult?> showDocumentNavigatorDialog(
  BuildContext context,
  Publication publication,
) {
  final dm = publication.documentsManager!;
  final bool isBible = dm.documents.any((d) => d.isBibleChapter());
  return isBible
      ? showAppDialog<DocumentNavigatorResult>(
          context: context,
          titleText: publication.getShortTitle(),
          useHorizontalPadding: true,
          content: _BibleNavigator(documents: dm.documents, currentIndex: dm.selectedDocumentId),
          buttons: [AppDialogButton(label: i18n().action_cancel_uppercase)],
        )
      : showAppDialog<DocumentNavigatorResult>(
          context: context,
          titleText: publication.getShortTitle(),
          useHorizontalPadding: true,
          content: _WeekNavigator(documents: dm.documents, currentIndex: dm.selectedDocumentId),
          buttons: [AppDialogButton(label: i18n().action_cancel_uppercase)],
        );
}

double _dialogContentHeight(BuildContext context) =>
    (MediaQuery.of(context).size.height * 0.5).clamp(240.0, 460.0);

// ─────────────────────────────────────────────────────────────────────────────
// Semaines (cahier Vie et ministère, Tour de Garde d'étude…)
// ─────────────────────────────────────────────────────────────────────────────

class _WeekNavigator extends StatefulWidget {
  final List<Document> documents;
  final int currentIndex;
  const _WeekNavigator({required this.documents, required this.currentIndex});

  @override
  State<_WeekNavigator> createState() => _WeekNavigatorState();
}

class _WeekNavigatorState extends State<_WeekNavigator> {
  late final ScrollController _scroll;
  static const double _itemHeight = 52;

  @override
  void initState() {
    super.initState();
    // Ouvre la liste sur la semaine en cours de lecture
    _scroll = ScrollController(
      initialScrollOffset: ((widget.currentIndex - 2) * _itemHeight).clamp(0.0, double.infinity),
    );
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: double.maxFinite,
      height: _dialogContentHeight(context),
      child: ListView.builder(
        controller: _scroll,
        itemExtent: _itemHeight,
        itemCount: widget.documents.length,
        itemBuilder: (context, i) {
          final doc = widget.documents[i];
          final bool selected = i == widget.currentIndex;
          return ListTile(
            dense: true,
            selected: selected,
            selectedColor: theme.colorScheme.primary,
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            title: Text(doc.getDisplayTitle(), maxLines: 2, overflow: TextOverflow.ellipsis),
            trailing: selected ? const Icon(JwIcons.check_circle, size: 20) : null,
            onTap: () => Navigator.of(context).pop(DocumentNavigatorResult(i)),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Bible : livre -> chapitre -> verset
// ─────────────────────────────────────────────────────────────────────────────

class _BibleBookEntry {
  final int bookNumber;
  final String name;
  final List<int> chapterDocIndexes = []; // index (dans documents) de chaque chapitre, dans l'ordre
  _BibleBookEntry(this.bookNumber, this.name);
}

class _BibleNavigator extends StatefulWidget {
  final List<Document> documents;
  final int currentIndex;
  const _BibleNavigator({required this.documents, required this.currentIndex});

  @override
  State<_BibleNavigator> createState() => _BibleNavigatorState();
}

class _BibleNavigatorState extends State<_BibleNavigator> {
  final List<_BibleBookEntry> _books = [];
  _BibleBookEntry? _book;
  int? _docIndex; // chapitre choisi (étape verset)

  @override
  void initState() {
    super.initState();
    final Map<int, _BibleBookEntry> byBook = {};
    for (int i = 0; i < widget.documents.length; i++) {
      final d = widget.documents[i];
      if (!d.isBibleChapter() || d.bookNumber == null) continue;
      final entry = byBook.putIfAbsent(d.bookNumber!, () {
        // « Genèse 3 » -> « Genèse » (le numéro de chapitre est retiré)
        final String name = d.getDisplayTitle().replaceFirst(RegExp(r'\s*\d+\s*$'), '').trim();
        final e = _BibleBookEntry(d.bookNumber!, name.isEmpty ? '${d.bookNumber}' : name);
        _books.add(e);
        return e;
      });
      entry.chapterDocIndexes.add(i);
    }
    _books.sort((a, b) => a.bookNumber.compareTo(b.bookNumber));
    if (widget.currentIndex >= 0 && widget.currentIndex < widget.documents.length) {
      final cur = widget.documents[widget.currentIndex];
      if (cur.bookNumber != null) _book = byBook[cur.bookNumber!];
    }
  }

  /// Nombre de versets d'un chapitre (identifiants de versets consécutifs dans la base).
  int _verseCount(Document d) {
    final int? a = d.firstVerseId, b = d.lastVerseId;
    if (a == null || b == null || b < a) return 0;
    return b - a + 1;
  }

  Widget _grid(List<Widget> cells) => GridView.count(
        crossAxisCount: 5,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 1.25,
        padding: const EdgeInsets.only(top: 4, bottom: 8),
        children: cells,
      );

  Widget _cell(String label, VoidCallback onTap, {bool highlighted = false}) {
    final theme = Theme.of(context);
    return Material(
      color: highlighted ? theme.colorScheme.primary : theme.colorScheme.onSurface.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 16,
              color: highlighted ? theme.colorScheme.onPrimary : null,
              fontWeight: highlighted ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }

  /// Ligne d'en-tête avec retour à l'étape précédente.
  Widget _header(String text, VoidCallback onBack) => InkWell(
        onTap: onBack,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              const Icon(JwIcons.chevron_left, size: 20),
              const SizedBox(width: AppSpacing.s8),
              Expanded(child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis)),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cur = (widget.currentIndex >= 0 && widget.currentIndex < widget.documents.length) ? widget.documents[widget.currentIndex] : null;
    Widget body;

    if (_book == null) {
      // 1. Livres
      body = ListView.builder(
        itemCount: _books.length,
        itemBuilder: (context, i) {
          final b = _books[i];
          final bool selected = cur?.bookNumber == b.bookNumber;
          return ListTile(
            dense: true,
            selected: selected,
            selectedColor: theme.colorScheme.primary,
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            title: Text(b.name),
            onTap: () => setState(() => _book = b),
          );
        },
      );
    } else if (_docIndex == null) {
      // 2. Chapitres du livre
      final b = _book!;
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _header(b.name, () => setState(() => _book = null)),
          Expanded(
            child: _grid([
              for (int c = 0; c < b.chapterDocIndexes.length; c++)
                _cell(
                  '${widget.documents[b.chapterDocIndexes[c]].chapterNumberBible ?? c + 1}',
                  () {
                    final int idx = b.chapterDocIndexes[c];
                    // Chapitre d'un seul verset (ou inconnu) : on y va directement
                    if (_verseCount(widget.documents[idx]) <= 1) {
                      Navigator.of(context).pop(DocumentNavigatorResult(idx));
                    } else {
                      setState(() => _docIndex = idx);
                    }
                  },
                  highlighted: b.chapterDocIndexes[c] == widget.currentIndex,
                ),
            ]),
          ),
        ],
      );
    } else {
      // 3. Versets du chapitre (le premier bouton ouvre le chapitre depuis le début)
      final d = widget.documents[_docIndex!];
      final int count = _verseCount(d);
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _header('${_book!.name} ${d.chapterNumberBible ?? ''}'.trim(), () => setState(() => _docIndex = null)),
          Expanded(
            child: _grid([
              for (int v = 1; v <= count; v++)
                _cell('$v', () => Navigator.of(context).pop(DocumentNavigatorResult(_docIndex!, verse: v))),
            ]),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(DocumentNavigatorResult(_docIndex!)),
            child: Text('${_book!.name} ${d.chapterNumberBible ?? ''}'.trim()),
          ),
        ],
      );
    }

    return SizedBox(width: double.maxFinite, height: _dialogContentHeight(context), child: body);
  }
}
