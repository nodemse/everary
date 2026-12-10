import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:collection/collection.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:everary/data/services/meetings_pubs_service.dart';
import 'package:path/path.dart' as path;

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/services/system/path_service.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/pub_collections_database.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/features/publication/pages/publication_menu_page.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/actions/publication_actions.dart';

Future<Publication?> jwpubUnzip(Uint8List bytes, {Publication? publication, bool update = false, bool refreshUi = true}) async {
  // Décoder l'archive principale
  final archive = ZipDecoder().decodeBytes(bytes);

  // Récupérer et décoder le fichier manifest.json
  final manifestFile = archive.files.firstWhereOrNull((file) => file.name == 'manifest.json');
  if(manifestFile == null) return null;

  final manifestData = jsonDecode(utf8.decode(manifestFile.content));
  final name = manifestData['name'];

  dynamic pub = manifestData['publication'];
  String timeStamp = manifestData['timestamp'];
  int languageId = pub['language'] ?? publication?.mepsLanguage.languageId ?? 0;
  String symbol = pub['symbol'] ?? publication?.symbol ?? '';
  int issueTagNum = pub['issueId'] ?? publication?.issueTagNumber ?? 0;
  String keySymbol = pub['undatedSymbol'] ?? symbol ?? publication?.keySymbol ?? '';

  publication ??= PublicationRepository().getByCompositeKeyForDownloadWithMepsLanguageId(keySymbol, issueTagNum, languageId);

  // Comparer les timestamps si la publication existe déjà et si elle est à jour
  if(publication != null) {
    if (publication.timeStamp == timeStamp && publication.isDownloadedNotifier.value) {
      return publication;
    }
  }

  // L'utilisateur ne peut plus annuler le téléchargement
  publication?.canCancelDownload = false;

  bool reOpenDocumentsManager = false;
  bool reOpenDatedTextManager = false;

  if (publication != null) {
    if(update || publication.isDownloadedNotifier.value) {
      reOpenDocumentsManager = publication.documentsManager != null;
      reOpenDatedTextManager = publication.datedTextManager != null;

      await publication.documentsManager?.database.close();
      await publication.datedTextManager?.database.close();

      publication.documentsManager = null;
      publication.datedTextManager = null;

      await removePublication(publication, update: update || publication.isDownloadedNotifier.value);
    }
  }

  // Déterminer le dossier de destination
  final appDir = PathService().publicationsDirectory;
  final filePath = path.join(appDir.path, name);
  final destinationDir = Directory(filePath);
  await destinationDir.create(recursive: true);

  // Extraire le fichier manifest.json dans le dossier de destination
  final manifestFilePath = path.join(destinationDir.path, 'manifest.json');
  await File(manifestFilePath).writeAsString(jsonEncode(manifestData));

  // Extraire l'archive des contenus
  final contentsFile = archive.files.firstWhereOrNull((file) => file.name == 'contents');
  if(contentsFile == null) return null;
  final contentsArchive = ZipDecoder().decodeBytes(contentsFile.content);

  // Extraire chaque fichier dans le dossier de destination
  for (final file in contentsArchive.files) {
    if (!file.isFile) continue;
    final filePath = path.join(destinationDir.path, file.name);
    await File(filePath).writeAsBytes(file.content);
  }

  Publication? finalPub = await PubCollectionsDatabase().insertPublicationFromManifest(
    manifestData, 
    publication, 
    destinationDir.path, 
    reOpenDocumentsManager: reOpenDocumentsManager, 
    reOpenDatedTextManager: reOpenDatedTextManager
  );
  
  if(finalPub != null) {
    if(refreshUi && !update) {
      GlobalKeyService.libraryKey.currentState?.refreshDownloadTab();
    }
    return finalPub;
  }
  else {
    await destinationDir.delete(recursive: true);
    return null;
  }
}

Future<void> removePublication(Publication pub, {bool update = false}) async {
  Directory directory = Directory(pub.path!);
  if (await directory.exists()) {
    try {
      await directory.delete(recursive: true);
    }
    catch (e) {
      AppLogger.logger.e('Erreur lors de la suppression du dossier de destination', error: e);
    }
  }
  else {
    AppLogger.logger.w('Le dossier de destination ${directory.path} n’existe pas.');
  }

  if (!update) {
    await PubCollectionsDatabase().deletePublication(pub);
  }
}

/// Importe des fichiers .jwpub déjà choisis (utilisé aussi par « Importer une publication »).
Future<void> importJwpubPlatformFiles(BuildContext context, List<PlatformFile> files, Function() refresh) async {
  {
    if (files.isNotEmpty) {
      for (PlatformFile f in files) {
        if (f.path != null) {
          String filePath = f.path!;
          if (showInvalidExtensionDialog(context, filePath: filePath, expectedExtensions: ['jwpub'])) {
            File file = File(filePath);
            String fileName = path.basename(file.path);
            BuildContext? dialogContext = await showJwImport(context, fileName);
            Publication? jwpub = await jwpubUnzip(file.readAsBytesSync());

            if (dialogContext != null) Navigator.of(dialogContext).pop();

            if (jwpub == null) {
              showImportFileError(context, '.jwpub');
            } 
            else {
              if (jwpub.keySymbol == 'S-34') refreshPublicTalks();
              if (f == files.last) {
                CatalogDatabase().updateCatalogCategories(EverarySettings().libraryLanguage.value);
                await refresh();
                showPage(PublicationMenuPage(publication: jwpub));
              }
            }
          }
        }
      }
    }
  }
}