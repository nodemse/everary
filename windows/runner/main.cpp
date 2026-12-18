#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include "flutter_window.h"
#include "utils.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  // --- Single Instance Check ---
  // Check if another instance is already running
  std::vector<std::string> command_line_arguments = GetCommandLineArguments();

  HWND existingWindow = FindExistingInstance();
  if (existingWindow != nullptr) {
    // Another instance is running - send the file path and exit
    // Find the first argument that looks like a file path (not starting with -)
    for (const auto& arg : command_line_arguments) {
      if (!arg.empty() && arg[0] != '-') {
        SendFilePathToExistingInstance(existingWindow, arg);
        break;
      }
    }
    ::CoUninitialize();
    return EXIT_SUCCESS;
  }

  flutter::DartProject project(L"data");

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);

  // Taille normale de la fenêtre
  Win32Window::Size size(1280, 720);

  // Calcul du centre de l'écran principal
  int screen_width = ::GetSystemMetrics(SM_CXSCREEN);
  int screen_height = ::GetSystemMetrics(SM_CYSCREEN);
  int origin_x = (screen_width - size.width) / 2;
  int origin_y = (screen_height - size.height) / 2;

  Win32Window::Point origin(origin_x, origin_y);

  // Création de la fenêtre avec le titre "Everary"
  if (!window.Create(L"Everary", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}