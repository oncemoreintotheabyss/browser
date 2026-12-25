import Foundation

/// The page actions for the page in one window's selected tab: whether each
/// is on, and switching it.
///
/// The actions drawer and the Page menu both go through this, so an
/// action's button and its menu item do the same thing and show the same
/// state.
@MainActor
struct PageActions {
  let window: BrowserWindowViewModel
  let bookmarks: BookmarkLibrary

  /// The page the actions are for, or `nil` when the tab shows none.
  private var pageURL: URL? {
    window.selectedTab?.pageURL
  }

  /// Whether `action` can be switched: a bookmark needs a page.
  func isAvailable(_ action: PageAction) -> Bool {
    switch action {
    case .bookmark: pageURL != nil
    case .favorite, .flag, .readLater, .readerMode, .saveOffline: true
    }
  }

  func isOn(_ action: PageAction) -> Bool {
    switch action {
    case .bookmark: pageURL.map(bookmarks.contains) ?? false
    case .favorite, .flag, .readLater, .readerMode, .saveOffline: window.drawers.isOn(action)
    }
  }

  /// Switches `action` on or off for the page showing now.
  func toggle(_ action: PageAction) async {
    switch action {
    case .bookmark: await toggleBookmark()
    case .favorite, .flag, .readLater, .readerMode, .saveOffline: window.drawers.toggle(action)
    }
  }

  private func toggleBookmark() async {
    guard let pageURL else { return }

    if bookmarks.contains(pageURL) {
      await bookmarks.removeBookmarks(of: pageURL)
    } else {
      await bookmarks.addBookmark(url: pageURL, title: window.selectedTab?.pageTitle ?? "")
    }
  }
}
