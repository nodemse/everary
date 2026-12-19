import 'package:material_ui/material_ui.dart';

import 'package:everary/data/jwpub/jwpub_signature.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';

Future<void> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String content,
  required VoidCallback onConfirm,
  String? confirmText,
  String? cancelText,
}) async {
  // On utilise la logique de ton second bloc pour afficher le dialogue
  final bool? confirmed = await showAppDialog(
    context: context,
    titleText: title,
    contentText: content,
    buttonAxisAlignment: MainAxisAlignment.end,
    buttons: [
      AppDialogButton(
        // Utilise cancelText si fourni, sinon fallback sur la traduction i18n
        label: (cancelText ?? i18n().action_no).toUpperCase(),
        closeDialog: false,
        onPressed: (buildContext) {
          Navigator.of(buildContext).pop(false);
        },
      ),
      AppDialogButton(
        // Utilise confirmText si fourni, sinon fallback sur la traduction i18n
        label: (confirmText ?? i18n().action_yes).toUpperCase(),
        closeDialog: false,
        onPressed: (buildContext) {
          Navigator.of(buildContext).pop(true);
        },
      ),
    ],
  );

  // Si l'utilisateur a cliqué sur "Oui", on exécute la fonction de rappel
  if (confirmed == true) {
    onConfirm();
  }
}

/// Demande confirmation avant d'importer un .jwpub dont la signature JASPER
/// (voir lib/data/jwpub/jwpub_signature.dart) n'a pas pu être validée avec la
/// clé racine officielle de JW Library.
///
/// Retourne `true` si l'utilisateur choisit d'importer quand même.
///
/// Textes depuis i18n (clés `message_jwpub_unofficial_signature_*` et
/// `action_import_anyway`, ajoutées dans i18n/intl_fr.arb et intl_en.arb ;
/// les autres locales utilisent provisoirement le texte français du modèle
/// tant qu'elles ne sont pas traduites, comme pour les ~850 autres messages
/// déjà non traduits dans ce projet).
Future<bool> showJwpubUnofficialSignatureDialog(
  BuildContext context, {
  JwpubSignatureResult? result,
}) async {
  final bool? proceed = await showAppDialog<bool>(
    context: context,
    titleText: i18n().message_jwpub_unofficial_signature_title,
    contentText: result != null && result.hasNoSignature
        ? i18n().message_jwpub_unofficial_signature_no_signature
        : i18n().message_jwpub_unofficial_signature_invalid,
    buttonAxisAlignment: MainAxisAlignment.end,
    buttons: [
      AppDialogButton(
        label: i18n().action_no.toUpperCase(),
        closeDialog: false,
        onPressed: (buildContext) => Navigator.of(buildContext).pop(false),
      ),
      AppDialogButton(
        label: i18n().action_import_anyway.toUpperCase(),
        closeDialog: false,
        isPrimary: true,
        onPressed: (buildContext) => Navigator.of(buildContext).pop(true),
      ),
    ],
  );
  return proceed ?? false;
}
