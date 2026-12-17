import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/publication/pages/publication_menu_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';

bool hideDialog = false;

Future<void> showDownloadPublicationDialog(BuildContext context, Publication publication, {bool openOnSuccess = true, int? mepsDocId, int? bookNumber, int? chapterNumber, DateTime? date, int? startParagraphId, int? endParagraphId, String? textTag, List<String>? wordsSelected}) async {
  String title = publication.getTitle();

  hideDialog = false;

  await showAppDialog<void>(
    context: context,
    titleText: i18n().message_item_download_title(title),
    contentText: i18n().message_item_download(title),
    buttons: [
      AppDialogButton(
        label: i18n().action_cancel_uppercase,
        closeDialog: true,
      ),
      AppDialogButton(
        label: i18n().action_download_uppercase,
        closeDialog: false,
        onPressed: (buildContext) async {
          Navigator.of(buildContext).pop(); // Ferme le 1er dialog
          await showDownloadProgressDialog(context, publication, openOnSuccess: openOnSuccess, mepsDocId: mepsDocId, bookNumber: bookNumber, chapterNumber: chapterNumber, date: date, startParagraphId: startParagraphId, endParagraphId: endParagraphId, textTag: textTag, wordsSelected: wordsSelected);
        },
      ),
    ],
  );
}

/// Début (lundi) et fin (dimanche) de la semaine de réunion qui contient [date].
(DateTime, DateTime) meetingWeekRange(DateTime date) {
  final DateTime day = DateTime(date.year, date.month, date.day);
  final DateTime start = day.subtract(Duration(days: day.weekday - 1));
  return (start, start.add(const Duration(days: 6)));
}

/// Propose de télécharger la publication de réunion (Tour de Garde d'étude, cahier) qui contient la
/// semaine de [date]. Le message parle de la SEMAINE (« Semaine du 5 au 11 janvier »), pas du numéro :
/// l'utilisateur pense en semaines. Le fichier téléchargé reste celui du numéro, seul disponible.
/// Retourne true si la publication est téléchargée à la fin.
Future<bool> showDownloadMeetingWeekDialog(BuildContext context, Publication publication, DateTime date) async {
  if (publication.isDownloadedNotifier.value) return true;

  final (DateTime start, DateTime end) = meetingWeekRange(date);
  String format(DateTime d) {
    try {
      return DateFormat.MMMMd(publication.mepsLanguage.getSafeLocale().toString()).format(d);
    }
    catch (_) {
      return DateFormat.MMMMd().format(d);
    }
  }

  bool accepted = false;
  await showAppDialog<void>(
    context: context,
    titleText: i18n().message_meeting_week_download_title(format(start), format(end)),
    contentText: i18n().message_meeting_week_download(publication.getTitle()),
    buttons: [
      AppDialogButton(label: i18n().action_cancel_uppercase, closeDialog: true),
      AppDialogButton(
        label: i18n().action_download_uppercase,
        closeDialog: false,
        onPressed: (buildContext) {
          accepted = true;
          Navigator.of(buildContext).pop();
        },
      ),
    ],
  );
  if (!accepted || !context.mounted) return false;

  await showDownloadProgressDialog(context, publication);
  return publication.isDownloadedNotifier.value;
}

/// [isUpdate] : met à jour une publication déjà téléchargée au lieu de la télécharger
/// (l'ouverture [openOnSuccess] n'a alors lieu que si la mise à jour réussit).
Future<void> showDownloadProgressDialog(BuildContext context, Publication publication, {bool openOnSuccess = false, bool isUpdate = false, int? mepsDocId, int? bookNumber, int? chapterNumber, DateTime? date, int? startParagraphId, int? endParagraphId, String? textTag, List<String>? wordsSelected}) async {
  hideDialog = false;

  await showAppDialog<void>(
    context: context,
    useHorizontalPadding: true,
    titleText: i18n().message_item_downloading(publication.getTitle()),
    // Passage du nouveau paramètre à _DownloadDialogContent
    content: _DownloadDialogContent(
        publication: publication,
        openOnSuccess: openOnSuccess,
        isUpdate: isUpdate,
        mepsDocId: mepsDocId,
        bookNumber: bookNumber,
        chapterNumber: chapterNumber,
        date: date,
        startParagraphId: startParagraphId,
        endParagraphId: endParagraphId,
        textTag: textTag,
        wordsSelected: wordsSelected
    ),
    buttons: [
      AppDialogButton(
        label: i18n().action_cancel_uppercase,
        closeDialog: false,
        onPressed: (buildContext) async {
          await publication.cancelDownload();
        },
      ),
      // ⭐ AJOUT DU BOUTON MASQUER
      AppDialogButton(
        label: i18n().action_hide.toUpperCase(),
        closeDialog: false,
        onPressed: (buildContext) {
          hideDialog = true;
          Navigator.of(buildContext).pop();
        }
      ),
    ],
  );
}

class _DownloadDialogContent extends StatefulWidget {
  final Publication publication;
  final bool openOnSuccess; // ⭐ Nouveau paramètre pour contrôler l'ouverture
  final bool isUpdate;
  final int? mepsDocId;
  final int? bookNumber;
  final int? chapterNumber;
  final DateTime? date;
  final int? startParagraphId;
  final int? endParagraphId;
  final String? textTag;
  final List<String>? wordsSelected;

  const _DownloadDialogContent({
    required this.publication,
    this.openOnSuccess = false, // Valeur par défaut pour éviter les erreurs si non fourni
    this.isUpdate = false,
    this.mepsDocId,
    this.bookNumber,
    this.chapterNumber,
    this.date,
    this.startParagraphId,
    this.endParagraphId,
    this.textTag,
    this.wordsSelected
  });

  @override
  State<_DownloadDialogContent> createState() => __DownloadDialogContentState();
}

class __DownloadDialogContentState extends State<_DownloadDialogContent> {
  bool _hasStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (!_hasStarted) {
      _hasStarted = true;
      _startDownload(); // On appelle ici, plus sûr
    }
  }

  Future<void> _startDownload() async {
    // ← maintenant dans un contexte sûr
    final bool succeeded;
    if (widget.isUpdate) {
      succeeded = await widget.publication.update(context);
    } else {
      await widget.publication.download(context);
      succeeded = widget.publication.isDownloadedNotifier.value;
    }

    // Ferme le dialogue de progression UNIQUEMENT s'il est encore visible (mounted)
    if (mounted) {
      Navigator.pop(context);
    }

    if(!hideDialog) {
      // ⭐ Changement de comportement ici : l'ouverture de la publication n'a lieu que si `openOnSuccess` est vrai
      if (succeeded && widget.openOnSuccess) {
        if(widget.mepsDocId == null && widget.bookNumber == null && widget.chapterNumber == null && widget.date == null && widget.startParagraphId == null && widget.endParagraphId == null && widget.textTag == null && widget.wordsSelected == null) {
          await showPage(PublicationMenuPage(publication: widget.publication));
        }
        else if (widget.bookNumber != null && widget.chapterNumber != null) {
          await showPageBibleChapter(widget.publication, widget.bookNumber!, widget.chapterNumber!, firstVerse: widget.startParagraphId, lastVerse: widget.endParagraphId);
        }
        else if (widget.date != null) {
          await showPageDailyText(widget.publication, date: widget.date!);
        }
        else if (widget.bookNumber != null) {
          await showBibleBookView(context, widget.publication.keySymbol, widget.publication.mepsLanguage.languageId, widget.bookNumber!);
        }
        else {
          await showPageDocument(widget.publication, widget.mepsDocId!, startParagraphId: widget.startParagraphId, endParagraphId: widget.endParagraphId, textTag: widget.textTag, wordsSelected: widget.wordsSelected);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s10),
      child: ValueListenableBuilder<bool>(
        valueListenable: widget.publication.isDownloadingNotifier,
        builder: (context, isDownloading, _) {
          if (!isDownloading) return const SizedBox.shrink();

          return ValueListenableBuilder<double>(
            valueListenable: widget.publication.progressNotifier,
            builder: (context, progress, _) {
              return LinearProgressIndicator(
                value: progress == -1 ? null : progress,
                // Couleurs : thème de l'app (progressIndicatorTheme)
                minHeight: 4,
              );
            },
          );
        },
      ),
    );
  }
}