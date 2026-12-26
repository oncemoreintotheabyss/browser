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
      Toggle("Like", isOn: isOn(.favorite))
        .disabled(actions?.isAvailable(.favorite) != true)
      Toggle("Read Later", isOn: isOn(.readLater))
        .disabled(actions?.isAvailable(.readLater) != true)
      Toggle("Bookmark This Page", isOn: isOn(.bookmark))
        .keyboardShortcut("d", modifiers: .command)
        .disabled(actions?.isAvailable(.bookmark) != true)
      Divider()
      Toggle("Reader Mode", isOn: isOn(.readerMode))
        .disabled(actions?.isAvailable(.readerMode) != true)
      Toggle("Flag", isOn: isOn(.flag))
        .disabled(actions?.isAvailable(.flag) != true)
      Divider()
      Button("Show Bookmarks", action: showBookmarks)
        .keyboardShortcut("b", modifiers: [.command, .option])
        .disabled(!BrowserCommands.canShowLibrary(over: window))
      Button("Show Likes", action: showLikes)
        .disabled(!BrowserCommands.canShowLibrary(over: window))
      Button("Show Read Later", action: showReadLater)
        .disabled(!BrowserCommands.canShowLibrary(over: window))
      Menu("Bookmarks") {
        BookmarkMenuItems(nodes: model.bookmarks.tree, open: open)
      }
      .disabled(model.bookmarks.tree.isEmpty)
    }
  }

  private var actions: PageActions? {
    window.map { PageActions(window: $0, model: model) }
  }

  /// Whether `action` is on, which its menu item shows with a checkmark.
  /// Setting it switches the action.
  private func isOn(_ action: PageAction) -> Binding<Bool> {
    Binding(
      get: { actions?.isOn(action) ?? false },
      set: { _ in Task { await actions?.toggle(action) } }
    )
  }

  private func showBookmarks() {
    #if os(macOS)
      openWindow(id: BookmarksWindow.sceneID)
    #else
      window?.presentedSheet = .bookmarks
    #endif
  }

  private func showLikes() {
    #if os(macOS)
      openWindow(id: LikesWindow.sceneID)
    #else
      window?.presentedSheet = .likes
    #endif
  }

  private func showReadLater() {
    #if os(macOS)
      openWindow(id: ReadLaterWindow.sceneID)
    #else
      window?.presentedSheet = .readLater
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
