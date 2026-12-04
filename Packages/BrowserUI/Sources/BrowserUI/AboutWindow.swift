#if os(macOS)
  public import SwiftUI

  /// The About window, a SwiftUI window rather than the system's About
  /// panel, so that while it is in front no browser window has the focus and
  /// Command-W closes it instead of a browser tab.
  ///
  /// The app adds it to its scenes; ``BrowserCommands`` opens it from the
  /// app menu.
  public struct AboutWindow: Scene {
    /// The identifier of the window, which ``BrowserCommands`` opens.
    static let sceneID = "about"

    private let info = AboutInfo.main

    public init() {}

    public var body: some Scene {
      Window("About \(info.name)", id: Self.sceneID) {
        AboutView(info: info)
      }
      .windowResizability(.contentSize)
      .restorationBehavior(.disabled)
      .defaultPosition(.center)
      .commandsRemoved()
    }
  }
#endif
