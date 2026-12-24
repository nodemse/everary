import 'package:everary/features/study/read_aloud.dart';
import 'package:everary/shared/services/bars_scroll.dart';
import 'package:collection/collection.dart';
import 'package:everary/shared/dialogs/share_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:webview_plus/webview_plus.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/features/daily_text/models/dated_text.dart';
import 'package:everary/features/document/widgets/document_dialogs.dart';
import 'package:everary/features/widgets/services/home_widget_service.dart';
import 'package:everary/features/widgets/services/home_widget_sync.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';
import 'package:everary/shared/dialogs/qr_code_dialog.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';

class DailyTextControlsOverlay extends StatefulWidget {
  final Publication publication;
  final Function() handleBackPress;
  final Function(int page, {int? startBlockId, int? endBlockId, String? articleId}) jumpToPage;

  /// Change de langue dans la même page (voir DailyTextPageState.switchPublication).
  final Future<void> Function(Publication publication, {DateTime? date}) switchPublication;

  const DailyTextControlsOverlay({super.key, required this.publication, required this.handleBackPress, required this.jumpToPage, required this.switchPublication});

  @override
  DailyTextControlsOverlayState createState() => DailyTextControlsOverlayState();
}

class DailyTextControlsOverlayState extends State<DailyTextControlsOverlay> {
  late WebviewPlusController _controller;

  String _title = '';
  String _subTitle = '';

  bool _controlsVisible = true;
  bool _controlsVisibleSave = true;

  // Bouton « Annuler » : reflète la pile d'annulation de DocumentView.js
  bool _canUndo = false;

  void setCanUndo(bool value) {
    if (_canUndo == value || !mounted) return;
    setState(() => _canUndo = value);
  }

  void initWebviewPlusController(WebviewPlusController controller) {
    _controller = controller;
  }

  /// Centralise la mise à jour de la barre de navigation globale de manière sécurisée
  void _updateGlobalNavBarVisibility() {
    // Le ?. s'assure que si MainPage est temporairement démontée, l'app ne crashe pas.
    GlobalKeyService.mainPageKey.currentState?.toggleNavBarVisibility(
      _controlsVisible,
      isWebview: true,
      keepSystemBars: WebViewSettingsService().keepSystemBars.value,
    );
  }

  @override
  void dispose() {
    // Les barres reviennent à leur place si la page quitte l'écran pendant un scroll
    // Le démontage (page fermée) arrive APRÈS la restauration de la page précédente : on ne remet pas « visible »
    // à l'aveugle, on s'aligne sur l'état réel des barres globales.
    final main = GlobalKeyService.mainPageKey.currentState;
    BarsScroll.instance.forceState(main?.controlsVisible.value ?? true);
    super.dispose();
  }

  void toggleControls(bool visible) {
    if (_controlsVisible == visible) return;
    setState(() {
      _controlsVisible = visible;
    });
    _updateGlobalNavBarVisibility();
  }

  void toggleOnScroll(bool visible) {
    if (_controlsVisible == visible) {
      // L'état de cette page est déjà le bon, mais les barres globales ont pu être changées par une autre page
      // (fenêtre / lien ouvert puis retour) : on les réaligne, sinon elles restaient masquées malgré le scroll.
      final main = GlobalKeyService.mainPageKey.currentState;
      if (main != null && main.controlsVisible.value != visible) _updateGlobalNavBarVisibility();
      return;
    }
    setState(() {
      _controlsVisible = visible;
      _controlsVisibleSave = visible;
    });
    _updateGlobalNavBarVisibility();
  }

  void setControlsBySave() {
    if (_controlsVisibleSave == _controlsVisible) return;
    setState(() {
      _controlsVisible = _controlsVisibleSave;
    });
    _updateGlobalNavBarVisibility();
  }

  void toggleMaximized(bool isMaximized) {
    final targetVisibility = isMaximized ? true : _controlsVisibleSave;
    if (_controlsVisible == targetVisibility) return;
    setState(() {
      _controlsVisible = targetVisibility;
    });
    _updateGlobalNavBarVisibility();
  }

  void changePageAt(int index) {
    setState(() {
      widget.publication.datedTextManager!.selectedDatedTextId = index;
      _controlsVisible = true;
      _controlsVisibleSave = true;    
    });
    _updateGlobalNavBarVisibility();
  }

  void changeTitle() {
    setState(() {
      final currentDatedText = widget.publication.datedTextManager!.getCurrentDatedText();
      _title = currentDatedText.getTitle();
      // Utiliser la publication du datedText courant (peut être différente si plusieurs années chargées)
      _subTitle = currentDatedText.publication.shortTitle;
    });
  }

  void refreshWidget() {
    setState(() {});
  }

  @override
  void initState() {
    super.initState();

    final dm = widget.publication.datedTextManager;

    DatedText? current;
    if (dm != null &&
        dm.selectedDatedTextId != -1 &&
        dm.selectedDatedTextId < dm.datedTexts.length) {
      current = dm.getCurrentDatedText();
    }

    if(current != null) {
      _title = current.getTitle();
      _subTitle = current.publication.shortTitle;
    }
    else {
      // Formatte au format souhaité : "1 janvier 2025"
      _title = DateFormat("d MMMM y", getSafeLocale()).format(DateTime.now());
      _subTitle = widget.publication.shortTitle;
    }
  }

  /// Ouvre le calendrier de sélection de la semaine (appui sur le titre).
  Future<void> _selectDay() async {
    final dm = widget.publication.datedTextManager;
    DatedText? current;
    if (dm != null &&
        dm.selectedDatedTextId != -1 &&
        dm.selectedDatedTextId < dm.datedTexts.length) {
      current = dm.getCurrentDatedText();
    }

    if (current == null) return;

    DateTime currentDate = current.getDate();
    DateTime? selectedDay = await showMonthCalendarDialog(context, currentDate);

    if (selectedDay != null) {
      bool sameYear = selectedDay.year == currentDate.year;

      if (!sameYear) {
        List<Publication> dayPubs = await CatalogDatabase().getPublicationsForTheDay(EverarySettings().dailyTextLanguage.value,date: selectedDay);

        Publication? dailyTextPub = dayPubs.firstWhereOrNull((p) => p.keySymbol.contains('es'));
        if (dailyTextPub == null) return;

        Navigator.of(context).pop();
        int dateInt = convertDateTimeToIntDate(selectedDay);
        showDailyText(context, dateInt, dateInt, dailyTextPub.keySymbol, EverarySettings().dailyTextLanguage.value.languageId);
      } 
      else {
        int dateInt = convertDateTimeToIntDate(selectedDay);
        final index = dm!.datedTexts.indexWhere((element) => element.firstDateOffset == dateInt);
        widget.jumpToPage(index);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dm = widget.publication.datedTextManager;

    final topPadding = AppDimensions.getTopPadding();

    DatedText? current;
    if (dm != null &&
        dm.selectedDatedTextId != -1 &&
        dm.selectedDatedTextId < dm.datedTexts.length) {
      current = dm.getCurrentDatedText();
    }

    return Stack(
      children: [
        PositionedDirectional(
            top: 0,
            start: 0,
            end: 0,
            child: BarsScrollTranslate(
             fromTop: true,
             child: Visibility(
                visible: _controlsVisible,
                child: Container(
                  padding: EdgeInsets.only(top: topPadding),
                  color: Theme.of(context).appBarTheme.backgroundColor,
                  child: MainAppBar(
                    title: _title,
                    subTitle: _subTitle,
                    onTitleTap: current != null ? _selectDay : null,
                    //handleBackPress: widget.handleBackPress,
                    actions: [
                      // LANGUES
                      IconTextButton(
                        text: i18n().action_languages,
                        icon: Icon(JwIcons.language),
                        onPressed: (anchorContext) async {
                          DatedText currentDatedText = widget.publication.datedTextManager!.getCurrentDatedText();
                          showLanguagePubDialog(context, widget.publication, datedInt: currentDatedText.firstDateOffset).then((dailyTextLanguagePub) async {
                            if (dailyTextLanguagePub != null) {
                              if(dailyTextLanguagePub.mepsLanguage.symbol != widget.publication.mepsLanguage.symbol) {
                                final newPub = await getDownloadedDailyText(currentDatedText.firstDateOffset, currentDatedText.lastDateOffset, widget.publication.keySymbol, dailyTextLanguagePub.mepsLanguage.languageId);
                                if (newPub != null) {
                                  // Déjà téléchargé : on change la langue dans la même page
                                  await widget.switchPublication(newPub, date: DateTime.parse(currentDatedText.firstDateOffset.toString()));
                                } else {
                                  // À télécharger : ancien comportement
                                  Navigator.of(context).pop();
                                  showDailyText(context, currentDatedText.firstDateOffset, currentDatedText.lastDateOffset, widget.publication.keySymbol, dailyTextLanguagePub.mepsLanguage.languageId);
                                }
                      
                                await AppSharedPreferences().setDailyTextLanguage(dailyTextLanguagePub.mepsLanguage);
                                AppDataService().changeDailyTextLanguageAndRefresh();
                              }
                            }
                          });
                        },
                      ),
                      
                      // HISTORIQUE
                      IconTextButton(
                        text: i18n().action_history,
                        icon: const Icon(JwIcons.arrow_circular_left_clock),
                        onPressed: (anchorContext) {
                          HistoryDatabase().showHistoryDialog(context);
                        },
                      ),
                      
                      // ANNULER (toujours présent : grisé quand il n'y a rien à annuler)
                      IconTextButton(
                        text: i18n().action_cancel,
                        icon: Icon(JwIcons.arrow_curved_left, color: _canUndo ? null : Theme.of(context).disabledColor),
                        onPressed: (anchorContext) async {
                          await _controller.evaluateJavascript('undoLastAction();');
                          _controller.evaluateJavascript('notifyUndoState();');
                        },
                      ),

                      // PARTAGER
                      IconTextButton(
                        text: i18n().action_share,
                        icon: const Icon(JwIcons.share),
                        onPressed: (anchorContext) {
                          showShareDialog(
                            context,
                            title: current!.getTitle(),
                            subtitle: widget.publication.getTitle(),
                            imageUrl: widget.publication.imageSqr ?? '',
                            icon: widget.publication.category.icon,
                            link: current!.share(hide: true),
                          );
                        },
                      ),
                      
                      // WIDGET ÉCRAN D'ACCUEIL : texte du jour
                      if (HomeWidgetService().canPin)
                        IconTextButton(
                          text: i18n().widget_add_to_home,
                          icon: const Icon(JwIcons.article),
                          onPressed: (anchorContext) async {
                            // Les données sont envoyées avant l'épinglage : le widget n'apparaît pas vide
                            final ok = await HomeWidgetSync().pin(HomeWidgetType.dailyText);
                            if (!ok && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(i18n().widget_pin_failed)));
                            }
                          },
                        ),

                      // GUIDES DE PRONONCIATION
                      if (current != null && current.hasPronunciationGuide)
                        IconTextButton(
                          text: (widget.publication.mepsLanguage.primaryIetfCode ?? '') == 'ja'
                              ? i18n().action_display_furigana
                              : (widget.publication.mepsLanguage.primaryIetfCode ?? '').contains('cmn')
                              ? i18n().action_display_pinyin
                              : i18n().action_display_yale,
                          icon: Icon(JwIcons.vernacular_text),
                          isSwitch: (widget.publication.mepsLanguage.primaryIetfCode ?? '') == 'ja'
                              ? WebViewSettingsService().isFuriganaActive
                              : (widget.publication.mepsLanguage.primaryIetfCode ?? '').contains('cmn')
                              ? WebViewSettingsService().isPinyinActive
                              : WebViewSettingsService().isYaleActive,
                          onSwitchChange: (value) async {
                            final lang = widget.publication.mepsLanguage.primaryIetfCode ?? '';
                      
                            if (lang == 'ja') {
                              await AppSharedPreferences().setFuriganaActive(value);
                              WebViewSettingsService()
                                  .updatePronunciationGuide(value, 'furigana');
                            } else if (lang.contains('cmn')) {
                              await AppSharedPreferences().setPinyinActive(value);
                              WebViewSettingsService()
                                  .updatePronunciationGuide(value, 'pinyin');
                            } else {
                              await AppSharedPreferences().setYaleActive(value);
                              WebViewSettingsService()
                                  .updatePronunciationGuide(value, 'yale');
                            }
                      
                            setState(() {});
                          },
                        ),
                      
                      // PARAMÈTRES TEXTE
                      if (ReadAloud.supported)
                        IconTextButton(
                          text: i18n().tts_title,
                          icon: const Icon(JwIcons.speaker),
                          onPressed: (anchorContext) => ReadAloud.start(context, _controller, widget.publication.mepsLanguage.primaryIetfCode ?? '',
                              title: widget.publication.getTitle(), artwork: widget.publication.imageSqr),
                        ),
                      IconTextButton(
                        text: i18n().action_text_settings,
                        icon: const Icon(JwIcons.text_size),
                        onPressed: (anchorContext) => showFontSizeDialog(context, _controller),
                      ),
                      
                      // MODE PLEIN ÉCRAN
                      if (isMobile())
                        IconTextButton(
                          text: i18n().action_full_screen,
                          icon: Icon(JwIcons.square_stack),
                          isSwitch: WebViewSettingsService().isFullScreenMode,
                          onSwitchChange: (value) async {
                            await AppSharedPreferences().setFullscreenMode(value);
                            WebViewSettingsService().updateFullscreen(value);
                            setState(() {});
                          },
                        ),

                      // BARRES SYSTÈME CONSERVÉES AU SCROLL (désactivé par défaut)
                      if (isMobile())
                        IconTextButton(
                          text: i18n().action_keep_system_bars,
                          icon: Icon(JwIcons.square_stack),
                          isSwitch: WebViewSettingsService().keepSystemBars.value,
                          onSwitchChange: (value) async {
                            await AppSharedPreferences().setKeepSystemBars(value);
                            WebViewSettingsService().keepSystemBars.value = value;
                            _updateGlobalNavBarVisibility(); // applique tout de suite l'état des barres système
                            setState(() {});
                          },
                        ),

                      // MODE LECTURE
                      IconTextButton(
                        text: i18n().action_reading_mode,
                        icon: Icon(JwIcons.scroll),
                        isSwitch: WebViewSettingsService().isReadingMode,
                        onSwitchChange: (value) async {
                          await AppSharedPreferences().setReadingMode(value);
                          WebViewSettingsService().updateReadingMode(value);
                          setState(() {});
                        },
                      ),

                      // MASQUER LES SURLIGNAGES
                      IconTextButton(
                        text: i18n().action_hide_highlights,
                        icon: const Icon(JwIcons.highlighter),
                        isSwitch: WebViewSettingsService().hideHighlights,
                        onSwitchChange: (value) async {
                          await AppSharedPreferences().setHideHighlights(value);
                          WebViewSettingsService().updateHideHighlights(value);
                          setState(() {});
                        },
                      ),
                      
                      // BLOQUER LE DÉFILEMENT HORIZONTAL
                      if (isMobile())
                        IconTextButton(
                          text: i18n().action_blocking_horizontally_mode,
                          icon: Icon(JwIcons.clip_chevrons_outward_line),
                          isSwitch: WebViewSettingsService().isBlockingHorizontallyMode,
                          onSwitchChange: (value) async {
                            await AppSharedPreferences().setBlockingHorizontallyMode(value);
                            WebViewSettingsService().updatePreparingMode(value);
                            setState(() {});
                          },
                        ),
                    ],
                  ),
                )
            ),
            )
        ),
      ],
    );
  }
}