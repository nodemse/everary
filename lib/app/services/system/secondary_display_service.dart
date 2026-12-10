// ignore_for_file: invalid_use_of_internal_member, implementation_imports
import 'dart:async';
import 'dart:ffi' hide Size;
import 'dart:io' show Platform;

import 'package:flutter/scheduler.dart';
import 'package:flutter/src/widgets/_window.dart' as fw;
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/shared/widgets/zoomable_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/ffi/src/allocation.dart';
import 'package:media_kit/ffi/src/utf16.dart';
import 'package:media_kit_video/media_kit_video.dart' show VideoController;
// Seuls les noms nécessaires sont importés pour éviter les conflits avec Flutter
// (Display, Size, Color... sont volontairement masqués par nativeapi_flutter).
import 'package:nativeapi_flutter/nativeapi_flutter.dart' show DisplayManager, Window, Rectangle;
// Fournit l'extension `controller.nativeWindow`.
import 'package:nativeapi_flutter/windowing.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ── Win32 (barre de titre noire sous Windows) ─────────────────────────────────
typedef _FindWindowNative = IntPtr Function(Pointer<Utf16> className, Pointer<Utf16> windowName);
typedef _FindWindowDart = int Function(Pointer<Utf16> className, Pointer<Utf16> windowName);
typedef _DwmSetAttrNative = Int32 Function(IntPtr hwnd, Uint32 attr, Pointer<Void> value, Uint32 size);
typedef _DwmSetAttrDart = int Function(int hwnd, int attr, Pointer<Void> value, int size);
typedef _CreateIconNative = IntPtr Function(IntPtr hInstance, Int32 width, Int32 height, Uint8 planes, Uint8 bitsPixel, Pointer<Uint8> andBits, Pointer<Uint8> xorBits);
typedef _CreateIconDart = int Function(int hInstance, int width, int height, int planes, int bitsPixel, Pointer<Uint8> andBits, Pointer<Uint8> xorBits);
typedef _SendMessageNative = IntPtr Function(IntPtr hwnd, Uint32 msg, IntPtr wParam, IntPtr lParam);
typedef _SendMessageDart = int Function(int hwnd, int msg, int wParam, int lParam);

/// Description simplifiée d'un écran (évite de manipuler le type `Display`
/// de nativeapi, masqué par nativeapi_flutter car en conflit avec Flutter).
class ScreenInfo {
  final int id;
  final String? name;
  final double x;
  final double y;
  final double width;
  final double height;
  final bool isPrimary;

  const ScreenInfo({
    required this.id,
    required this.name,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.isPrimary,
  });

  bool containsPoint(double px, double py) => px >= x && px < x + width && py >= y && py < y + height;

  @override
  String toString() => 'ScreenInfo($id, $name, ${width}x$height @ $x,$y)';
}

/// Média affiché en plein cadre sur le second écran (au-dessus du texte / verset).
sealed class SecondaryMedia {
  const SecondaryMedia();
}

/// Vidéo : on partage le MÊME [VideoController] (donc le même Player / la même
/// texture) que la fenêtre principale → synchronisation parfaite, par construction.
class SecondaryVideoMedia extends SecondaryMedia {
  final VideoController controller;
  const SecondaryVideoMedia(this.controller);
}

class SecondaryImageMedia extends SecondaryMedia {
  final String path;
  const SecondaryImageMedia(this.path);
}

/// Verset affiché à la place du texte de l'année. [html] est le contenu brut
/// (balises éventuelles) : il est converti en texte par l'écran secondaire.
class SecondaryVerse {
  final String title;
  final String html;
  const SecondaryVerse(this.title, this.html);
}

/// Source du texte de l'année affiché sur le second écran.
enum YearTextMode {
  /// Langue choisie dans les réglages (yearTextLanguage).
  language,

  /// Même langue que la rubrique « Réunions ».
  meetings,

  /// Texte de l'année non affiché (écran noir).
  none,
}

class SecondaryDisplayService {
  SecondaryDisplayService._();

  // ── État ────────────────────────────────────────────────────────────────────

  /// Contrôleur de la fenêtre Flutter secondaire. `SecondaryDisplayHost`
  /// (voir secondary_display_screen.dart) écoute ce notifier et affiche
  /// la fenêtre dans l'arbre de widgets quand il est non nul.
  static final ValueNotifier<fw.WindowController?> controllerNotifier = ValueNotifier(null);

  /// Média (vidéo / image) actuellement affiché. `null` = on montre le
  /// texte de l'année ou le verset.
  static final ValueNotifier<SecondaryMedia?> mediaNotifier = ValueNotifier(null);

  /// Verset actuellement affiché. `null` = on montre le texte de l'année.
  static final ValueNotifier<SecondaryVerse?> verseNotifier = ValueNotifier(null);

  /// Zoom / position de l'image affichée. Partagé entre la fenêtre principale
  /// (qui l'écrit : molette, glisser) et l'écran secondaire (qui le lit) :
  /// l'écran secondaire reproduit donc exactement le même zoom.
  static final ValueNotifier<ImageViewState> imageViewNotifier = ValueNotifier(ImageViewState.identity);

  /// Id de l'écran actuellement choisi pour le second affichage. Mis à jour
  /// quand la fenêtre change d'écran (réglages, double-clic...) : la page de
  /// réglages l'écoute pour garder son sélecteur à jour.
  static final ValueNotifier<String?> selectedScreenId = ValueNotifier(null);

  /// Titre technique, uniquement utilisé pour retrouver le HWND de la fenêtre
  /// (il est ensuite effacé : la barre de titre n'affiche aucun texte).
  static const String _windowTitle = 'Everary_SecondaryView_Window';

  static Window? _nativeWindow;
  static bool _closeListenerRegistered = false;
  static bool _transitioning = false; // évite les changements d'état simultanés

  /// Langue du texte de l'année actuellement affichée. L'écran secondaire
  /// écoute ce notifier et recharge le texte quand la langue change.
  static final ValueNotifier<String> yearTextLocaleNotifier = ValueNotifier('en');
  static String get yearTextLocale => yearTextLocaleNotifier.value;
  static set yearTextLocale(String value) => yearTextLocaleNotifier.value = value;

  // ── Source du texte de l'année ──────────────────────────────────────────────

  static const String _yearTextModeKey = 'secondary_display_year_text_mode';
  static final ValueNotifier<YearTextMode> yearTextModeNotifier = ValueNotifier(YearTextMode.language);

  static YearTextMode get yearTextMode => yearTextModeNotifier.value;

  static Future<void> loadYearTextMode() async {
    final prefs = await SharedPreferences.getInstance();
    final String? name = prefs.getString(_yearTextModeKey);
    yearTextModeNotifier.value = YearTextMode.values.firstWhere(
      (m) => m.name == name,
      orElse: () => YearTextMode.language,
    );
  }

  static Future<void> setYearTextMode(YearTextMode mode) async {
    yearTextModeNotifier.value = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_yearTextModeKey, mode.name);
  }

  /// Langue de la rubrique « Réunions » (à adapter si le réglage porte un autre nom).
  static String get meetingsLanguageSymbol => EverarySettings().workshipLanguage.value.symbol;
  static String get meetingsLanguageName =>
      EverarySettings().workshipLanguage.value.vernacularName ?? '';

  /// Langue réellement utilisée pour le texte de l'année, ou `null` si inactif.
  static String? get effectiveYearTextLocale => switch (yearTextMode) {
        YearTextMode.none => null,
        YearTextMode.meetings => meetingsLanguageSymbol,
        YearTextMode.language => yearTextLocale,
      };

  static bool get isOpen => controllerNotifier.value != null;

  // ── Écrans ──────────────────────────────────────────────────────────────────

  static Future<List<ScreenInfo>> getScreens() async {
    final result = <ScreenInfo>[];
    try {
      final displays = DisplayManager.instance.getAll();

      for (final d in displays) {
        final screen = ScreenInfo(
          id: d.id,
          name: d.name,
          x: d.position.x,
          y: d.position.y,
          width: d.size.width,
          height: d.size.height,
          isPrimary: d.isPrimary,
        );
        result.add(screen);
      }
    } catch (e, stack) {
      debugPrint('SecondaryDisplayService: Erreur lors de la détection des écrans : $e');
      debugPrint('$stack');
    }
    return result;
  }

  /// Écran qui recouvre le plus la fenêtre (robuste aux écarts d'échelle / de
  /// bord, contrairement à un simple test du centre). `null` si aucun recouvrement.
  static ScreenInfo? _screenFor(List<ScreenInfo> screens, Rectangle bounds) {
    ScreenInfo? best;
    double bestArea = 0;
    for (final s in screens) {
      final double w = (bounds.x + bounds.width < s.x + s.width ? bounds.x + bounds.width : s.x + s.width) -
          (bounds.x > s.x ? bounds.x : s.x);
      final double h = (bounds.y + bounds.height < s.y + s.height ? bounds.y + bounds.height : s.y + s.height) -
          (bounds.y > s.y ? bounds.y : s.y);
      if (w <= 0 || h <= 0) continue;
      if (w * h > bestArea) {
        bestArea = w * h;
        best = s;
      }
    }
    return best;
  }

  /// Mémorise l'écran choisi (réglages + sélecteur de la page de réglages).
  static void _rememberScreen(ScreenInfo screen) {
    final id = screen.id.toString();
    selectedScreenId.value = id;
    AppSharedPreferences().setSecondaryDisplayId(id);
  }

  // ── Ouverture / fermeture ───────────────────────────────────────────────────

  static Future<void> openSecondaryDisplay(String wtlocale, {String? screenId}) async {
    yearTextLocale = wtlocale;
    await loadYearTextMode();

    if (isOpen) {
      _nativeWindow?.show();
      return;
    }

    final screens = await getScreens();
    if (screens.isEmpty) return;

    ScreenInfo target = screens.first;
    if (screenId != null) {
      target = screens.firstWhere(
        (s) => s.id.toString() == screenId,
        orElse: () => screens.firstWhere((s) => !s.isPrimary, orElse: () => screens.first),
      );
    } else if (screens.length > 1) {
      target = screens.firstWhere((s) => !s.isPrimary, orElse: () => screens.first);
    }

    final bool multiScreen = screens.length > 1;
    _registerCloseListener();

    // Création de la fenêtre : elle est affichée par SecondaryDisplayHost.
    // Si on va ouvrir en plein écran, on crée directement à la taille de l'écran
    // cible : même si la fenêtre apparaît une fraction de seconde, elle n'est
    // pas « petite ».
    final controller = fw.WindowController(
      size: multiScreen ? Size(target.width, target.height) : const Size(960, 540),
      title: _windowTitle,
      delegate: _SecondaryWindowDelegate(),
    );
    controllerNotifier.value = controller;

    // On attend que la fenêtre native soit effectivement montée.
    await WidgetsBinding.instance.endOfFrame;
    _nativeWindow = controller.nativeWindow;
    if (_nativeWindow == null) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      _nativeWindow = controller.nativeWindow;
    }

    final window = _nativeWindow;
    if (window == null) {
      debugPrint('Fenêtre secondaire : fenêtre native introuvable.');
      return;
    }

    // Sur Linux, cacher puis montrer la fenêtre peut poser problème avec certains
    // gestionnaires de fenêtres (Wayland notamment). On ne cache la fenêtre que
    // sur Windows/macOS où le comportement est prévisible.
    final bool shouldHideFirst = Platform.isWindows || Platform.isMacOS;

    if (shouldHideFirst) {
      // On cache la fenêtre le temps de la préparer : l'utilisateur ne voit
      // jamais l'étape « petite fenêtre » avant le plein écran.
      window.hide();
    }

    _styleTitleBar(window);

    try {
      window.isAlwaysOnTop = true;
      window.isResizable = true;
    } catch (e) {
      // Sur certaines configurations Linux (Wayland), ces propriétés peuvent échouer.
      debugPrint('Fenêtre secondaire : impossible de définir les propriétés de fenêtre : $e');
    }

    // Plein écran sur l'écran cible si on en a plusieurs, sinon fenêtre flottante.
    selectedScreenId.value = target.id.toString();
    await _place(window, target, fullscreen: multiScreen);
    await _whenIdle();

    if (shouldHideFirst) {
      window.show();
    }

    // Sur Linux, on force un rafraîchissement supplémentaire pour s'assurer
    // que la fenêtre est bien visible.
    if (Platform.isLinux) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
      try {
        // Forcer la visibilité de la fenêtre sur Linux
        window.show();
      } catch (e) {
        debugPrint('Fenêtre secondaire Linux : impossible de forcer l\'affichage : $e');
      }
    }
  }

  /// Barre de titre noire (boutons réduire / agrandir / fermer conservés) et
  /// sans texte. Windows 11 : couleur de barre via DWM. Windows 10 : la barre
  /// reste de la couleur du système, mais sans titre.
  /// Linux/macOS : on vide simplement le titre (pas de personnalisation de couleur).
  static void _styleTitleBar(Window window) {
    if (Platform.isWindows) {
      try {
        final user32 = DynamicLibrary.open('user32.dll');
        final dwmapi = DynamicLibrary.open('dwmapi.dll');
        final findWindow = user32.lookupFunction<_FindWindowNative, _FindWindowDart>('FindWindowW');
        final setAttr = dwmapi.lookupFunction<_DwmSetAttrNative, _DwmSetAttrDart>('DwmSetWindowAttribute');

        final titlePtr = _windowTitle.toNativeUtf16();
        final int hwnd = findWindow(nullptr, titlePtr);
        calloc.free(titlePtr);

        if (hwnd != 0) {
          final value = calloc<Uint32>();
          void setAttribute(int attribute, int v) {
            value.value = v;
            setAttr(hwnd, attribute, value.cast<Void>(), sizeOf<Uint32>());
          }

          setAttribute(20, 1); // DWMWA_USE_IMMERSIVE_DARK_MODE : boutons clairs
          setAttribute(35, 0x00000000); // DWMWA_CAPTION_COLOR : noir (0x00BBGGRR)
          setAttribute(36, 0x00FFFFFF); // DWMWA_TEXT_COLOR : blanc
          setAttribute(34, 0x00000000); // DWMWA_BORDER_COLOR : noir
          calloc.free(value);

          // Retire le logo bleu en haut à gauche de la barre de titre, en
          // gardant les boutons réduire / agrandir / fermer.
          _hideTitleBarIcon(user32, hwnd);
        } else {
          debugPrint('Fenêtre secondaire : HWND introuvable.');
        }
      } catch (e) {
        debugPrint('Impossible de colorer la barre de titre : $e');
      }
    }
    // Linux et macOS : pas de personnalisation de couleur de barre de titre via FFI,
    // mais le titre vide fonctionne. Sur Linux/GTK, la fenêtre suit le thème du système.

    // Plus de texte dans la barre de titre.
    try {
      window.title = '';
    } catch (e) {
      debugPrint('Impossible de vider le titre : $e');
    }
  }

  /// Remplace l'icône de la barre de titre par une icône 16x16 entièrement
  /// transparente (WM_SETICON / ICON_SMALL). L'icône de la barre des tâches
  /// (ICON_BIG) n'est pas modifiée.
  static void _hideTitleBarIcon(DynamicLibrary user32, int hwnd) {
    final createIcon = user32.lookupFunction<_CreateIconNative, _CreateIconDart>('CreateIcon');
    final sendMessage = user32.lookupFunction<_SendMessageNative, _SendMessageDart>('SendMessageW');

    const int size = 16;
    const int byteCount = size * size ~/ 8; // masque monochrome : 1 bit par pixel
    final andMask = calloc<Uint8>(byteCount);
    final xorMask = calloc<Uint8>(byteCount);
    for (int i = 0; i < byteCount; i++) {
      andMask[i] = 0xFF; // AND = 1 et XOR = 0 → pixel transparent
    }
    final int hIcon = createIcon(0, size, size, 1, 1, andMask, xorMask);
    calloc.free(andMask);
    calloc.free(xorMask);

    const int wmSetIcon = 0x0080;
    const int iconSmall = 0;
    if (hIcon != 0) sendMessage(hwnd, wmSetIcon, iconSmall, hIcon);
  }

  /// Change d'écran en conservant le mode courant (plein écran ou fenêtre).
  static Future<void> moveToDisplay(ScreenInfo targetDisplay) async {
    final window = _nativeWindow;
    if (!isOpen || window == null) return;
    final bool ok = await _place(window, targetDisplay, fullscreen: window.isFullScreen);
    if (ok) _rememberScreen(targetDisplay);
  }

  /// Double-clic sur la fenêtre secondaire : plein écran ↔ fenêtre.
  static Future<void> toggleFullscreen() async {
    final window = _nativeWindow;
    if (window == null || _transitioning) return;

    final screens = await getScreens();
    if (screens.isEmpty) return;
    // Écran où se trouve réellement la fenêtre (elle a pu être déplacée à la main).
    final screen = _screenFor(screens, window.bounds) ?? screens.first;

    // On ne fait que changer de mode, sur cet écran, et on le mémorise.
    final bool ok = await _place(window, screen, fullscreen: !window.isFullScreen);
    if (ok) _rememberScreen(screen);
  }

  static Future<void> closeSecondaryDisplay() async {
    final controller = controllerNotifier.value;
    if (controller == null) return;

    _resetState();
    _releaseController(controller, destroy: true);
  }

  // ── Placement ───────────────────────────────────────────────────────────────

  /// Place la fenêtre sur [screen], en plein écran ou en fenêtre centrée.
  /// Retourne `false` si une autre transition est déjà en cours.
  ///
  /// En plein écran, on place directement la fenêtre sur toute la surface de
  /// l'écran cible (pas d'étape intermédiaire « petite fenêtre »), puis on
  /// bascule en plein écran.
  ///
  /// Chaque appel natif est précédé de [_whenIdle] : sous Windows, changer les
  /// bounds / le plein écran déclenche de façon synchrone un frame Flutter ;
  /// si l'appel est fait pendant un frame, on obtient l'assertion
  /// "schedulerPhase == idle".
  static Future<bool> _place(Window window, ScreenInfo screen, {required bool fullscreen}) async {
    if (_transitioning) return false;
    _transitioning = true;

    debugPrint('SecondaryDisplayService._place: écran=${screen.id}, fullscreen=$fullscreen');

    try {
      if (window.isFullScreen) {
        debugPrint('  Sortie du plein écran actuel...');
        await _whenIdle();
        window.isFullScreen = false;
        await _waitUntil(() => !window.isFullScreen);
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }

      final Rectangle targetBounds;
      if (fullscreen) {
        // Toute la surface de l'écran cible.
        targetBounds = Rectangle(
          x: screen.x,
          y: screen.y,
          width: screen.width,
          height: screen.height,
        );
      } else {
        // Fenêtre de 60 % de l'écran (max 960x540), centrée sur l'écran cible.
        final double w = (screen.width * 0.6).clamp(480.0, 960.0);
        final double h = w * 9 / 16;
        targetBounds = Rectangle(
          x: screen.x + (screen.width - w) / 2,
          y: screen.y + (screen.height - h) / 2,
          width: w,
          height: h,
        );
      }

      debugPrint('  Bounds cibles: ${targetBounds.width.toInt()}x${targetBounds.height.toInt()} '
          '@ ${targetBounds.x.toInt()},${targetBounds.y.toInt()}');

      await _whenIdle();
      try {
        window.bounds = targetBounds;
      } catch (e) {
        debugPrint('  Erreur lors du positionnement de la fenêtre : $e');
        // Sur Linux/Wayland, le positionnement peut échouer. On continue quand même.
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));

      // Si l'OS a restauré d'anciennes bounds juste après, on réapplique.
      try {
        if (_screenFor([screen], window.bounds) == null) {
          debugPrint('  Fenêtre hors écran cible, repositionnement...');
          await _whenIdle();
          window.bounds = targetBounds;
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
      } catch (e) {
        debugPrint('  Erreur lors de la vérification des bounds : $e');
      }

      if (fullscreen) {
        debugPrint('  Passage en plein écran...');
        await _whenIdle();
        try {
          window.isFullScreen = true;
          // Sur Linux, le plein écran peut prendre plus de temps
          final timeout = Platform.isLinux
              ? const Duration(seconds: 3)
              : const Duration(seconds: 1);
          await _waitUntil(() => window.isFullScreen, timeout: timeout);
          debugPrint('  Plein écran activé: ${window.isFullScreen}');
        } catch (e) {
          debugPrint('  Erreur lors du passage en plein écran : $e');
          // Sur Linux/Wayland, le plein écran exclusif peut ne pas être supporté.
          // La fenêtre maximisée est une alternative acceptable.
        }
      }
      return true;
    } finally {
      _transitioning = false;
    }
  }

  /// Attend que Flutter ne soit plus en train de produire un frame, puis
  /// laisse passer un tour de boucle d'événements.
  static Future<void> _whenIdle() async {
    int guard = 0;
    while (SchedulerBinding.instance.schedulerPhase != SchedulerPhase.idle && guard++ < 100) {
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }
    await Future<void>.delayed(const Duration(milliseconds: 16));
  }

  static Future<void> _waitUntil(bool Function() condition, {Duration timeout = const Duration(seconds: 1)}) async {
    final deadline = DateTime.now().add(timeout);
    while (!condition() && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  }

  // ── Interne ─────────────────────────────────────────────────────────────────

  /// Détecte la fermeture de la fenêtre par l'utilisateur (croix, Alt+F4...).
  static void _registerCloseListener() {
    if (_closeListenerRegistered) return;
    _closeListenerRegistered = true;

    // addListener reçoit tous les WindowEvent : on filtre sur WindowClosedEvent.
    // Le callback est appelé de façon synchrone sur le thread natif : on reste léger.
  }

  /// Fermeture de la fenêtre par l'utilisateur (croix, Alt+F4...). Appelée soit
  /// par le delegate Flutter (demande de fermeture), soit par l'événement natif :
  /// sans effet si l'autre l'a déjà traitée.
  static void _handleClosedByUser({required bool destroy}) {
    final controller = controllerNotifier.value;
    if (controller == null) return;

    debugPrint('Fenêtre secondaire fermée par l\'utilisateur.');
    _resetState();
    _releaseController(controller, destroy: destroy);

    // L'option « Lire la vidéo sur le deuxième écran » est désactivée, pour
    // pouvoir la réactiver ensuite.
    AppSharedPreferences().setShowDisplaySecondaryScreen(false);
    EverarySettings().showDisplaySecondaryScreen = false;
  }

  static void _resetState() {
    _nativeWindow = null;
    _transitioning = false;
    controllerNotifier.value = null;
    scheduleMicrotask(() => verseNotifier.value = null);
  }

  /// Détruit / libère le contrôleur APRÈS que la fenêtre ait quitté l'arbre.
  static void _releaseController(fw.WindowController controller, {required bool destroy}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        if (destroy) controller.destroy();
        controller.dispose();
      } catch (e) {
        debugPrint('Erreur à la libération de la fenêtre secondaire : $e');
      }
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  /// Modifie le média. Différé en microtask : ces méthodes sont parfois
  /// appelées depuis `dispose()`, où notifier des widgets est interdit
  /// ("setState() called when widget tree was locked").
  static void _setMedia(SecondaryMedia? media) {
    scheduleMicrotask(() => mediaNotifier.value = media);
  }

  // ── API publique ────────────────────────────────────────────────────────────

  /// Affiche la vidéo en cours sur le second écran. Le [controller] est celui
  /// de la fenêtre principale : lecture, pause, vitesse, volume, seek sont
  /// automatiquement identiques sur les deux écrans.
  static void showVideo(VideoController controller) {
    _setMedia(SecondaryVideoMedia(controller));
  }

  static void showImage(String path) {
    // Nouvelle image : retour à l'échelle 1. Différé comme _setMedia (appel possible
    // pendant un build / un dispose).
    scheduleMicrotask(() => imageViewNotifier.value = ImageViewState.identity);
    _setMedia(SecondaryImageMedia(path));
  }

  static void setVerse(String title, String htmlText) {
    _setMedia(null);
    scheduleMicrotask(() => verseNotifier.value = SecondaryVerse(title, htmlText));
  }

  /// Retour au texte de l'année (retire vidéo / image / verset).
  static void resetToText() {
    _setMedia(null);
    scheduleMicrotask(() => verseNotifier.value = null);
  }

  static void changeYearTextLanguage(String mepsLanguageSymbol) {
    yearTextLocale = mepsLanguageSymbol;
  }

  // ── Compatibilité avec l'ancienne API ───────────────────────────────────────

  /// Ancienne API : seules les images sont encore gérées ici. Pour une vidéo,
  /// utilisez [showVideo] avec le VideoController de la fenêtre principale.
  static void setMedia({required String path, required String type, bool local = false}) {
    if (type == 'image') {
      showImage(path);
    } else {
      debugPrint('SecondaryDisplayService.setMedia(video) est obsolète : utilisez showVideo(controller).');
    }
  }

  @Deprecated('Inutile : la vidéo est partagée avec la fenêtre principale (même Player).')
  static void sendVideoControl(String action, dynamic value) {}
}

/// Delegate de la fenêtre secondaire : intercepte la demande de fermeture
/// (croix) pour fermer UNIQUEMENT cette fenêtre et désactiver l'option.
class _SecondaryWindowDelegate extends fw.WindowControllerDelegate {
  @override
  void onWindowCloseRequested(fw.WindowController controller) {
    SecondaryDisplayService._handleClosedByUser(destroy: true);
  }

  @override
  void onWindowDestroyed() {
    SecondaryDisplayService._handleClosedByUser(destroy: false);
  }
}