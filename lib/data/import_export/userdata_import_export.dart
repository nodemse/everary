import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:everary/app/services/system/path_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/app/services/cloud/google_drive_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/models/userdata/backup_info.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/backup_dialogs.dart';
import 'package:everary/shared/dialogs/messages.dart';

// Conserve l'ancien point d'entrée pour les fichiers qui l'importaient d'ici
export 'package:everary/shared/dialogs/backup_dialogs.dart' show showRestoreSuccessDialog;

Future<void> handleReceivedOnCloud(BuildContext context) async {
  if(!await hasInternetConnection(context: context)) {
    return;
  }

  final loading = AppProgressDialog.show(context, title: i18n().settings_cloud_userdata_import);
  File? downloaded;

  try {
    downloaded = await GoogleDriveService.downloadBackup(onProgress: loading.update);

    if (downloaded == null) {
      loading.close();
      await showErrorDialog(context, 'Google Drive', 'Aucune sauvegarde trouvée sur Drive.');
      return;
    }

    // Infos du backup cloud
    final BackupInfo? cloudInfo = await getBackupInfo(downloaded);
    if (cloudInfo == null) {
      loading.close();
      await showErrorDialog(context, i18n().message_restore_failed, i18n().message_restore_failed_explanation);
      return;
    }

    // Infos du backup local actuel
    final String localLastModifiedDate = await UserdataDatabase().getLastModifiedDate();
    final localLastModifiedDateTime = DateTime.parse(localLastModifiedDate);

    loading.close();

    // Comparaison des dates
    final bool isSameVersion = cloudInfo.lastModified.isAtSameMomentAs(localLastModifiedDateTime);
    final bool isCloudNewer = cloudInfo.lastModified.isAfter(localLastModifiedDateTime);

    final String cloudDateStr = DateFormat('dd/MM/yyyy HH:mm').format(cloudInfo.lastModified.toLocal());
    final String localDateStr = DateFormat('dd/MM/yyyy HH:mm').format(localLastModifiedDateTime.toLocal());

    String localDeviceName = await UserdataDatabase().getDeviceName();

    final bool? confirmed = await showAppDialog<bool>(
      context: context,
      useHorizontalPadding: true,
      adaptHeightToContent: true,
      titleText: isSameVersion ? i18n().label_download_all_up_to_date : i18n().cloud_update_from_cloud,
      content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isCloudNewer && !isSameVersion) ...[
              const SizedBox(height: AppSpacing.s12),
              Container(
                padding: const EdgeInsets.all(AppSpacing.s8),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppRadius.r8),
                  border: Border.all(color: Colors.orange.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    Icon(JwIcons.exclamation_triangle, color: Colors.orange, size: 16),
                    SizedBox(width: AppSpacing.s6),
                    Expanded(
                      child: Text(
                        i18n().cloud_less_recent_warning,
                        style: const TextStyle(color: Colors.orange, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.s12),
            // Infos Cloud
            _BackupInfoTile(
              icon: JwIcons.cloud__fill,
              label: i18n().settings_cloud_userdata,
              deviceName: cloudInfo.deviceName,
              date: cloudDateStr,
              color: Theme.of(context).primaryColor,
            ),
            const Divider(height: 24),
            // Infos Local
            _BackupInfoTile(
              icon: isDesktop() ? Icons.laptop : Icons.phone_android,
              label: i18n().cloud_this_device,
              deviceName: localDeviceName,
              date: localDateStr,
              color: Colors.grey,
            ),

            const SizedBox(height: AppSpacing.s10),
          ],
        ),
        buttons: [
          AppDialogButton(
            label: i18n().action_cancel_uppercase,
            closeDialog: true,
            result: false,
          ),
          AppDialogButton(
            label: i18n().action_restore_uppercase,
            closeDialog: true,
            result: true,
          ),
        ],
    );

    if (confirmed != true) return;

    // Import (même flux que la restauration locale et le transfert)
    await restoreBackup(context, downloaded, title: i18n().cloud_importing_backup);
  }
  catch (e) {
    loading.close();
    AppLogger.logger.e('Erreur Drive (download)', error: e);
    // Le détail (ex. « Connexion à Google Drive annulée », code d'erreur Google) aide à diagnostiquer
    await showErrorDialog(context, 'Erreur', 'Impossible de récupérer la sauvegarde depuis Google Drive.\n\n$e');
  }
  finally {
    if (downloaded != null && await downloaded.exists()) await downloaded.delete();
  }
}

Future<void> handleSyncOnCloud(BuildContext context) async {
  if(!await hasInternetConnection(context: context)) {
    return;
  }

  // Chargement pendant la génération du fichier, puis progression pendant l'envoi
  AppDialogHandle loading = AppLoadingDialog.show(context, title: i18n().message_exporting_userdata);

  try {
    // 1. Génération du fichier de sauvegarde local
    File? backupFile = await UserdataDatabase().exportBackup();

    if (backupFile != null && await backupFile.exists()) {
      // 2. Envoi vers Google Drive (avec progression en Mo)
      loading.close();
      final upload = AppProgressDialog.show(context, title: i18n().message_exporting_userdata);
      loading = upload;
      await GoogleDriveService.uploadBackup(backupFile, onProgress: upload.update);

      loading.close();
      showBottomMessage(i18n().cloud_sync_success);
    }
    else {
      loading.close();
    }
  } catch (e) {
    loading.close();
    debugPrint("Erreur Drive: $e");
    await showErrorDialog(context, 'Erreur', 'Impossible de se connecter à Google Drive.');
  }
}

// Widget helper pour afficher les infos d'un backup
class _BackupInfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String deviceName;
  final String? date;
  final Color color;

  const _BackupInfoTile({
    required this.icon,
    required this.label,
    required this.deviceName,
    required this.date,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: AppSpacing.s10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 13)),
              const SizedBox(height: AppSpacing.s2),
              Text(deviceName, style: const TextStyle(fontSize: 13)),
              if (date != null)
                Text(date!, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
              if (date == null)
                Text('—', style: TextStyle(fontSize: 12, color: Colors.grey[400])),
            ],
          ),
        ),
      ],
    );
  }
}

Future<void> handleImport(BuildContext context) async {
  try {
    final files = await FilePicker.pickFiles(type: FileType.any);
    var filePath = files.first.path ?? '';
    // Un navigateur ne donne pas de chemin : le contenu est recopié dans un fichier en mémoire
    if (kIsWeb) {
      final copy = File('${PathService().tempDirectory.path}/${files.first.name}');
      await copy.create(recursive: true);
      await copy.writeAsBytes(await files.first.readAsBytes());
      filePath = copy.path;
    }

    // Validation du fichier
    final allowedExtensions = ['jwlibrary', 'everary'];
    final fileExtension = filePath.split('.').last.toLowerCase();

    if (!allowedExtensions.contains(fileExtension)) {
      await showErrorDialog(context, i18n().message_file_not_supported_title, i18n().message_file_not_supported_2_extensions('.jwlibrary', '.everary'));
      return;
    }

    // Validation ZIP
    if (!await _isValidZipFile(filePath)) {
      return;
    }

    // Récupération des infos et confirmation
    final info = await getBackupInfo(File(filePath));
    if (info == null) {
      await showErrorDialog(context, i18n().message_restore_failed, i18n().message_restore_failed_explanation);
      return;
    }

    final shouldRestore = await _showRestoreConfirmation(context, info);
    if (shouldRestore != true) return;

    await restoreBackup(context, File(filePath));
  }
  catch (e) {
    await showErrorDialog(context, i18n().message_restore_failed, i18n().message_restore_failed_explanation);
  }
}

Future<void> handleExport(BuildContext context, {bool isJwLibrary = false}) async {
  final loading = AppLoadingDialog.show(context, title: i18n(context: context).message_exporting_userdata);

  try {
    File? backupFile = await UserdataDatabase().exportBackup(isJwLibrary: isJwLibrary);

    loading.close();

    if (backupFile != null && await backupFile.exists()) {
      if (kIsWeb) {
        // Le navigateur télécharge le fichier
        await FilePicker.saveFile(fileName: p.basename(backupFile.path), bytes: await backupFile.readAsBytes());
      }
      else if(isDesktop()) {
        // saveFile exige `bytes` et écrit lui-même le fichier choisi. On lui passe un tableau vide
        // (rien en mémoire) puis on copie la sauvegarde par-dessus, nativement : une seule écriture.
        Uri? outputFile = await FilePicker.saveFile(
          bytes: Uint8List(0),
          dialogTitle: i18n().action_save_backup,
          fileName: p.basename(backupFile.path),
        );

        if (outputFile != null) {
          await backupFile.copy(outputFile.toFilePath());
        }
      }
      else {
        await SharePlus.instance.share(ShareParams(files: [XFile(backupFile.path)]));
      }
    }
  }
  catch (e) {
    loading.close();
    await showErrorDialog(context, 'Erreur', 'Erreur lors de l\'exportation.');
  }
}

Future<void> handleResetUserdata(BuildContext context) async {
  final confirm = await showAppDialog<bool>(
    context: context,
    titleText: i18n().message_confirm_userdata_reset_title,
    contentText: i18n().message_confirm_userdata_reset,
    buttons: [
      AppDialogButton(
        label: i18n().action_cancel_uppercase,
        closeDialog: true,
        result: false,
      ),
      AppDialogButton(
        label: i18n().action_reset_uppercase,
        closeDialog: true,
        result: true,
      ),
    ],
    buttonAxisAlignment: MainAxisAlignment.end,
  );

  if (confirm != true) return;

  // ÉTAPE 2: Dialogue d'attente
  final loading = AppLoadingDialog.show(context, title: i18n().message_userdata_reseting);

  // ÉTAPE 3: Exécution de l'opération asynchrone
  try {
    await UserdataDatabase().deleteBackup();

    loading.close();

    // Dialogue de confirmation.
    await showAppDialog(
      context: context,
      titleText: i18n().message_delete_userdata_title,
      contentText: i18n().message_delete_userdata,
      buttons: [
        AppDialogButton(
          label: i18n().action_ok,
          closeDialog: true,
        ),
      ],
      buttonAxisAlignment: MainAxisAlignment.end,
    );

    // Mises à jour de l'interface
    GlobalKeyService.personalKey.currentState?.reloadData();
  }
  catch (e) {
    loading.close();

    debugPrint('$e');
    await showErrorDialog(context, 'Erreur', 'Erreur lors de la suppression. $e');
  }
}

Future<bool> _isValidZipFile(String filePath) async {
  // Avant : décodage complet du zip (3 décodages au total avec getBackupInfo et la restauration).
  // Maintenant : on vérifie seulement la signature « PK » ; getBackupInfo (juste après) décode l'archive
  // et renvoie null si elle est corrompue.
  RandomAccessFile? raf;
  try {
    raf = await File(filePath).open();
    final head = await raf.read(4);
    return head.length == 4 && head[0] == 0x50 && head[1] == 0x4B;
  } catch (_) {
    return false;
  } finally {
    await raf?.close();
  }
}

Future<bool?> _showRestoreConfirmation(BuildContext context, BackupInfo? info) async {
  return await showAppDialog<bool>(
    context: context,
    useHorizontalPadding: true,
    adaptHeightToContent: true,
    titleText: i18n().action_restore_a_backup,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          i18n().message_restore_a_backup_explanation,
          style: TextStyle(fontSize: 16),
        ),
        const SizedBox(height: AppSpacing.s15),
        info == null  ? SizedBox.shrink() : Text(info.deviceName, style: const TextStyle(fontWeight: FontWeight.bold)),
        info == null  ? SizedBox.shrink() : const SizedBox(height: AppSpacing.s5),
        info == null  ? SizedBox.shrink() : Text(timeAgo(info.lastModified)),
      ],
    ),
    buttons: [
      AppDialogButton(
        label: i18n().action_cancel_uppercase,
        closeDialog: true,
        result: false,
      ),
      AppDialogButton(
        label: i18n().action_restore_uppercase,
        closeDialog: true,
        result: true,
      ),
    ],
    buttonAxisAlignment: MainAxisAlignment.end,
  );
}