import BrowserUI
import SwiftUI

/// The app is a thin shell: it lists the engines, picks the store, and shows
/// a browser window per scene. Everything else lives in packages.
@main
struct BrowserApp: App {
  @State private var model: BrowserModel

  init() {
    #if os(macOS)
      SystemWindowTabbing().turnOff()
    #endif
    let launchArguments = LaunchArguments()
    let dataStore = DataStoreLocation(name: launchArguments.dataStoreName).makeStore()
    let storedCookies = CookieStoreLocation(name: launchArguments.dataStoreName).makeStore()
    let hstsStore = HSTSStoreLocation(name: launchArguments.dataStoreName).makeStore()
    let httpCache = HTTPCacheLocation(name: launchArguments.dataStoreName).makeCache()
    let cookieStore = CookieSessionStart(
      cookieStore: storedCookies,
      dataStore: dataStore,
      homeURLOverride: launchArguments.homeURL
    ).run()
    let signIns = SignInPrompts()
    _model = State(
      initialValue: BrowserModel(
        engines: EngineRegistry(
          cookieStore: cookieStore, hstsStore: hstsStore, httpCache: httpCache,
          proxyCredentials: ProxySignInProvider.make(signIns: signIns)
        ).engines,
        store: dataStore,
        homeURLOverride: launchArguments.homeURL,
        signIns: signIns
      ))
  }

  var body: some Scene {
    browserWindows
    #if os(macOS)
      Settings {
        BrowserSettingsView(model: model)
      }
      AboutWindow()
      BookmarksWindow(model: model)
      LikesWindow(model: model)
      ReadLaterWindow(model: model)
      HistoryWindow(model: model)
      DownloadsWindow(model: model)
    #endif
  }

  /// The browser windows. On macOS the system does not reopen them itself:
  /// `BrowserUI` restores the last session from the store instead. Each
  /// window presents its own identity as its value, so the Bookmarks and
  /// History windows can bring it forward.
  private var browserWindows: some Scene {
    #if os(macOS)
      windowGroup
        .restorationBehavior(.disabled)
        .defaultSize(width: 2400, height: 1700)
    #else
      windowGroup
    #endif
  }

  private var windowGroup: some Scene {
    WindowGroup(id: BrowserWindow.sceneID, for: UUID.self) { $windowID in
      BrowserWindow(model: model, windowID: $windowID)
        // 200 by 200 for the whole window: the title bar takes 32 of the height.
        .frame(minWidth: 200, minHeight: 168)
    }
    .commands {
      BrowserCommands(model: model)
    }
  }
}
