import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

// ═════════════════════════════════════════════════════════════════════════════
//  Dialogs communs aux sauvegardes : Google Drive, import/export local et
//  transfert d'appareil à appareil. Tous partagent le même rendu.
// ═════════════════════════════════════════════════════════════════════════════

/// Formate une taille en octets (o / Ko / Mo).
String formatFileSize(int bytes) {
  if (bytes <= 0) return '0 o';
  if (bytes < 1024) return '$bytes o';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} Ko';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} Mo';
}

/// Poignée sur un dialog ouvert : permet de le fermer depuis n'importe où, sans
/// jamais dépiler une mauvaise route (appel idempotent, sûr même si le dialog
/// n'est pas encore construit ou a déjà été fermé).
class AppDialogHandle {
  BuildContext? _ctx;
  bool _closeRequested = false;
  bool _closed = false;

  void _attach(BuildContext ctx) {
    _ctx = ctx;
    if (_closeRequested && !_closed) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _pop());
    }
  }

  void _markDismissed() => _closed = true;

  void _pop() {
    if (_closed) return;
    _closed = true;
    final ctx = _ctx;
    if (ctx != null && ctx.mounted) {
      final nav = Navigator.of(ctx);
      if (nav.canPop()) nav.pop();
    }
  }

  /// Ferme le dialog.
  void close() {
    if (_closed) return;
    if (_ctx == null) {
      // Pas encore construit : on fermera dès qu'il le sera
      _closeRequested = true;
      return;
    }
    _pop();
  }
}

/// Dialog « chargement » : titre + spinner.
class AppLoadingDialog extends AppDialogHandle {
  AppLoadingDialog._();

  static AppLoadingDialog show(BuildContext context, {required String title}) {
    final handle = AppLoadingDialog._();
    showAppDialog(
      context: context,
      useHorizontalPadding: true,
      adaptHeightToContent: true,
      titleText: title,
      content: Builder(
        builder: (ctx) {
          handle._attach(ctx);
          return getLoadingWidget(
              size: kDialogContentHeight, Theme.of(context).primaryColor);
        },
      ),
    ).then((_) => handle._markDismissed());
    return handle;
  }
}

/// Dialog « progression » : titre + barre + « x Mo / y Mo » + pourcentage.
class AppProgressDialog extends AppDialogHandle {
  AppProgressDialog._();

  bool _disposed = false;

  final ValueNotifier<({int transferred, int total})> _progress =
      ValueNotifier((transferred: 0, total: 0));

  /// Met à jour la progression (en octets).
  void update(int transferred, int total) {
    if (_disposed) return;
    _progress.value = (transferred: transferred, total: total);
  }

  static AppProgressDialog show(BuildContext context, {required String title}) {
    final handle = AppProgressDialog._();
    showAppDialog(
      context: context,
      useHorizontalPadding: true,
      adaptHeightToContent: true,
      titleText: title,
      content: Builder(
        builder: (ctx) {
          handle._attach(ctx);
          return ValueListenableBuilder<({int transferred, int total})>(
            valueListenable: handle._progress,
            builder: (_, p, _) {
              final hasTotal = p.total > 0;
              final percent =
                  hasTotal ? (p.transferred / p.total).clamp(0.0, 1.0) : 0.0;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.r8),
                    child: LinearProgressIndicator(
                      value: hasTotal ? percent : null,
                      minHeight: 10,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        hasTotal
                            ? '${formatFileSize(p.transferred)} / ${formatFileSize(p.total)}'
                            : 'Initialisation...',
                        style: const TextStyle(fontSize: 13),
                      ),
                      if (hasTotal)
                        Text(
                          '${(percent * 100).toStringAsFixed(0)}%',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                    ],
                  ),
                ],
              );
            },
          );
        },
      ),
    ).then((_) {
      handle._markDismissed();
      handle._disposed = true;
      handle._progress.dispose();
    });
    return handle;
  }
}

/// Dialog « restauration réussie ».
Future<void> showRestoreSuccessDialog(BuildContext context) async {
  await showAppDialog(
    context: context,
    adaptHeightToContent: true,
    titleText: i18n().message_restore_successful,
    content: Center(
      child: Icon(
        JwIcons.check,
        color: Theme.of(context).primaryColor,
        size: kDialogContentHeight,
      ),
    ),
    buttons: [
      AppDialogButton(
        label: i18n().action_close_upper,
        closeDialog: true,
      ),
    ],
    buttonAxisAlignment: MainAxisAlignment.end,
  );
}

/// Flux de restauration unique : chargement → import → rafraîchissement →
/// dialog de succès (ou dialog d'erreur). Retourne `true` si la restauration a
/// réussi. Ne supprime jamais [file] : c'est à l'appelant de le faire.
///
/// [prepare] s'exécute dans le dialog de chargement, avant l'import (ex. copie
/// du fichier reçu).
Future<bool> restoreBackup(
  BuildContext context,
  File file, {
  String? title,
  Future<void> Function()? prepare,
}) async {
  final loading = AppLoadingDialog.show(
    context,
    title: title ?? i18n().message_restore_in_progress,
  );

  try {
    if (prepare != null) await prepare();
    await UserdataDatabase().importBackup(file);

    loading.close();
    GlobalKeyService.personalKey.currentState?.reloadData();

    if (context.mounted) await showRestoreSuccessDialog(context);
    return true;
  } catch (e) {
    loading.close();
    debugPrint('Erreur restauration: $e');
    if (context.mounted) {
      await showErrorDialog(
        context,
        i18n().message_restore_failed,
        i18n().message_restore_failed_explanation,
      );
    }
    return false;
  }
}