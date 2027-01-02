import 'package:everary/shared/dialogs/confirm_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/ui/theme_extensions.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/features/home/tabs/favorites_page.dart';
import 'package:everary/features/library/controllers/download_page_controller.dart';
import 'package:everary/features/library/controllers/pending_updates_page_controller.dart';
import 'package:everary/features/library/pages/downloaded_page.dart';
import 'package:everary/features/library/pages/library_category_page.dart';
import 'package:everary/features/library/widgets/recently_viewed_section.dart';
import 'package:everary/features/pdf/pdf_import.dart';
import 'package:everary/features/settings/pages/settings_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';
import 'package:everary/shared/widgets/everary_ui.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});

  @override
  LibraryPageState createState() => LibraryPageState();
}

/// Page d'accueil de la bibliothèque, comme JW Library : « Téléchargé » / « Favoris »,
/// « Parcourir par type » puis « Consultés récemment ».
///
/// Les deux contrôleurs vivent ici (et pas dans [DownloadedPage]) : un téléchargement qui se
/// termine ailleurs dans l'app doit mettre à jour leurs données même si cette page n'est pas
/// affichée — [refreshDownloadTab] / [refreshPendingUpdateTab] sont appelés depuis media.dart
/// et jwpub_import.dart.
class LibraryPageState extends State<LibraryPage> {
  late final DownloadPageController _downloadController;
  late final PendingUpdatesPageController _pendingUpdatesController;

  @override
  void initState() {
    super.initState();
    _downloadController = DownloadPageController();
    _pendingUpdatesController = PendingUpdatesPageController();
  }

  @override
  void dispose() {
    _downloadController.dispose();
    _pendingUpdatesController.dispose();
    super.dispose();
  }

  void refreshDownloadTab() => _downloadController.refreshData();

  void refreshPendingUpdateTab() => _pendingUpdatesController.refreshData();

  /// Un second appui sur l'onglet « Bibliothèque » : rien à refaire ici — les éventuelles
  /// sous-pages ouvertes (Publications, Téléchargé…) sont déjà repliées par [popUntil] avant
  /// cet appel, et cette page n'a plus de sous-onglet interne depuis le nouveau design.
  void goToThePubsTab() {}

  void _onDownloaded({int initialIndex = 0}) => showPage(DownloadedPage(
        downloadController: _downloadController,
        pendingUpdatesController: _pendingUpdatesController,
        initialIndex: initialIndex,
      ));

  void _onLanguagePressed(BuildContext context) async {
    final language = await showLanguageDialog(context);
    if (language != null) {
      await AppSharedPreferences().setLibraryLanguage(language);
      AppDataService().changeLibraryLanguageAndRefresh();
    }
  }

  /// Carte à simple contour de JW Library (pas de fond).
  Widget _card(BuildContext context, {required double height, required VoidCallback onTap, required Widget child}) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.r4),
        onTap: onTap,
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
          decoration: BoxDecoration(
            border: Border.all(color: isDark ? const Color(0xFF5A5A5A) : AppColors.greyC0C0C0),
            borderRadius: BorderRadius.circular(AppRadius.r4),
          ),
          child: child,
        ),
      ),
    );
  }

  /// « Téléchargé » ou « Favoris » : icône à gauche, mise à jour en attente sous le titre.
  Widget _topCard(BuildContext context, {required IconData icon, required String title, String? subtitle, required VoidCallback onTap}) {
    final Color muted = subduedColor(context);
    return _card(
      context,
      height: 76,
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, size: 28),
          const SizedBox(width: AppSpacing.s16),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 16), maxLines: 1, overflow: TextOverflow.ellipsis),
                if (subtitle != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(JwIcons.arrows_circular, size: 14, color: muted),
                      const SizedBox(width: 5),
                      Flexible(child: Text(subtitle, style: TextStyle(fontSize: 13, color: muted), maxLines: 1, overflow: TextOverflow.ellipsis)),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// « Parcourir par type » : icône au-dessus du libellé.
  Widget _typeCard(BuildContext context, {required IconData icon, required String title, required VoidCallback onTap}) {
    return _card(
      context,
      height: 90,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 28),
          const SizedBox(height: AppSpacing.s12),
          Text(title, style: const TextStyle(fontSize: 12), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }

  Widget _recentHeader(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        const Expanded(child: Text('Consultés récemment', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
        TextButton(
          onPressed: () => showConfirmDialog(
            context,
            title: 'Tout effacer',
            content: 'Voulez-vous vraiment effacer tout l\'historique de navigation ?',
            confirmText: i18n().action_clear,
            onConfirm: () async => HistoryDatabase().deleteAllHistory(),
          ),
          child: Text('Tout effacer', style: TextStyle(fontSize: 16, color: isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight)),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final double contentPadding = AppDimensions.getContentPadding();

    return AppPage(
      appBar: MainAppBar(
        canPop: false,
        title: i18n().navigation_library,
        subTitleWidget: ValueListenableBuilder(
          valueListenable: EverarySettings().libraryLanguage,
          builder: (context, value, child) => Text(
            value.vernacularName ?? value.englishName ?? '',
            style: context.appStyles.appBarSubTitle,
          ),
        ),
        actions: [
          IconTextButton(alsoInMenu: true, icon: const Icon(JwIcons.language), text: i18n().action_languages, onPressed: _onLanguagePressed),
          IconTextButton(
            inMenu: true,
            icon: const Icon(JwIcons.publications_pile),
            text: 'Importer…',
            // Contexte de la PAGE : celui du menu est fermé au retour du sélecteur de fichiers
            onPressed: (_) => importPublicationFiles(this.context, onImported: _downloadController.refreshData),
          ),
          if (IconTextButton.canOpenWindow) IconTextButton.newWindow(),
          IconTextButton(inMenu: true, dividerBefore: true, icon: const Icon(JwIcons.arrow_circular_left_clock), text: 'Consultés récemment', onPressed: HistoryDatabase().showHistoryDialog),
          IconTextButton(inMenu: true, icon: const Icon(JwIcons.gear), text: i18n().action_settings, onPressed: (_) => showPage(const SettingsPage())),
        ],
      ),
      body: CenteredMaxWidth(
        child: ListView(
        padding: EdgeInsets.all(contentPadding),
        children: [
          Row(
            children: [
              ListenableBuilder(
                listenable: _pendingUpdatesController,
                builder: (context, _) => _topCard(
                  context,
                  icon: JwIcons.device_check,
                  title: i18n().label_downloaded,
                  subtitle: _pendingUpdatesController.mixedItems.isEmpty
                      ? null
                      : '${_pendingUpdatesController.mixedItems.length} mise${_pendingUpdatesController.mixedItems.length > 1 ? 's' : ''} à jour en attente',
                  onTap: _onDownloaded,
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              _topCard(
                context,
                icon: JwIcons.star,
                title: i18n().navigation_favorites,
                onTap: () => showPage(const FavoritesPage()),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s24),
          const Text('Parcourir par type', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.s12),
          Row(
            children: [
              _typeCard(
                context,
                icon: JwIcons.document,
                title: i18n().navigation_publications,
                onTap: () => showPage(LibraryCategoryPage.publications()),
              ),
              const SizedBox(width: AppSpacing.s8),
              _typeCard(
                context,
                icon: JwIcons.video,
                title: i18n().pub_type_videos,
                onTap: () => showPage(LibraryCategoryPage.videos()),
              ),
              const SizedBox(width: AppSpacing.s8),
              _typeCard(
                context,
                icon: JwIcons.headphones,
                title: 'Enregistrements audio',
                onTap: () => showPage(LibraryCategoryPage.audios()),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s24),
          RecentlyViewedList(header: _recentHeader(context)),
        ],
        ),
      ),
    );
  }
}
