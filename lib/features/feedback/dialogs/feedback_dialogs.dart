import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import 'package:everary/app/services/cloud/feedback_service.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/features/feedback/models/feedback_info.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/messages.dart';

// =============================================================================
// FEUILLE DE CHOIX GÉNÉRIQUE (statut, priorité...)
// =============================================================================

class FeedbackOption {
  final String value;
  final String label;
  final String? subtitle;
  final IconData icon;
  final Color color;

  const FeedbackOption({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
    this.subtitle,
  });
}

Future<String?> showFeedbackOptionSheet(
  BuildContext context, {
  required String title,
  required List<FeedbackOption> options,
  String? current,
}) {
  return showModalBottomSheet<String>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Container(
      decoration: BoxDecoration(
        color: Theme.of(ctx).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.r20)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.only(top: AppSpacing.s8, bottom: AppSpacing.s8),
              height: 4,
              width: 40,
              decoration: BoxDecoration(
                color: Colors.grey[400],
                borderRadius: BorderRadius.circular(AppRadius.r10),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s12),
              child: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ),
            Divider(height: 1, thickness: 0.5, color: Colors.grey.withValues(alpha: 0.3)),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: options.map((o) {
                  final selected = o.value == current;
                  return ListTile(
                    leading: Icon(o.icon, color: o.color),
                    title: Text(
                      o.label,
                      style: TextStyle(fontWeight: selected ? FontWeight.bold : FontWeight.normal),
                    ),
                    subtitle: o.subtitle == null ? null : Text(o.subtitle!, style: const TextStyle(fontSize: 12)),
                    trailing: selected ? Icon(Icons.check, color: o.color) : null,
                    onTap: () => Navigator.pop(ctx, o.value),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

// =============================================================================
// CONFIRMATION & SAISIE DE TEXTE
// =============================================================================

void showFeedbackConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required Future<void> Function() onConfirm,
}) {
  showAppDialog(
    context: context,
    titleText: title,
    contentText: message,
    buttons: [
      AppDialogButton(label: i18n().action_cancel_uppercase, closeDialog: true),
      AppDialogButton(
        label: confirmLabel,
        closeDialog: true,
        onPressed: (_) async {
          await onConfirm();
        },
      ),
    ],
  );
}

Future<void> showFeedbackTextDialog(
  BuildContext context, {
  required String title,
  required String label,
  required Future<void> Function(String value) onSave,
  String initial = '',
  int maxLines = 5,
  bool allowEmpty = false,
}) async {
  final controller = TextEditingController(text: initial);

  await showAppDialog(
    context: context,
    titleText: title,
    content: SizedBox(
      width: 400,
      child: TextField(
        controller: controller,
        autofocus: true,
        minLines: 1,
        maxLines: maxLines,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      ),
    ),
    buttons: [
      AppDialogButton(label: i18n().action_cancel_uppercase, closeDialog: true),
      AppDialogButton(
        label: i18n().action_done_uppercase,
        closeDialog: true,
        onPressed: (_) async {
          final value = controller.text.trim();
          if (value.isEmpty && !allowEmpty) return;
          await onSave(value);
        },
      ),
    ],
  );
}

// =============================================================================
// FORMULAIRE CRÉATION / ÉDITION
// =============================================================================

Future<void> showFeedbackFormDialog(
  BuildContext context, {
  required FeedbackService service,
  required String userId,
  required bool isAdmin,
  Map<String, dynamic>? existing,
}) async {
  final titleController = TextEditingController(text: existing?['Title'] ?? '');
  final descController = TextEditingController(text: existing?['Description'] ?? '');
  String type = existing?['Type'] ?? 'bug';
  String priority = existing?['Priority'] ?? 'normal';

  final List<File> newImages = [];
  File? newVideo;
  final List<Map<String, dynamic>> keptAttachments = ((existing?['Attachments'] as List?) ?? const [])
      .map((e) => Map<String, dynamic>.from(e as Map))
      .toList();
  final List<Map<String, dynamic>> removedAttachments = [];

  final ValueNotifier<bool> sending = ValueNotifier(false);
  final ValueNotifier<String?> error = ValueNotifier(null);

  Widget thumb({required Widget image, required VoidCallback onRemove}) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.r4),
          child: SizedBox(width: 72, height: 72, child: image),
        ),
        Positioned(
          right: 0,
          top: 0,
          child: GestureDetector(
            onTap: onRemove,
            child: Container(
              decoration: const BoxDecoration(color: AppColors.grey121212, shape: BoxShape.circle),
              padding: const EdgeInsets.all(AppSpacing.s2),
              child: const Icon(Icons.close, size: 14, color: AppColors.white),
            ),
          ),
        ),
      ],
    );
  }

  await showAppDialog(
    context: context,
    useHorizontalPadding: true,
    titleText: existing == null ? i18n().feedback_new : i18n().feedback_edit,
    content: StatefulBuilder(
      builder: (context, setDialogState) {
        final totalImages = keptAttachments.length + newImages.length;

        return SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // --- TYPE ---
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: kFeedbackTypes.map((t) {
                    return ChoiceChip(
                      avatar: Icon(t.icon, size: 16, color: t.color),
                      label: Text(t.label, style: const TextStyle(fontSize: 11)),
                      selected: type == t.value,
                      showCheckmark: false,
                      selectedColor: t.color.withValues(alpha: 0.25),
                      visualDensity: VisualDensity.compact,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r4)),
                      onSelected: (_) => setDialogState(() => type = t.value),
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.s16),

                // --- TITRE / DESCRIPTION ---
                TextField(
                  controller: titleController,
                  maxLength: 100,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Titre', border: OutlineInputBorder()),
                ),
                const SizedBox(height: AppSpacing.s8),
                TextField(
                  controller: descController,
                  minLines: 3,
                  maxLines: 6,
                  maxLength: 2000,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Description',
                    hintText: type == 'bug'
                        ? "Que s'est-il passé ? Comment le reproduire ?"
                        : 'Explique ton idée en détail',
                    border: const OutlineInputBorder(),
                  ),
                ),

                // --- PRIORITÉ (admin) ---
                if (isAdmin) ...[
                  const SizedBox(height: AppSpacing.s8),
                  Text(i18n().feedback_priority_label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: AppSpacing.s4),
                  Wrap(
                    spacing: 8,
                    children: kFeedbackPriorities.map((p) {
                      return ChoiceChip(
                        avatar: Icon(p.icon, size: 14, color: p.color),
                        label: Text(p.label, style: const TextStyle(fontSize: 11)),
                        selected: priority == p.value,
                        showCheckmark: false,
                        selectedColor: p.color.withValues(alpha: 0.25),
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r4)),
                        onSelected: (_) => setDialogState(() => priority = p.value),
                      );
                    }).toList(),
                  ),
                ],

                // --- IMAGES ---
                const SizedBox(height: AppSpacing.s16),
                Text(
                  'Captures d\'écran ($totalImages/${FeedbackService.maxImages}) et une vidéo (50 Mo max)',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: AppSpacing.s6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final att in keptAttachments)
                      thumb(
                        image: att['FileType'] == 'video'
                            ? Container(color: Colors.black12, child: const Icon(Icons.videocam, color: Colors.grey))
                            : Image.network(
                          att['Url'] as String,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stack) => const Icon(Icons.broken_image),
                        ),
                        onRemove: () => setDialogState(() {
                          keptAttachments.remove(att);
                          removedAttachments.add(att);
                        }),
                      ),
                    for (final file in newImages)
                      thumb(
                        image: Image.file(file, fit: BoxFit.cover),
                        onRemove: () => setDialogState(() => newImages.remove(file)),
                      ),
                    if (newVideo != null)
                      thumb(
                        image: Container(color: Colors.black12, child: const Icon(Icons.videocam, color: Colors.grey)),
                        onRemove: () => setDialogState(() => newVideo = null),
                      ),
                    if (newVideo == null && !keptAttachments.any((a) => a['FileType'] == 'video'))
                      InkWell(
                        onTap: () async {
                          final picked = await ImagePicker().pickVideo(source: ImageSource.gallery);
                          if (picked == null) return;
                          final file = File(picked.path);
                          if (await file.length() > FeedbackService.maxVideoBytes) {
                            error.value = 'Vidéo trop lourde (50 Mo maximum)';
                            return;
                          }
                          setDialogState(() => newVideo = file);
                        },
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.withValues(alpha: 0.6)),
                            borderRadius: BorderRadius.circular(AppRadius.r4),
                          ),
                          child: const Icon(Icons.video_call, color: Colors.grey),
                        ),
                      ),
                    if (totalImages < FeedbackService.maxImages)
                      InkWell(
                        onTap: () async {
                          final picked = await ImagePicker().pickMultiImage(
                            maxWidth: 1080,
                            imageQuality: 80,
                          );
                          if (picked.isEmpty) return;
                          final slots = FeedbackService.maxImages - keptAttachments.length - newImages.length;
                          setDialogState(() {
                            newImages.addAll(picked.take(slots).map((x) => File(x.path)));
                          });
                        },
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.withValues(alpha: 0.6)),
                            borderRadius: BorderRadius.circular(AppRadius.r4),
                          ),
                          child: const Icon(Icons.add_a_photo, color: Colors.grey),
                        ),
                      ),
                  ],
                ),

                // --- ERREUR / CHARGEMENT ---
                ValueListenableBuilder<String?>(
                  valueListenable: error,
                  builder: (context, value, child) => value == null
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.s12),
                          child: Text(value, style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
                        ),
                ),
                ValueListenableBuilder<bool>(
                  valueListenable: sending,
                  builder: (context, value, child) => value
                      ? const Padding(
                          padding: EdgeInsets.only(top: AppSpacing.s12),
                          child: LinearProgressIndicator(),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        );
      },
    ),
    buttons: [
      AppDialogButton(label: i18n().action_cancel_uppercase, closeDialog: true),
      AppDialogButton(
        label: existing == null ? 'ENVOYER' : i18n().action_done_uppercase,
        closeDialog: false, // on gère la fermeture nous-mêmes (loader + erreurs)
        onPressed: (dialogContext) async {
          if (sending.value) return;

          final title = titleController.text.trim();
          if (title.length < 3) {
            error.value = 'Le titre doit contenir au moins 3 caractères.';
            return;
          }

          error.value = null;
          sending.value = true;

          try {
            final ex = existing;
            if (ex != null) {
              await service.updateFeedback(
                feedbackId: ex['Id'],
                currentUserId: userId,
                isAdmin: isAdmin,
                title: title,
                description: descController.text,
                type: type,
                priority: isAdmin ? priority : null,
              );
              for (final att in removedAttachments) {
                await service.deleteAttachment(att['Id'] as String, att['Url'] as String);
              }
              if (newImages.isNotEmpty) {
                await service.addAttachments(ex['Id'], newImages);
              }
              if (newVideo != null) {
                await service.addVideo(ex['Id'], newVideo!);
              }
            } else {
              await service.addFeedback(
                title: title,
                description: descController.text,
                type: type,
                userId: userId,
                priority: isAdmin ? priority : 'normal',
                imageFiles: newImages.isEmpty ? null : newImages,
                videoFile: newVideo,
              );
            }

            if (dialogContext.mounted) Navigator.of(dialogContext).pop();
          } catch (e) {
            sending.value = false;
            error.value = 'Erreur : $e';
          }
        },
      ),
    ],
  );
}

// =============================================================================
// ACTIONS PARTAGÉES (liste + page détail)
// =============================================================================

class FeedbackActions {
  static Future<void> run(
    BuildContext context,
    Future<void> Function() action, {
    String? success,
  }) async {
    try {
      await action();
      if (success != null && context.mounted) showBottomMessage(success);
    } catch (e) {
      if (context.mounted) showBottomMessage('Erreur : $e');
    }
  }

  // --- STATUT -----------------------------------------------------------------

  static Future<void> changeStatus(
    BuildContext context,
    FeedbackService service,
    Map<String, dynamic> item,
    String adminId,
  ) async {
    final status = await showFeedbackOptionSheet(
      context,
      title: 'Changer le statut',
      current: item['Status'] ?? 'pending',
      options: kFeedbackStatuses
          .map((s) => FeedbackOption(
                value: s.value,
                label: s.label,
                subtitle: s.description,
                icon: s.icon,
                color: s.color,
              ))
          .toList(),
    );
    if (status == null || !context.mounted) return;
    await setStatus(context, service, item, status, adminId);
  }

  static Future<void> setStatus(
    BuildContext context,
    FeedbackService service,
    Map<String, dynamic> item,
    String status,
    String adminId,
  ) {
    if (status == (item['Status'] ?? 'pending')) return Future.value();
    return run(
      context,
      () => service.setStatus(item['Id'], status, adminId),
      success: 'Statut : ${statusInfo(status).label}',
    );
  }

  // --- PRIORITÉ ---------------------------------------------------------------

  static Future<void> changePriority(
    BuildContext context,
    FeedbackService service,
    Map<String, dynamic> item,
    String adminId,
  ) async {
    final priority = await showFeedbackOptionSheet(
      context,
      title: 'Changer la priorité',
      current: item['Priority'] ?? 'normal',
      options: kFeedbackPriorities
          .map((p) => FeedbackOption(value: p.value, label: p.label, icon: p.icon, color: p.color))
          .toList(),
    );
    if (priority == null || !context.mounted) return;
    await setPriority(context, service, item, priority, adminId);
  }

  static Future<void> setPriority(
    BuildContext context,
    FeedbackService service,
    Map<String, dynamic> item,
    String priority,
    String adminId,
  ) {
    if (priority == (item['Priority'] ?? 'normal')) return Future.value();
    return run(
      context,
      () => service.setPriority(item['Id'], priority, adminId),
      success: 'Priorité : ${priorityInfo(priority).label}',
    );
  }

  // --- ÉPINGLER / VERROUILLER ---------------------------------------------------

  static Future<void> setPinned(
    BuildContext context,
    FeedbackService service,
    Map<String, dynamic> item,
    bool pinned,
  ) =>
      run(context, () => service.setPinned(item['Id'], pinned),
          success: pinned ? 'Retour épinglé' : 'Retour désépinglé');

  static Future<void> setLocked(
    BuildContext context,
    FeedbackService service,
    Map<String, dynamic> item,
    bool locked,
  ) =>
      run(context, () => service.setLocked(item['Id'], locked),
          success: locked ? 'Commentaires verrouillés' : 'Commentaires déverrouillés');

  // --- RÉPONSE OFFICIELLE -------------------------------------------------------

  static Future<void> editResponse(
    BuildContext context,
    FeedbackService service,
    Map<String, dynamic> item,
    String adminId,
  ) {
    return showFeedbackTextDialog(
      context,
      title: 'Réponse officielle',
      label: "Réponse visible par tout le monde (vide = supprimer)",
      initial: (item['AdminResponse'] ?? '').toString(),
      allowEmpty: true,
      maxLines: 6,
      onSave: (value) => service.setAdminResponse(item['Id'], value, adminId),
    );
  }

  // --- ÉDITION / SUPPRESSION -------------------------------------------------------

  static Future<void> edit(
    BuildContext context,
    FeedbackService service,
    Map<String, dynamic> item,
    String userId,
    bool isAdmin,
  ) {
    return showFeedbackFormDialog(
      context,
      service: service,
      userId: userId,
      isAdmin: isAdmin,
      existing: item,
    );
  }

  static void delete(
    BuildContext context,
    FeedbackService service,
    Map<String, dynamic> item,
    String userId,
    bool isAdmin,
  ) {
    showFeedbackConfirmDialog(
      context,
      title: 'Supprimer ?',
      message: 'Voulez-vous vraiment supprimer ce retour ? '
          'Les commentaires et les images associés seront aussi supprimés. Cette action est irréversible.',
      confirmLabel: i18n().action_delete_uppercase,
      onConfirm: () async {
        try {
          await service.deleteFeedback(item['Id'], userId, isAdmin);
        } catch (e) {
          if (context.mounted) showBottomMessage('Erreur : $e');
        }
      },
    );
  }
}
