import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/core/webview/webview_settings_service.dart';

class AppPage extends StatelessWidget {
  final PreferredSizeWidget? appBar;
  final Color? backgroundColor;
  final Widget body;
  /// La page couvre toute la fenêtre, barre latérale comprise (galerie d'images).
  final bool coverSideBar;
  final bool isWebview;

  /// false pour les pages plein écran (vidéo, image) : pas de bandes grises sous les barres système,
  /// la page (noire) passe dessous. Seuls les documents web gardent ces bandes.
  final bool reserveSystemBars;
  final bool isNotePage;
  final bool extendBodyBehindAppBar;
  final bool forceColoredAppBarBackground;
  /// Couleur de la zone AppBar (barre d'état incluse) ; par défaut celle du thème.
  final Color? appBarBackgroundColor;
  final Widget? floatingActionButton;

  const AppPage({
    super.key,
    this.appBar,
    this.backgroundColor,
    required this.body,
    this.coverSideBar = false,
    this.isWebview = false,
    this.reserveSystemBars = true,
    this.isNotePage = false,
    this.extendBodyBehindAppBar = false,
    this.forceColoredAppBarBackground = false,
    this.appBarBackgroundColor,
    this.floatingActionButton,
  });

  @override
  Widget build(BuildContext context) {
    final mainPage = GlobalKeyService.mainPageKey.currentState!;

    // Un seul listener fusionné. `body` est passé en `child` : il n'est
    // jamais reconstruit quand la barre audio / note / plein écran change.
    return ListenableBuilder(
      listenable: Listenable.merge([
        mainPage.noteWidgetVisible,
        mainPage.isFullScreenMode,
        mainPage.audioWidgetVisible,
        WebViewSettingsService().keepSystemBars,
      ]),
      child: body,
      builder: (context, child) {
        final theme = Theme.of(context);
        final bool noteVisible = mainPage.noteWidgetVisible.value;
        final bool isFullscreen = mainPage.isFullScreenMode.value;
        final bool audioVisible = mainPage.audioWidgetVisible.value;

        final double topSystemPadding = AppDimensions.getTopPadding();
        final double bottomSystemPadding = AppDimensions.getBottomPadding();

        // Comme JW Library : la barre latérale apparaît dès que l'écran est assez large,
        // sur Android/iOS aussi (tablette, pliable déplié), pas seulement sur ordinateur.
        final bool isLargeScreen = AppDimensions.isLargeScreen();
        final double topPadding = isWebview || extendBodyBehindAppBar
            ? 0
            : isDesktop()
                ? (kNavigationBarWidth + topSystemPadding)
                : (kToolbarHeight + topSystemPadding);
        final double bottomNavigationPadding = isLargeScreen
            ? 0
            : (bottomSystemPadding + kBottomNavigationBarHeight);
        final double startPadding =
            isLargeScreen && !isFullscreen && !coverSideBar ? kNavigationRailWidth : 0;
        final double bottomPadding = isWebview || isNotePage
            ? 0
            : (bottomNavigationPadding +
                (audioVisible ? kAudioWidgetHeight : 0) +
                (noteVisible ? kNoteHeight : 0));

        final EdgeInsetsDirectional pagePadding = EdgeInsetsDirectional.only(
          top: topPadding,
          bottom: bottomPadding,
          start: startPadding,
        );

        // Couleur de fond de la zone AppBar (status bar incluse) avec repli,
        // pour éviter une zone non peinte / blanche quand le thème est null.
        final Color appBarBackground = appBarBackgroundColor ??
            theme.appBarTheme.backgroundColor ??
            theme.scaffoldBackgroundColor;

        // Barres système conservées (WebView document / texte du jour) : la place de la barre d'état et de la barre de
        // navigation reste réservée, peinte de la couleur de l'app bar / de la bottom nav, sans contenu derrière.
        final bool keepBars = reserveSystemBars && isWebview && isMobile() && WebViewSettingsService().keepSystemBars.value;
        final Color bottomBarColor = theme.bottomNavigationBarTheme.backgroundColor ??
            theme.scaffoldBackgroundColor;

        return Material(
          color: backgroundColor ?? theme.scaffoldBackgroundColor,
          child: Stack(
            children: [
              /// --- CONTENU PRINCIPAL ---
              Padding(padding: pagePadding, child: child),

              if (keepBars) ...[
                PositionedDirectional(
                  top: 0, start: 0, end: 0, height: topSystemPadding,
                  child: ColoredBox(color: appBarBackground),
                ),
                PositionedDirectional(
                  bottom: 0, start: 0, end: 0, height: bottomSystemPadding,
                  child: ColoredBox(color: bottomBarColor),
                ),
              ],

              /// --- APPBAR OPTIONNELLE ---
              if (appBar != null)
                PositionedDirectional(
                  top: 0, // commence tout en haut pour étaler la couleur
                  start: startPadding,
                  end: 0,
                  child: Container(
                    padding: EdgeInsets.only(top: topSystemPadding),
                    color: extendBodyBehindAppBar &&
                            !forceColoredAppBarBackground
                        ? null
                        : appBarBackground,
                    child: appBar!,
                  ),
                ),

              if (floatingActionButton != null)
                PositionedDirectional(
                  bottom: bottomPadding + 16,
                  end: 16,
                  child: floatingActionButton!,
                ),
            ],
          ),
        );
      },
    );
  }
}