public import SwiftUI

/// The browser's menu bar commands, which act on the window that has the
/// keyboard focus and on its selected tab.
///
/// The app adds these to its scene with `.commands { BrowserCommands(model:) }`.
public struct BrowserCommands: Commands {
  @FocusedValue(BrowserWindowViewModel.self) private var window
  @Environment(\.openWindow) private var openWindow

  private let model: BrowserModel

  public init(model: BrowserModel) {
    self.model = model
  }

  public var body: some Commands {
    #if os(macOS)
      CommandGroup(replacing: .appInfo) {
        Button("About \(AboutInfo.main.name)") {
          openWindow(id: AboutWindow.sceneID)
        }
      }
    #endif
    CommandGroup(after: .newItem) {
      Button("New Tab", action: openTab)
        .keyboardShortcut("t", modifiers: .command)
        .disabled(window == nil)
      Button("Open File…", action: openFile)
        .keyboardShortcut("o", modifiers: .command)
        .disabled(window == nil)
      Button("Open Location…", action: openLocation)
        .keyboardShortcut("l", modifiers: .command)
        .disabled(tab == nil)
    }
    // Only while a browser window has the focus, so that in any other
    // window (Settings, About) the system's own Close still answers
    // Command-W.
    if window != nil {
      CommandGroup(replacing: .saveItem) {
        Button("Close Tab", action: closeTab)
          .keyboardShortcut("w", modifiers: .command)
          .disabled(tab == nil)
        Button("Close Window", action: closeWindow)
          .keyboardShortcut("w", modifiers: [.command, .shift])
      }
    }
    CommandGroup(after: .textEditing) {
      Button("Find…", action: showFindBar)
        .keyboardShortcut("f", modifiers: .command)
        .disabled(tab == nil)
      Button("Find Next", action: findNext)
        .keyboardShortcut("g", modifiers: .command)
        .disabled(tab?.findBar.text.isEmpty != false)
      Button("Find Previous", action: findPrevious)
        .keyboardShortcut("g", modifiers: [.command, .shift])
        .disabled(tab?.findBar.text.isEmpty != false)
    }
    CommandGroup(before: .toolbar) {
      Button("Reload Page", action: reload)
        .keyboardShortcut("r", modifiers: .command)
        .disabled(tab?.canReload != true)
      Button("Stop", action: stopLoading)
        .keyboardShortcut(".", modifiers: .command)
        .disabled(tab?.isLoading != true)
      // Shown by the app's engines, not the focused window's: the menu bar
      // is not rebuilt when a window comes to front, and an item missing
      // from it leaves its shortcut to nothing, or to a system command (#780).
      if model.engines.count > 1 {
        Button("Switch Tab to \(window?.nextEngine?.name ?? "Next Engine")", action: switchEngine)
          .keyboardShortcut("s", modifiers: [.control, .option, .command])
          .disabled(window?.nextEngine == nil)
      }
      Divider()
      Button("Actual Size", action: resetZoom)
        .keyboardShortcut("0", modifiers: .command)
        .disabled(tab == nil || tab?.zoom == 1)
      Button("Zoom In", action: zoomIn)
        .keyboardShortcut("+", modifiers: .command)
        .disabled(tab == nil)
      Button("Zoom Out", action: zoomOut)
        .keyboardShortcut("-", modifiers: .command)
        .disabled(tab == nil)
      Divider()
    }
    #if os(macOS)
      DrawerCommands()
    #endif
    CommandMenu("History") {
      Button("Back", action: goBack)
        .keyboardShortcut("[", modifiers: .command)
        .disabled(tab?.canGoBack != true)
      Button("Forward", action: goForward)
        .keyboardShortcut("]", modifiers: .command)
        .disabled(tab?.canGoForward != true)
      Divider()
      Button("Show History", action: showHistory)
        .keyboardShortcut("y", modifiers: .command)
        .disabled(!canShowLibrary)
    }
    CommandMenu("Bookmarks") {
      Button("Show Bookmarks", action: showBookmarks)
        .keyboardShortcut("b", modifiers: [.command, .option])
        .disabled(!canShowLibrary)
      Button("Bookmark This Page", action: bookmarkPage)
        .keyboardShortcut("d", modifiers: .command)
        .disabled(tab?.pageURL == nil)
      Divider()
      BookmarkMenuItems(nodes: model.bookmarks.tree, open: open)
    }
    CommandGroup(before: .windowArrangement) {
      #if os(macOS)
        Button("Downloads", action: showDownloads)
          .keyboardShortcut("l", modifiers: [.command, .option])
        Divider()
      #endif
      Button("Select Previous Tab", action: selectPreviousTab)
        .keyboardShortcut("[", modifiers: [.command, .shift])
        .disabled(hasOneTabAtMost)
      Button("Select Next Tab", action: selectNextTab)
        .keyboardShortcut("]", modifiers: [.command, .shift])
        .disabled(hasOneTabAtMost)
      Divider()
    }
  }

  private var tab: BrowserTabViewModel? {
    window?.selectedTab
  }

  private var hasOneTabAtMost: Bool {
    (window?.tabs.count ?? 0) <= 1
  }

  private func openTab() {
    window?.openTab()
  }

  private func openFile() {
    window?.chooseFile()
  }

  private func openLocation() {
    tab?.focusAddressBar()
  }

  private func closeTab() {
    window?.closeSelectedTab()
  }

  private func closeWindow() {
    window?.closeAllTabs()
  }

  private func reload() {
    tab?.reload()
  }

  private func showFindBar() {
    tab?.showFindBar()
  }

  private func findNext() {
    guard let tab else { return }
    Task { await tab.findNext() }
  }

  private func findPrevious() {
    guard let tab else { return }
    Task { await tab.findPrevious() }
  }

  private func resetZoom() {
    tab?.resetZoom()
  }

  private func zoomIn() {
    tab?.zoomIn()
  }

  private func zoomOut() {
    tab?.zoomOut()
  }

  private func stopLoading() {
    tab?.stopLoading()
  }

  private func switchEngine() {
    window?.switchToNextEngine()
  }

  private func goBack() {
    tab?.goBack()
  }

  private func goForward() {
    tab?.goForward()
  }

  /// Whether Show Bookmarks and Show History can act: on macOS they open
  /// windows of their own; elsewhere they are sheets over a browser window.
  private var canShowLibrary: Bool {
    #if os(macOS)
      true
    #else
      window != nil
    #endif
  }

  private func showHistory() {
    #if os(macOS)
      openWindow(id: HistoryWindow.sceneID)
    #else
      window?.presentedSheet = .history
    #endif
  }

  #if os(macOS)
    private func showDownloads() {
      openWindow(id: DownloadsWindow.sceneID)
    }
  #endif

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

  private func bookmarkPage() {
    guard let url = tab?.pageURL else { return }

    let title = tab?.pageTitle ?? ""
    Task {
      await model.bookmarks.addBookmark(url: url, title: title)
    }
  }

  private func selectPreviousTab() {
    window?.selectPreviousTab()
  }

  private func selectNextTab() {
    window?.selectNextTab()
  }
}
