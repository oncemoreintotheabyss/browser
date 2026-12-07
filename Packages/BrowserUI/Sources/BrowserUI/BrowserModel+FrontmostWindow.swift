import Foundation

/// Where a page opened from outside any browser window goes: the bookmarks
/// and history windows open pages in the browser window last in front.
extension BrowserModel {
  /// Notes that `window` is the browser window in front.
  func windowCameToFront(_ window: BrowserWindowViewModel) {
    frontmostWindow = window
  }

  /// Shows `url` in a new tab of the browser window last in front, or,
  /// when none has been in front since it opened, of the newest one.
  ///
  /// - Returns: The window the page opened in, for the caller to bring
  ///   forward, or `nil` when no browser window is open. The page is then
  ///   kept for the next window to open, and the caller opens one.
  @discardableResult
  func openInFrontmostWindow(_ url: URL) -> BrowserWindowViewModel? {
    guard let window = frontmostWindow ?? windows.last else {
      urlForNextWindow = url
      return nil
    }

    window.openTab(loading: url)
    return window
  }
}
