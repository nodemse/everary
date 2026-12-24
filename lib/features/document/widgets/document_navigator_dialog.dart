import 'package:collection/collection.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/data/services/meetings_pubs_service.dart';
import 'package:everary/features/document/widgets/meeting_week_list.dart';
import 'package:intl/intl.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/constants/bible_clues_info.dart';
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
  // Toute publication à plusieurs documents : son menu (onglets...) s'ouvre dans le dialog
  return true;
}

bool _isDailyText(Publication p) => RegExp(r'^es\d').hasMatch(p.keySymbol.toLowerCase());
bool _isMeeting(Publication p) {
  final String key = p.keySymbol.toLowerCase();
  return key.startsWith('mwb') || RegExp(r'^w[a-z]?(_|\d|$)').hasMatch(key);
}

/// Ouvre le sélecteur adapté (Bible ou semaines) ; null si l'utilisateur annule.
Future<DocumentNavigatorResult?> showDocumentNavigatorDialog(
  BuildContext context,
  Publication publication, {
  bool fromWorkship = false,
}) async {
  final dm = publication.documentsManager!;
  final bool isBible = dm.documents.any((d) => d.isBibleChapter());
  if (isBible) {
    return showAppDialog<DocumentNavigatorResult>(
      context: context,
      titleText: publication.getShortTitle(),
      useHorizontalPadding: true,
      adaptHeightToContent: true, // le dialog prend la taille de son contenu (chapitres, livres)
      content: _BibleNavigator(
        documents: dm.documents,
        currentIndex: dm.selectedDocumentId,
        // Les abréviations de BibleCluesInfo sont dans la langue de l'app : fiables seulement si c'est celle de la publication
        useAbbreviations: publication.mepsLanguage.symbol == i18n().meps_language,
      ),
      buttons: [AppDialogButton(label: i18n().action_cancel_uppercase)],
    );
  }

  // Texte du jour : choix d'un jour ; réunions : choix d'une semaine (calendrier si l'on vient de la page Culte,
  // sinon simple liste des semaines). Toutes les autres publications : leur menu dans le dialog.
  final bool daily = _isDailyText(publication);
  final bool meeting = _isMeeting(publication);
  if (!daily && !meeting) return _showPublicationMenuDialog(context, publication);
  // Ouvert depuis la page Culte : les semaines à la suite, tous numéros confondus
  if (meeting && fromWorkship) return _showAllWeeks(context, publication);
  // Texte du jour : calendrier. Réunions : sélecteur de semaines (dates de chaque semaine).
  final weeks = await _loadWeeks(publication);
  if (meeting && weeks != null && weeks.isNotEmpty && context.mounted) {
    return _showWeekSelector(context, publication, weeks);
  }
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

/// Sélecteur de semaines d'un cahier / d'une Tour de Garde d'étude : une ligne par semaine (dates + titre),
/// la semaine affichée en évidence, et « autre semaine » pour les autres numéros.
Future<DocumentNavigatorResult?> _showWeekSelector(BuildContext context, Publication publication, List<_Week> weeks) async {
  final dm = publication.documentsManager!;
  final List<_Week> sorted = [...weeks]..sort((a, b) => a.start.compareTo(b.start));
  final int cur = dm.selectedDocumentId;
  final int? curMepsId = (cur >= 0 && cur < dm.documents.length) ? dm.documents[cur].mepsDocumentId : null;
  int selected = sorted.indexWhere((w) => w.mepsDocumentId == curMepsId);
  if (selected < 0) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    selected = sorted.indexWhere((w) => !today.isBefore(w.start) && !today.isAfter(w.end));
  }
  bool otherWeek = false;

  String label(_Week w) {
    final String locale = getSafeLocale();
    final String start = DateFormat(w.start.month == w.end.month ? 'd' : 'd MMMM', locale).format(w.start);
    return '$start – ${DateFormat('d MMMM', locale).format(w.end)}';
  }

  final result = await showAppDialog<DocumentNavigatorResult>(
    context: context,
    titleText: publication.getShortTitle(),
    useHorizontalPadding: true,
    content: Builder(
      builder: (dialogContext) {
        final Color primary = Theme.of(dialogContext).primaryColor;
        return SizedBox(
          width: double.maxFinite,
          height: (sorted.length * 64.0 + 56).clamp(120.0, _dialogContentHeight(dialogContext)),
          child: ListView(
            controller: ScrollController(initialScrollOffset: ((selected - 1) * 64.0).clamp(0.0, double.infinity)),
            children: [
              for (int i = 0; i < sorted.length; i++)
                SizedBox(
                  height: 64,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                    selected: i == selected,
                    selectedTileColor: primary.withValues(alpha: 0.12),
                    title: Text(label(sorted[i]), style: TextStyle(fontWeight: FontWeight.bold, color: i == selected ? primary : null)),
                    subtitle: Text(
                      () {
                        final int idx = dm.getIndexFromMepsDocumentId(sorted[i].mepsDocumentId);
                        return idx >= 0 ? dm.documents[idx].getDisplayTitle() : '';
                      }(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () {
                      final int idx = dm.getIndexFromMepsDocumentId(sorted[i].mepsDocumentId);
                      Navigator.of(dialogContext).pop(idx >= 0 ? DocumentNavigatorResult(idx) : null);
                    },
                  ),
                ),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                leading: Icon(JwIcons.calendar, color: primary),
                title: Text(i18n().label_select_a_week, style: TextStyle(color: primary)),
                onTap: () {
                  otherWeek = true;
                  Navigator.of(dialogContext).pop();
                },
              ),
            ],
          ),
        );
      },
    ),
    buttons: [AppDialogButton(label: i18n().action_cancel_uppercase)],
  );

  if (!otherWeek || !context.mounted) return result;
  final DateTime? picked = await showMonthCalendarDialog(context, selected >= 0 ? sorted[selected].start : DateTime.now());
  if (picked == null) return null;
  for (final w in sorted) {
    if (!picked.isBefore(w.start) && !picked.isAfter(w.end)) {
      final int idx = dm.getIndexFromMepsDocumentId(w.mepsDocumentId);
      if (idx >= 0) return DocumentNavigatorResult(idx);
    }
  }
  if (context.mounted) await _openOtherIssueForDate(context, publication, picked);
  return null;
}

Future<DocumentNavigatorResult?> _showAllWeeks(BuildContext context, Publication current) async {
  final bool workbook = _isWorkbook(current);
  final DateTime around = GlobalKeyService.workShipKey.currentState?.selectedDate ?? DateTime.now();
  final weeks = await loadMeetingWeeks(current.mepsLanguage, workbook: workbook, around: around);
  if (!context.mounted) return null;
  if (weeks.isEmpty) {
    showBottomMessage(i18n().message_no_items_publications);
    return null;
  }

  final week = await showAppDialog<MeetingWeek>(
    context: context,
    titleText: i18n().label_select_a_week,
    useHorizontalPadding: true,
    content: Builder(
      builder: (dialogContext) => MeetingWeekList(
        weeks: weeks,
        current: around,
        workbook: workbook,
        onSelected: (week) => Navigator.of(dialogContext).pop(week),
      ),
    ),
    buttons: [AppDialogButton(label: i18n().action_cancel_uppercase)],
  );
  if (week == null || !context.mounted) return null;

  final target = week.publication;
  if (!target.isDownloadedNotifier.value && !await showDownloadMeetingWeekDialog(context, target, week.monday)) return null;
  final meeting = workbook ? await fetchMidWeekMeeting(target, week.monday) : await fetchWeekendMeeting(target, week.monday);
  final documentId = meeting?['MepsDocumentId'] as int?;
  GlobalKeyService.workShipKey.currentState?.refreshSelectedDay(week.monday);
  if (documentId == null) {
    await showPage(PublicationMenuPage(publication: target));
    return null;
  }
  if (target.getUniqueKey() == current.getUniqueKey()) {
    final int index = current.documentsManager!.getIndexFromMepsDocumentId(documentId);
    if (index >= 0) return DocumentNavigatorResult(index);
  }
  await showPageDocument(target, documentId, fromWorkship: true);
  return null;
}

/// Menu de la publication (onglets, listes...) dans un dialog ; le choix d'un document y saute directement.
Future<DocumentNavigatorResult?> _showPublicationMenuDialog(BuildContext context, Publication publication) {
  final dm = publication.documentsManager!;
  return showAppDialog<DocumentNavigatorResult>(
    context: context,
    titleText: publication.getShortTitle(),
    useHorizontalPadding: false,
    content: Builder(
      builder: (dialogContext) => SizedBox(
        width: double.maxFinite,
        height: _dialogContentHeight(dialogContext),
        child: PublicationMenuPage(
          publication: publication,
          embedded: true,
          online: dm.online == true && !publication.isDownloadedNotifier.value,
          onDocumentSelected: (mepsDocumentId) {
            final int idx = dm.getIndexFromMepsDocumentId(mepsDocumentId);
            if (idx >= 0) {
              Navigator.of(dialogContext).pop(DocumentNavigatorResult(idx));
            } else {
              Navigator.of(dialogContext).pop();
              showPageDocument(publication, mepsDocumentId);
            }
          },
        ),
      ),
    ),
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
  final bool useAbbreviations;
  const _BibleNavigator({required this.documents, required this.currentIndex, this.useAbbreviations = false});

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

  Widget _tile(String label, Color color, VoidCallback onTap, {bool outlined = false, bool alignStart = false, double fontSize = 16}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        color: color,
        // Bordure peinte par-dessus (ne masque jamais le texte)
        foregroundDecoration: outlined ? BoxDecoration(border: Border.all(color: Theme.of(context).primaryColor, width: 2)) : null,
        alignment: alignStart ? AlignmentDirectional.centerStart : Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
        // Le texte rétrécit plutôt que d'être tronqué
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: alignStart ? AlignmentDirectional.centerStart : Alignment.center,
          child: Text(label, style: TextStyle(color: AppColors.white, fontSize: fontSize), maxLines: 1, softWrap: false),
        ),
      ),
    );
  }

  /// Abréviation d'un livre (BibleCluesInfo) ; null si indisponible.
  String? _abbreviation(int bookNumber, {bool official = false}) {
    final names = BibleCluesInfo().bibleBookNames;
    if (!widget.useAbbreviations || bookNumber < 1 || bookNumber > names.length) return null;
    final String a = (official ? names[bookNumber - 1].officialBookAbbreviation : names[bookNumber - 1].standardBookAbbreviation).trim();
    return a.isEmpty ? null : a;
  }

  /// Le texte tient-il sur une ligne dans une tuile de [tileWidth] ?
  bool _fits(String text, double tileWidth, {double fontSize = 16}) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: TextStyle(fontSize: fontSize)),
      maxLines: 1,
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: Directionality.of(context),
    )..layout();
    return tp.width <= tileWidth - 2 * AppSpacing.s8;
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

      body = LayoutBuilder(
        builder: (context, constraints) {
          const double spacing = 4;
          // Noms complets si tout tient sur 2 colonnes ; sinon abréviations (plus de colonnes)
          final int fullCols = width < 420 ? 2 : 3;
          final double fullTileW = (constraints.maxWidth - spacing * (fullCols - 1)) / fullCols;
          final bool abbreviate = _books.any((b) => !_fits(b.name, fullTileW)) && _books.every((b) => _abbreviation(b.bookNumber) != null);
          // Cases carrées, 6 par ligne minimum (comme le menu de la Bible)
          int cols = fullCols;
          bool official = false;
          if (abbreviate) {
            cols = ((constraints.maxWidth + spacing) / (56 + spacing)).floor().clamp(6, 10);
            final double w = (constraints.maxWidth - spacing * (cols - 1)) / cols;
            // Abréviation standard (Gen.) si tout tient, sinon la plus courte (Gn)
            official = !_books.every((b) => _fits(_abbreviation(b.bookNumber)!, w, fontSize: 13));
            if (official && _books.any((b) => _abbreviation(b.bookNumber, official: true) == null)) official = false;
          }

          Widget bookGrid(List<_BibleBookEntry> books) => GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              mainAxisExtent: abbreviate ? null : 40,
              childAspectRatio: 1.0,
              crossAxisSpacing: spacing,
              mainAxisSpacing: spacing,
            ),
            itemCount: books.length,
            itemBuilder: (context, i) {
              final b = books[i];
              return _tile(
                abbreviate ? _abbreviation(b.bookNumber, official: official)! : b.name,
                BibleColorGroup.getGroupColorAt(_bibleGroupOf(b.bookNumber)),
                () => setState(() => _book = b),
                outlined: cur?.bookNumber == b.bookNumber,
                alignStart: !abbreviate,
                fontSize: abbreviate ? 13 : 16,
              );
            },
          );

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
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
        },
      );
    } else {
      // 2. Chapitres du livre : grille grise, cases carrées
      final b = _book!;
      const Color chapterColor = Color(0xFF6B6B6B); // Gris pour les chapitres
      body = Column(
        mainAxisSize: MainAxisSize.min,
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
          // Grille à la taille de son contenu (le dialog défile si besoin)
          LayoutBuilder(
            builder: (context, constraints) {
              // Cases carrées, 6 par ligne minimum (comme la page des chapitres)
              const double spacing = 4;
              const double minTile = 44;
              final double maxW = constraints.maxWidth.isFinite ? constraints.maxWidth : width - 100;
              final int cols = ((maxW + spacing) / (minTile + spacing)).floor().clamp(6, 10);
              final double tile = (maxW - (cols - 1) * spacing) / cols;
              // Wrap : toutes les cases sont construites (pas de rendu paresseux)
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (int c = 0; c < b.chapterDocIndexes.length; c++)
                    SizedBox(
                      width: tile,
                      height: tile,
                      child: _tile(
                        '${widget.documents[b.chapterDocIndexes[c]].chapterNumberBible ?? c + 1}',
                        chapterColor,
                        () => Navigator.of(context).pop(DocumentNavigatorResult(b.chapterDocIndexes[c])),
                        outlined: b.chapterDocIndexes[c] == widget.currentIndex,
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      );
    }

    return SizedBox(width: double.maxFinite, child: body);
  }
}
