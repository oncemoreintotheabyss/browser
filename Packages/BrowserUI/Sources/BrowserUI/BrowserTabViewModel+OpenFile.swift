import Foundation

/// Opening a local file in a tab, such as one dropped on its address bar.
extension BrowserTabViewModel {
  /// Loads `url`, a file the user picked or dropped, keeping the sandbox's
  /// permission to read it until the app quits, so reloading it works.
  func openFile(_ url: URL) {
    _ = url.startAccessingSecurityScopedResource()
    load(url)
  }
}
