import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:everary/app/services/system/path_service.dart';
import 'package:everary/app/startup/jwdat_decryptor.dart' as JwDatDecryptor;
import 'package:everary/core/constants/assets.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/utils/platform_utils.dart';

class CopyAssets {
  static const String _webAppSignatureKey = 'webapp_assets_signature';

  /// Nombre de fichiers copiés en parallèle (la copie séquentielle de toute la
  /// webapp à CHAQUE démarrage était le plus gros coût du lancement).
  static const int _copyConcurrency = 8;

  /// Se termine quand la webapp est copiée. À `await` avant d'ouvrir une WebView
  /// (le pré-chauffage des WebViews le fait déjà dans main.dart).
  static Future<void> webAppReady = Future.value();

  /// Seule l'extraction de la base MEPS bloque le démarrage (les réglages et
  /// les langues en dépendent). Le reste est copié en arrière-plan.
  static Future<void> copy() async {
    await _extractMepsUnitFileIfOutdated();

    if (isWeb()) return;

    webAppReady = _copyWebAppIfNeeded();
    unawaited(_copyUserDataDefaultThumbnail().catchError((e) {
      AppLogger.logger.e('Erreur lors de la copie du thumbnail par défaut: $e');
    }));
  }

  /// Extrait le fichier 'mepsunit.db' du jwdat dans les assets si le timestamp est différent.
  static Future<void> _extractMepsUnitFileIfOutdated() async {
    final lastMepsTimestamp = AppSharedPreferences().getLastMepsTimestamp();
    String? filetimestamp = await JwDatDecryptor.decryptJwdatFile(lastMepsTimestamp);

    if (filetimestamp == null) {
      return;
    }

    // Mise à jour du timestamp
    await AppSharedPreferences().setNewMepsTimestamp(filetimestamp);
  }

  /// Copie la webapp seulement si la version de l'application a changé (ou si
  /// le dossier a disparu). En debug, on recopie toujours pour voir les modifs.
  static Future<void> _copyWebAppIfNeeded() async {
    try {
      final targetDir = PathService().webAppDirectory;
      final prefs = AppSharedPreferences().sharedPreferences;

      final info = await PackageInfo.fromPlatform();
      final signature = '${info.version}+${info.buildNumber}';

      final bool upToDate = !kDebugMode &&
          prefs.getString(_webAppSignatureKey) == signature &&
          await _directoryHasFiles(targetDir);

      if (upToDate) return;

      await copyAssetFolder(Assets.webappAssets, targetDir.path, overwrite: true);
      await prefs.setString(_webAppSignatureKey, signature);
    }
    catch (e) {
      AppLogger.logger.e('Erreur lors de la copie de la webapp: $e');
    }
  }

  static Future<bool> _directoryHasFiles(Directory dir) async {
    if (!await dir.exists()) return false;
    return !(await dir.list().isEmpty);
  }

  /// Copie le fichier thumbnail par défaut dans le répertoire utilisateur s'il n'existe pas.
  static Future<void> _copyUserDataDefaultThumbnail() async {
    final userDataDir = PathService().userDataDirectory;
    const assetPath = Assets.userDataDefaultThumbnail;
    final targetPath = '${userDataDir.path}/default_thumbnail.png';
    await copyFileFromAssetsToDirectory(assetPath, targetPath);
  }

  /// Copie un fichier d'asset vers un chemin cible si le fichier cible n'existe pas.
  static Future<void> copyFileFromAssetsToDirectory(String assetPath, String targetPath) async {
    final targetFile = File(targetPath);

    // Vérifie si le fichier existe déjà
    if (await targetFile.exists()) return;

    try {
      final data = await rootBundle.load(assetPath);
      await targetFile.create(recursive: true);
      await targetFile.writeAsBytes(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
    } catch (e) {
      AppLogger.logger.e('Erreur lors de la copie du fichier: $assetPath -> $e');
    }
  }

  static Future<void> copyAssetFolder(String assetFolderPath, String targetPath, {bool overwrite = false}) async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);

    final List<String> filesToCopy = manifest.listAssets()
        .where((String key) => key.startsWith(assetFolderPath))
        .toList();

    // Copie par paquets de _copyConcurrency fichiers en parallèle.
    for (int i = 0; i < filesToCopy.length; i += _copyConcurrency) {
      final batch = filesToCopy.skip(i).take(_copyConcurrency);

      await Future.wait(batch.map((assetPath) {
        // On s'assure que le chemin relatif ne commence pas par un double slash
        // ou ne manque pas de séparateur.
        String relativePath = assetPath.replaceFirst(assetFolderPath, "");
        if (!relativePath.startsWith('/')) {
          relativePath = '/$relativePath';
        }

        return _copySingleFile(assetPath, File('$targetPath$relativePath'), overwrite: overwrite);
      }));
    }
  }

  static Future<void> _copySingleFile(String assetPath, File targetFile, {bool overwrite = false}) async {
    if (await targetFile.exists() && !overwrite) return;

    try {
      final data = await rootBundle.load(assetPath);
      // create(recursive: true) est crucial ici pour recréer l'arborescence
      await targetFile.create(recursive: true);
      await targetFile.writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
    } catch (e) {
      AppLogger.logger.e('Erreur lors de la copie du fichier: $assetPath -> $e');
    }
  }

  /// Force la recopie de la webapp (ex. après un téléchargement de assets).
  static Future<void> copyWebAppFolder() async {
    final assetFolderPath = Assets.webappAssets;
    final Directory webAppAssetsDir = PathService().webAppDirectory;
    webAppReady = copyAssetFolder(assetFolderPath, webAppAssetsDir.path, overwrite: true);
    await webAppReady;
  }
}
