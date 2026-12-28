import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:everary/app/services/cloud/google_drive_service.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/data/databases/userdata_database.dart';

/// Copies régulières de userData, avec un historique limité.
abstract final class AutoBackup {
  static const String daysKey = 'everary_backup_days';
  static const String driveKey = 'everary_backup_drive';
  static const String _lastKey = 'everary_backup_last';
  static const int _keep = 10;

  static int get days => AppSharedPreferences().sharedPreferences.getInt(daysKey) ?? 7;
  static bool get drive => AppSharedPreferences().sharedPreferences.getBool(driveKey) ?? false;
  static bool _running = false;

  static Future<Directory> _directory() async =>
      Directory(p.join((await getApplicationDocumentsDirectory()).path, 'everary_sauvegardes')).create(recursive: true);

  /// Les plus récentes en premier.
  static Future<List<File>> list() async {
    final files = (await _directory()).listSync().whereType<File>().toList();
    return files..sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
  }

  static Future<bool> runIfDue() async {
    // Dans un navigateur, les fichiers ne survivent pas au rechargement
    if (kIsWeb || days <= 0) return false;
    final last = AppSharedPreferences().sharedPreferences.getInt(_lastKey) ?? 0;
    if (DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(last)).inHours < days * 24) return false;
    return run();
  }

  static Future<bool> run() async {
    if (_running) return false;
    _running = true;
    try {
      final exported = await UserdataDatabase().exportBackup(requestPermission: false);
      if (exported == null) return false;
      // Une seule destination : Google Drive OU l'appareil
      if (drive) {
        if (!await GoogleDriveService.isSignedIn()) return false;
        await GoogleDriveService.uploadBackup(exported);
        await AppSharedPreferences().sharedPreferences.setInt(_lastKey, DateTime.now().millisecondsSinceEpoch);
        return true;
      }
      final now = DateTime.now().toIso8601String().substring(0, 19).replaceAll(':', '-');
      final extension = p.extension(exported.path);
      await exported.copy(p.join((await _directory()).path, 'everary-$now$extension'));
      for (final old in (await list()).skip(_keep)) {
        await old.delete();
      }
      await AppSharedPreferences().sharedPreferences.setInt(_lastKey, DateTime.now().millisecondsSinceEpoch);
      return true;
    } catch (e, stack) {
      AppLogger.logger.e('Sauvegarde automatique', error: e, stackTrace: stack);
      return false;
    } finally {
      _running = false;
    }
  }
}
