import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/system/deeplink_service.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/media_import_service.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';

Future<void> showImportPublication(
  BuildContext context,
  String keySymbol,
  int issueTagNumber,
  int mepsLanguageId,
) async {
  await showAppDialog<void>(
    context: context,
    titleText: i18n().message_publication_unavailable_title,
    contentText: i18n().message_publication_unavailable,
    buttons: [
      AppDialogButton(label: i18n().action_cancel_uppercase, closeDialog: true),
      AppDialogButton(
        label: i18n().label_import_uppercase,
        closeDialog: false,
        onPressed: (buildContext) async {
          Navigator.of(buildContext).pop(); // Ferme le 1er dialog
          // Demander un fichier à l'utilisateur
          FilePicker.pickFiles().then((files) async {
            for (PlatformFile f in files) {
              if (f.path != null) {
                // Sécurité pour éviter le crash si le chemin est null
                File file = File(f.path!);
                if (file.path.endsWith('.jwpub')) {
                  DeeplinkService().processJwPubFile(
                    file,
                    keySymbol: keySymbol,
                    issueTagNumber: issueTagNumber,
                    mepsLanguageId: mepsLanguageId,
                  );
                }
              }
            }
          });
        },
      ),
    ],
  );
}

Future<void> showImportMedia(
  BuildContext context, {
  String? keySymbol,
  int? documentId,
  int? issueTagNumber,
  int? mepsLanguageId,
}) async {
  await showAppDialog<void>(
    context: context,
    titleText: i18n().message_item_unavailable_title,
    contentText: i18n().message_item_unavailable,
    buttons: [
      AppDialogButton(label: i18n().action_cancel_uppercase, closeDialog: true),
      AppDialogButton(
        label: i18n().action_import_file.toUpperCase(),
        closeDialog: false,
        onPressed: (buildContext) async {
          Navigator.of(buildContext).pop(); // Ferme le 1er dialog

          final language = MepsLanguages.fromId(mepsLanguageId);

          await _pickAndImportMedia(
            context,
            extensions: [...kVideoExtensions, ...kAudioExtensions],
            matcher: (media) =>
                (keySymbol == null || media.keySymbol == keySymbol) &&
                (documentId == null ||
                    documentId == 0 ||
                    media.documentId == documentId) &&
                (issueTagNumber == null ||
                    issueTagNumber == 0 ||
                    sameIssueTag(media.issueTagNumber, issueTagNumber)) &&
                (language == null || media.mepsLanguage == language),
          );
        },
      ),
    ],
  );
}

/// « Importer un fichier » depuis les actions audio / vidéo : le fichier doit être CE média.
Future<void> importMedia(BuildContext context, Media expectedMedia) {
  return _pickAndImportMedia(
    context,
    // Vidéo : .mp4 / .m4v / .3gp — Audio : .mp3 uniquement
    extensions: expectedMedia is Video ? kVideoExtensions : kAudioExtensions,
    matcher: (media) => _sameMedia(media, expectedMedia),
    expected: expectedMedia,
  );
}

// Même média (la parution n'est pas exigée : un média sans parution reste valide)
bool _sameMedia(Media a, Media b) =>
    a.keySymbol == b.keySymbol &&
    (a.documentId ?? 0) == (b.documentId ?? 0) &&
    (a.track ?? 0) == (b.track ?? 0) &&
    a.mepsLanguage == b.mepsLanguage;

Future<void> _pickAndImportMedia(
  BuildContext context, {
  required List<String> extensions,
  bool Function(Media candidate)? matcher,
  Media? expected,
}) async {
  final result = await FilePicker.pickFiles(
    type: FileType.custom,
    allowedExtensions: extensions,
  );

  final sources = <ImportSource>[];
  for (final f in result) {
    final path = f.path;
    if (path == null) continue;
    sources.add(
      ImportSource(
        file: File(path),
        displayName: f.name,
        matcher: matcher,
        expected: expected,
      ),
    );
  }

  await MediaImportService().importFiles(sources, context: context);
}
