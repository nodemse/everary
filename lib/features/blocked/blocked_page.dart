// lib/app/startup/blocked_screen.dart
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/app_config_service.dart';
import 'package:everary/core/constants/constants.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/import_export/userdata_import_export.dart';
import 'package:everary/data/models/app_config.dart';
import 'package:everary/i18n/i18n.dart';

/// Seul écran accessible quand `app.enabled == false` ou quand l'appareil est
/// dans `blacklistedDevices`. La seule action possible : exporter ses données.
class BlockedPage extends StatelessWidget {
  const BlockedPage({super.key});

  @override
  Widget build(BuildContext context) {
    final service = AppConfigService();

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: ValueListenableBuilder<AppAccess>(
          valueListenable: service.access,
          builder: (context, access, _) {
            final message = service.config.value?.app.disabledMessage.trim() ?? '';
            final title = access == AppAccess.blacklisted ? 'Accès refusé à${Constants.appName}' : '${Constants.appName} est indisponible';

            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.s32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(JwIcons.x_circle__fill, size: 64, color: Theme.of(context).colorScheme.error),
                    const SizedBox(height: AppSpacing.s24),
                    Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
                    if (message.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.s16),
                      Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
                    ],
                    const SizedBox(height: AppSpacing.s40),
                    // Bouton : Exportation classique des données (.everary)
                    ElevatedButton.icon(
                      onPressed: () => handleExport(context),
                      icon: const Icon(JwIcons.document, size: 23),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: AppSpacing.s16),
                        elevation: 0,
                        minimumSize: Size.zero,
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r4)),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      label: Text(i18n(context: context).settings_userdata_export, style: const TextStyle(fontSize: 16)),
                    ),

                    const SizedBox(height: AppSpacing.s10),

                    // Bouton : Exportation au format JW Library (.jwlibrary)
                    ElevatedButton.icon(
                      onPressed: () => handleExport(context, isJwLibrary: true),
                      icon: const Icon(JwIcons.jw_square__fill, size: 23), // Icône adaptée pour JW Library
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: AppSpacing.s16),
                        elevation: 0,
                        minimumSize: Size.zero,
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r4)),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      label: Text(i18n(context: context).settings_userdata_export_jwlibrary, style: const TextStyle(fontSize: 16)),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
