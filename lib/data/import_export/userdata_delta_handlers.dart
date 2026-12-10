import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

import 'package:everary/app/services/cloud/google_drive_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/import_export/userdata_delta_service.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/backup_dialogs.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/i18n/i18n.dart';

// -----------------------------------------------------------------------------
//  ENVOYER mon delta sur Google Drive (manuel)
// -----------------------------------------------------------------------------
Future<void> handleSendDelta(BuildContext context) async {
  if (!await hasInternetConnection(context: context)) return;

  AppDialogHandle loading = AppLoadingDialog.show(context, title: 'Calcul des modifications…');
  PendingDelta? pending;

  try {
    pending = await UserdataDeltaService().createPendingDelta();

    if (pending == null) {
      loading.close();
      showBottomMessage('Aucune modification à envoyer');
      return;
    }

    loading.close();
    final upload = AppProgressDialog.show(context, title: 'Envoi du delta…');
    loading = upload;

    await GoogleDriveService.uploadDelta(pending.file, pending.fileName, onProgress: upload.update);
    await pending.commit();

    loading.close();
    showBottomMessage('Delta n°${pending.seq} envoyé (${pending.upserts} modifications, ${pending.deletes} suppressions)');
  } catch (e) {
    loading.close();
    AppLogger.logger.e('Envoi du delta', error: e);
    await showErrorDialog(context, 'Erreur', 'Impossible d\'envoyer le delta sur Google Drive.');
  } finally {
    if (pending != null && await pending.file.exists()) await pending.file.delete();
  }
}

// -----------------------------------------------------------------------------
//  RÉCUPÉRER les deltas des AUTRES appareils qui manquent à celui-ci
// -----------------------------------------------------------------------------
Future<void> handleReceiveDeltas(BuildContext context) async {
  if (!await hasInternetConnection(context: context)) return;

  final service = UserdataDeltaService();
  AppDialogHandle loading = AppLoadingDialog.show(context, title: 'Recherche des deltas…');
  final downloaded = <File>[];

  try {
    final all = await GoogleDriveService.listDeltaFiles();
    final missing = await service.filterMissing<DriveFileRef>(all, (f) => f.name);

    if (missing.isEmpty) {
      loading.close();
      showBottomMessage('Aucun nouveau delta : tout est à jour');
      return;
    }

    loading.close();
    final progress = AppProgressDialog.show(context, title: 'Téléchargement…');
    loading = progress;

    // Téléchargement + lecture de plusieurs deltas en même temps (3 à la fois)
    final received = List<int>.filled(missing.length, 0);
    final totals = List<int>.filled(missing.length, 0);
    final parsed = List<DeltaPackage?>.filled(missing.length, null);
    var next = 0;

    Future<void> worker() async {
      while (true) {
        final i = next++;
        if (i >= missing.length) return;
        final ref = missing[i];
        final file = await GoogleDriveService.downloadDelta(ref.id, ref.name, onProgress: (r, t) {
          received[i] = r;
          totals[i] = t;
          progress.update(received.fold<int>(0, (a, b) => a + b), totals.fold<int>(0, (a, b) => a + b));
        });
        if (file == null) continue;
        downloaded.add(file);
        parsed[i] = await service.readPackage(file);
      }
    }

    await Future.wait(List.generate(missing.length < 3 ? missing.length : 3, (_) => worker()));
    final packages = parsed.whereType<DeltaPackage>().toList(); // ordre d'origine conservé
    loading.close();

    if (packages.isEmpty) return;
    await _confirmAndApply(context, packages);
  } catch (e) {
    loading.close();
    AppLogger.logger.e('Réception des deltas', error: e);
    await showErrorDialog(context, 'Erreur', 'Impossible de récupérer les deltas depuis Google Drive.');
  } finally {
    for (final f in downloaded) {
      if (await f.exists()) await f.delete();
    }
  }
}

// -----------------------------------------------------------------------------
//  IMPORTER un delta externe (.jwdelta / .zip) depuis les fichiers
// -----------------------------------------------------------------------------
Future<void> handleImportDeltaFile(BuildContext context) async {
  try {
    final files = await FilePicker.pickFiles(type: FileType.any);
    final path = files.first.path ?? '';

    final ext = path.split('.').last.toLowerCase();
    if (ext != 'jwdelta' && ext != 'zip') {
      await showErrorDialog(context, 'Fichier non supporté', 'Choisissez un fichier .jwdelta (ou .zip contenant un delta).');
      return;
    }

    final service = UserdataDeltaService();
    DeltaPackage pkg;
    try {
      pkg = await service.readPackage(File(path));
    } catch (_) {
      await showErrorDialog(context, 'Delta invalide', 'Ce fichier n\'est pas un delta Everary valide.');
      return;
    }

    if (await service.isOwn(pkg)) {
      await showErrorDialog(context, 'Delta ignoré', 'Ce delta a été créé par cet appareil.');
      return;
    }

    await _confirmAndApply(context, [pkg]);
  } catch (e) {
    AppLogger.logger.e('Import du fichier delta', error: e);
    await showErrorDialog(context, 'Erreur', 'Impossible d\'importer ce fichier.');
  }
}

// -----------------------------------------------------------------------------
//  EXPORTER mon delta dans un fichier (partage / enregistrement), sans Drive
// -----------------------------------------------------------------------------
Future<void> handleExportDeltaFile(BuildContext context) async {
  final loading = AppLoadingDialog.show(context, title: 'Calcul des modifications…');
  PendingDelta? pending;

  try {
    pending = await UserdataDeltaService().createPendingDelta();
    loading.close();

    if (pending == null) {
      showBottomMessage('Aucune modification à exporter');
      return;
    }

    if (isDesktop()) {
      // saveFile exige `bytes` et écrit lui-même le fichier choisi. On lui passe un tableau vide
      // (rien en mémoire) puis on copie le delta par-dessus, nativement : une seule écriture, sans charger le fichier.
      final out = await FilePicker.saveFile(
        bytes: Uint8List(0),
        dialogTitle: 'Enregistrer le delta',
        fileName: p.basename(pending.file.path),
      );
      if (out != null) {
        await pending.file.copy(out.toFilePath());
        await pending.commit();
      }
    } else {
      await SharePlus.instance.share(ShareParams(files: [XFile(pending.file.path)]));
      await pending.commit();
    }
  } catch (e) {
    loading.close();
    AppLogger.logger.e('Export du delta', error: e);
    await showErrorDialog(context, 'Erreur', 'Erreur lors de l\'exportation du delta.');
  }
}

// -----------------------------------------------------------------------------
//  Dialogue de choix (catégories + règle de conflit) puis application
// -----------------------------------------------------------------------------
Future<void> _confirmAndApply(BuildContext context, List<DeltaPackage> packages) async {
  final counts = <String, int>{};
  for (final pkg in packages) {
    pkg.countsByCategory().forEach((k, v) => counts[k] = (counts[k] ?? 0) + v);
  }

  final selected = <String>{for (final c in deltaCategories) if ((counts[c.id] ?? 0) > 0) c.id};
  var policy = DeltaConflictPolicy.newest;
  final fmt = DateFormat('dd/MM/yyyy HH:mm');

  final ok = await showAppDialog<bool>(
    context: context,
    useHorizontalPadding: true,
    adaptHeightToContent: true,
    titleText: packages.length > 1 ? i18n().delta_apply_title_many(packages.length) : i18n().delta_apply_title_one,
    content: StatefulBuilder(
      // Material transparent : le CheckboxListTile peint son fond/ses ondulations sur le Material
      // le plus proche, que le fond coloré du dialogue masquait (erreur « ListTile background… »).
      builder: (ctx, setState) => Material(
        type: MaterialType.transparency,
        child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final pkg in packages)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '${pkg.deviceName.isEmpty ? i18n().delta_device_default : pkg.deviceName} · n°${pkg.seq} · ${fmt.format(pkg.createdAt.toLocal())}'
                '${pkg.isFull ? ' ${i18n().delta_full_label}' : ''}',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          const SizedBox(height: 8),
          for (final c in deltaCategories)
            if ((counts[c.id] ?? 0) > 0)
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: selected.contains(c.id),
                title: Text('${c.label} (${counts[c.id]})'),
                onChanged: (v) => setState(() => v == true ? selected.add(c.id) : selected.remove(c.id)),
              ),
          const SizedBox(height: 8),
          Text(i18n().delta_conflict_title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          DropdownButton<DeltaConflictPolicy>(
            isExpanded: true,
            value: policy,
            items: [
              DropdownMenuItem(value: DeltaConflictPolicy.newest, child: Text(i18n().delta_conflict_newest)),
              DropdownMenuItem(value: DeltaConflictPolicy.mine, child: Text(i18n().delta_conflict_mine)),
              DropdownMenuItem(value: DeltaConflictPolicy.theirs, child: Text(i18n().delta_conflict_theirs)),
            ],
            onChanged: (v) => setState(() => policy = v ?? policy),
          ),
        ],
        ),
      ),
    ),
    buttons: [
      AppDialogButton(label: i18n().action_cancel_uppercase, closeDialog: true, result: false),
      AppDialogButton(label: i18n().delta_apply_button, closeDialog: true, result: true),
    ],
  );

  if (ok != true || selected.isEmpty) return;

  final loading = AppLoadingDialog.show(context, title: i18n().delta_applying);
  try {
    final allSelected = selected.length == counts.values.where((v) => v > 0).length;
    final result = await UserdataDeltaService().applyPackages(
      packages,
      policy: policy,
      // Import partiel : on ne marque pas les deltas comme « appliqués » pour pouvoir compléter plus tard
      categoryIds: allSelected ? null : selected,
    );

    if (result.added + result.updated + result.deleted > 0) {
      await UserdataDatabase().reloadAll();
      GlobalKeyService.personalKey.currentState?.reloadData();
    }
    loading.close();

    final sb = StringBuffer()
      ..writeln('${result.added} ajouts, ${result.updated} modifications, ${result.deleted} suppressions.');
    if (result.conflicts > 0) sb.writeln('${result.conflicts} conflit(s), dont ${result.keptLocal} où votre version a été conservée.');
    if (result.failed > 0) sb.writeln('${result.failed} élément(s) ignoré(s) (références manquantes).');

    await showAppDialog(
      context: context,
      titleText: i18n().delta_applied_title,
      contentText: sb.toString().trim(),
      buttons: [AppDialogButton(label: 'OK', closeDialog: true)],
      buttonAxisAlignment: MainAxisAlignment.end,
    );
  } catch (e) {
    loading.close();
    AppLogger.logger.e('Application des deltas', error: e);
    await showErrorDialog(context, i18n().error_generic, '${i18n().delta_error_apply} : $e');
  }
}