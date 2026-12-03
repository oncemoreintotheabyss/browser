import BrowserUI
import SwiftUI
import WebKitEngine

/// The app is a thin shell: it picks the engine and shows the browser window.
/// Everything else lives in packages.
@main
struct BrowserApp: App {
  private let engine = WebKitEngine()
  private let homeURL = URL(string: "https://example.com/")

  var body: some Scene {
    WindowGroup {
      BrowserWindow(engine: engine, homeURL: homeURL)
    }
  }
}
