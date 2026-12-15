import 'dart:async';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:path/path.dart' as p;

import 'package:everary/app/services/config/app_config_service.dart';
import 'package:everary/app/services/system/path_service.dart';
import 'package:everary/core/api/api_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/data/models/app_config.dart';
import 'package:everary/shared/dialogs/messages.dart';

class AssetsDownload {
  static Future<void>? _running;

  /// La nouvelle API ne donne plus le nom du fichier des polices :
  /// il est fixé ici (relatif à ApiService.githubApi).
  static const String _fontsArchive = 'fonts.zip';

  /// Compatibilité avec d'anciens appels : utilise la config en cache / réseau.
  static Future<void> download() async {
    final service = AppConfigService();
    final config = service.config.value ?? await service.refresh();
    final fonts = config?.resources.fonts;
    if (fonts != null) await ensure(fonts);
  }

  /// - Déjà à jour      → ne fait rien.
  /// - Jamais téléchargé / Ancienne version → télécharge de manière totalement silencieuse en arrière-plan.
  static Future<void> ensure(FontsInfo fonts) {
    return _running ??= _ensure(fonts).whenComplete(() => _running = null);
  }

  static Future<void> _ensure(FontsInfo fonts) async {
    if (fonts.version <= 0) return;

    // Le dossier cible contient le sous-dossier /fonts
    final dir = Directory(p.join(PathService().webAppDirectory.path, 'fonts'));
    final localVersion = AppSharedPreferences().getJwFontsVersion();

    // Si le dossier existe et que la version est déjà à jour, on ne fait rien
    if (localVersion.toString() == fonts.version.toString() && dir.existsSync()) return;

    // Téléchargement et extraction entièrement silencieux en arrière-plan
    final ok = await _downloadAndExtract(fonts, dir);
    if (!ok) {
      showBottomMessage('Échec du téléchargement des polices.');
    }
  }

  static Future<bool> _downloadAndExtract(FontsInfo fonts, Directory dir) async {
    try {
      await dir.create(recursive: true);

      final url = '${ApiService.githubApi}$_fontsArchive?v=${DateTime.now().millisecondsSinceEpoch}';
      AppLogger.logger.i('Téléchargement des polices : $url');

      // Téléchargement via le downloader de JwApi (background_downloader sur mobile,
      // téléchargement segmenté sur desktop), directement vers un fichier temporaire.
      final zipPath = p.join(PathService().dataDirectory.path, 'fonts_${fonts.version}.zip');
      // Connexion coupée en cours de route (« Connection closed while receiving data ») : jusqu'à 4 essais,
      // avec une pause croissante, et un nouvel essai aussi si l'archive reçue est incomplète.
      int count = 0;
      Object? lastError;
      for (int attempt = 1; attempt <= 4; attempt++) {
        try {
          try { await File(zipPath).delete(); } catch (_) {}
          await JwApi.downloadToFile(url, zipPath);
          count = await compute(_extractZip, <String, dynamic>{'dir': dir.path, 'zip': zipPath});
          if (count > 0) break;
          lastError = Exception('Archive vide');
        }
        catch (e) {
          lastError = e;
          AppLogger.logger.w('Polices : essai $attempt/4 échoué ($e)');
        }
        finally {
          try { await File(zipPath).delete(); } catch (_) {}
        }
        if (attempt < 4) await Future.delayed(Duration(seconds: attempt * 2));
      }
      if (count == 0) throw lastError ?? Exception('Archive vide');

      // La version est maintenant un entier ; on la stocke en String comme avant.
      await AppSharedPreferences().setJwFontsVersion(fonts.version.toString());
      AppLogger.logger.i('Polices téléchargées (version ${fonts.version})');
      return true;
    }
    catch (e, stackTrace) {
      AppLogger.logger.e('Erreur lors du téléchargement des polices', error: e, stackTrace: stackTrace);
      return false;
    }
  }
}

/// Exécutée dans un isolate pour ne pas figer l'UI pendant la décompression.
int _extractZip(Map<String, dynamic> args) {
  final String dirPath = args['dir'] as String;
  final String zipPath = args['zip'] as String;

  // Le zip est lu directement depuis le disque dans l'isolate (pas de copie des octets).
  final archive = ZipDecoder().decodeBytes(File(zipPath).readAsBytesSync());
  int count = 0;

  for (final file in archive) {
    final String filePath = p.join(dirPath, file.name);
    if (!p.isWithin(dirPath, filePath)) continue; // protection zip-slip

    if (file.isFile) {
      final f = File(filePath);
      f.parent.createSync(recursive: true);
      f.writeAsBytesSync(file.content);
      count++;
    }
    else {
      Directory(filePath).createSync(recursive: true);
    }
  }
  return count;
}