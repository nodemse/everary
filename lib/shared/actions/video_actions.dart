import 'dart:io';

import 'package:dio/dio.dart';
import 'package:everary/shared/widgets/popup_menu_item_row.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:everary/shared/actions/import_actions.dart';
import 'package:provider/provider.dart';

import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/data/controllers/notes_controller.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/data/models/userdata/note.dart';
import 'package:everary/features/notes/pages/note_page.dart';
import 'package:everary/features/video/models/subtitles.dart';
import 'package:everary/features/video/pages/subtitles_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';

AppPopupMenuItem getVideoAddNoteItem(BuildContext context, Video video) {
  NotesController notesController = context.read<NotesController>();
  return AppPopupMenuItem(
    child: Row(
      children: [
        const Icon(JwIcons.note_plus),
        const SizedBox(width: AppSpacing.s16),
        Text(i18n().action_add_a_note),
      ],
    ),
    onTap: () async {
      Note note = await notesController.addNote(title: video.title, media: video);
      showPage(NotePage(note: note));
    },
  );
}

AppPopupMenuItem getVideoLanguagesItem(BuildContext context, Video video) {
  return AppPopupMenuItem(
    child: Row(
      children: [
        const Icon(JwIcons.language),
        const SizedBox(width: AppSpacing.s16),
        Text(i18n().label_languages_more),
      ],
    ),
    onTap: () {
      showVideoLanguageDialog(context, video);
    }
  );
}

Future<void> showVideoLanguageDialog(BuildContext context, Video video) async {
  if(await hasInternetConnection(context: context)) {
    final naturalKey = await video.getNaturalKey();
    String link = JwApi.getMediaLanguageAvailability(naturalKey);
    final response = await JwApi.httpGet(link, responseType: ResponseType.json);
    if (response.statusCode == 200) {

      await showLanguageDialog(context, languagesListJson: response.data['languages'], media: video, type: 'media').then((language) async {
        if (language != null) {
          String link = JwApi.getMediaUrl(language['Symbol'], naturalKey);
          final response = await JwApi.httpGet(link, responseType: ResponseType.json);
          if (response.statusCode == 200) {
            final jsonData = response.data;

            final videoMap = {
              'KeySymbol': video.keySymbol,
              'DocumentId': video.documentId,
              'BookNumber': video.bookNumber,
              'IssueTagNumber': video.issueTagNumber,
              'Track': video.track,
              'MepsLanguage': language['Symbol'],
              'Title': jsonData['media'][0]['title'],
              'Duration': jsonData['media'][0]['duration'],
              'FirstPublished': jsonData['media'][0]['firstPublished'],
              'NaturalKey': jsonData['media'][0]['languageAgnosticNaturalKey'],
              'FileUrl': jsonData['media'][0]['files'][3]['progressiveDownloadURL'],
            };
            Video v = Video.fromJson(json: videoMap);
            v.showPlayer(context);
          }
        }
      });
    }
  }
}

AppPopupMenuItem getVideoDownloadItem(BuildContext context, Video video, {Offset? tapPosition}) {
  return AppPopupMenuItem(
    child: Row(
      children: [
        Icon(video.isDownloadedNotifier.value ? JwIcons.trash : JwIcons.cloud_arrow_down),
        SizedBox(width: AppSpacing.s8),
        Text(video.isDownloadedNotifier.value ? i18n().action_remove : i18n().action_download),
      ],
    ),
    onTap: () async {
      if (video.isDownloadedNotifier.value) {
        video.remove(context);
      } else {
        video.download(context, tapPosition: tapPosition);
      }
    },
  );
}

AppPopupMenuItem getShowSubtitlesItem(BuildContext context, Video video, {String query=''}) {
  return AppPopupMenuItem(
    child: Row(
      children: [
        Icon(JwIcons.caption),
        SizedBox(width: AppSpacing.s8),
        Text(i18n().action_show_subtitles),
      ],
    ),
    onTap: () async {
      if (video.isDownloadedNotifier.value && video.subtitlesFilePath != null) {
        showPage(SubtitlesPage(
            video: video,
            query: query
        ));
      }
      else {
        if(await hasInternetConnection(context: context)) {
          showPage(SubtitlesPage(
              video: video,
              query: query
          ));
        }
      }
    },
  );
}

AppPopupMenuItem getCopySubtitlesItem(BuildContext context, Video video) {
  return AppPopupMenuItem(
    child: Row(
      children: [
        Icon(JwIcons.document_stack),
        SizedBox(width: AppSpacing.s8),
        Text(i18n().action_copy_subtitles),
      ],
    ),
    onTap: () async {
      SubtitlesParser subtitles = SubtitlesParser();
      if (video.isDownloadedNotifier.value && video.subtitlesFilePath != null) {
        File file = File(video.subtitlesFilePath!);
        await subtitles.loadSubtitlesFromFile(file);
      }
      else {
        if(await hasInternetConnection(context: context)) {
          final naturalKey = await video.getNaturalKey();
          String link = JwApi.getMediaUrl(video.mepsLanguageSymbol, naturalKey);
          final response = await JwApi.httpGet(link, responseType: ResponseType.json);

          if (response.statusCode == 200) {
            await subtitles.loadSubtitles(response.data['media'][0]);
          }
        }
        else {
          return;
        }
      }
      final textSubtitles = subtitles.toString();

      if(textSubtitles.isEmpty) {
        showBottomMessage(i18n().message_no_content);
        return;
      }

      Clipboard.setData(ClipboardData(text: textSubtitles));
    },
  );
}

// Fonction pour afficher le dialogue de téléchargement
Future<int?> showVideoDownloadDialog(BuildContext context, List<dynamic> files) async {
  // Retourne la taille réelle ou 0 si la clé est manquante ou nulle.
  int getFileSize(dynamic file) {
    return (file['filesize'] as int?) ?? 0;
  }

  // Fonction pour extraire la valeur numérique de la résolution à partir du label (ex: "720p" -> 720)
  int getResolutionValue(dynamic file) {
    final label = file['label'] as String?;
    if (label == null) return 0; // Aucune valeur de tri si le label est manquant

    // Utilise une expression régulière pour trouver le premier nombre dans la chaîne (ex: "720p" ou "480p").
    final match = RegExp(r'(\d+)').firstMatch(label);

    // Si un nombre est trouvé, le convertit en entier. Sinon, retourne 0.
    return int.tryParse(match?.group(0) ?? '') ?? 0;
  }

  if (files.any((file) => file['filesize'] != null)) {
    files.sort((a, b) => getFileSize(b).compareTo(getFileSize(a)));
  } else {
    files.sort((a, b) {
      final resA = getResolutionValue(a);
      final resB = getResolutionValue(b);

      // Tri primaire : par résolution (720 avant 480).
      final resolutionComparison = resB.compareTo(resA);

      // Tri secondaire : Si les résolutions sont égales (ou 0), trier par taille décroissante.
      if (resolutionComparison != 0) {
        return resolutionComparison;
      }

      // Tri secondaire par taille (décroissante)
      return getFileSize(b).compareTo(getFileSize(a));
    });
  }

  return showAppDialog<int>(
      context: context,
      useHorizontalPadding: true,
      titleText: i18n().message_select_video_size_title,
      maxWidth: 380.0, // <-- Réduisez cette valeur (ex: 300.0 ou 320.0 au lieu de kMaxDialogWidth)
      // Builder : on récupère le context DU DIALOG (et non celui de la page),
      // sinon pop() ferme la page au lieu du dialog quand le Navigator diffère.
      content: Builder(builder: (dialogContext) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: files.map<Widget>((file) {
          // GESTION DE L'AFFICHAGE SÉCURISÉ DE LA TAILLE :
          final int rawFilesize = getFileSize(file);
      
          // L'option 'label' est toujours supposée exister pour l'affichage
          final String label = file['label'] ?? 'Qualité inconnue';
      
          // Affichage conditionnel basé sur la présence de la taille
          return Material(
            color: Colors.transparent,
            child: ListTile(
              title: rawFilesize == 0
                  ? Text(i18n().action_download_videos_label(label))
                  : Text(i18n().action_download_video(label, formatFileSize(rawFilesize))),
              onTap: () {
                // Retourner l'index du fichier sélectionné
                Navigator.of(dialogContext).pop(files.indexOf(file));
              },
            ),
          );
        }).toList(),
      )),
      buttons: [
        AppDialogButton(
          label: i18n().action_cancel_uppercase,
          closeDialog: true,
          result: null,
        ),
      ],
    );
}

// N'oublie pas d'ajouter 'Video video' dans les paramètres pour pouvoir l'importer
Future<int?> showVideoDownloadMenu(BuildContext context, Video video, List<dynamic> files, Offset tapPosition) async {
  // Prépare les éléments de menu à partir de la liste 'files'
  final List<PopupMenuEntry<int>> items = files.map<PopupMenuEntry<int>>((file) {
    final int rawFilesize = (file['filesize'] as int?) ?? 0;
    final String label = file['label'] ?? 'Qualité inconnue';

    final int fileIndex = files.indexOf(file);

    return AppPopupMenuItem<int>(
      value: fileIndex, // La valeur à retourner
      child: menuRow(JwIcons.cloud_arrow_down, rawFilesize == 0
          ? Text(i18n().action_download_videos_label(label))
          : Text(i18n().action_download_video(label, formatFileSize(rawFilesize)))),
    );
  }).toList();

  bool isDark = Theme.of(context).brightness == Brightness.dark;

  // Ajoute l'option "Importer un fichier" à la fin de la liste
  items.add(
    AppPopupMenuItem<int>(
      value: -1, // Valeur spéciale pour indiquer l'import (ignorée si gérée dans le onTap)
      onTap: () {
        importMedia(context, video); 
      },
      child: Row(
        children: [
          Icon(JwIcons.document, color: isDark ? AppColors.white : AppColors.black), // Ou JwIcons.import si tu l'as ajouté
          const SizedBox(width: AppSpacing.s16),
          Text(i18n().action_import_file),
        ],
      ),
    ),
  );

  return await showMenu<int>(
    useRootNavigator: true,
    context: context,
    position: RelativeRect.fromRect(
      tapPosition & const Size(40, 40), // Rectangle d'ancrage
      Offset.zero & MediaQuery.of(context).size, // Taille de l'écran
    ),
    items: items,
    elevation: 8.0,
  );
}