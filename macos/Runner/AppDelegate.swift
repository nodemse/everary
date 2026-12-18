import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  private let fileHandlerChannel = "nodemse.app.everary/file_handler"

  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }

  // Handle files opened via Finder (double-click, "Open With") when app is already running
  override func application(_ sender: NSApplication, openFiles filenames: [String]) {
    // Bring the app to front
    NSApp.activate(ignoringOtherApps: true)

    // Get the Flutter engine from the main window
    guard let window = NSApp.mainWindow,
          let flutterViewController = window.contentViewController as? FlutterViewController else {
      NSApp.reply(toOpenOrPrint: .failure)
      return
    }

    let channel = FlutterMethodChannel(
      name: fileHandlerChannel,
      binaryMessenger: flutterViewController.engine.binaryMessenger
    )

    // Send each file to Flutter
    for filename in filenames {
      channel.invokeMethod("openFile", arguments: filename)
    }

    NSApp.reply(toOpenOrPrint: .success)
  }
}
