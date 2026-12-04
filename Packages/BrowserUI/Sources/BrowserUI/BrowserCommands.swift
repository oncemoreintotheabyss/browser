public import SwiftUI

/// The browser's menu bar commands, which act on the window that has the
/// keyboard focus and on its selected tab.
///
/// The app adds these to its scene with `.commands { BrowserCommands() }`.
public struct BrowserCommands: Commands {
  @FocusedValue(BrowserWindowViewModel.self) private var window

  public init() {}

  public var body: some Commands {
    CommandGroup(after: .newItem) {
      Button("New Tab", action: openTab)
        .keyboardShortcut("t", modifiers: .command)
        .disabled(window == nil)
      Button("Open Location…", action: openLocation)
        .keyboardShortcut("l", modifiers: .command)
        .disabled(tab == nil)
    }
    CommandGroup(replacing: .saveItem) {
      Button("Close Tab", action: closeTab)
        .keyboardShortcut("w", modifiers: .command)
        .disabled(tab == nil)
      Button("Close Window", action: closeWindow)
        .keyboardShortcut("w", modifiers: [.command, .shift])
        .disabled(window == nil)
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

  private func selectPreviousTab() {
    window?.selectPreviousTab()
  }

  private func selectNextTab() {
    window?.selectNextTab()
  }
}
