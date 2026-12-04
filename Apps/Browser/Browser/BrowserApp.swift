import BrowserData
import BrowserUI
import SwiftUI

/// The app is a thin shell: it lists the engines and shows a browser window
/// per scene. Everything else lives in packages.
@main
struct BrowserApp: App {
  private let engineRegistry = EngineRegistry()
  private let searchProvider = SearchProvider.duckDuckGo

  /// The `HomeURL` user default when it holds a URL, which a launch argument
  /// can set (`-HomeURL https://example.org/`), otherwise example.com.
  private let homeURL =
    UserDefaults.standard.string(forKey: "HomeURL").flatMap(URL.init(string:))
    ?? URL(string: "https://example.com/")

  var body: some Scene {
    WindowGroup {
      BrowserWindow(
        engines: engineRegistry.engines,
        homeURL: homeURL,
        searchProvider: searchProvider
      )
    }
    .commands {
      BrowserCommands()
    }
  }
}
