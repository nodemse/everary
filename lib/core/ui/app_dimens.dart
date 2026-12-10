import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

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

const double kRoundedBorderRadius = 2.0;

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

  /// true = paysage (d'après la taille physique de la vue, donc valable dès le premier frame de la rotation)
  static bool _isLandscape(ui.FlutterView view) {
    return view.physicalSize.width > view.physicalSize.height;
  }

  static double getScreenWidth() {
    return MediaQuery.of(GlobalKeyService.mainPageKey.currentContext!).size.width;
  }

  static double getScreenHeight() {
    return MediaQuery.of(GlobalKeyService.mainPageKey.currentContext!).size.height;
  }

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
    if (isLargeScreen()) {
      return 100;
    } 
    else {
      return 80;
    }
  }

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
      return 12;
    }
  }

  // Specific to the Daily Text widget
  static double dailyTextItemHeight() {
     if (isLargeScreen()) {
      return isDesktop() ? 160 : 170;
    } 
    else {
      return 130;
    }
  }

  static double menuItemHeight() {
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

    // 0 (mode plein écran immersif) : on garde la dernière valeur connue DANS CETTE ORIENTATION
    final double? saved = _fixedTopPadding[landscape];
    if (saved != null) return saved;

    // Jamais de valeur connue : portrait -> taille standard pour ne pas coller les éléments tout en haut ;
    // paysage -> 0 est la valeur réelle sur beaucoup d'appareils (pas de barre d'état en paysage)
    return landscape ? 0.0 : 24.0;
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
