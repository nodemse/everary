import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/features/publication/pages/publication_menu_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';

class BiblePage extends StatefulWidget {
  const BiblePage({super.key});

  @override
  BiblePageState createState() => BiblePageState();
}

class BiblePageState extends State<BiblePage> {
  GlobalKey<PublicationMenuPageState>? _bibleMenuPage;
  String? _currentBibleKey;

  void goToTheBooksTab() {
    _bibleMenuPage?.currentState?.goToTheBooksTab();
  }

  void refreshColor() {
    _bibleMenuPage?.currentState?.refreshBibleColors();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return ValueListenableBuilder<String>(
      valueListenable: EverarySettings().lookupBible,
      builder: (context, bibleKey, _) {
        final Publication? currentBible = PublicationRepository()
            .getLookUpBible(bibleKey: bibleKey);

        if (currentBible != null) {
          if (_currentBibleKey != currentBible.getKey()) {
            _currentBibleKey = currentBible.getKey();
            _bibleMenuPage = GlobalKey<PublicationMenuPageState>();
          }

          return ValueListenableBuilder<bool>(
            valueListenable: currentBible.isDownloadedNotifier,
            builder: (context, isDownloaded, _) {
              return PublicationMenuPage(
                key: _bibleMenuPage,
                publication: currentBible,
                canPop: false,
                online: !isDownloaded,
              );
            },
          );
        }

        // Aucune Bible sélectionnée
        return AppPage(
          appBar: MainAppBar(
            titleWidget: Text(
              i18n().navigation_bible,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s24),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    i18n().message_please_select_a_bible,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 17,
                      color: isDark
                          ? AppColors.greyC0C0C0
                          : AppColors.grey5B5B5B,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s15),
                  ElevatedButton.icon(
                    onPressed: () async {
                      // On met null pour la bible car on veut toutes les bibles et pas uniquement la bible qu'on a sélectionnée
                      final bible = await showLanguagePubDialog(context, null);
                      if (bible == null || !context.mounted) return;

                      final repository = PublicationRepository();
                      if (!repository.contains(bible)) {
                        repository.addPublication(bible);
                      }

                      final String bibleKey = bible.getKey();
                      EverarySettings().lookupBible.value = bibleKey;
                      AppSharedPreferences().setLookUpBible(bibleKey);
                    },
                    icon: const Icon(JwIcons.bible, size: 23),
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.symmetric(
                        horizontal: AppSpacing.s8,
                        vertical: AppSpacing.s16,
                      ),
                      elevation: 0,
                      minimumSize: Size.zero,
                      visualDensity: VisualDensity.compact,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.r4),
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    label: Text(
                      i18n().action_download_bible,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
