import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:logger/logger.dart';
import 'package:share_plus/share_plus.dart';

import 'package:everary/app/services/system/path_service.dart';
import 'package:everary/core/utils/platform_utils.dart';

// Output fichier sans les codes ANSI
class CleanFileOutput extends LogOutput {
  final File file;
  final bool overrideExisting;
  IOSink? _sink;

  static final _ansiRegex = RegExp(r'\x1B\[[0-9;]*m');

  CleanFileOutput({required this.file, this.overrideExisting = false});

  @override
  Future<void> init() async {
    _sink = file.openWrite(
      mode: overrideExisting ? FileMode.writeOnly : FileMode.append,
    );
  }

  @override
  void output(OutputEvent event) {
    for (final line in event.lines) {
      final clean = line.replaceAll(_ansiRegex, '');
      _sink?.writeln(clean);
    }
  }

  @override
  Future<void> destroy() async {
    await _sink?.flush();
    await _sink?.close();
  }
}

class AppLogger {
  static String get _logPath => '${PathService().cacheDirectory.path}/app_log.txt';

  static final Logger logger = Logger(
    printer: PrettyPrinter(
      dateTimeFormat: DateTimeFormat.onlyTime,
      lineLength: 80,
      colors: true,
      printEmojis: true,
      noBoxingByDefault: true,
      methodCount: 0,        // ← supprime les stack traces dans les logs normaux
      errorMethodCount: 5,   // ← garde quelques lignes pour les erreurs
    ),
    filter: kDebugMode ? DevelopmentFilter() : ProductionFilter(),
    output: MultiOutput([
      ConsoleOutput(),
      if (!isWeb()) CleanFileOutput(file: File(_logPath), overrideExisting: true),
    ]),
  );

  static Future<void> sendLogFile() async {
    try {
      final file = File(_logPath);
      if (await file.exists()) {
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(file.path)],
            subject: 'Logs de l\'application',
            text: 'Voici le fichier de log de l\'application.',
          ),
        );
      } else {
        logger.w("Aucun fichier de log à partager.");
      }
    } catch (e) {
      logger.e("Erreur lors du partage : $e");
    }
  }

  static Future<void> copyLogClipboard() async {
    try {
      final file = File(_logPath);
      if (await file.exists()) {
        final String content = await file.readAsString();
        await Clipboard.setData(ClipboardData(text: content));
      }
    } catch (e) {
      logger.e("Erreur lors de la copie dans le presse-papier : $e");
    }
  }
}
