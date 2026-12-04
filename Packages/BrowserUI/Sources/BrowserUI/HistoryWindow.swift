#if os(macOS)
  public import SwiftUI

  /// The history window, one per app, which Show History opens or brings to
  /// the front. Pages open in the browser window last in front.
  public struct HistoryWindow: Scene {
    /// The identifier of the window, which ``BrowserCommands`` opens.
    static let sceneID = "history"

    private let model: BrowserModel

    public init(model: BrowserModel) {
      self.model = model
    }

    public var body: some Scene {
      Window("History", id: Self.sceneID) {
        LibraryWindowView(model: model) { open in
          HistoryList(store: model.store, open: open)
        }
      }
      .restorationBehavior(.disabled)
      .commandsRemoved()
    }
  }
#endif
