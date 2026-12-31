import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform;
import 'package:everary/features/settings/personalization.dart';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/utils/platform_utils.dart';

const double kLargeScreenWidth = 600.0;

const double kNavigationBarWidth = 48.0;

const double kAudioWidgetHeight = 68;
const double kNoteHeight = 47;

const double kMinItemWidth = 320.0;

const double kAudioItemHeight = 50.0;

const double kMaxMenuItemWidth = 840.0;

const double kSearchResultsScreenWidth = 1000.0;

const double kMaxDialogWidth = 500.0;

const double kSpacingTitle = 4.0;

const double kSpacingTitleWorkship = 10.0;

/// Coins arrondis des vignettes, images et cartes : 2 px (ancien design), 8 px (nouveau design).
double get kRoundedBorderRadius => 4.0;

const double kItemTopicsHeight = 80.0;

const double kDialogContentHeight = 70.0;

const double kDialogContentPadding = 25.0;

const double kPredicationCardHeight = 60.0;

class AppDimensions {
  // Dernières vraies valeurs des insets système, mémorisées PAR ORIENTATION.
  // Avant : une seule valeur (la première > 0, donc celle du portrait) était renvoyée pour toujours : après rotation,
  // l'app bar, la bottom nav bar et la sidebar de la WebView se calaient sur des insets de portrait.
  // On garde quand même une valeur mémorisée (par orientation) pour le mode plein écran immersif, où le système
  // renvoie temporairement 0 alors que la barre existe toujours.
  static final Map<bool, double> _fixedTopPadding = {};
  static final Map<bool, double> _fixedBottomPadding = {};

  static ui.FlutterView? _view() {
    return mainFlutterView();
  }

  /// Vrai si la fenêtre de l'app couvre (presque) tout l'écran. Faux en écran partagé / fenêtre redimensionnée :
  /// les insets système y sont alors ce qu'ils sont (0 en bas pour la fenêtre du haut, 0 en haut pour celle du bas),
  /// et les valeurs mémorisées du plein écran ne doivent PAS être réutilisées.
  static bool _isFullWindow(ui.FlutterView view) {
    try {
      final Size vs = view.physicalSize;
      final Size ds = view.display.size;
      if (ds.width <= 0 || ds.height <= 0) return true;
      return (vs.width * vs.height) / (ds.width * ds.height) > 0.9;
    } catch (_) {
      return true;
    }
  }

  /// true = paysage (d'après la taille physique de la vue, donc valable dès le premier frame de la rotation)
  static bool _isLandscape(ui.FlutterView view) {
    return view.physicalSize.width > view.physicalSize.height;
  }

  /// Taille logique de l'écran. Lue sur le contexte de la page principale quand il est utilisable ; sinon
  /// (page principale en cours de reconstruction pendant une rotation, contexte démonté ou désactivé) sur la vue
  /// Flutter. Avant : `currentContext!` + `MediaQuery.of` levaient une exception en pleine rotation, d'où l'écran rouge
  /// sur les pages document / texte du jour / vidéo qui appellent ces méthodes dans leur build.
  static Size _screenSize() {
    final ctx = GlobalKeyService.mainPageKey.currentContext;
    if (ctx != null && ctx.mounted) {
      try {
        final mq = MediaQuery.maybeOf(ctx);
        if (mq != null) return mq.size;
      } catch (_) {}
    }
    final view = _view() ?? ui.PlatformDispatcher.instance.views.firstOrNull;
    if (view != null && view.devicePixelRatio > 0) {
      return Size(view.physicalSize.width / view.devicePixelRatio, view.physicalSize.height / view.devicePixelRatio);
    }
    return const Size(400, 800);
  }

  static double getScreenWidth() => _screenSize().width;

  static double getScreenHeight() => _screenSize().height;

  /// Hauteur de la barre de navigation du BAS réellement affichée.
  /// Sur desktop large (>= kLargeScreenWidth) la navigation est une barre latérale : aucune barre en bas.
  static double bottomNavBarHeight() =>
      (isDesktop() && isLargeScreen()) ? 0 : kBottomNavigationBarHeight;

  static bool isLargeScreen() {
    final width = getScreenWidth();
    final height = getScreenHeight();

    // Si on est sur Desktop, on suit la logique de largeur simple
    if (isDesktop()) {
      return width >= kLargeScreenWidth;
    }

    // 2. Identifier le côté le plus long et le plus court
    final longSide = max(width, height);
    final shortSide = min(width, height);

    // 3. Calcul du ratio (le cast en double est automatique en Dart)
    final aspectRatio = longSide / shortSide;

    // Ta condition : Largeur suffisante ET ratio pas trop "étiré"
    return width >= kLargeScreenWidth && aspectRatio < 1.8;
  }
  
  static double getFontSize() {
    if (isLargeScreen()) {
      return 18;
    } 
    else {
      return 15;
    }
  }

  static double itemSpacing() {
    if (EverarySettings().isNewDesign) return 8; // nouveau design : vignettes plus aérées
    if (isLargeScreen() && isDesktop()) {
      return 4;
    } 
    else {
      return 2;
    }
  }

  static double buttonItemSpacing() {
    if (isLargeScreen() && isDesktop()) {
      return 2;
    } 
    else {
      return 2;
    }
  }

  static double itemHeight() {
    // Nouveau design : lignes resserrées comme sur jw.org (la vignette + 8, soit 16 entre deux
    // vignettes avec l'espacement de la grille), jamais moins que les 68 nécessaires au texte.
    if (EverarySettings().isNewDesign) return thumbnailSize() + 8;
    if (isLargeScreen()) {
      return 100;
    } 
    else {
      return 80;
    }
  }

  /// Largeur d'une vignette de l'accueil : carrée (ancien design) ou rectangle 2:1 (nouveau design).
  static double itemWidth() =>
      EverarySettings().isNewDesign ? _jwTileWidth() : itemHeight();

  /// Nouveau design : une vignette occupe environ 45 % de la largeur de l'écran
  /// (2 vignettes + le début de la 3e visibles), bornée pour les grands écrans.
  static double _jwTileWidth() {
    final ui.FlutterView view = ui.PlatformDispatcher.instance.views.first;
    final double screenWidth = view.physicalSize.width / view.devicePixelRatio;
    return (screenWidth * 0.48).clamp(140.0, 280.0) * Personalization.tileScale / 100;
  }

  /// Hauteur de l'image d'une vignette de l'accueil.
  static double itemImageHeight() =>
      EverarySettings().isNewDesign ? itemWidth() / 2 : itemHeight();

  /// Hauteur d'une rangée de vignettes : image + [extra] pour le texte.
  /// Le nouveau design affiche un titre plus grand (jusqu'à 3 lignes) + une ligne d'info.
  static double rowHeight(double extra) =>
      itemImageHeight() + extra + (EverarySettings().isNewDesign ? 40 : 0);

  static double categoriesHeight() {
    if (isLargeScreen()) {
      return 100;
    } 
    else {
      return 80;
    }
  }

  static double getContentPadding() {
    if (isLargeScreen()) {
      return 24;
    } 
    else {
      return EverarySettings().isNewDesign ? 16 : 12;
    }
  }

  // Specific to the Daily Text widget
  static double dailyTextItemHeight() {
     if (isLargeScreen()) {
      return isDesktop() ? 160 : 170;
    } 
    else {
      return 120; // hauteur fixe : la date et quatre lignes de verset
    }
  }

  /// Nouveau design : côté unique de tous les carrés (vignettes, icônes des listes).
  static double thumbnailSize() => (isLargeScreen() ? 68 : (EverarySettings().isNewDesign ? 62 : 64)) * Personalization.thumbnailScale / 100;

  /// Marge autour d'un carré placé dans une ligne de hauteur [box] (aucune dans l'ancien design).
  static double thumbnailInset(double box) => EverarySettings().isNewDesign ? max(0, (box - thumbnailSize()) / 2) : 0;

  static double menuItemHeight() {
    if (EverarySettings().isNewDesign) return thumbnailSize();
    if (isLargeScreen()) {
      return 64;
    } 
    else {
      return 60;
    }
  }

  static double getAppBarHeight() {
    return isDesktop() ? kNavigationBarWidth : kToolbarHeight;
  }

  /// Mode multi-fenêtre signalé par Android (voir DeeplinkService).
  static bool multiWindow = false;

  /// Fenêtre partagée (écran fractionné, fenêtre flottante) : l'app n'occupe qu'une partie de l'écran.
  static bool isSplitWindow() {
    if (multiWindow) return true;
    final view = WidgetsBinding.instance.platformDispatcher.views.first;
    if (defaultTargetPlatform != TargetPlatform.android && defaultTargetPlatform != TargetPlatform.iOS) return false;
    final screen = view.display.size;
    final window = view.physicalSize;
    return window.width * window.height < 0.8 * screen.width * screen.height;
  }

  static double getTopPadding() {
    if (isDesktop()) {
      return 0.0;
    }

    final view = _view();
    if (view == null) return 24.0; // Fallback standard si vue nulle

    final double devicePixelRatio = view.devicePixelRatio;
    if (devicePixelRatio == 0) return 24.0;

    final bool landscape = _isLandscape(view);
    final double calculatedPadding = view.viewPadding.top / devicePixelRatio;

    // On ne sauvegarde QUE si le système nous donne une vraie hauteur (barre visible)
    if (calculatedPadding > 0) {
      _fixedTopPadding[landscape] = calculatedPadding;
      return calculatedPadding;
    }

    // Fenêtre réduite (écran partagé) : 0 est la vraie valeur, pas d'ancienne valeur plein écran
    if (!_isFullWindow(view)) return 0.0;

    // 0 (mode plein écran immersif) : on garde la dernière valeur connue DANS CETTE ORIENTATION
    final double? saved = _fixedTopPadding[landscape];
    if (saved != null) return saved;

    // Jamais de valeur connue : portrait -> taille standard pour ne pas coller les éléments tout en haut ;
    // paysage -> 0 est la valeur réelle sur beaucoup d'appareils (pas de barre d'état en paysage)
    return landscape ? 0.0 : 24.0;
  }

  /// Inset système à gauche (encoche, boutons de navigation en paysage), en pixels logiques.
  static double getLeftPadding() => _sidePadding((v) => v.viewPadding.left);

  /// Inset système à droite (encoche, boutons de navigation en paysage), en pixels logiques.
  static double getRightPadding() => _sidePadding((v) => v.viewPadding.right);

  static double _sidePadding(double Function(ui.FlutterView view) read) {
    if (isDesktop()) return 0.0;
    final view = _view();
    if (view == null || view.devicePixelRatio == 0) return 0.0;
    return read(view) / view.devicePixelRatio;
  }

  static double getBottomPadding() {
    if (isDesktop()) {
      return 0.0;
    }

    final view = _view();
    if (view == null) return 0.0;

    final double devicePixelRatio = view.devicePixelRatio;
    if (devicePixelRatio == 0) return 0.0;

    final bool landscape = _isLandscape(view);
    final double calculatedPadding = view.viewPadding.bottom / devicePixelRatio;
    final double currentInsets = view.viewInsets.bottom / devicePixelRatio;

    // On sauvegarde si la valeur est valide et que ce n'est pas le clavier (insets)
    if (calculatedPadding > 0 && currentInsets == 0) {
      _fixedBottomPadding[landscape] = calculatedPadding;
      return calculatedPadding;
    }

    // Fenêtre réduite (écran partagé) : 0 est la vraie valeur, pas d'ancienne valeur plein écran
    if (!_isFullWindow(view) && currentInsets == 0) return calculatedPadding;

    final double? saved = _fixedBottomPadding[landscape];
    if (saved != null) return saved;

    // Sur beaucoup d'appareils modernes (boutons virtuels masqués), le bas vaut 0 par défaut.
    return 0.0;
  }
}

/// Échelle d'espacements (marges, padding, SizedBox). Nommée d'après la valeur en pixels logiques :
/// modifier une valeur ici l'applique partout.
class AppSpacing {
  const AppSpacing._();
  static const double s2 = 2.0;
  static const double s4 = 4.0;
  static const double s5 = 5.0;
  static const double s6 = 6.0;
  static const double s8 = 8.0;
  static const double s10 = 10.0;
  static const double s12 = 12.0;
  static const double s15 = 15.0;
  static const double s16 = 16.0;
  static const double s20 = 20.0;
  static const double s24 = 24.0;
  static const double s30 = 30.0;
  static const double s32 = 32.0;
  static const double s40 = 40.0;
}

/// Échelle de rayons de bordure (BorderRadius / Radius).
class AppRadius {
  const AppRadius._();
  static const double r2 = 2.0;
  static const double r4 = 4.0;
  static const double r6 = 6.0;
  static const double r8 = 8.0;
  static const double r10 = 10.0;
  static const double r12 = 12.0;
  static const double r16 = 16.0;
  static const double r18 = 18.0;
  static const double r20 = 20.0;
}
