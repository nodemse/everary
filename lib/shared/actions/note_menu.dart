import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:everary/core/utils/note_rich_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/models/userdata/note.dart';
import 'package:everary/features/study/collections_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';

/// Menu « … » d'une note affichée dans un texte (document, texte du jour). Renvoie ce que la WebView doit
/// appliquer (modifier, ouvrir, supprimer, recolorer), ou null si elle n'a rien à faire.
Future<Map<String, dynamic>?> showNoteMenu(BuildContext context, Note note, Offset at) async {
  final RenderBox overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
  final String guid = note.guid;
  final int originalColorIndex = note.colorIndex;
  Map<String, dynamic>? result;

  await showMenu<dynamic>(
    context: context,
    useRootNavigator: true,
    position: RelativeRect.fromRect(at & Size.zero, Offset.zero & overlay.size),
    items: [
      appPopupMenuItem<String>(
        icon: JwIcons.pencil,
        title: i18n().action_edit,
        onTap: () => result = {'Edit': true, 'Guid': guid},
      ),
      appPopupMenuItem<String>(
        icon: JwIcons.arrows_outward,
        title: i18n().note_open_full_screen,
        onTap: () => result = {'OpenFull': true, 'Guid': guid},
      ),
      getCollectionItem(() async => noteCollectionData(note)),
      ...noteShareMenuItems<dynamic>(note),
      appPopupMenuItem<String>(
        icon: JwIcons.trash,
        title: i18n().action_delete,
        onTap: () {
          // Un identifiant vide dit à la WebView de retirer la note
          note.guid = '';
          result = note.toMap();
          note.guid = guid;
        },
      ),
      noteColorMenuItem<String>(note, (index) {
        if (index == originalColorIndex) return;
        note.colorIndex = index;
        result = note.toMap();
      }),
      const PopupMenuDivider(),
      noteDatesMenuItem<String>(note),
    ],
  );
  return result;
}

/// Dates de modification et de création, au bas du menu comme dans JW Library.
PopupMenuEntry<T> noteDatesMenuItem<T>(Note note) {
  String date(BuildContext context, String? value) {
    final parsed = value == null ? null : DateTime.tryParse(value);
    return parsed == null ? '—' : DateFormat.yMMMMd(Localizations.localeOf(context).toString()).format(parsed.toLocal());
  }

  return PopupMenuItem<T>(
    enabled: false,
    height: 52,
    child: Builder(
      builder: (context) => Text(
        'Date de modification : ${date(context, note.lastModified)}\nDate de création : ${date(context, note.created)}',
        style: const TextStyle(fontSize: 12, height: 1.8, color: Color(0xFFAAAAAA)),
      ),
    ),
  );
}

/// Grille des couleurs d'une note, en bas de ses menus. Le menu se ferme au choix.
AppPopupMenuItem<T> noteColorMenuItem<T>(Note note, ValueChanged<int> onPick) => AppPopupMenuItem<T>(
  enabled: false, // toucher la grille hors d'une couleur ne ferme pas le menu
  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: AppSpacing.s8),
  child: Builder(
    builder: (context) => SizedBox(
      width: 180, // cinq couleurs par ligne
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var index = 0; index < 9; index++)
            GestureDetector(
              onTap: () {
                Navigator.of(context).pop();
                onPick(index);
              },
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: note.getIndicatorColor(context, colorId: index),
                  border: Border.all(color: note.colorIndex == index ? Colors.white : Colors.transparent, width: 2),
                ),
              ),
            ),
        ],
      ),
    ),
  ),
);

/// Titre et texte d'une note, sans mise en forme.
String _notePlainText(Note note) =>
    [note.title ?? '', richNoteToPlainText(note.content)].where((part) => part.trim().isNotEmpty).join('\n\n');

/// « Copier » et « Partager » le texte d'une note.
List<PopupMenuEntry<T>> noteShareMenuItems<T>(Note note) => [
  appPopupMenuItem<T>(
    icon: JwIcons.document_text,
    title: i18n().action_copy,
    onTap: () => Clipboard.setData(ClipboardData(text: _notePlainText(note))),
  ),
  appPopupMenuItem<T>(
    icon: JwIcons.share,
    title: i18n().action_share,
    onTap: () {
      final String text = _notePlainText(note);
      if (text.isNotEmpty) SharePlus.instance.share(ShareParams(text: text));
    },
  ),
];
