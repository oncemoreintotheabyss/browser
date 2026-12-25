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
  let model: BrowserModel

  /// The page the actions are for, or `nil` when the tab shows none.
  private var pageURL: URL? {
    window.selectedTab?.pageURL
  }

  /// Whether `action` can be switched: one kept for the page needs a page.
  func isAvailable(_ action: PageAction) -> Bool {
    switch action {
    case .bookmark, .favorite, .flag, .readLater, .readerMode: pageURL != nil
    case .saveOffline: true
    }
  }

  func isOn(_ action: PageAction) -> Bool {
    switch action {
    case .bookmark: pageURL.map(model.bookmarks.contains) ?? false
    case .favorite: pageURL.map(model.likes.contains) ?? false
    case .flag, .readerMode:
      pageURL.map { model.pageActions.isOn(action, forPageAt: $0) } ?? false
    case .readLater: pageURL.map(model.readLater.contains) ?? false
    // Not built yet: it only switches, for as long as the window is open.
    case .saveOffline: window.drawers.isOn(action)
    }
  }

  /// Switches `action` on or off for the page showing now.
  func toggle(_ action: PageAction) async {
    switch action {
    case .bookmark: await toggleBookmark()
    case .favorite: await toggle(in: model.likes)
    case .flag, .readerMode:
      guard let pageURL else { return }
      if action == .flag {
        window.selectedTab?.coverAgain()
      }
      await model.pageActions.toggle(action, forPageAt: pageURL)
    case .readLater: await toggle(in: model.readLater)
    case .saveOffline: window.drawers.toggle(action)
    }
  }

  /// Puts the page in `library`, or takes it out.
  private func toggle(in library: KeptPageLibrary) async {
    guard let pageURL else { return }

    if library.contains(pageURL) {
      await library.remove(pageURL)
    } else {
      await library.add(url: pageURL, title: window.selectedTab?.pageTitle ?? "")
    }
  }

  private func toggleBookmark() async {
    guard let pageURL else { return }

    if model.bookmarks.contains(pageURL) {
      await model.bookmarks.removeBookmarks(of: pageURL)
    } else {
      await model.bookmarks.addBookmark(url: pageURL, title: window.selectedTab?.pageTitle ?? "")
    }
  }
}
