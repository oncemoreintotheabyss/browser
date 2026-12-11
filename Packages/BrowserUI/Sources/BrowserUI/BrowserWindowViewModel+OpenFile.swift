import Foundation

/// Opening a local file: File › Open File…, or a file dropped on the window.
///
/// The app is sandboxed, so it may read a file only once the user has picked it. A picked or
/// dropped URL carries that permission, which lasts while the app holds it: it is taken when
/// the file opens and kept until the app quits, so reloading and going back to the file work.
/// Files beside it, such as a page's relative images, are not covered.
extension BrowserWindowViewModel {
  /// Asks which file to open.
  func chooseFile() {
    isChoosingFile = true
  }

  /// Opens `url`, a file the user picked or dropped, in the selected tab, or in a new tab when
  /// the window has none.
  func openFile(_ url: URL) {
    if let selectedTab {
      selectedTab.openFile(url)
    } else {
      _ = url.startAccessingSecurityScopedResource()
      openTab(loading: url)
    }
  }
}
