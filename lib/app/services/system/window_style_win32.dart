import 'dart:ffi';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:media_kit/ffi/src/allocation.dart';
import 'package:media_kit/ffi/src/utf16.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart' show Window;

typedef _FindWindowNative = IntPtr Function(Pointer<Utf16> className, Pointer<Utf16> windowName);
typedef _FindWindowDart = int Function(Pointer<Utf16> className, Pointer<Utf16> windowName);
typedef _DwmSetAttrNative = Int32 Function(IntPtr hwnd, Uint32 attr, Pointer<Void> value, Uint32 size);
typedef _DwmSetAttrDart = int Function(int hwnd, int attr, Pointer<Void> value, int size);
typedef _CreateIconNative = IntPtr Function(IntPtr hInstance, Int32 width, Int32 height, Uint8 planes, Uint8 bitsPixel, Pointer<Uint8> andBits, Pointer<Uint8> xorBits);
typedef _CreateIconDart = int Function(int hInstance, int width, int height, int planes, int bitsPixel, Pointer<Uint8> andBits, Pointer<Uint8> xorBits);
typedef _SendMessageNative = IntPtr Function(IntPtr hwnd, Uint32 msg, IntPtr wParam, IntPtr lParam);
typedef _SendMessageDart = int Function(int hwnd, int msg, int wParam, int lParam);

/// Barre de titre noire (boutons réduire / agrandir / fermer conservés) et
/// sans texte. Windows 11 : couleur de barre via DWM. Windows 10 : la barre
/// reste de la couleur du système, mais sans titre.
/// Linux/macOS : on vide simplement le titre (pas de personnalisation de couleur).
void styleTitleBar(Window window, String windowTitle) {
  if (Platform.isWindows) {
    try {
      final user32 = DynamicLibrary.open('user32.dll');
      final dwmapi = DynamicLibrary.open('dwmapi.dll');
      final findWindow = user32.lookupFunction<_FindWindowNative, _FindWindowDart>('FindWindowW');
      final setAttr = dwmapi.lookupFunction<_DwmSetAttrNative, _DwmSetAttrDart>('DwmSetWindowAttribute');

      final titlePtr = windowTitle.toNativeUtf16();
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
void _hideTitleBarIcon(DynamicLibrary user32, int hwnd) {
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
