import 'dart:async';
import 'dart:convert';
import 'dart:io' hide Platform;
import 'package:everary/core/platform/platform.dart';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';
import 'package:gpt_markdown/gpt_markdown.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:open_file/open_file.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;

import 'package:everary/app/services/config/app_config_service.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/services/system/path_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/api/api_service.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/data/models/app_config.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/messages.dart';

class EveraryAutoUpdater {
  /// Dernière version proposée pendant cette session (évite un 2e dialog) et dialog en cours.
  static String? _promptedVersion;
  /// La notification a été touchée : le téléchargement commence sans demander confirmation.
  static bool _installDirectly = false;

  /// Vérifie la version publiée et, s'il y en a une plus récente, la télécharge et l'installe.
  static Future<void> updateNow() async {
    _installDirectly = true;
    _promptedVersion = null;
    try {
      await checkAndUpdate(showBannerNoUpdate: true);
    } finally {
      _installDirectly = false;
    }
  }
  static bool _updateDialogOpen = false;

  /// Vérification MANUELLE (page des paramètres) : `showBannerNoUpdate: true`
  /// recharge la config depuis l'API et affiche « à jour » s'il n'y a rien de neuf.
  /// Sans argument, utilise la config déjà en mémoire (aucune requête).
  static Future<void> checkAndUpdate({bool showBannerNoUpdate = false}) async {
    try {
      final service = AppConfigService();
      AppConfig? config = service.config.value;

      if (showBannerNoUpdate) {
        final context = GlobalKeyService.mainPageKey.currentContext;
        if (!await hasInternetConnection(context: context)) return;
        config = await service.refresh() ?? config;
      }

      if (config == null) return;
      await promptIfNewer(config.app, showBannerNoUpdate: showBannerNoUpdate);
    }
    catch (e) {
      AppLogger.logger.e('Erreur de vérification de mise à jour', error: e);
    }
  }

  /// Appelée avec la config de l'API : affiche le dialog de mise à jour si une version plus récente existe.
  ///
  /// La mise à jour est OBLIGATOIRE (pas de bouton « plus tard », le dialog revient tant
  /// que le téléchargement n'a pas réussi) si `app.mandatory` est vrai ou si la version
  /// installée est inférieure à `app.minSupportedVersion`.
  static Future<void> promptIfNewer(AppInfo app, {bool showBannerNoUpdate = false, bool urgent = false}) async {
    // En debug : jamais de dialog de mise à jour automatique (vérification manuelle toujours possible)
    if (kDebugMode && !showBannerNoUpdate) return;

    // `app.adminOnlyUpdate` : mise à jour réservée aux administrateurs (les autres ne voient rien, même en manuel)
    if (app.adminOnlyUpdate && !EverarySettings().isAdmin) return;

    // Une seule invitation par session et par version (le filet de sécurité « urgent » ne double pas la normale).
    if (!showBannerNoUpdate && _promptedVersion == app.lastVersion) return;
    try {
      final currentVersion = (await PackageInfo.fromPlatform()).version;
      final download = await _resolveDownload(app);

      final bool hasNewer = app.lastVersion.isNotEmpty && isNewerVersion(app.lastVersion, currentVersion);

      if (hasNewer && download != null) {
        final bool forced = app.mandatory ||
            (app.minSupportedVersion.isNotEmpty && isNewerVersion(app.minSupportedVersion, currentVersion));

        // Toutes les nouveautés entre la version installée et la dernière (ex. 2.1.4 -> 2.1.6 :
        // 2.1.5 ET 2.1.6). Repli sur le changelog de l'API si le CHANGELOG.md est injoignable.
        String changelog = _htmlToMarkdown(app.changelog);
        try {
          final releases = await getAllReleases();
          final merged = mergeChangelogs(releases, fromExclusive: currentVersion, toInclusive: app.lastVersion);
          if (merged.isNotEmpty) changelog = merged;
        }
        catch (e) {
          AppLogger.logger.w('Changelog cumulé indisponible : $e');
        }

        bool done = false;
        bool mine = false; // cet appel est celui qui a ouvert le dialog (l'autre, normal ou urgent, s'abstient)
        do {
          Future<void> job(BuildContext context) async {
            if (_updateDialogOpen) return;
            if (_promptedVersion == app.lastVersion && !mine && !showBannerNoUpdate) return;
            mine = true;
            _updateDialogOpen = true;
            _promptedVersion = app.lastVersion;
            try {
              done = _installDirectly
                  ? await _downloadAndInstall(context, download, app.lastVersion, changelog)
                  : await _showUpdateDialog(context, app.lastVersion, changelog, download, forced: forced);
            }
            finally {
              _updateDialogOpen = false;
            }
          }
          if (urgent) {
            await AppDialogQueue.runUrgent(job);
          }
          else {
            await AppDialogQueue.run(job);
          }
          if (urgent && _promptedVersion != app.lastVersion) return; // pas de contexte : la file normale prendra le relais
          if (forced && !done) await Future.delayed(const Duration(milliseconds: 500));
        } while (forced && !done);
      }
      else if (showBannerNoUpdate) {
        showBottomMessage(i18n().message_app_up_to_date(currentVersion));
      }
    }
    catch (e) {
      AppLogger.logger.e('Erreur de vérification de mise à jour', error: e);
    }
  }

  /// Choisit le fichier à télécharger pour CET appareil.
  /// Android : on lit les ABI supportées par l'appareil (ex. [arm64-v8a, armeabi-v7a, armeabi])
  /// et on prend la première variante publiée dans l'API, sinon `universal`.
  static Future<DownloadInfo?> _resolveDownload(AppInfo app) async {
    final platform = app.currentPlatformDownloads;
    if (platform == null) return null;

    final abis = Platform.isAndroid
        ? await _androidAbis()
        : Platform.isWindows
            ? <String>[_windowsInstallKind()] // setup / portable / msix : on met à jour avec le même type de fichier
            : const <String>[];
    final download = platform.resolve(abis);
    AppLogger.logger.i('Mise à jour : ABI=$abis -> ${download?.name}');
    return download;
  }

  /// Windows : comment l'app a été installée ? `msix` (Microsoft Store / .msix), `setup` (installeur .exe,
  /// présence de unins000.exe à côté de l'exécutable) ou `portable` (.exe unique : le lanceur pose EVERARY_PORTABLE_EXE).
  static String _windowsInstallKind() {
    try {
      final String exe = Platform.resolvedExecutable;
      if (exe.toLowerCase().contains(r'\windowsapps\')) return 'msix';
      if (Platform.environment['EVERARY_PORTABLE_EXE']?.isNotEmpty ?? false) return 'portable';
      if (File(p.join(p.dirname(exe), 'unins000.exe')).existsSync()) return 'setup';
    } catch (_) {}
    return 'portable';
  }

  static Future<List<String>> _androidAbis() async {
    try {
      return (await DeviceInfoPlugin().androidInfo).supportedAbis;
    }
    catch (e) {
      AppLogger.logger.e('Impossible de lire les ABI Android', error: e);
      return const [];
    }
  }

  /// Historique des versions, lu dans le CHANGELOG.md du dépôt GitHub (du plus récent au plus ancien).
  /// Chaque entrée : `{'version': '2.0.0' | '', 'timestamp': ISO 8601, 'changelog': Markdown}`.
  /// Les entrées sans numéro (journal de développement) ont une version vide.
  static Future<List<Map<String, dynamic>>> getAllReleases({BuildContext? context}) async {
    try {
      final String url = '${ApiService.githubChangelog}?v=${DateTime.now().millisecondsSinceEpoch}';

      if (await hasInternetConnection()) {
        final response = await JwApi.httpGet(url, responseType: ResponseType.plain);
        if (response.statusCode != 200) return [];
        return parseChangelog(response.data.toString());
      }
    }
    catch (e, stackTrace) {
      AppLogger.logger.e('Erreur de récupération des versions', error: e, stackTrace: stackTrace);
    }
    return [];
  }

  /// Découpe le CHANGELOG.md : une entrée par titre `## vX.Y.Z (JJ/MM/AAAA)` ou `## JJ/MM/AAAA`.
  /// Le sommaire, l'introduction et les séparateurs `---` sont ignorés.
  @visibleForTesting
  static List<Map<String, dynamic>> parseChangelog(String markdown) {
    final header = RegExp(r'^##\s+(?:v(\d+(?:\.\d+)*)\s*)?\(?(\d{2})/(\d{2})/(\d{4})\)?\s*$');
    final releases = <Map<String, dynamic>>[];

    String? version;
    DateTime? date;
    final body = StringBuffer();

    void flush() {
      if (date == null) return;
      final text = body
          .toString()
          .replaceAll(RegExp(r'^\s*---\s*$', multiLine: true), '')
          .replaceAll(RegExp(r'\n{3,}'), '\n\n')
          .trim();
      releases.add({
        'version': version ?? '',
        'timestamp': date.toIso8601String(),
        'changelog': text,
      });
    }

    for (final line in const LineSplitter().convert(markdown)) {
      final m = header.firstMatch(line.trim());
      if (m != null) {
        flush();
        version = m.group(1);
        date = DateTime(int.parse(m.group(4)!), int.parse(m.group(3)!), int.parse(m.group(2)!));
        body.clear();
      } else if (date != null) {
        body.writeln(line);
      }
    }
    flush();
    return releases;
  }

  /// Concatène les changelogs des versions `fromExclusive < v <= toInclusive`, de la plus récente
  /// à la plus ancienne. Sans `fromExclusive`, seule la version `toInclusive` est retournée.
  static String mergeChangelogs(List<Map<String, dynamic>> releases, {String? fromExclusive, required String toInclusive}) {
    final parts = <String>[];
    for (final r in releases) {
      final v = (r['version'] as String?) ?? '';
      if (v.isEmpty) continue;
      if (isNewerVersion(v, toInclusive)) continue;
      final inRange = (fromExclusive == null || fromExclusive.isEmpty)
          ? v == toInclusive
          : isNewerVersion(v, fromExclusive);
      if (!inRange) continue;
      final ts = DateTime.tryParse((r['timestamp'] as String?) ?? '');
      final date = ts == null
          ? ''
          : ' (${ts.day.toString().padLeft(2, '0')}/${ts.month.toString().padLeft(2, '0')}/${ts.year})';
      final body = ((r['changelog'] as String?) ?? '').replaceAll(RegExp(r'^###\s', multiLine: true), '##### ');
      parts.add('##### \u{1F4E2} v$v$date\n\n$body');
    }
    return parts.join('\n\n');
  }

  static bool isNewerVersion(String newV, String oldV) {
    final newParts = newV.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final oldParts = oldV.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final length = newParts.length > oldParts.length ? newParts.length : oldParts.length;

    for (int i = 0; i < length; i++) {
      final n = i < newParts.length ? newParts[i] : 0;
      final o = i < oldParts.length ? oldParts[i] : 0;
      if (n > o) return true;
      if (n < o) return false;
    }
    return false;
  }

  /// Convertit le changelog HTML de l'API (h1-h6, p, ul/ol/li, strong/b, em/i, br)
  /// en Markdown pour [GptMarkdown].
  static String _htmlToMarkdown(String html) {
    var s = html.replaceAll(r'\n', '\n');

    s = s.replaceAllMapped(
      RegExp(r'<h([1-6])[^>]*>(.*?)</h\1>', caseSensitive: false, dotAll: true),
      (m) => '\n\n${'#' * int.parse(m[1]!)} ${m[2]!.trim()}\n\n',
    );
    s = s.replaceAllMapped(
      RegExp(r'<li[^>]*>(.*?)</li>', caseSensitive: false, dotAll: true),
      (m) => '\n- ${m[1]!.trim()}',
    );
    s = s.replaceAllMapped(
      RegExp(r'<(strong|b)[^>]*>(.*?)</\1>', caseSensitive: false, dotAll: true),
      (m) => '**${m[2]}**',
    );
    s = s.replaceAllMapped(
      RegExp(r'<(em|i)[^>]*>(.*?)</\1>', caseSensitive: false, dotAll: true),
      (m) => '*${m[2]}*',
    );
    s = s.replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n');
    s = s.replaceAll(RegExp(r'</(p|ul|ol|div)>', caseSensitive: false), '\n\n');
    s = s.replaceAll(RegExp(r'<[^>]+>'), ''); // balises restantes

    s = s
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&amp;', '&');

    return s.replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  }

  /// Retourne true si la mise à jour a été téléchargée et lancée avec succès,
  /// false si l'utilisateur a choisi « plus tard » ou si le téléchargement a échoué.
  static Future<bool> _showUpdateDialog(
    BuildContext context,
    String version,
    String changelog,
    DownloadInfo download, {
    required bool forced,
  }) async {
    Future<bool> pending = Future.value(false);
    final bool hasChangelog = changelog.trim().isNotEmpty;
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    await showAppDialog(
      context: context,
      titleText: i18n().message_app_update_available,
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: hasChangelog
            ? SizedBox(
                width: double.maxFinite,
                height: 400, // hauteur fixe pour le scroll
                child: SingleChildScrollView(
                  child: GptMarkdown(
                    changelog,
                    textScaler: const TextScaler.linear(1.1),
                    style: TextStyle(
                      color: isDark ? AppColors.greyD8D8D8 : AppColors.black,
                    ),
                    // Utilisation correcte de heading avec HeadingStyle
                    styleSheet: GptMarkdownStyleSheet(
                      heading: HeadingStyle(
                        textStyle: TextStyle(fontFamily: 'NotoSans', 
                          color: isDark ? AppColors.white : AppColors.black,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              )
            : Text('Version $version'),
      ),
      buttons: [
        if (!forced)
          AppDialogButton(
            label: i18n().action_ask_me_again_later_uppercase,
            closeDialog: true,
          ),
        AppDialogButton(
          label: i18n().action_update.toUpperCase(),
          closeDialog: true,
          onPressed: (_) {
            pending = _downloadAndInstall(context, download, version, changelog);
          },
        ),
      ],
      buttonAxisAlignment: MainAxisAlignment.end,
    );

    return await pending;
  }

  static Future<bool> _downloadAndInstall(BuildContext context, DownloadInfo download, String version, String changelog) async {
    final dir = PathService().appDirectory;
    final ext = p.extension(download.name); // .apk / .msix / .AppImage / .dmg

    // Linux : si on tourne depuis un AppImage modifiable, on télécharge à côté de lui
    // pour pouvoir le remplacer (rename atomique, même système de fichiers).
    final String? linuxStaged = Platform.isLinux ? await _linuxStagedPath() : null;
    // Windows : dossier temporaire (hors AppData virtualisé par MSIX, visible par le script externe).
    final baseDir = Platform.isWindows ? Directory.systemTemp.path : dir.path;
    String filePath = linuxStaged ?? p.join(baseDir, 'update-$version$ext');
    // Windows portable : le nouveau .exe est téléchargé à côté de l'ancien (même dossier) quand il est modifiable
    if (Platform.isWindows && ext.toLowerCase() == '.exe' && _windowsInstallKind() == 'portable') {
      final String? oldExe = Platform.environment['EVERARY_PORTABLE_EXE'];
      if (oldExe != null && oldExe.isNotEmpty) {
        final String candidate = p.join(p.dirname(oldExe), download.name);
        try {
          await File(candidate).parent.create(recursive: true);
          final probe = File('$candidate.part');
          await probe.writeAsBytes(const [0]);
          await probe.delete();
          filePath = candidate;
        } catch (_) {/* dossier protégé : on reste dans le dossier temporaire */}
      }
    }
    AppProgressDialog? progressDialog;

    try {
      progressDialog = AppProgressDialog(context: context, totalBytes: 0, changelog: changelog);
      progressDialog.show();

      // Téléchargement via le downloader centralisé (JwApi) ; la progression (0..1) est
      // convertie sur une échelle de 10000 pour le dialog existant (basé sur des octets).
      await JwApi.downloadToFile(
        download.url,
        filePath,
        onProgress: (progress) {
          progressDialog!.totalBytes = 10000;
          AppProgressDialog.updateProgress((progress * 10000).round());
        },
      );

      progressDialog.dismiss();
      await _install(filePath, replaceRunningAppImage: linuxStaged != null, newVersion: version);
      return true;
    }
    catch (e, stackTrace) {
      progressDialog?.dismiss();
      if (linuxStaged != null) {
        try { await File(linuxStaged).delete(); } catch (_) {}
      }
      AppLogger.logger.e('Erreur pendant la mise à jour', error: e, stackTrace: stackTrace);
      showBottomMessage("Échec du téléchargement ou de l'installation.");
      return false;
    }
  }

  // ── Installation par plateforme ──────────────────────────────────────────

  static Future<void> _install(String filePath, {required bool replaceRunningAppImage, String? newVersion}) async {
    if (Platform.isWindows) {
      if (p.extension(filePath).toLowerCase() == '.exe') {
        await _installWindowsExe(filePath); // ne retourne pas si le script est lancé
      } else {
        await _installWindows(filePath); // ne retourne pas si le script est lancé
      }
      return;
    }

    if (Platform.isMacOS && await _installMacos(filePath)) return;

    if (Platform.isLinux) {
      // Un AppImage doit être exécutable pour être lancé.
      await Process.run('chmod', ['+x', filePath]);
      if (replaceRunningAppImage) {
        await _replaceAppImageAndRestart(filePath, newVersion: newVersion);
        return;
      }
    }

    // Android : l'installeur système s'ouvre (APK).
    // macOS (repli) : le .dmg s'ouvre. Linux (hors AppImage modifiable) : lancement du fichier.
    final result = await OpenFile.open(
      filePath,
      type: Platform.isAndroid ? 'application/vnd.android.package-archive' : null,
    );
    if (result.type != ResultType.done) {
      throw Exception('Ouverture du fichier de mise à jour impossible : ${result.type} ${result.message}');
    }
  }

  // ── Windows : installation automatique du .msix ──────────────────────────
  //
  // L'app se ferme, un script PowerShell (lancé HORS de l'arborescence de l'app via WMI, sinon
  // il serait tué avec elle) installe le .msix avec Add-AppxPackage -ForceApplicationShutdown
  // puis relance l'app. Si l'installation échoue (certificat non approuvé…), le script ouvre
  // le .msix dans l'App Installer de Windows pour que l'utilisateur voie l'erreur / puisse continuer.
  static const String _windowsUpdateScript = r'''
param([string]$Msix)
Start-Sleep -Seconds 2
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [IO.Compression.ZipFile]::OpenRead($Msix)
$reader = New-Object IO.StreamReader($zip.GetEntry('AppxManifest.xml').Open())
[xml]$manifest = $reader.ReadToEnd()
$reader.Dispose(); $zip.Dispose()
$name  = $manifest.Package.Identity.Name
$appId = @($manifest.Package.Applications.Application)[0].Id
try {
  Add-AppxPackage -Path $Msix -ForceApplicationShutdown -ForceUpdateFromAnyVersion -ErrorAction Stop
}
catch {
  Start-Process $Msix
  exit 1
}
$pkg = Get-AppxPackage -Name $name | Select-Object -First 1
Start-Process explorer.exe "shell:AppsFolder\$($pkg.PackageFamilyName)!$appId"
Remove-Item $Msix -Force -ErrorAction SilentlyContinue
''';

  // ── Windows : mise à jour automatique par .exe (installeur ou portable) ──
  //
  // Installeur : le setup est lancé en silencieux (même dossier, mêmes raccourcis qu'avant) puis l'app est relancée.
  // Portable : le nouveau .exe est lancé (il s'extrait et démarre), l'ancien fichier est supprimé s'il est dans un autre emplacement.
  static const String _windowsExeUpdateScript = r'''
param([string]$Exe, [string]$Kind, [string]$Old, [string]$AppExe)
Start-Sleep -Seconds 2
if ($Kind -eq 'setup') {
  try {
    $p = Start-Process -FilePath $Exe -ArgumentList '/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART','/CLOSEAPPLICATIONS' -Wait -PassThru
  } catch { Start-Process -FilePath $Exe; exit 1 }
  Remove-Item $Exe -Force -ErrorAction SilentlyContinue
  if (Test-Path $AppExe) { Start-Process -FilePath $AppExe }
} else {
  if ($Old -and (Test-Path $Old) -and ($Old -ne $Exe)) {
    for ($i = 0; $i -lt 10; $i++) {
      try { Remove-Item $Old -Force -ErrorAction Stop; break } catch { Start-Sleep -Milliseconds 500 }
    }
  }
  Start-Process -FilePath $Exe
}
''';

  static Future<void> _installWindowsExe(String exePath) async {
    final String kind = _windowsInstallKind();
    final String scriptPath = p.join(Directory.systemTemp.path, 'everary-update-exe.ps1');
    await File(scriptPath).writeAsString('\uFEFF$_windowsExeUpdateScript');

    final String old = Platform.environment['EVERARY_PORTABLE_EXE'] ?? '';
    final String cmdLine = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden '
        '-File "$scriptPath" -Exe "$exePath" -Kind "$kind" -Old "$old" -AppExe "${Platform.resolvedExecutable}"';
    final launcher = "Invoke-CimMethod -ClassName Win32_Process -MethodName Create "
        "-Arguments @{CommandLine='${cmdLine.replaceAll("'", "''")}'} | Out-Null";
    final units = <int>[];
    for (final c in launcher.codeUnits) {
      units..add(c & 0xFF)..add(c >> 8);
    }
    final result = await Process.run('powershell.exe', ['-NoProfile', '-EncodedCommand', base64.encode(units)]);
    if (result.exitCode != 0) {
      throw Exception('Lancement du script de mise à jour impossible : ${result.stderr}');
    }
    exit(0);
  }

  static Future<void> _installWindows(String msixPath) async {
    final scriptPath = p.join(Directory.systemTemp.path, 'everary-update.ps1');
    // BOM UTF-8 : PowerShell 5 lit alors correctement les chemins accentués.
    await File(scriptPath).writeAsString('\uFEFF$_windowsUpdateScript');

    final cmdLine = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden '
        '-File "$scriptPath" -Msix "$msixPath"';
    final launcher = "Invoke-CimMethod -ClassName Win32_Process -MethodName Create "
        "-Arguments @{CommandLine='${cmdLine.replaceAll("'", "''")}'} | Out-Null";

    // -EncodedCommand = UTF-16LE en base64 : évite tout problème de guillemets.
    final units = <int>[];
    for (final c in launcher.codeUnits) {
      units..add(c & 0xFF)..add(c >> 8);
    }

    final result = await Process.run('powershell.exe', ['-NoProfile', '-EncodedCommand', base64.encode(units)]);
    if (result.exitCode != 0) {
      throw Exception('Lancement du script de mise à jour impossible : ${result.stderr}');
    }
    exit(0); // l'app doit être fermée pour que Windows puisse la remplacer
  }

  // ── macOS : remplacement automatique de l'app depuis le .dmg ─────────────
  //
  // Nécessite le sandbox DÉSACTIVÉ (hdiutil + écriture dans le dossier de l'app).
  // Retourne false (-> repli : ouverture du .dmg) si on ne tourne pas depuis un .app.
  static const String _macosUpdateScript = r'''#!/bin/bash
DMG="$1"; DEST="$2"; PID="$3"
while kill -0 "$PID" 2>/dev/null; do sleep 0.5; done
MNT=$(mktemp -d /tmp/everary-update.XXXXXX)
if hdiutil attach "$DMG" -nobrowse -noverify -noautoopen -mountpoint "$MNT" -quiet; then
  SRC=$(find "$MNT" -maxdepth 2 -name "*.app" -print -quit)
  if [ -n "$SRC" ] && ditto "$SRC" "$DEST.new"; then
    rm -rf "$DEST" && mv "$DEST.new" "$DEST"
    xattr -dr com.apple.quarantine "$DEST" 2>/dev/null
    hdiutil detach "$MNT" -quiet -force
    rm -f "$DMG"
    open "$DEST"
    exit 0
  fi
  rm -rf "$DEST.new"
  hdiutil detach "$MNT" -quiet -force
fi
open "$DMG"
exit 1
''';

  static Future<bool> _installMacos(String dmgPath) async {
    // .../Everary.app/Contents/MacOS/everary -> .../Everary.app
    final bundle = File(Platform.resolvedExecutable).parent.parent.parent.path;
    if (!bundle.endsWith('.app')) return false;

    final scriptPath = p.join(Directory.systemTemp.path, 'everary-update.sh');
    await File(scriptPath).writeAsString(_macosUpdateScript);
    await Process.run('chmod', ['+x', scriptPath]);

    await Process.start('/bin/bash', [scriptPath, dmgPath, bundle, '$pid'], mode: ProcessStartMode.detached);
    exit(0);
  }

  /// Linux : chemin de téléchargement temporaire à côté de l'AppImage en cours
  /// (variable d'environnement APPIMAGE posée par le runtime AppImage).
  /// Retourne null si on ne tourne pas depuis un AppImage ou si son dossier n'est pas modifiable.
  static Future<String?> _linuxStagedPath() async {
    final current = Platform.environment['APPIMAGE'];
    if (current == null || current.isEmpty || !await File(current).exists()) return null;

    final staged = '$current.update';
    try {
      final probe = File(staged);
      await probe.writeAsBytes(const []);
      await probe.delete();
      return staged;
    }
    catch (_) {
      return null; // dossier en lecture seule (ex. /opt) -> repli sur l'ouverture classique
    }
  }

  /// Remplace l'AppImage en cours par la nouvelle version puis relance l'application.
  static Future<void> _replaceAppImageAndRestart(String stagedPath, {String? newVersion}) async {
    final oldPath = Platform.environment['APPIMAGE']!;
    String current = oldPath;

    // Renomme le fichier avec la nouvelle version (everary-2-1-7.AppImage -> everary-2-1-8.AppImage,
    // ou everary-2.1.7... -> everary-2.1.8...). Un nom sans numéro de version est conservé tel quel.
    if (newVersion != null && newVersion.isNotEmpty) {
      try {
        final oldVersion = (await PackageInfo.fromPlatform()).version;
        final String name = p.basename(oldPath);
        String renamed = name
            .replaceAll(oldVersion.replaceAll('.', '-'), newVersion.replaceAll('.', '-'))
            .replaceAll(oldVersion, newVersion);
        if (renamed != name) {
          final candidate = p.join(p.dirname(oldPath), renamed);
          if (!await File(candidate).exists()) current = candidate;
        }
      }
      catch (e) {
        AppLogger.logger.w('Renommage de l\'AppImage impossible : $e');
      }
    }

    await File(stagedPath).rename(current);
    if (current != oldPath) {
      // L'ancien fichier (ancienne version) est supprimé : l'AppImage en cours reste utilisable jusqu'à la fin du processus.
      try { await File(oldPath).delete(); } catch (_) {}
    }

    // On retire les variables posées par l'ancien AppImage pour que le nouveau démarre proprement.
    final appDir = Platform.environment['APPDIR'];
    final env = Map<String, String>.from(Platform.environment)
      ..removeWhere((k, v) =>
          const {'APPIMAGE', 'APPDIR', 'ARGV0', 'OWD'}.contains(k) ||
          (k == 'LD_LIBRARY_PATH' && appDir != null && v.contains(appDir)));

    await Process.start(
      current,
      const [],
      mode: ProcessStartMode.detached,
      environment: env,
      includeParentEnvironment: false,
    );
    exit(0);
  }
}

class AppProgressDialog {
  final BuildContext context;
  int totalBytes;
  static final ValueNotifier<int> _progressNotifier = ValueNotifier(0);
  bool _isShowing = false;
  String changelog;

  AppProgressDialog({required this.context, required this.changelog, this.totalBytes = 0});

  static void updateProgress(int bytes) {
    _progressNotifier.value = bytes;
  }

  Future<void> show() async {
    if (_isShowing) return;
    _isShowing = true;
    _progressNotifier.value = 0;

    bool isDark = Theme.of(context).brightness == Brightness.dark;

    await showAppDialog<void>(
      context: context,
      titleText: i18n().message_download_in_progress,
      content: ValueListenableBuilder<int>(
        valueListenable: _progressNotifier,
        builder: (context, value, _) {
          double progress = totalBytes > 0 ? value / totalBytes : 0;
          return Padding(
            padding: const EdgeInsets.all(AppSpacing.s16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: double.maxFinite,
                  height: 400, // hauteur fixe pour le scroll
                  child: SingleChildScrollView(
                    child: GptMarkdown(
                      changelog,
                      textScaler: const TextScaler.linear(1.1),
                      style: TextStyle(
                        color: isDark ? AppColors.greyD8D8D8 : AppColors.black,
                      ),
                      // Utilisation correcte de heading avec HeadingStyle
                      styleSheet: GptMarkdownStyleSheet(
                        heading: HeadingStyle(
                          textStyle: TextStyle(fontFamily: 'NotoSans', 
                            color: isDark ? AppColors.white : AppColors.black,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.s20),
                LinearProgressIndicator(
                  value: progress,
                  // Couleurs : thème de l'app (progressIndicatorTheme), lisibles en clair / sombre / nouveau design
                  minHeight: 4,
                ),
                const SizedBox(height: AppSpacing.s10),
                Text("${(progress * 100).toStringAsFixed(0)} %"),
              ],
            ),
          );
        },
      ),
      buttons: [],
      buttonAxisAlignment: MainAxisAlignment.end,
    );

    _isShowing = false;
  }

  void dismiss() {
    if (_isShowing) {
      Navigator.of(context, rootNavigator: true).pop();
      _isShowing = false;
    }
  }
}