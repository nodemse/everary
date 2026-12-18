import 'package:collection/collection.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/features/publication/pages/publication_menu_page.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/download_dialogs.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/document/models/document.dart';
import 'package:everary/features/publication/models/bible_color_group.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

/// Destination choisie dans le sélecteur : un document (semaine, chapitre).
class DocumentNavigatorResult {
  final int documentIndex;
  final int? verse;
  const DocumentNavigatorResult(this.documentIndex, {this.verse});
}

/// Le titre de la barre d'app propose-t-il un sélecteur (chevron vers le bas) ?
/// - Bible : livre -> chapitre (saut direct à la page)
/// - Cahiers / Tour de Garde d'étude (réunions) : calendrier des semaines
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
) async {
  final dm = publication.documentsManager!;
  final bool isBible = dm.documents.any((d) => d.isBibleChapter());
  if (isBible) {
    return showAppDialog<DocumentNavigatorResult>(
      context: context,
      titleText: publication.getShortTitle(),
      useHorizontalPadding: true,
      content: _BibleNavigator(documents: dm.documents, currentIndex: dm.selectedDocumentId),
      buttons: [AppDialogButton(label: i18n().action_cancel_uppercase)],
    );
  }

  // Semaines : même dialogue calendrier que « Sélectionner une semaine » du texte du jour
  final weeks = await _loadWeeks(publication);
  if (weeks != null && weeks.isNotEmpty && context.mounted) {
    final int cur = dm.selectedDocumentId;
    final Document? curDoc = (cur >= 0 && cur < dm.documents.length) ? dm.documents[cur] : null;
    DateTime initial = DateTime.now();
    for (final w in weeks) {
      if (curDoc != null && w.mepsDocumentId == curDoc.mepsDocumentId) {
        initial = w.start;
        break;
      }
    }
    final DateTime? picked = await showMonthCalendarDialog(context, initial);
    if (picked == null) return null;
    for (final w in weeks) {
      if (!picked.isBefore(w.start) && !picked.isAfter(w.end)) {
        final int idx = dm.getIndexFromMepsDocumentId(w.mepsDocumentId);
        if (idx >= 0) return DocumentNavigatorResult(idx);
      }
    }
    // Semaine hors de ce numéro : on propose celui qui la contient (téléchargement « par semaine »)
    if (context.mounted) await _openOtherIssueForDate(context, publication, picked);
    return null;
  }

  // Pas de dates dans la publication : liste des semaines (titres des documents)
  if (!context.mounted) return null;
  return showAppDialog<DocumentNavigatorResult>(
    context: context,
    titleText: publication.getShortTitle(),
    useHorizontalPadding: true,
    content: _WeekList(documents: dm.documents, currentIndex: dm.selectedDocumentId),
    buttons: [AppDialogButton(label: i18n().action_cancel_uppercase)],
  );
}

bool _isWorkbook(Publication p) => p.keySymbol.toLowerCase().startsWith('mwb');

/// Date choisie hors de la publication ouverte : retrouve le numéro (même type : cahier ou Tour de Garde
/// d'étude) qui couvre cette semaine. S'il n'est pas téléchargé, propose de le télécharger en parlant de la
/// semaine ; une fois disponible, ouvre le document de la semaine.
Future<void> _openOtherIssueForDate(BuildContext context, Publication current, DateTime date) async {
  final List<Publication> candidates = await CatalogDatabase().getPublicationsForTheDay(current.mepsLanguage, date: date);
  final bool workbook = _isWorkbook(current);
  final Publication? target = candidates.firstWhereOrNull((p) =>
      p.getUniqueKey() != current.getUniqueKey() &&
      (workbook ? _isWorkbook(p) : RegExp(r'^w[a-z]?(_|\d|$)').hasMatch(p.keySymbol.toLowerCase())));
  if (target == null || !context.mounted) {
    showBottomMessage(i18n().message_no_items_publications);
    return;
  }

  if (!target.isDownloadedNotifier.value) {
    final bool downloaded = await showDownloadMeetingWeekDialog(context, target, date);
    if (!downloaded) return;
  }

  final weeks = await _loadWeeks(target);
  final _Week? week = weeks?.firstWhereOrNull((w) => !date.isBefore(w.start) && !date.isAfter(w.end));
  if (week == null) {
    await showPage(PublicationMenuPage(publication: target));
    return;
  }
  await showPageDocument(target, week.mepsDocumentId);
}

class _Week {
  final int mepsDocumentId;
  final DateTime start;
  final DateTime end;
  const _Week(this.mepsDocumentId, this.start, this.end);
}

DateTime? _parseDateInt(Object? v) {
  final String s = '$v';
  if (s.length != 8) return null;
  final int? y = int.tryParse(s.substring(0, 4)), m = int.tryParse(s.substring(4, 6)), d = int.tryParse(s.substring(6, 8));
  if (y == null || m == null || d == null) return null;
  return DateTime(y, m, d);
}

/// Semaines de la publication (document -> dates), à partir de sa table DatedText ; null si indisponible.
Future<List<_Week>?> _loadWeeks(Publication publication) async {
  if (!publication.isDownloadedNotifier.value || publication.databasePath == null) return null;
  Database? db;
  try {
    db = await openDatabase(publication.databasePath!, readOnly: true, singleInstance: false);
    final rows = await db.rawQuery('''
      SELECT Document.MepsDocumentId AS DocId, MIN(DatedText.FirstDateOffset) AS FirstDate, MAX(DatedText.LastDateOffset) AS LastDate
      FROM Document
      JOIN DatedText ON DatedText.DocumentId = Document.DocumentId
      GROUP BY Document.MepsDocumentId
    ''');
    final List<_Week> weeks = [];
    for (final r in rows) {
      final DateTime? a = _parseDateInt(r['FirstDate']), b = _parseDateInt(r['LastDate']);
      final int? id = r['DocId'] as int?;
      if (a != null && b != null && id != null) weeks.add(_Week(id, a, b));
    }
    return weeks;
  } catch (e) {
    AppLogger.logger.w('Sélecteur de semaines : dates indisponibles', error: e);
    return null;
  } finally {
    await db?.close();
  }
}

double _dialogContentHeight(BuildContext context) => (MediaQuery.of(context).size.height * 0.55).clamp(240.0, 480.0);

// ─────────────────────────────────────────────────────────────────────────────
// Liste de repli des semaines (publication sans dates)
// ─────────────────────────────────────────────────────────────────────────────

class _WeekList extends StatelessWidget {
  final List<Document> documents;
  final int currentIndex;
  const _WeekList({required this.documents, required this.currentIndex});

  @override
  Widget build(BuildContext context) {
    final Color primary = Theme.of(context).primaryColor;
    return SizedBox(
      width: double.maxFinite,
      height: _dialogContentHeight(context),
      child: ListView.builder(
        controller: ScrollController(initialScrollOffset: ((currentIndex - 2) * 52.0).clamp(0.0, double.infinity)),
        itemExtent: 52,
        itemCount: documents.length,
        itemBuilder: (context, i) {
          final bool selected = i == currentIndex;
          return ListTile(
            dense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            title: Text(
              documents[i].getDisplayTitle(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: selected ? primary : null, fontWeight: selected ? FontWeight.bold : FontWeight.normal),
            ),
            onTap: () => Navigator.of(context).pop(DocumentNavigatorResult(i)),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Bible : livre -> chapitre (même présentation que la page Bible : tuiles colorées par groupe de livres)
// ─────────────────────────────────────────────────────────────────────────────

class _BibleBookEntry {
  final int bookNumber;
  final String name;
  final List<int> chapterDocIndexes = []; // index (dans documents) de chaque chapitre, dans l'ordre
  _BibleBookEntry(this.bookNumber, this.name);
}

/// Groupe de couleur d'un livre (même découpage que la page Bible).
int _bibleGroupOf(int bookNumber) {
  if (bookNumber <= 5) return 0; // Genèse - Deutéronome
  if (bookNumber <= 17) return 1; // Josué - Esther
  if (bookNumber <= 22) return 2; // Job - Chant de Salomon
  if (bookNumber <= 27) return 3; // Isaïe - Daniel
  if (bookNumber <= 39) return 4; // Osée - Malachie
  if (bookNumber <= 44) return 5; // Matthieu - Actes
  if (bookNumber <= 65) return 6; // Romains - Jude
  return 7; // Révélation
}

/// Est-ce un livre des Écritures hébraïques (Ancien Testament) ?
bool _isHebrewBook(int bookNumber) => bookNumber <= 39;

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
    // Ouvre directement sur les chapitres du livre en cours de lecture
    if (widget.currentIndex >= 0 && widget.currentIndex < widget.documents.length) {
      final cur = widget.documents[widget.currentIndex];
      if (cur.bookNumber != null) _book = byBook[cur.bookNumber!];
    }
  }

  Widget _tile(String label, Color color, VoidCallback onTap, {bool outlined = false, bool alignStart = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: color,
          border: outlined ? Border.all(color: Theme.of(context).primaryColor, width: 2) : null,
        ),
        alignment: alignStart ? AlignmentDirectional.centerStart : Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s10),
        child: Text(label, style: const TextStyle(color: AppColors.white, fontSize: 16), maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cur = (widget.currentIndex >= 0 && widget.currentIndex < widget.documents.length) ? widget.documents[widget.currentIndex] : null;
    final double width = MediaQuery.of(context).size.width;
    Widget body;

    if (_book == null) {
      // 1. Livres (tuiles colorées, comme la page Bible) - séparés en hébreux et grecs
      final hebrewBooks = _books.where((b) => _isHebrewBook(b.bookNumber)).toList();
      final greekBooks = _books.where((b) => !_isHebrewBook(b.bookNumber)).toList();

      Widget bookGrid(List<_BibleBookEntry> books) => GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: width < 420 ? 2 : 3,
          mainAxisExtent: 40,
          crossAxisSpacing: 4,
          mainAxisSpacing: 4,
        ),
        itemCount: books.length,
        itemBuilder: (context, i) {
          final b = books[i];
          return _tile(
            b.name,
            BibleColorGroup.getGroupColorAt(_bibleGroupOf(b.bookNumber)),
            () => setState(() => _book = b),
            outlined: cur?.bookNumber == b.bookNumber,
            alignStart: true,
          );
        },
      );

      body = ListView(
        children: [
          if (hebrewBooks.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(i18n().label_hebrew_scriptures, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            ),
            bookGrid(hebrewBooks),
          ],
          if (greekBooks.isNotEmpty) ...[
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(i18n().label_greek_scriptures, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            ),
            bookGrid(greekBooks),
          ],
        ],
      );
    } else {
      // 2. Chapitres du livre : grille grise, cases carrées
      final b = _book!;
      const Color chapterColor = Color(0xFF6B6B6B); // Gris pour les chapitres
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() => _book = null),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  const Icon(JwIcons.chevron_left, size: 20),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(child: Text(b.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis)),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s8),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Cases carrées : calculer le nombre de colonnes en fonction de la largeur
                final int crossAxisCount = width < 350 ? 5 : (width < 500 ? 7 : 10);
                const double spacing = 4;
                return GridView.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    childAspectRatio: 1.0, // Cases carrées
                    crossAxisSpacing: spacing,
                    mainAxisSpacing: spacing,
                  ),
                  itemCount: b.chapterDocIndexes.length,
                  itemBuilder: (context, c) {
                    final int idx = b.chapterDocIndexes[c];
                    return _tile(
                      '${widget.documents[idx].chapterNumberBible ?? c + 1}',
                      chapterColor,
                      () => Navigator.of(context).pop(DocumentNavigatorResult(idx)),
                      outlined: idx == widget.currentIndex,
                    );
                  },
                );
              },
            ),
          ),
        ],
      );
    }

    return SizedBox(width: double.maxFinite, height: _dialogContentHeight(context), child: body);
  }
}
