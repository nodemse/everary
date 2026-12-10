import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/utils/platform_utils.dart';

class AppPage extends StatelessWidget {
  final PreferredSizeWidget? appBar;
  final Color? backgroundColor;
  final Widget body;
  final bool isWebview;
  final bool isNotePage;
  final bool extendBodyBehindAppBar;
  final bool forceColoredAppBarBackground;
  final Widget? floatingActionButton;

  const AppPage({
    super.key,
    this.appBar,
    this.backgroundColor,
    required this.body,
    this.isWebview = false,
    this.isNotePage = false,
    this.extendBodyBehindAppBar = false,
    this.forceColoredAppBarBackground = false,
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
      ]),
      child: body,
      builder: (context, child) {
        final theme = Theme.of(context);
        final bool noteVisible = mainPage.noteWidgetVisible.value;
        final bool isFullscreen = mainPage.isFullScreenMode.value;
        final bool audioVisible = mainPage.audioWidgetVisible.value;

        final double topSystemPadding = AppDimensions.getTopPadding();
        final double bottomSystemPadding = AppDimensions.getBottomPadding();

        final double screenWidth = MediaQuery.sizeOf(context).width;
        final bool isLargeScreen =
            isDesktop() && screenWidth >= kLargeScreenWidth;
        final double topPadding = isWebview || extendBodyBehindAppBar
            ? 0
            : isDesktop()
                ? (kNavigationBarWidth + topSystemPadding)
                : (kToolbarHeight + topSystemPadding);
        final double bottomNavigationPadding = isLargeScreen
            ? 0
            : (bottomSystemPadding + kBottomNavigationBarHeight);
        final double startPadding =
            isLargeScreen && !isFullscreen ? kNavigationBarWidth : 0;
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
        final Color appBarBackground =
            theme.appBarTheme.backgroundColor ?? theme.scaffoldBackgroundColor;

        return Material(
          color: backgroundColor ?? theme.scaffoldBackgroundColor,
          child: Stack(
            children: [
              /// --- CONTENU PRINCIPAL ---
              Padding(padding: pagePadding, child: child),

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