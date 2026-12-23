import 'package:material_ui/material_ui.dart';
import 'package:gpt_markdown/gpt_markdown.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:everary/app/services/config/app_config_service.dart';
import 'package:everary/app/startup/auto_update.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';

/// Service pour afficher le dialogue "Quoi de neuf" au premier lancement d'une nouvelle version.
///
/// Au démarrage, compare la version actuelle avec la dernière version vue par l'utilisateur.
/// Si c'est une nouvelle version, récupère le changelog depuis GitHub et affiche les nouveautés.
/// Une fois le dialogue fermé (OK), la version est enregistrée et le dialogue ne s'affiche plus.
class WhatsNewDialogService {
  static final WhatsNewDialogService _instance = WhatsNewDialogService._internal();
  factory WhatsNewDialogService() => _instance;
  WhatsNewDialogService._internal();

  /// Vérifie si la version actuelle est nouvelle et affiche le dialogue si nécessaire.
  /// Appelé au démarrage de l'application, après le dialogue des conditions d'utilisation
  /// et avant le dialogue de mise à jour.
  Future<void> showIfNewVersion() async {
    try {
      final prefs = AppSharedPreferences();
      final currentVersion = (await PackageInfo.fromPlatform()).version;
      final lastSeenVersion = prefs.getLastSeenWhatsNewVersion();

      // Si c'est la même version (déjà vue), ne rien afficher.
      if (lastSeenVersion == currentVersion) return;

      // Nouvelle version détectée : récupérer le changelog.
      final releases = await EveraryAutoUpdater.getAllReleases();
      if (releases.isEmpty) {
        // Pas de changelog disponible (hors ligne ?) : on enregistre quand même.
        await prefs.setLastSeenWhatsNewVersion(currentVersion);
        return;
      }

      // Trouver le changelog de la version actuelle.
      final currentRelease = releases.firstWhere(
        (r) => r['version'] == currentVersion,
        orElse: () => <String, dynamic>{},
      );

      String changelog = currentRelease['changelog'] as String? ?? '';

      // Plusieurs versions sautées (ex. 2.1.4 -> 2.1.6) : on affiche toutes les nouveautés.
      if (lastSeenVersion.isNotEmpty) {
        final merged = EveraryAutoUpdater.mergeChangelogs(releases, fromExclusive: lastSeenVersion, toInclusive: currentVersion);
        if (merged.isNotEmpty) changelog = merged;
      }

      if (changelog.isEmpty) {
        // Pas de changelog pour cette version : on enregistre quand même.
        await prefs.setLastSeenWhatsNewVersion(currentVersion);
        return;
      }

      // Afficher le dialogue via la file d'attente (après les conditions, avant la mise à jour).
      await AppDialogQueue.run((context) async {
        await _showWhatsNewDialog(context, currentVersion, changelog);
        await prefs.setLastSeenWhatsNewVersion(currentVersion);
      });
    }
    catch (e, stackTrace) {
      AppLogger.logger.e('Erreur lors de l\'affichage du dialogue "Quoi de neuf"', error: e, stackTrace: stackTrace);
      // En cas d'erreur, on enregistre la version pour ne pas bloquer l'utilisateur.
      try {
        final currentVersion = (await PackageInfo.fromPlatform()).version;
        await AppSharedPreferences().setLastSeenWhatsNewVersion(currentVersion);
      }
      catch (_) {}
    }
  }

  /// Affiche le dialogue avec le changelog de la version.
  Future<void> _showWhatsNewDialog(BuildContext context, String version, String changelog) async {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    await showAppDialog<void>(
      context: context,
      barrierDismissible: false,
      titleText: i18n().message_whats_new(version),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: SingleChildScrollView(
            child: GptMarkdown(
              changelog,
              textScaler: const TextScaler.linear(1.1),
              style: TextStyle(
                color: isDark ? AppColors.greyD8D8D8 : AppColors.black,
              ),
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
      ),
      buttons: [
        AppDialogButton(
          label: i18n().action_ok,
          closeDialog: true,
        ),
      ],
      buttonAxisAlignment: MainAxisAlignment.end,
    );
  }
}
