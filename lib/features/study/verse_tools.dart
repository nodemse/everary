import 'package:material_ui/material_ui.dart';

import 'package:everary/features/study/reading_plan.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/everary/bible_ref.dart';
import 'package:everary/features/study/collections_page.dart';
import 'package:everary/features/study/memorize_page.dart';
import 'package:everary/features/study/verse_image_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/messages.dart';

/// Outils proposés depuis la fenêtre d'un verset.
/// [request] : {bookNumber, chapterNumber, firstVerse, lastVerse}.
Future<void> showVerseTools(BuildContext context, Map<String, dynamic> request) async {
  int? number(String key) => int.tryParse(request[key]?.toString() ?? '');
  final book = number('bookNumber');
  final chapter = number('chapterNumber');
  final first = number('firstVerse');
  if (book == null || chapter == null || first == null) return;
  final ref = BibleRef(book, chapter, first, number('lastVerse') ?? first);

  final choice = await showAppDialog<String>(
    context: context,
    titleText: ref.label,
    content: Builder(
      builder: (dialogContext) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (value, label, icon) in [
            ('finish', i18n().rp_finish_here, JwIcons.bible_checkbox),
            ('memorize', i18n().va_memorize, JwIcons.star),
            ('collect', i18n().va_collect, JwIcons.folder),
            ('image', i18n().va_image, JwIcons.image),
          ])
            ListTile(leading: Icon(icon), title: Text(label), onTap: () => Navigator.pop(dialogContext, value)),
        ],
      ),
    ),
    buttons: [AppDialogButton(label: i18n().action_cancel_uppercase)],
  );
  if (!context.mounted) return;
  switch (choice) {
    case 'finish':
      final next = await PersonalReading.finishAt(BibleRef(book, chapter, ref.lastVerse));
      showBottomMessage(i18n().rp_personal_next(next.label));
    case 'memorize':
      await addMemoryCard(ref);
      showBottomMessage(i18n().va_memorized);
    case 'collect':
      await addVerseToCollection(context, ref);
    case 'image':
      showPage(VerseImagePage(reference: ref));
  }
}

/// Barre d'un verset : « j'ai fini à ce verset », la prochaine lecture reprendra ensuite.
Future<void> finishReadingAt(Map<String, dynamic> args) async {
  int? read(String key) => num.tryParse('${args[key]}')?.toInt();
  final book = read('bookNumber'), chapter = read('chapterNumber'), verse = read('id');
  if (book == null || chapter == null || verse == null) return;
  final next = await PersonalReading.finishAt(BibleRef(book, chapter, verse));
  showBottomMessage(i18n().rp_personal_next(next.label));
}
