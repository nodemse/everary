#include "utils.h"

#include <flutter_windows.h>
#include <io.h>
#include <stdio.h>
#include <windows.h>

#include <iostream>

void CreateAndAttachConsole() {
  if (::AllocConsole()) {
    FILE *unused;
    if (freopen_s(&unused, "CONOUT$", "w", stdout)) {
      _dup2(_fileno(stdout), 1);
    }
    if (freopen_s(&unused, "CONOUT$", "w", stderr)) {
      _dup2(_fileno(stdout), 2);
    }
    std::ios::sync_with_stdio();
    FlutterDesktopResyncOutputStreams();
  }
}

std::vector<std::string> GetCommandLineArguments() {
  // Convert the UTF-16 command line arguments to UTF-8 for the Engine to use.
  int argc;
  wchar_t** argv = ::CommandLineToArgvW(::GetCommandLineW(), &argc);
  if (argv == nullptr) {
    return std::vector<std::string>();
  }

  std::vector<std::string> command_line_arguments;

  // Skip the first argument as it's the binary name.
  for (int i = 1; i < argc; i++) {
    command_line_arguments.push_back(Utf8FromUtf16(argv[i]));
  }

  ::LocalFree(argv);

  return command_line_arguments;
}

std::string Utf8FromUtf16(const wchar_t* utf16_string) {
  if (utf16_string == nullptr) {
    return std::string();
  }
  // First, find the length of the string with a safe upper bound (CWE-126).
  // UNICODE_STRING_MAX_CHARS (32767) is the maximum length of a UNICODE_STRING.
  int input_length = static_cast<int>(wcsnlen(utf16_string, UNICODE_STRING_MAX_CHARS));
  // Now use that bounded length to determine the required buffer size.
  // When an explicit length is passed, WideCharToMultiByte does not include
  // the null terminator in its returned size.
  int target_length = ::WideCharToMultiByte(
      CP_UTF8, WC_ERR_INVALID_CHARS, utf16_string,
      input_length, nullptr, 0, nullptr, nullptr);
  std::string utf8_string;
  if (target_length == 0 || static_cast<size_t>(target_length) > utf8_string.max_size()) {
    return utf8_string;
  }
  utf8_string.resize(target_length);
  int converted_length = ::WideCharToMultiByte(
      CP_UTF8, WC_ERR_INVALID_CHARS, utf16_string,
      input_length, utf8_string.data(), target_length, nullptr, nullptr);
  if (converted_length == 0) {
    return std::string();
  }
  return utf8_string;
}

// --- Single Instance Support ---

// Window class name used by the app (must match Win32Window::kWindowClassName)
static const wchar_t kWindowClassName[] = L"FLUTTER_RUNNER_WIN32_WINDOW";
// Mutex name for single instance detection
static const wchar_t kMutexName[] = L"Local\\nodemse.app.everary.SingleInstance";

HWND FindExistingInstance() {
  // Try to create/open the mutex
  HANDLE mutex = ::CreateMutexW(nullptr, FALSE, kMutexName);
  if (mutex == nullptr) {
    return nullptr;
  }

  // If the mutex already exists, another instance is running
  if (::GetLastError() == ERROR_ALREADY_EXISTS) {
    ::CloseHandle(mutex);

    // Find the existing window by class name and title
    HWND existing = ::FindWindowW(kWindowClassName, L"Everary");
    return existing;
  }

  // We're the first instance - keep the mutex open (will be released on exit)
  // Note: we intentionally don't close the handle here so it stays held
  return nullptr;
}

void SendFilePathToExistingInstance(HWND existingWindow, const std::string& filePath) {
  if (existingWindow == nullptr || filePath.empty()) {
    return;
  }

  // Prepare COPYDATASTRUCT
  COPYDATASTRUCT cds;
  cds.dwData = kCopyDataFilePathId;
  cds.cbData = static_cast<DWORD>(filePath.size() + 1);
  cds.lpData = const_cast<char*>(filePath.c_str());

  // Send the message (this blocks until the other instance processes it)
  ::SendMessageW(existingWindow, WM_COPYDATA, 0, reinterpret_cast<LPARAM>(&cds));

  // Bring the existing window to front
  if (::IsIconic(existingWindow)) {
    ::ShowWindow(existingWindow, SW_RESTORE);
  }
  ::SetForegroundWindow(existingWindow);
}
