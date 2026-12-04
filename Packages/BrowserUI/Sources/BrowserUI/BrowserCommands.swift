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
    CommandGroup(before: .toolbar) {
      Button("Reload Page", action: reload)
        .keyboardShortcut("r", modifiers: .command)
        .disabled(tab?.canReload != true)
      Button("Stop", action: stopLoading)
        .keyboardShortcut(".", modifiers: .command)
        .disabled(tab?.isLoading != true)
      Divider()
    }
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
        .disabled(window == nil)
    }
    CommandMenu("Bookmarks") {
      Button("Show Bookmarks", action: showBookmarks)
        .keyboardShortcut("b", modifiers: [.command, .option])
        .disabled(window == nil)
      Button("Bookmark This Page", action: bookmarkPage)
        .keyboardShortcut("d", modifiers: .command)
        .disabled(tab?.pageURL == nil)
      Divider()
      BookmarkMenuItems(nodes: model.bookmarks.tree) { url in
        window?.show(url)
      }
      .disabled(window == nil)
    }
    CommandGroup(before: .windowArrangement) {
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

  private func stopLoading() {
    tab?.stopLoading()
  }

  private func goBack() {
    tab?.goBack()
  }

  private func goForward() {
    tab?.goForward()
  }

  private func showHistory() {
    window?.presentedSheet = .history
  }

  private func showBookmarks() {
    window?.presentedSheet = .bookmarks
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
