import 'dart:async';

import 'package:everary/shared/dialogs/share_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as path;

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/publication/widgets/pubmedia_download_content.dart';
import 'package:everary/features/widgets/services/home_widget_pin.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';

import 'package:everary/shared/widgets/state_widgets.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';

AppPopupMenuItem getPubAddToHomeItem(BuildContext context, Publication publication) {
  return AppPopupMenuItem(
    child: Row(
      children: [
        const Icon(JwIcons.article),
        const SizedBox(width: AppSpacing.s8),
        Text(i18n().widget_add_to_home),
      ],
    ),
    onTap: () => HomeWidgetPin.pinPublication(context, publication),
  );
}

AppPopupMenuItem getPubShareItem(BuildContext context, Publication publication) {
  return AppPopupMenuItem(
    child: Row(
      children: [
        const Icon(JwIcons.share),
        const SizedBox(width: AppSpacing.s8),
        Text(i18n().action_share),
      ],
    ),
    onTap: () => showPublicationShareDialog(context, publication),
  );
}

AppPopupMenuItem getPubLanguagesItem(BuildContext context, String title, Publication publication) {
  return AppPopupMenuItem(
    child: Row(
      children: [
        const Icon(JwIcons.language),
        const SizedBox(width: AppSpacing.s8),
        Text(title),
      ],
    ),
    onTap: () {
      showLanguagePubDialog(context, publication).then((languagePub) async {
        if(languagePub != null) {
          languagePub.showMenu(context);
        }
      });
    },
  );
}

AppPopupMenuItem getPubFavoriteItem(Publication pub) {
  return AppPopupMenuItem(
    child: ValueListenableBuilder(
      valueListenable: pub.isFavoriteNotifier,
      builder: (context, isFavorite, child) {
        return Row(
          children: [
            Icon(isFavorite ? JwIcons.star_crossed : JwIcons.star),
            const SizedBox(width: AppSpacing.s8),
            Text(isFavorite ? i18n().action_favorites_remove : i18n().action_favorites_add)
          ],
        );
      }
    ),
    onTap: () async {
      if (pub.isFavoriteNotifier.value) {
        await UserdataDatabase().removeAFavorite(pub);
        pub.isFavoriteNotifier.value = false;
      }
      else {
        await UserdataDatabase().addInFavorite(pub);
        pub.isFavoriteNotifier.value = true;
      }
    },
  );
}

AppPopupMenuItem getPubDownloadItem(BuildContext context, Publication publication) {
  return AppPopupMenuItem(
    child: Row(
      children: [
        publication.isDownloadedNotifier.value ? Icon(JwIcons.trash) : Icon(JwIcons.cloud_arrow_down),
        SizedBox(width: AppSpacing.s8),
        publication.isDownloadedNotifier.value ? Text(i18n().action_delete_publication) : Text(i18n().action_download),
      ],
    ),
    onTap: () async {
      if (publication.isDownloadedNotifier.value) {
         publication.remove();
      }
      else {
        publication.download(context);
      }
    },
  );
}

/// [bookNumber] : pour une Bible, limite les médias au livre.
Future<BuildContext?> showDownloadMediasDialog(BuildContext context, Publication publication, {int? bookNumber}) async {
  Completer<BuildContext?> completer = Completer<BuildContext?>();

  showAppDialog(
    context: context,
    // Utilisation du Builder pour obtenir le BuildContext (ctx) du dialogue
    content: Builder(
      builder: (ctx) {
        // Le dialogue est construit, on complète le Future
        if (!completer.isCompleted) {
          completer.complete(ctx);
        }

        // On passe le BuildContext du dialogue (ctx) au widget à état
        return PubMediaDownloadContent(
          pub: publication,
          dialogContext: ctx, // Le contexte nécessaire pour l'appel à download()
          bookNumber: bookNumber,
        );
      },
    ),
    buttonAxisAlignment: MainAxisAlignment.end,
    buttons: [
      AppDialogButton(
        label: i18n().action_close_upper,
        closeDialog: true,
      ),
    ],
  );

  return completer.future;
}

Future<BuildContext?> showJwImport(BuildContext context, String fileName) async {
  Completer<BuildContext?> completer = Completer<BuildContext?>();

  showAppDialog(
    context: context,
    useHorizontalPadding: true,
    adaptHeightToContent: true,
    titleText: i18n().message_file_importing_name(fileName),
    content: Builder(
      builder: (ctx) {
        // Le dialogue est construit ici, et le BuildContext est maintenant disponible
        if (!completer.isCompleted) {
          completer.complete(ctx);
        }
        return getLoadingWidget(size: kDialogContentHeight, Theme.of(context).primaryColor);
      },
    ),
  );

  return completer.future;
}

/// Ferme le dialog de progression d'import ouvert par [showJwImport], et SEULEMENT celui-là.
/// `Navigator.pop()` fermait la fenêtre du dessus : si un autre dialog (mise à jour…) s'ouvrait pendant l'import,
/// c'est lui qui disparaissait et le dialog de progression restait affiché.
void closeJwImport(BuildContext? dialogContext) {
  if (dialogContext == null || !dialogContext.mounted) return;
  final route = ModalRoute.of(dialogContext);
  final navigator = Navigator.of(dialogContext);
  if (route != null && route.isActive) {
    navigator.removeRoute(route);
  } else {
    navigator.pop();
  }
}

void showJwPubNotGoodFile(String keySymbol) {
  final BuildContext context = GlobalKeyService.mainPageKey.currentState!.getCurrentState().context;

  showAppDialog(
    context: context,
    titleText: i18n().message_publication_invalid_title, // Plus concis
    // Meilleure formulation pour l'utilisateur
    contentText: i18n().message_publication_invalid(keySymbol),
    buttonAxisAlignment: MainAxisAlignment.end,
    buttons: [
      AppDialogButton(
        label: i18n().action_ok,
        closeDialog: true,
      ),
    ],
  );
}

void showImportFileError(BuildContext context, String extension) {
  showAppDialog(
    context: context,
    titleText: i18n().message_file_error_title,
    contentText: i18n().message_file_error(extension),
    buttonAxisAlignment: MainAxisAlignment.end,
    buttons: [
      AppDialogButton(
        label: i18n().action_ok,
        closeDialog: true,
      ),
    ],
  );
}

bool showInvalidExtensionDialog(BuildContext context, {
  required String filePath, 
  required List<String> expectedExtensions,
}) {
  // Récupérer proprement l’extension du fichier sélectionné
  String ext = path.extension(filePath).toLowerCase().replaceAll('.', '');

  // On vérifie si l'extension est présente dans la liste autorisée
  if (expectedExtensions.contains(ext)) {
    return true;
  }

  // Préparation du texte si aucune extension n'est trouvée
  String displayExt = ext.isEmpty ? '(aucune extension)' : ext;
  
  // Formatage de la liste attendue pour l'affichage (ex: .jpg, .png)
  String expectedFormatText = expectedExtensions.join(', ');

  final double contentpadding = AppDimensions.getContentPadding();

  showAppDialog(
    context: context,
    useHorizontalPadding: true,
    titleText: i18n().message_file_format_title,
    // On utilise une Column pour séparer proprement les deux textes
    content: Padding(
      padding: EdgeInsets.symmetric(horizontal: contentpadding),
      child: Column(
        mainAxisSize: MainAxisSize.min, // Important pour que le dialogue ne prenne pas tout l'écran
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(i18n().message_file_format_error(displayExt)),
          const SizedBox(height: AppSpacing.s16), // Un espace entre les deux
          Text(
            i18n().message_file_format_expected(expectedFormatText),
            style: const TextStyle(fontWeight: FontWeight.bold), // Optionnel: mettre en gras les formats
          ),
        ],
      ),
    ),
    buttonAxisAlignment: MainAxisAlignment.end,
    buttons: [
      AppDialogButton(
        label: i18n().action_ok,
        closeDialog: true,
      ),
    ],
  );

  return false;
}
