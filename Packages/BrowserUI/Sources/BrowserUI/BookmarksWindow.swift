#if os(macOS)
  public import SwiftUI

  /// The bookmarks window, one per app, which Show Bookmarks opens or brings
  /// to the front. Pages open in the browser window last in front.
  public struct BookmarksWindow: Scene {
    /// The identifier of the window, which ``BrowserCommands`` opens.
    static let sceneID = "bookmarks"

    private let model: BrowserModel

    public init(model: BrowserModel) {
      self.model = model
    }

    public var body: some Scene {
      Window("Bookmarks", id: Self.sceneID) {
        LibraryWindowView(model: model) { open in
          BookmarkList(library: model.bookmarks, open: open)
        }
      }
      .restorationBehavior(.disabled)
      .commandsRemoved()
    }
  }
#endif
