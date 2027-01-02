#include <flutter_windows.h>
#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include <algorithm>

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

  // "--new-window" (menu « Nouvelle fenetre ») : seconde instance voulue
  const bool newWindow = std::find(command_line_arguments.begin(), command_line_arguments.end(), "--new-window") != command_line_arguments.end();
  HWND existingWindow = newWindow ? nullptr : FindExistingInstance();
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

  // Centrée dans la zone utile de l'écran principal (barre des tâches exclue). Create() multiplie
  // position et taille par l'échelle d'affichage : le calcul se fait donc en unités logiques, sinon
  // la fenêtre est décalée dès que l'affichage est agrandi (125 %, 150 %...).
  const POINT primary = {0, 0};
  HMONITOR monitor = ::MonitorFromPoint(primary, MONITOR_DEFAULTTOPRIMARY);
  MONITORINFO info = {};
  info.cbSize = sizeof(info);
  RECT area = {0, 0, ::GetSystemMetrics(SM_CXSCREEN), ::GetSystemMetrics(SM_CYSCREEN)};
  if (::GetMonitorInfo(monitor, &info)) {
    area = info.rcWork;
  }
  const double scale = FlutterDesktopGetDpiForMonitor(monitor) / 96.0;
  const int area_width = static_cast<int>((area.right - area.left) / scale);
  const int area_height = static_cast<int>((area.bottom - area.top) / scale);

  // 1280 x 720, réduite sur les petits écrans
  const int width = area_width < 1280 ? area_width : 1280;
  const int height = area_height < 720 ? area_height : 720;
  Win32Window::Size size(width, height);
  Win32Window::Point origin(static_cast<int>(area.left / scale) + (area_width - width) / 2,
                            static_cast<int>(area.top / scale) + (area_height - height) / 2);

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