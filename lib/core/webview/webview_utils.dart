import 'dart:io' hide Platform;
import 'package:everary/core/platform/platform.dart';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:webview_plus/webview_plus.dart';

import 'package:everary/app/services/system/deeplink_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/ui/everary_theme.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/i18n/i18n.dart';

/// Fonction commune pour normaliser le chemin d'accès aux fichiers multimédias selon la plateforme.
///
/// macOS et Linux : remplace 'file://' par 'app-assets://' (schéma
/// personnalisé du plugin, seul moyen d'y intercepter les ressources pour
/// `onLoadResource`). Android : 'file://' est intercepté directement.
String normalizeMediaUri(String path) {
  String normalizedPath = p.normalize(path);
  String uri = Uri.file(normalizedPath).toString();

  if (Platform.isMacOS || Platform.isLinux) {
    uri = uri.replaceFirst('file://', 'app-assets://');
  }
  return uri;
}

// -- Couleurs de fond ---------------------------------------------------------
//
// IMPORTANT : ces valeurs doivent être EXACTEMENT celles de la page
// (DocumentStyle.css : `#121212` en thème sombre, `#FFFFFF` en thème clair),
// sinon on voit un flash d'une autre couleur avant le premier rendu.
const Color kWebviewDarkBackground = Color(0xFF121212);
const Color kWebviewLightBackground = Color(0xFFFFFFFF);
const Color kWebviewGreyBackground = Color(0xFFF1F1F1);

/// Le thème du DOCUMENT (`cc-theme--dark`) est un réglage propre à la
/// webview (WebViewSettingsService) : il peut différer du thème Flutter de
/// l'application. C'est lui, et non `Theme.of(context)`, qui décide de la
/// couleur de la page de lecture.
bool isDocumentThemeDark() => WebViewSettingsService().theme == 'cc-theme--dark';

Color getWebviewInitialColor({required bool isDark, bool isWhite = true}) {
  if (isDark) return kWebviewDarkBackground;
  return isWhite ? kWebviewLightBackground : kWebviewGreyBackground;
}

/// Couleur de fond de la Webview avant son premier rendu, par ordre de priorité :
/// 1. [backgroundColor] : la couleur EXACTE que la page aura ensuite (ex. la
///    couleur du Scaffold quand le JS la reprend, ou celle du loader Flutter) ;
/// 2. [isDark] : thème de la page, quand il ne suit pas le thème Flutter
///    (page de lecture : voir [isDocumentThemeDark]) ;
/// 3. sinon le thème Flutter.
/// [isWhite] : même sens que dans [getInitialCss].
WebviewSettings getWebViewSettings({
  bool? isDark,
  bool isWhite = true,
  Color? backgroundColor,
  bool disableRightClickSelection = false,
}) {
  final context = GlobalKeyService.mainPageKey.currentContext!;
  final dark = isDark ?? Theme.of(context).brightness == Brightness.dark;

  return WebviewSettings(
    mediaPlaybackRequiresUserGesture: false,
    supportZoom: false,
    allowFileAccess: true,
    allowContentAccess: true,
    disableContextMenu: isDesktop() ? true : false,
    disableLongPressContextMenuOnLinks: isDesktop() ? true : false,
    androidPlatformViewType: AndroidPlatformViewType.auto,
    allowsLinkPreview: false,
    // Peint par la vue native dès le 1er frame ET par un rideau Flutter
    // jusqu'au premier rendu (voir WebviewSettings.coverUntilFirstPaint).
    initialBackgroundColor: backgroundColor ?? getWebviewInitialColor(isDark: dark, isWhite: isWhite),
    coverUntilFirstPaint: true,
    // Contenu 100 % local : la vérification Safe Browsing n'apporte rien et
    // son initialisation retarde la première navigation sur Android.
    safeBrowsingEnabled: false,
    disableRightClickSelection: disableRightClickSelection,
    isInspectable: kDebugMode,
    javaScriptEnabled: true,
    domStorageEnabled: true,
    disablePrinting: true,
    disableKeyboardResize: true,
    allowFileAccessFromFileURLs: true,
    allowUniversalAccessFromFileURLs: true
  );
}

String getInitialCss(BuildContext context, {bool isWhite = true, bool? isDark}) {
  final dark = isDark ?? Theme.of(context).brightness == Brightness.dark;
  return """
    body, html {
      background-color: ${dark ? '#121212' : isWhite ? '#FFFFFF' : '#F1F1F1'};
    }
  """;
}

// -- Pages basées sur DocumentView.html ---------------------------------------
//
// DocumentPage, DailyTextPage, SubtitlesPage et LyricsPage chargent TOUTES le
// même DocumentView.html. Elles doivent donc passer EXACTEMENT les mêmes
// paramètres : c'est ce qui permet à la Webview préchargée par
// [preloadDocumentWebview] d'être adoptée par n'importe laquelle d'entre
// elles (le plugin compare une empreinte de ces paramètres).

/// Couleur de la page de lecture (= celle du loader des pages concernées).
Color getDocumentBackgroundColor({bool? isDark}) {
  final dark = isDark ?? isDocumentThemeDark();
  return (dark ? EveraryThemes.current.dark : EveraryThemes.current.light).background ??
      getWebviewInitialColor(isDark: dark);
}

WebviewSettings getDocumentWebviewSettings({bool? isDark}) => getWebViewSettings(
      isDark: isDark ?? isDocumentThemeDark(),
      backgroundColor: getDocumentBackgroundColor(isDark: isDark),
    );

String getDocumentWebviewCss(BuildContext context, {bool? isDark}) => """
    body, html {
      background-color: ${EveraryThemes.webBackground(isDark ?? isDocumentThemeDark())};
    }
  """;

// -- Page de note (NoteView.html) ----------------------------------------------
//
// Le fond de la page de note est la COULEUR DE LA NOTE : c'est elle qui doit être peinte dès le
// démarrage (vue native + CSS initial), sinon on voit un flash gris / blanc / noir avant le premier rendu.

String _cssHex(Color c) => '#${c.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';

WebviewSettings getNoteWebviewSettings(Color noteColor, {bool? isDark}) =>
    getWebViewSettings(isDark: isDark ?? isDocumentThemeDark(), backgroundColor: noteColor);

String getNoteWebviewCss(Color noteColor) => """
    body, html {
      background-color: ${_cssHex(noteColor)};
    }
  """;

/// Précharge la page de lecture (Android) : DocumentView.html, son JS et son
/// CSS sont chargés dans une Webview détachée, que le prochain
/// `WebviewWidget` de MÊMES paramètres adopte instantanément (voir
/// [getDocumentWebviewSettings] / [getDocumentWebviewCss]).
///
/// À appeler (1) une fois l'app affichée ET le dossier webapp copié (voir
/// main.dart), puis (2) après chaque changement de thème du document, en
/// passant le NOUVEAU thème via [isDark]. Sans effet hors Android.
Future<void> preloadDocumentWebview({bool? isDark}) async {
  if (!Platform.isAndroid) return;

  // getWebViewSettings() a besoin du contexte de la page racine : on attend
  // (au plus ~3 s) qu'il existe si l'appel arrive très tôt au démarrage.
  BuildContext? context = GlobalKeyService.mainPageKey.currentContext;
  for (int i = 0; context == null && i < 10; i++) {
    await Future.delayed(const Duration(milliseconds: 300));
    context = GlobalKeyService.mainPageKey.currentContext;
  }
  if (context == null || !context.mounted) return;

  await WebviewPlusPreloader.preloadDocument(
    initialFile: WebViewSettingsService().getDocumentViewFilePath(),
    initialSettings: getDocumentWebviewSettings(isDark: isDark),
    initialCss: getDocumentWebviewCss(context, isDark: isDark),
    contextMenuItems: getContextMenu(),
  );
}

List<ContextMenuItem> getContextMenu() {
  return [
    ContextMenuItem(
      id: 'search',
      name: i18n().action_search,
      action: (selectedText) => DeeplinkService().handleMenuAction('search', selectedText),
    ),
    ContextMenuItem(
      id: 'translate',
      name: i18n().action_translate,
      action: (selectedText) => DeeplinkService().handleMenuAction('translate', selectedText),
    ),
  ];
}