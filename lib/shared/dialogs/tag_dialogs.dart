import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/controllers/tags_controller.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/models/userdata/playlist.dart';
import 'package:everary/data/models/userdata/playlist_item.dart';
import 'package:everary/data/models/userdata/tag.dart';
import 'package:everary/features/notes/pages/tag_page.dart';
import 'package:everary/features/playlists/pages/playlist_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';

Future<Tag?> showAddTagDialog(BuildContext context, bool isPlaylist, {bool showTagPage = true}) async {
  final textController = TextEditingController();

  // Affichage du dialogue via showAppDialog
  final Tag? result = await showAppDialog<Tag?>(
    context: context,
    titleText: isPlaylist
        ? i18n().action_create_a_playlist
        : i18n().action_add_a_tag,
    content: Padding(
      padding: EdgeInsets.only(left: 25, right: 25, top: 0, bottom: AppSpacing.s15),
      child: TextField(
        controller: textController,
        autofocus: true,
        decoration: InputDecoration(
          hintText: isPlaylist
              ? i18n().label_playlist_name
              : '',
        ),
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => FocusScope.of(context).unfocus(),
      ),
    ),
    buttonAxisAlignment: MainAxisAlignment.end,
    buttons: [
      AppDialogButton(
        label: i18n().action_cancel_uppercase,
        closeDialog: true,
      ),
      AppDialogButton(
        label: i18n().action_create.toUpperCase(),
        closeDialog: false, // Ne ferme pas automatiquement
        onPressed: (dialogContext) async {
          final name = textController.text.trim();

          if (name.isEmpty) {
            // Optionnel : affichage d’un message d’erreur ou simple retour
            return;
          }

          // Création du tag (On utilise dialogContext pour être sûr qu'il est monté)
          Tag tag = await dialogContext.read<TagsController>().addTag(name, type: isPlaylist ? 2 : 1);

          // 🌟 LA CORRECTION : On passe "tag" dans le pop pour qu'il soit retourné par showAppDialog !
          Navigator.of(dialogContext).pop(tag);

          // Si besoin, ouvrir la page associée
          if (showTagPage) {
            if (!dialogContext.mounted) return;
            if (isPlaylist) {
              await showPage(PlaylistPage(playlist: tag as Playlist));
            } 
            else {
              await showPage(TagPage(tag: tag));
            }
          }
        },
      ),
    ],
  );

  return result;
}


Future<Tag?> showEditTagDialog(BuildContext context, Tag tag) async {
  TextEditingController textController = TextEditingController(text: tag.name);

  // Affichage du dialogue avec la structure showAppDialog
  Tag? result = await showAppDialog<Tag>(
    context: context,
    useHorizontalPadding: true,
    titleText: i18n().action_rename,
    content: TextField(
      controller: textController,
      autofocus: true,
    ),
    buttons: [
      AppDialogButton(
        label: i18n().action_cancel_uppercase,
      ),
      AppDialogButton(
        label: i18n().action_rename_uppercase,
        closeDialog: false,
        onPressed: (buildContext) async {
          String categoryName = textController.text.trim();
          if (categoryName.isNotEmpty) {
            if(tag.type == 2) {
              Playlist playlist = tag as Playlist;
              await UserdataDatabase().renameTag(playlist.id, 2, categoryName);
              playlist.name = categoryName;
              Navigator.of(buildContext).pop(playlist);
            }
            else {
              Tag newTag = await context.read<TagsController>().renameTag(tag.id, 1, categoryName);
              Navigator.of(buildContext).pop(newTag);
            }
            
            return true; 
          }
          return false;
        },
      ),
    ],
  );

  return result;
}

Future<bool?> showDeleteTagDialog(BuildContext context, Tag tag, {List<PlaylistItem>? items}) async {
  bool isPlaylist = tag.type == 2;

  // Affichage du dialogue
  return await showAppDialog<bool?>(
    context: context,
    titleText: isPlaylist
        ? i18n().message_delete_playlist_title
        : i18n().action_remove_tag,
    contentText: isPlaylist
        ? i18n().message_delete_playlist(tag.name)
        : i18n().message_remove_tag(tag.name),
    buttons: [
      // Bouton ANNULER -> ferme juste le dialog
      AppDialogButton(
        label: i18n().action_cancel_uppercase,
        closeDialog: true,
      ),

      // Bouton SUPPRIMER -> supprime puis renvoie 'true'
      AppDialogButton(
        label: i18n().action_delete_uppercase,
        closeDialog: false,
        onPressed: (BuildContext dialogContext) async {
          await context.read<TagsController>().removeTag(tag.id, type: tag.type, items: items);
          Navigator.pop(dialogContext, true);
        },
      ),
    ],
  );
}

Future<bool?> showSharePlaylist(BuildContext context, Playlist playlist, {List<PlaylistItem>? items}) async {
  try {
    // 🔹 Exporter la playlist
    File? file = await UserdataDatabase().exportPlaylistToFile(playlist, items: items);

    // 🔹 Si le fichier est valide → Partager
    if (file != null && await file.exists()) {
      await SharePlus.instance.share(ShareParams(files: [XFile(file.path)]));
      return true;
    }
    // 🔹 Sinon → Alerte utilisateur
    else {
      await showAppDialog(
        context: context,
        titleText: i18n().message_file_error_title,
        contentText: i18n().message_export_playlist_failed_content(playlist.name),
        buttons: [
          AppDialogButton(label: i18n().action_ok)
        ]
      );
      return false;
    }
  }
  catch (e) {
    AppLogger.logger.e('Erreur lors de l’exportation de la playlist', error: e);
    return false;
  }
}

Future<bool?> showExportPlaylist(BuildContext context, Playlist playlist, {List<PlaylistItem>? items}) async {
  try {
    // 🔹 Exporter la playlist
    File? file = await UserdataDatabase().exportPlaylistToFile(playlist, items: items);

    // 🔹 Si le fichier est valide → Partager
    if (file != null && await file.exists()) {
      if(isDesktop()) {
        Uri? outputFile = await FilePicker.saveFile(
          bytes: await file.readAsBytes(),
          dialogTitle: i18n().settings_userdata_export,
          fileName: p.basename(file.path),
        );

        if (outputFile != null) {
          // L'utilisateur a choisi un chemin, vous pouvez maintenant écrire le fichier
          File destination = File(outputFile.path);
          await destination.writeAsBytes(await file.readAsBytes());
        }
      }
      return true;
    }
    // 🔹 Sinon → Alerte utilisateur
    else {
      await showAppDialog(
        context: context,
        titleText: i18n().message_file_error_title,
        contentText: i18n().message_export_playlist_failed_content(playlist.name),
        buttons: [
          AppDialogButton(label: i18n().action_ok)
        ]
      );
      return false;
    }
  }
  catch (e) {
    AppLogger.logger.e('Erreur lors de l’exportation de la playlist', error: e);
    return false;
  }
}