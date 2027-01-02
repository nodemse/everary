import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:everary/shared/dialogs/app_date_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import 'package:everary/app/services/cloud/users_service.dart';
import 'package:everary/app/services/config/app_settings_controller.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/shell/app_search_bar.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/shared/actions/open_scanned_code.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/features/feedback/pages/feedback_page.dart';
import 'package:everary/features/settings/pages/settings_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';
import 'package:everary/shared/dialogs/qr_code_dialog.dart';
import 'package:everary/shared/widgets/multi_value_listenable_builder.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/skeleton_widgets.dart';

class HomeAppBar extends StatefulWidget implements PreferredSizeWidget {
  const HomeAppBar({super.key});

  @override
  State<HomeAppBar> createState() => _HomeAppBarState();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

class _HomeAppBarState extends State<HomeAppBar> {
  void onOpenHistory(BuildContext context) {
    HistoryDatabase().showHistoryDialog(context);
  }

  Future<void> onOpenQrScanner(BuildContext context) async {
    final Barcode? result = await showQrCodeScanner(context);

    final String? data = result?.rawValue;
    if (data == null || !context.mounted) return;
    await openScannedCode(context, data);
  }

  void onOpenLanguageDialog(BuildContext context) async {
    showLanguageDialog(context).then((language) async {
      if (language != null) {
        await AppSharedPreferences().setLibraryLanguage(language);
        await AppSharedPreferences().setDailyTextLanguage(language);
        await AppSharedPreferences().setArticlesLanguage(language);
        await AppSharedPreferences().setWorkshipLanguage(language);
        await AppSharedPreferences().setTeachingToolboxLanguage(language);
        await AppSharedPreferences().setLatestLanguage(language);
        AppDataService().changeLanguageAndRefreshContent();
      }
    });
  }

  void onRefresh(BuildContext context) {
    if (!AppDataService().isRefreshing.value) {
      AppDataService().checkUpdatesAndRefreshContent(context);
    }
  }

  // ---------------------------------------------------------------------------
  // BUGS & SUGGESTIONS
  // ---------------------------------------------------------------------------

  Future<void> onOpenBugsSuggestions(BuildContext context) async {
    if (!await hasInternetConnection(context: context)) return;
    if (!context.mounted) return;

    final String? userId = EverarySettings().userId;

    // Déjà identifié : on ouvre directement le forum
    if (userId != null && userId.isNotEmpty) {
      showPage(const FeedBackPage());
      return;
    }

    // Sinon : identification, puis ouverture DIRECTE de la page feedback
    final bool saved = await _showIdentificationDialog(context);
    if (saved && context.mounted) {
      showPage(const FeedBackPage());
    }
  }

  /// Affiche le dialogue d'identification.
  /// Retourne `true` uniquement si le profil a bien été enregistré.
  Future<bool> _showIdentificationDialog(BuildContext context) async {
    final firstNameController = TextEditingController();
    final lastNameController = TextEditingController();
    final birthDateController = TextEditingController();
    DateTime? selectedDate; // Pour stocker la date réelle

    final ValueNotifier<bool> isSaving = ValueNotifier(false);
    final ValueNotifier<String?> errorText = ValueNotifier(null);
    bool saved = false;

    await showAppDialog(
      context: context,
      useHorizontalPadding: true,
      titleText: i18n().dialog_identification_title,
      content: StatefulBuilder(
        // StatefulBuilder pour mettre à jour le texte de la date dans le dialogue
        builder: (dialogBuilderContext, setDialogState) => SingleChildScrollView(
          // Ajout du SingleChildScrollView pour permettre le défilement quand le clavier s'ouvre
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                i18n().dialog_identification_desc,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: AppSpacing.s16),
              TextField(
                controller: firstNameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: i18n().forebears_type_firstname,
                  // desktop : null = bordure Fluent du thème
                  border: isDesktop() ? null : const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: AppSpacing.s20),
              TextField(
                controller: lastNameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: i18n().forebears_type_surname,
                  // desktop : null = bordure Fluent du thème
                  border: isDesktop() ? null : const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: AppSpacing.s20),
              // --- LE SÉLECTEUR DE DATE ---
              TextField(
                controller: birthDateController,
                readOnly: true, // Empêche d'ouvrir le clavier
                onTap: () async {
                  final DateTime? picked = await showAppDatePicker(
                    context: dialogBuilderContext,
                    initialDate: selectedDate ?? DateTime(2000),
                    firstDate: DateTime(1900),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) {
                    selectedDate = picked;
                    // Formate l'affichage pour l'utilisateur
                    setDialogState(() {
                      birthDateController.text =
                          "${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}";
                    });
                  }
                },
                decoration: InputDecoration(
                  labelText: i18n().profile_birth_date,
                  // desktop : null = bordure Fluent du thème
                  border: isDesktop() ? null : const OutlineInputBorder(),
                  suffixIcon: Icon(JwIcons.calendar),
                ),
              ),
              ValueListenableBuilder<String?>(
                valueListenable: errorText,
                builder: (context, value, child) => value == null
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.s12),
                        child: Text(
                          value,
                          style: const TextStyle(
                            color: Colors.redAccent,
                            fontSize: 12,
                          ),
                        ),
                      ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: isSaving,
                builder: (context, value, child) => value
                    ? const Padding(
                        padding: EdgeInsets.only(top: AppSpacing.s12),
                        child: LinearProgressIndicator(),
                      )
                    : const SizedBox.shrink(),
              ),
              // Petit espace de sécurité en bas pour éviter que le contenu
              // ne soit collé aux boutons ou masqué par le bord du scroll
              const SizedBox(height: AppSpacing.s10),
            ],
          ),
        ),
      ),
      buttonAxisAlignment: MainAxisAlignment.end,
      buttons: [
        AppDialogButton(
          label: i18n().action_cancel_uppercase,
          closeDialog: true,
        ),
        AppDialogButton(
          label: i18n().action_ok.toUpperCase(),
          // On gère la fermeture nous-mêmes : le dialogue ne se ferme
          // que si l'enregistrement a réussi (plus de double fermeture).
          closeDialog: false,
          onPressed: (dialogContext) async {
            if (isSaving.value) return;

            if (firstNameController.text.trim().isEmpty ||
                lastNameController.text.trim().isEmpty ||
                selectedDate == null) {
              errorText.value = i18n().dialog_identification_error_fields;
              return;
            }

            errorText.value = null;
            isSaving.value = true;

            try {
              await UsersService().saveProfile(
                firstName: firstNameController.text,
                lastName: lastNameController.text,
                birthDate: selectedDate!,
              );

              saved = true;
              if (dialogContext.mounted) {
                Navigator.of(dialogContext).pop(); // Ferme le dialogue
              }
            } catch (e) {
              isSaving.value = false;
              errorText.value = i18n().dialog_identification_error_save;
            }
          },
        ),
      ],
    );

    return saved;
  }

  void onOpenSettings(BuildContext context) {
    showPage(SettingsPage());
  }

  @override
  Widget build(BuildContext context) {
    // Dépendance explicite sur la locale et le thème : à chaque changement,
    // ce widget est reconstruit. La clé combinée recrée aussi le State interne
    // de AppSearchBar, pour que les styles de couleur soient mis à jour.
    final Locale locale = context.watch<AppSettingsController>().locale;
    final ThemeMode themeMode = context.watch<AppSettingsController>().themeMode;
    final Brightness brightness = Theme.of(context).brightness;

    return ValueListenableBuilder<bool>(
      valueListenable: debugForceSkeletons,
      builder: (context, forceSkeletons, _) {
        return AppSearchBar(
          key: ValueKey('$locale-$themeMode-$brightness'),
          isAppSearch: true,
          searchInMenu: true,
          listenToSearchShortcut: true, // Ctrl + F
          canPop: false,
          closeOnSearch: true,
          title: i18n().navigation_home,
          subTitleWidget: Builder(
            builder: (ctx) {
              // Couleur basée directement sur le brightness du thème
              final isDark = Theme.of(ctx).brightness == Brightness.dark;
              final subTitleColor = isDark
                  ? AppColors.greyC0C0C0  // gris clair pour thème sombre
                  : AppColors.grey5B5B5B; // gris foncé pour thème clair

              return MultiValueListenableBuilder(
                listenables: [
                  EverarySettings().libraryLanguage,
                  EverarySettings().dailyTextLanguage,
                  EverarySettings().articlesLanguage,
                  EverarySettings().workshipLanguage,
                  EverarySettings().teachingToolboxLanguage,
                  EverarySettings().latestLanguage
                ],
                builder: (_) {
                  // 1. On récupère les valeurs actuelles
                  final languages = [
                    EverarySettings().libraryLanguage.value,
                    EverarySettings().dailyTextLanguage.value,
                    EverarySettings().articlesLanguage.value,
                    EverarySettings().workshipLanguage.value,
                    EverarySettings().teachingToolboxLanguage.value,
                    EverarySettings().latestLanguage.value,
                  ];

                  // 2. On compte l'occurrence de chaque symbole (ex: 'fr', 'en', 'fr' -> {fr: 2, en: 1})
                  final counts = <String, int>{};
                  for (var lang in languages) {
                    counts[lang.symbol] = (counts[lang.symbol] ?? 0) + 1;
                  }

                  // 3. On trouve le symbole qui a le plus gros score
                  final mostUsedSymbol = counts.entries
                      .reduce((a, b) => a.value > b.value ? a : b)
                      .key;

                  // 4. On récupère l'objet langue correspondant pour l'affichage
                  final favoriteLang = languages.firstWhere((l) => l.symbol == mostUsedSymbol);

                  return Text(
                    favoriteLang.vernacularName ?? favoriteLang.englishName ?? '',
                    style: TextStyle(
                      fontSize: isDesktop() ? 13.0 : 14.0,
                      color: subTitleColor,
                    ),
                  );
                },
              );
            },
          ),
          additionalActions: [
            // Ordre de JW Library : Langues, Actualiser, Nouvelle fenêtre | Consultés récemment, Paramètres
            IconTextButton(
              alsoInMenu: true,
              menuOrder: 1,
              icon: const Icon(JwIcons.language),
              onPressed: onOpenLanguageDialog,
              text: i18n().action_languages,
            ),
            if (isDesktop())
              IconTextButton(
                inMenu: true,
                menuOrder: 2,
                icon: const Icon(JwIcons.arrows_circular),
                text: 'Actualiser',
                onPressed: onRefresh,
              ),
            if (IconTextButton.canOpenWindow) IconTextButton.newWindow(menuOrder: 3),
            IconTextButton(
              inMenu: true,
              menuOrder: 10,
              dividerBefore: true,
              icon: const Icon(JwIcons.arrow_circular_left_clock),
              text: 'Consultés récemment',
              onPressed: onOpenHistory,
            ),
            IconTextButton(
              alsoInMenu: true,
              menuOrder: 11,
              icon: const Icon(JwIcons.gear),
              onPressed: onOpenSettings,
              text: i18n().action_settings,
            ),
            if (isMobile())
              IconTextButton(
                inMenu: true,
                icon: const Icon(JwIcons.qr_code),
                onPressed: onOpenQrScanner,
                text: i18n().action_scan_qr_code,
              ),
            IconTextButton(
              inMenu: true,
              dividerBefore: true,
              icon: const Icon(JwIcons.questions_answers),
              onPressed: onOpenBugsSuggestions,
              text: i18n().settings_suggestions,
            ),
            if (kDebugMode)
              IconTextButton(
                inMenu: true,
                icon: const Icon(Icons.view_quilt),
                text: 'Skeletons',
                isSwitch: forceSkeletons,
                onSwitchChange: (value) {
                  debugForceSkeletons.value = value;
                },
                onPressed: (_) {
                  debugForceSkeletons.value = !debugForceSkeletons.value;
                },
              ),
          ],
        );
      },
    );
  }
}