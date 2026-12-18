#include "flutter_window.h"

#include <optional>

#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>
#include "flutter/generated_plugin_registrant.h"
#include "utils.h"

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;

    // Interception pour définir la taille minimale de la fenêtre
    case WM_GETMINMAXINFO: {
      auto* minMaxInfo = reinterpret_cast<MINMAXINFO*>(lparam);
      // Taille minimale totale (en pixels, incluant la barre de titre et les bordures)
      minMaxInfo->ptMinTrackSize.x = 400; // Largeur minimale
      minMaxInfo->ptMinTrackSize.y = 420; // Hauteur minimale
      return 0;
    }

    // Single Instance: receive file path from new instance
    case WM_COPYDATA: {
      auto* cds = reinterpret_cast<COPYDATASTRUCT*>(lparam);
      if (cds != nullptr && cds->dwData == kCopyDataFilePathId && cds->lpData != nullptr) {
        std::string filePath(static_cast<const char*>(cds->lpData), cds->cbData - 1);
        // Send to Flutter via method channel
        if (flutter_controller_ && flutter_controller_->engine()) {
          auto channel = flutter::MethodChannel<flutter::EncodableValue>(
              flutter_controller_->engine()->messenger(),
              "nodemse.app.everary/file_handler",
              &flutter::StandardMethodCodec::GetInstance());
          channel.InvokeMethod("openFile",
              std::make_unique<flutter::EncodableValue>(filePath));
        }
      }
      return TRUE;
    }
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
