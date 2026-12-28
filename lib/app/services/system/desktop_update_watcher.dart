import 'dart:io' hide Platform;

import 'package:everary/core/platform/platform.dart';
import 'package:everary/core/api/api_service.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;

/// Windows et Linux : prévenir d'une nouvelle version même application fermée.
///
/// Le système lance toutes les heures un petit script (tâche planifiée sous Windows, minuterie
/// systemd sous Linux) qui lit la version publiée et affiche une notification, une seule fois par
/// version. L'application n'est pas lancée. Le script retire la tâche si Everary n'est plus là.
/// macOS : impossible tant que l'application est « sandboxée ».
class DesktopUpdateWatcher {
  static const String taskName = 'Everary Update Check';
  static const String unitName = 'everary-update';
  static const String downloadPage = 'https://nodemse.github.io/everary/';

  static bool get supported => !kIsWeb && (Platform.isWindows || Platform.isLinux);

  /// Installe (ou met à jour) la tâche si [enabled], la retire sinon.
  static Future<void> sync({required bool enabled}) async {
    if (!supported || kDebugMode) return;
    try {
      final home = Platform.environment[Platform.isWindows ? 'USERPROFILE' : 'HOME'] ?? '';
      if (home.isEmpty) return;
      // Hors d'AppData : sous MSIX, ces écritures seraient invisibles pour la tâche planifiée
      final folder = Directory(p.join(home, '.everary-update'));
      if (!enabled) {
        await _remove(folder, home);
        return;
      }
      await folder.create(recursive: true);
      final version = (await PackageInfo.fromPlatform()).version;
      Platform.isWindows ? await _installWindows(folder, version) : await _installLinux(folder, home, version);
    } catch (e) {
      AppLogger.logger.w('Surveillance des mises à jour indisponible : $e');
    }
  }

  static String get _configUrl => '${ApiService.githubApi}app_config.json';

  static Future<void> _installWindows(Directory folder, String version) async {
    final script = File(p.join(folder.path, 'check.ps1'));
    // BOM : sans lui, Windows PowerShell lit mal les accents et l'arabe
    await script.writeAsString(
      '\u{FEFF}${windowsScript(
        version: version,
        exe: Platform.environment['EVERARY_PORTABLE_EXE'] ?? Platform.resolvedExecutable,
        url: _configUrl,
        title: i18n().notif_update_title,
        body: i18n().notif_update_body('%V%'),
      )}',
    );
    await Process.run('schtasks', [
      '/Create', '/F', '/SC', 'HOURLY', '/TN', taskName,
      '/TR', 'conhost.exe --headless powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File "${script.path}"',
    ]);
  }

  static String _unitFolder(String home) => p.join(home, '.config', 'systemd', 'user');

  static Future<void> _installLinux(Directory folder, String home, String version) async {
    final script = File(p.join(folder.path, 'check.sh'));
    await script.writeAsString(linuxScript(
      version: version,
      exe: Platform.environment['APPIMAGE'] ?? Platform.resolvedExecutable,
      url: _configUrl,
      title: i18n().notif_update_title,
      body: i18n().notif_update_body('%V%'),
    ));
    final units = Directory(_unitFolder(home));
    await units.create(recursive: true);
    await File(p.join(units.path, '$unitName.service')).writeAsString(
      '[Unit]\nDescription=$taskName\n\n[Service]\nType=oneshot\nExecStart=/bin/sh "${script.path}"\n',
    );
    await File(p.join(units.path, '$unitName.timer')).writeAsString(
      '[Unit]\nDescription=$taskName\n\n[Timer]\nOnStartupSec=2min\nOnUnitActiveSec=1h\n\n[Install]\nWantedBy=timers.target\n',
    );
    await Process.run('systemctl', ['--user', 'daemon-reload']);
    await Process.run('systemctl', ['--user', 'enable', '--now', '$unitName.timer']);
  }

  static Future<void> _remove(Directory folder, String home) async {
    if (!await folder.exists()) return;
    if (Platform.isWindows) {
      await Process.run('schtasks', ['/Delete', '/F', '/TN', taskName]);
    } else {
      await Process.run('systemctl', ['--user', 'disable', '--now', '$unitName.timer']);
      for (final extension in ['service', 'timer']) {
        final file = File(p.join(_unitFolder(home), '$unitName.$extension'));
        if (await file.exists()) await file.delete();
      }
    }
    await folder.delete(recursive: true);
  }

  /// [body] contient %V% à la place du numéro de version.
  static String linuxScript({
    required String version,
    required String exe,
    required String url,
    required String title,
    required String body,
  }) {
    String quote(String value) => "'${value.replaceAll("'", r"'\''")}'";
    return '''
#!/bin/sh
# Everary : prévient quand une nouvelle version est publiée.
dir=\$(dirname "\$0")
if [ ! -e ${quote(exe)} ]; then
  systemctl --user disable --now $unitName.timer >/dev/null 2>&1
  exit 0
fi
url=${quote(url)}
json=\$(curl -fsSL -m 30 "\$url" 2>/dev/null || wget -qO- -T 30 "\$url" 2>/dev/null) || exit 0
printf '%s' "\$json" | grep -q '"adminOnlyUpdate"[[:space:]]*:[[:space:]]*true' && exit 0
latest=\$(printf '%s' "\$json" | grep -o '"lastVersion"[[:space:]]*:[[:space:]]*"[0-9.]*"' | head -n 1 | grep -o '[0-9][0-9.]*')
current=${quote(version)}
[ -n "\$latest" ] && [ "\$latest" != "\$current" ] || exit 0
[ "\$(printf '%s\\n%s\\n' "\$current" "\$latest" | sort -V | tail -n 1)" = "\$latest" ] || exit 0
[ "\$(cat "\$dir/notified" 2>/dev/null)" = "\$latest" ] && exit 0
body=\$(printf '%s' ${quote(body)} | sed "s/%V%/\$latest/g")
notify-send -a Everary ${quote(title)} "\$body" && printf '%s' "\$latest" > "\$dir/notified"
''';
  }

  /// [body] contient %V% à la place du numéro de version.
  static String windowsScript({
    required String version,
    required String exe,
    required String url,
    required String title,
    required String body,
  }) {
    // PowerShell traite aussi les apostrophes typographiques comme des guillemets simples
    String quote(String value) => "'${value.replaceAllMapped(RegExp("['‘’‚‛]"), (m) => '${m[0]}${m[0]}')}'";
    // Une application MSIX change de dossier à chaque version : on vérifie le paquet, pas le fichier
    final package = RegExp(r'\\WindowsApps\\([^\\_]+)_').firstMatch(exe)?.group(1);
    final installed = package != null ? '(Get-AppxPackage -Name ${quote(package)})' : '(Test-Path -LiteralPath ${quote(exe)})';
    return '''
# Everary : prévient quand une nouvelle version est publiée.
if (-not $installed) { schtasks /Delete /F /TN '$taskName' | Out-Null; exit }
try {
  [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
  \$app = ((Invoke-WebRequest -UseBasicParsing -TimeoutSec 30 -Uri ${quote(url)}).Content | ConvertFrom-Json).app
  if (\$app.adminOnlyUpdate) { exit }
  \$latest = \$app.lastVersion
  if ([version]\$latest -le [version]${quote(version)}) { exit }
  \$seen = Join-Path \$PSScriptRoot 'notified'
  if ((Test-Path \$seen) -and ((Get-Content \$seen) -eq \$latest)) { exit }
  \$title = [Security.SecurityElement]::Escape(${quote(title)})
  \$body = [Security.SecurityElement]::Escape(${quote(body)}.Replace('%V%', \$latest))
  [Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime] | Out-Null
  [Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime] | Out-Null
  \$xml = New-Object Windows.Data.Xml.Dom.XmlDocument
  \$xml.LoadXml("<toast activationType='protocol' launch='$downloadPage'><visual><binding template='ToastGeneric'><text>\$title</text><text>\$body</text></binding></visual></toast>")
  \$id = '{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\\WindowsPowerShell\\v1.0\\powershell.exe'
  [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier(\$id).Show([Windows.UI.Notifications.ToastNotification]::new(\$xml))
  Set-Content -Path \$seen -Value \$latest
} catch { }
''';
  }
}
