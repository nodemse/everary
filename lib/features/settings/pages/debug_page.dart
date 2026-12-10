import 'dart:io';

import 'package:everary/core/utils/platform_utils.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/database_paths.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/database_utils.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/databases/media_collections_database.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/databases/pub_collections_database.dart';
import 'package:everary/data/databases/tiles_cache_database.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/databases/web_content_database.dart';
import 'package:everary/data/import_export/userdata_import_export.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/settings_widget.dart';
import 'package:everary/shared/widgets/state_widgets.dart';
import 'package:sqflite/sqflite.dart';

class DebugPage extends StatefulWidget {
  const DebugPage({super.key});

  @override
  State<DebugPage> createState() => _DebugPageState();
}

class _DebugPageState extends State<DebugPage> {
  bool _isLoading = false;

  void _showLoading() {
    setState(() => _isLoading = true);
  }

  void _hideLoading() {
    setState(() => _isLoading = false);
  }

  /// Détache et ferme proprement toutes les bases de données SQL
  Future<void> _detachAllDatabases() async {
    _showLoading();
    try {
      if (CatalogDatabase().database.isOpen) {
        try {
          await detachDatabases(CatalogDatabase().database, ['meps', 'history']);
        } catch (_) {}
        await CatalogDatabase().database.close();
      }

      if (MediatorDatabase().database.isOpen) {
        await MediatorDatabase().database.close();
      }

      if (UserdataDatabase().database.isOpen) {
        await UserdataDatabase().database.close();
      }

      if (HistoryDatabase().database.isOpen) {
        await HistoryDatabase().database.close();
      }

      if (PubCollectionsDatabase().database.isOpen) {
        await PubCollectionsDatabase().database.close();
      }

      if (MediaCollectionsDatabase().database.isOpen) {
        await MediaCollectionsDatabase().database.close();
      }

      if (TilesCacheDatabase().database.isOpen) {
        await TilesCacheDatabase().database.close();
      }

      await WebContentDatabase().close();

      showBottomMessage(i18n().debug_databases_detached);
    } catch (e) {
      showErrorDialog(context, "Erreur", "Impossible de détacher les bases: $e");
    } finally {
      _hideLoading();
    }
  }

  /// Supprime les bases catalog.db et mediator.db SANS toucher à userdata.db
  Future<void> _deleteCatalogAndMediator() async {
    final bool? confirm = await showAppDialog<bool>(
      context: context,
      titleText: "Supprimer Catalog & Mediator ?",
      contentText: "Cette action supprimera uniquement les bases de données 'catalog.db' et 'mediator.db'.\n\n",
      buttons: [
        AppDialogButton(
          label: i18n().action_cancel_uppercase,
          onPressed: (buildContext) => Navigator.of(context).pop(false),
        ),
        AppDialogButton(
          label: i18n().action_delete_uppercase,
          onPressed: (buildContext) => Navigator.of(context).pop(true),
        ),
      ],
    );

    if (confirm != true) return;

    _showLoading();
    try {
      // 1. Fermer les bases pour libérer les verrous
      if (CatalogDatabase().database.isOpen) {
        try {
          await detachDatabases(CatalogDatabase().database, ['meps', 'history']);
        } catch (_) {}
        await CatalogDatabase().database.close();
      }
      if (MediatorDatabase().database.isOpen) {
        await MediatorDatabase().database.close();
      }

      // 2. Supprimer les fichiers
      final catalogPath = getCatalogDatabasePath();
      final mediatorPath = getMediatorDatabasePath();

      final catalogFile = File(catalogPath);
      if (await catalogFile.exists()) {
        await catalogFile.delete();
      }

      final mediatorFile = File(mediatorPath);
      if (await mediatorFile.exists()) {
        await mediatorFile.delete();
      }

      showBottomMessage(i18n().debug_databases_deleted);

      // 3. Recharger les données
      await AppDataService().loadAllContentData(isFirst: false);
    } catch (e) {
      showErrorDialog(context, "Erreur", "Erreur lors de la suppression : $e");
    } finally {
      _hideLoading();
    }
  }

  /// Supprime web_content.db et articles.db (articles de la Home, nouveautés, images associées)
  Future<void> _deleteWebContent() async {
    final bool? confirm = await showAppDialog<bool>(
      context: context,
      titleText: "Supprimer Web Content ?",
      contentText: "Cette action supprimera les bases 'web_content.db' et 'articles.db' (articles de l'accueil et nouveautés) ainsi que leurs images.\n\nLes fichiers seront recréés vides au prochain chargement de l'accueil.",
      buttons: [
        AppDialogButton(
          label: i18n().action_cancel_uppercase,
          onPressed: (buildContext) => Navigator.of(context).pop(false),
        ),
        AppDialogButton(
          label: i18n().action_delete_uppercase,
          onPressed: (buildContext) => Navigator.of(context).pop(true),
        ),
      ],
    );

    if (confirm != true) return;

    _showLoading();
    try {
      // 1. Ferme et supprime web_content.db + ses images orphelines
      await WebContentDatabase().deleteDatabase();

      // 2. Ferme impérativement articles.db pour libérer le verrou fichier avant suppression

      final articlesPath = getArticlesDatabasePath();
      await databaseFactory.deleteDatabase(articlesPath);

      if (!isWeb()) {
        for (final suffix in ['', '-wal', '-shm', '-journal']) {
          final auxFile = File('$articlesPath$suffix');
          if (await auxFile.exists()) {
            await auxFile.delete();
          }
        }
      }

      showBottomMessage("web_content.db et articles.db supprimées");
    } catch (e) {
      showErrorDialog(context, "Erreur", "Erreur lors de la suppression : $e");
    } finally {
      _hideLoading();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      appBar: MainAppBar(
        title: i18n().debug_page_title,
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(AppSpacing.s16),
            children: [
              SettingsSectionHeader(i18n().debug_databases),
              SettingsTile(
                title: i18n().debug_detach_databases,
                subtitle: "Ferme et détache les bases (catalog, mediator, userdata, etc.) en cas de blocage SQLITE_BUSY.",
                trailing: const Icon(Icons.link_off, color: Colors.orange),
                onTap: _detachAllDatabases,
              ),
              const Divider(),
              SettingsTile(
                title: i18n().debug_delete_catalog_mediator,
                subtitle: "Supprime catalog.db et mediator.db (NE TOUCHE PAS À USERDATA !).",
                trailing: const Icon(Icons.delete_forever, color: Colors.red),
                onTap: _deleteCatalogAndMediator,
              ),
              const Divider(),
              SettingsTile(
                title: "Supprimer web_content.db",
                subtitle: "Supprime les articles de l'accueil, les nouveautés et leurs images (recréée au prochain chargement).",
                trailing: const Icon(Icons.delete_sweep, color: Colors.red),
                onTap: _deleteWebContent,
              ),
              const Divider(),

              SettingsSectionHeader(i18n().debug_logs_diagnostics),
              SettingsTile(
                title: i18n().debug_send_log_file,
                subtitle: i18n().debug_share_log_description,
                trailing: const Icon(Icons.share),
                onTap: () {
                  AppLogger.sendLogFile();
                },
              ),
              SettingsTile(
                title: i18n().debug_copy_logs,
                subtitle: i18n().debug_copy_log_description,
                trailing: const Icon(Icons.copy),
                onTap: () {
                  AppLogger.copyLogClipboard();
                  showBottomMessage(i18n().debug_logs_copied);
                },
              ),
              const Divider(),

              SettingsSectionHeader(i18n().debug_backup_drive),
              SettingsTile(
                title: "Exporter ma sauvegarde (Local / Drive)",
                subtitle: i18n().debug_export_backup_description,
                trailing: const Icon(Icons.cloud_upload),
                onTap: () {
                  handleExport(context);
                },
              ),
              SettingsTile(
                title: i18n().debug_sync_drive,
                subtitle: i18n().debug_send_backup_cloud,
                trailing: const Icon(Icons.cloud_sync),
                onTap: () {
                  handleSyncOnCloud(context);
                },
              ),
            ],
          ),
          if (_isLoading)
            Container(
              color: AppColors.grey111111,
              child: getLoadingWidget(Theme.of(context).primaryColor),
            ),
        ],
      ),
    );
  }
}