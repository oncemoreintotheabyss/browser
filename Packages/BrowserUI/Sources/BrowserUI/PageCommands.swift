import SwiftUI

/// The Page menu: what to do with the page in the focused window's selected
/// tab, in the actions drawer's order, then the bookmarks. Part of
/// ``BrowserCommands``.
struct PageCommands: Commands {
  @FocusedValue(BrowserWindowViewModel.self) private var window
  @Environment(\.openWindow) private var openWindow

  let model: BrowserModel

  var body: some Commands {
    CommandMenu("Page") {
      Button("Bookmark This Page", action: bookmarkPage)
        .keyboardShortcut("d", modifiers: .command)
        .disabled(tab?.pageURL == nil)
      Divider()
      Button("Show Bookmarks", action: showBookmarks)
        .keyboardShortcut("b", modifiers: [.command, .option])
        .disabled(!BrowserCommands.canShowLibrary(over: window))
      Menu("Bookmarks") {
        BookmarkMenuItems(nodes: model.bookmarks.tree, open: open)
      }
      .disabled(model.bookmarks.tree.isEmpty)
    }
  }

  private var tab: BrowserTabViewModel? {
    window?.selectedTab
  }

  private func bookmarkPage() {
    guard let url = tab?.pageURL else { return }

    let title = tab?.pageTitle ?? ""
    Task {
      await model.bookmarks.addBookmark(url: url, title: title)
    }
  }

  private func showBookmarks() {
    #if os(macOS)
      openWindow(id: BookmarksWindow.sceneID)
    #else
      window?.presentedSheet = .bookmarks
    #endif
  }

  /// Opens a bookmark in the browser window with the focus, else in a new
  /// tab of the one last in front, else in a new window.
  private func open(_ url: URL) {
    if let window {
      window.show(url)
    } else {
      openWindow.openInFrontmostBrowserWindow(url, model: model)
    }
  }
}
