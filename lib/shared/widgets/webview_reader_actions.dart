import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_plus/webview_plus.dart';

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/features/document/widgets/document_dialogs.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/share_dialog.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';

/// Actions de barre communes aux pages "simples" (paroles, sous-titres), reprises
/// à l'identique de [DocumentControlsOverlay] : Historique, Paramètres du texte,
/// Plein écran, Blocage du défilement horizontal.
///
/// La page qui l'utilise doit fournir [readerController] et [showReaderControls].
mixin WebviewReaderActions<T extends StatefulWidget> on State<T> {
  WebviewPlusController? get readerController;

  /// Réaffiche la barre d'application / de navigation (sortie du plein écran).
  void showReaderControls();

  /// Média affiché par la page (Audio pour les paroles, Video pour les sous-titres) :
  /// sert au lien, au partage et au code QR.
  Media get readerMedia;

  /// Ouvre le choix d'une autre langue pour ce média.
  Future<void> showReaderLanguages();

  /// Lien jw.org du média, ou null s'il n'a pas de clé naturelle / de langue.
  Future<String?> readerMediaLink() async {
    final naturalKey = await readerMedia.getNaturalKey();
    final locale = readerMedia.mepsLanguage.symbol;
    if (naturalKey.isEmpty || locale.isEmpty) return null;

    return JwOrgUri.mediaItem(wtlocale: locale, lank: naturalKey).toString();
  }

  Future<void> _runReaderJs(String js) async {
    try {
      await readerController?.evaluateJavascript(js);
    }
    catch (e) {
      debugPrint('Erreur JS ($js) : $e');
    }
  }

  List<IconTextButton> buildReaderActions() {
    // Vérification synchrone de la disponibilité du média (clé naturelle et langue présentes)
    final hasMediaLink = readerMedia.mepsLanguage.symbol.isNotEmpty;

    return [
      // AUTRES LANGUES
      IconTextButton(
        text: i18n().action_languages,
        icon: const Icon(JwIcons.language),
        onPressed: (anchorContext) => showReaderLanguages(),
      ),

      // HISTORIQUE
      IconTextButton(
        text: i18n().action_history,
        icon: const Icon(JwIcons.arrow_circular_left_clock),
        onPressed: (anchorContext) {
          HistoryDatabase().showHistoryDialog(context);
        },
      ),

      // PARTAGER : même dialog que le lecteur vidéo (lien, QR code, export… regroupés dedans)
      if (hasMediaLink)
        IconTextButton(
          icon: const Icon(JwIcons.share),
          text: i18n().action_share,
          onPressed: (anchorContext) => showMediaShareDialog(context, readerMedia),
        ),

      // PARAMÈTRES TEXTE (taille de police)
      IconTextButton(
        text: i18n().action_text_settings,
        icon: const Icon(JwIcons.text_size),
        onPressed: (anchorContext) {
          final controller = readerController;
          if (controller != null) showFontSizeDialog(context, controller);
        },
      ),

      // PARAMÈTRES D'AFFICHAGE : même sous-menu que la page document
      IconTextButton(
        text: i18n().action_settings,
        icon: const Icon(JwIcons.gear),
        onPressed: (anchorContext) => showSubActionsDialog(
          context,
          i18n().action_settings,
          [
            // MODE PLEIN ÉCRAN
            if (isMobile())
              IconTextButton(
                text: i18n().action_full_screen,
                icon: const Icon(JwIcons.square_stack),
                isSwitch: WebViewSettingsService().isFullScreenMode,
                onSwitchChange: (value) async {
                  await AppSharedPreferences().setFullscreenMode(value);
                  WebViewSettingsService().updateFullscreen(value);

                  // Appliqué aussi directement à CETTE WebView (idempotent si le service s'en charge déjà)
                  await _runReaderJs('changeFullScreenMode($value);');
                  if (!value) {
                    // On quitte le plein écran : les barres doivent redevenir visibles (JS + Flutter)
                    await _runReaderJs('controlsVisible = true;');
                    showReaderControls();
                  }
                },
              ),
            // BARRES SYSTÈME CONSERVÉES AU SCROLL
            if (isMobile())
              IconTextButton(
                text: i18n().action_keep_system_bars,
                icon: const Icon(JwIcons.square_stack),
                isSwitch: WebViewSettingsService().keepSystemBars.value,
                onSwitchChange: (value) async {
                  await AppSharedPreferences().setKeepSystemBars(value);
                  WebViewSettingsService().keepSystemBars.value = value;
                  GlobalKeyService.mainPageKey.currentState?.toggleNavBarVisibility(true, isWebview: true, keepSystemBars: value);
                  showReaderControls();
                },
              ),
            // MODE LECTURE
            IconTextButton(
              text: i18n().action_reading_mode,
              icon: const Icon(JwIcons.scroll),
              isSwitch: WebViewSettingsService().isReadingMode,
              onSwitchChange: (value) async {
                await AppSharedPreferences().setReadingMode(value);
                WebViewSettingsService().updateReadingMode(value);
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
              },
            ),
            // BLOQUER LE DÉFILEMENT HORIZONTAL
            if (isMobile())
              IconTextButton(
                text: i18n().action_blocking_horizontally_mode,
                icon: const Icon(JwIcons.clip_chevrons_outward_line),
                isSwitch: WebViewSettingsService().isBlockingHorizontallyMode,
                onSwitchChange: (value) async {
                  await AppSharedPreferences().setBlockingHorizontallyMode(value);
                  WebViewSettingsService().updatePreparingMode(value);
                },
              ),
          ],
        ),
      ),
    ];
  }
}

/// Barre de progression du téléchargement d'un média, affichée sous la barre
/// d'application (même rendu que dans la page document).
/// À placer dans un [Stack] : elle se positionne toute seule.
class MediaDownloadProgressBar extends StatelessWidget {
  final Media media;
  final ValueListenable<bool> controlsVisible;
  final double top;

  const MediaDownloadProgressBar({
    super.key,
    required this.media,
    required this.controlsVisible,
    required this.top,
  });

  @override
  Widget build(BuildContext context) {
    return PositionedDirectional(
      top: top,
      start: 0,
      end: 0,
      child: ValueListenableBuilder<bool>(
        valueListenable: controlsVisible,
        builder: (context, visible, _) {
          if (!visible) return const SizedBox.shrink();

          return ValueListenableBuilder<bool>(
            valueListenable: media.isDownloadingNotifier,
            builder: (context, isDownloading, _) {
              if (!isDownloading) return const SizedBox.shrink();

              return ValueListenableBuilder<double>(
                valueListenable: media.progressNotifier,
                builder: (context, progress, _) => LinearProgressIndicator(
                  value: progress.clamp(0.0, 1.0).toDouble(),
                  minHeight: 2,
                  backgroundColor: Colors.transparent,
                  color: Theme.of(context).primaryColor,
                ),
              );
            },
          );
        },
      ),
    );
  }
}