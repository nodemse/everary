import 'dart:convert';
import 'dart:io' hide Platform;
import 'package:everary/core/platform/platform.dart';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import 'package:everary/core/constants/constants.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';

class PathService {
  static final PathService _instance = PathService._internal();
  factory PathService() => _instance;
  PathService._internal();

  late final Directory appDirectory;
  late final Directory documentsDirectory;
  late final Directory publicationsDirectory;
  late final Directory tempDirectory;
  late final Directory tilesDirectory;
  late final Directory webViewDirectory;
  late final Directory cacheDirectory;
  late final Directory webAppDirectory;
  late final Directory yearTextDirectory;
  late final Directory codeCacheDirectory;
  late final Directory databasesDirectory;
  late final Directory dataDirectory;
  late final Directory userDataDirectory;

  Directory? musicDirectory;
  Directory? videosDirectory;

  Future<void> initialize(bool isMainWindow) async {
    // --- WEB : dossiers du système de fichiers en mémoire ---
    if (isWeb()) {
      Directory dir(String name) => Directory('/everary/$name')..createSync(recursive: true);
      appDirectory = dir('app');
      documentsDirectory = dir('documents');
      publicationsDirectory = dir('publications');
      tempDirectory = dir('temp');
      tilesDirectory = dir('tiles');
      webViewDirectory = dir('webview');
      cacheDirectory = dir('cache');
      webAppDirectory = dir('webapp');
      yearTextDirectory = dir('yeartext');
      codeCacheDirectory = dir('codecache');
      databasesDirectory = dir('data');
      dataDirectory = appDirectory;
      userDataDirectory = dir('userdata');
      musicDirectory = dir('music');
      videosDirectory = dir('videos');
      return;
    }

    // --- LOGIQUE MOBILE / DESKTOP (Inchangée) ---
    final supportDir = await getApplicationSupportDirectory();
    documentsDirectory = await getApplicationDocumentsDirectory();
    dataDirectory = supportDir;
    appDirectory = supportDir;

    if (Platform.isAndroid || Platform.isIOS) {
      final dbPath = await getDatabasesPath();
      databasesDirectory = Directory(dbPath);
    } else {
      databasesDirectory = await _prepareDir('Data');
    }

    publicationsDirectory = await _prepareDir(isDesktop() ? 'Publications' : 'app_publications');
    tempDirectory = await _prepareDir(isDesktop() ? 'Temp' : 'app_temp');
    tilesDirectory = await _prepareDir(isDesktop() ? 'Tiles' : 'app_tile');
    webViewDirectory = await _prepareDir(isDesktop() ? 'WebView' : 'app_webview');
    cacheDirectory = await _prepareDir(isDesktop() ? 'Cache' : 'app_cache');
    yearTextDirectory = await _prepareDir(isDesktop() ? 'YearText' : 'app_yeartext');
    userDataDirectory = await _prepareUserDataDir(isDesktop() ? 'Userdata' : 'userData');

    final webAppPath = isDesktop() ? p.join(appDirectory.path, 'Webapp') : p.join(dataDirectory.path, 'webapp');
    webAppDirectory = Directory(webAppPath);

    final codeCachePath = p.join(appDirectory.path, isDesktop() ? 'CodeCache' : 'app_codecache');
    codeCacheDirectory = Directory(codeCachePath);

    musicDirectory = await _fetchSystemDir('MyMusic');
    videosDirectory = await _fetchSystemDir('MyVideos');

    try {
      if (isMainWindow) {
        if (await cacheDirectory.exists()) await cacheDirectory.delete(recursive: true);
        if (await tempDirectory.exists()) await tempDirectory.delete(recursive: true);
        await cacheDirectory.create(recursive: true);
        await tempDirectory.create(recursive: true);
      }
    } catch (e) {
      AppLogger.logger.w('Impossible de nettoyer les dossiers temporaires', error: e);
    }
  }

  /// Données de l'utilisateur, rangées comme dans JW Library : data/partitions/jw/user-data/<profil>.
  ///
  /// Au premier lancement, l'ancien dossier [legacyName] est COPIÉ, jamais déplacé : il reste en
  /// sauvegarde, et l'app continue de l'utiliser si la copie échoue.
  Future<Directory> _prepareUserDataDir(String legacyName) async {
    final legacy = Directory(p.join(appDirectory.path, legacyName));
    final target = Directory(p.join(appDirectory.path, 'data', 'partitions', 'jw', 'user-data', 'profile-default'));
    if (await target.exists()) return target;
    if (!await legacy.exists()) return target.create(recursive: true);

    // Copie dans un dossier provisoire : le dossier final n'existe que complet
    final staging = Directory('${target.path}.tmp');
    try {
      if (await staging.exists()) await staging.delete(recursive: true);
      await staging.create(recursive: true);
      await for (final entity in legacy.list(recursive: true, followLinks: false)) {
        final destination = p.join(staging.path, p.relative(entity.path, from: legacy.path));
        if (entity is Directory) {
          await Directory(destination).create(recursive: true);
        } else if (entity is File) {
          await File(destination).parent.create(recursive: true);
          await entity.copy(destination);
        }
      }
      return await staging.rename(target.path);
    } catch (e) {
      AppLogger.logger.e('Migration des données utilisateur impossible', error: e);
      return await target.exists() ? target : legacy;
    }
  }

  /// Helper pour créer le dossier s'il n'existe pas
  Future<Directory> _prepareDir(String folderName) async {
    final path = p.join(appDirectory.path, folderName);
    final dir = Directory(path);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<Directory?> _fetchSystemDir(String folderName) async {
    Directory? base;
    if (Platform.isWindows) {
      try {
        final result = await Process.run('powershell', [
          '-NoProfile',
          '-Command',
          "[Console]::OutputEncoding = [System.Text.Encoding]::UTF8; [Environment]::GetFolderPath('$folderName');"
        ], stdoutEncoding: utf8);
        if (result.exitCode == 0) base = Directory(result.stdout.toString().trim());
      } catch (_) {}
    } else if (Platform.isLinux) {
      try {
        final result = await Process.run('xdg-user-dir', [folderName.replaceAll('My', '').toUpperCase()]);
        if (result.exitCode == 0) base = Directory(result.stdout.toString().trim());
      } catch (_) {}
    }

    if (base == null) {
      if (Platform.isAndroid) {
        base = await getExternalStorageDirectory();
      }
      base ??= documentsDirectory;
    }
    return base;
  }

  Directory getMediaDirectory(Media media) {
    // Sécurité additionnelle pour le Web si cette méthode est appelée
    if (isWeb()) return Directory('');

    final bool isAudio = media is Audio;
    final base = isAudio ? musicDirectory : videosDirectory;
    if (base == null) throw Exception("Répertoire de base introuvable");

    String finalPath = isMobile()
        ? p.join(base.path, isAudio ? 'Audios' : 'Videos')
        : p.join(base.path, Constants.everaryFolderName);

    final dir = Directory(finalPath);
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  }
}
