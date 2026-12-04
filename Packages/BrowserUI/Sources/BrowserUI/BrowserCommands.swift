public import SwiftUI

/// The browser's menu bar commands, which act on the tab in the window that
/// has the keyboard focus.
///
/// The app adds these to its scene with `.commands { BrowserCommands() }`.
public struct BrowserCommands: Commands {
  @FocusedValue(BrowserTabViewModel.self) private var tab

  public init() {}

  public var body: some Commands {
    CommandGroup(after: .newItem) {
      Button("Open Location…", action: openLocation)
        .keyboardShortcut("l", modifiers: .command)
        .disabled(tab == nil)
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
  }

  private func openLocation() {
    tab?.focusAddressBar()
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
}
