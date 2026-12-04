import BrowserUI
import SwiftUI
import WebKitEngine

/// The app is a thin shell: it picks the engine and shows the browser window.
/// Everything else lives in packages.
@main
struct BrowserApp: App {
  private let engine = WebKitEngine()

  /// The `HomeURL` user default when it holds a URL, which a launch argument
  /// can set (`-HomeURL https://example.org/`), otherwise example.com.
  private let homeURL =
    UserDefaults.standard.string(forKey: "HomeURL").flatMap(URL.init(string:))
    ?? URL(string: "https://example.com/")

  var body: some Scene {
    WindowGroup {
      BrowserWindow(engine: engine, homeURL: homeURL)
    }
    .commands {
      BrowserCommands()
    }
  }
}
