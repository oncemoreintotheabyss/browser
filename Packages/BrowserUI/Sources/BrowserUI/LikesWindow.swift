#if os(macOS)
  public import SwiftUI

  /// The likes window, one per app, which Show Likes opens or brings to the
  /// front. Pages open in the browser window last in front.
  public struct LikesWindow: Scene {
    /// The identifier of the window, which ``BrowserCommands`` opens.
    static let sceneID = "likes"

    private let model: BrowserModel

    public init(model: BrowserModel) {
      self.model = model
    }

    public var body: some Scene {
      Window("Likes", id: Self.sceneID) {
        LibraryWindowView(model: model) { open in
          KeptPageList.likes(in: model, open: open)
        }
      }
      .restorationBehavior(.disabled)
      .commandsRemoved()
    }
  }
#endif
