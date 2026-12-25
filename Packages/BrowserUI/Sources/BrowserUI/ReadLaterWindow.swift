#if os(macOS)
  public import SwiftUI

  /// The window of the pages to read later, one per app, which Show Read
  /// Later opens or brings to the front. Pages open in the browser window
  /// last in front.
  public struct ReadLaterWindow: Scene {
    /// The identifier of the window, which ``BrowserCommands`` opens.
    static let sceneID = "read-later"

    private let model: BrowserModel

    public init(model: BrowserModel) {
      self.model = model
    }

    public var body: some Scene {
      Window("Read Later", id: Self.sceneID) {
        LibraryWindowView(model: model) { open in
          KeptPageList.readLater(in: model, open: open)
        }
      }
      .restorationBehavior(.disabled)
      .commandsRemoved()
    }
  }
#endif
