import SwiftUI

/// The View menu's drawer commands, which act on the focused browser
/// window's drawers. Part of ``BrowserCommands`` on macOS.
struct DrawerCommands: Commands {
  @FocusedValue(BrowserWindowViewModel.self) private var window

  var body: some Commands {
    CommandGroup(after: .sidebar) {
      Button("Toggle Tabs Drawer") { window?.drawers.toggle(.tabs) }
        .keyboardShortcut("s", modifiers: [.control, .command])
        .disabled(window == nil)
      Button("Toggle Actions Drawer") { window?.drawers.toggle(.actions) }
        .keyboardShortcut("a", modifiers: [.control, .command])
        .disabled(window == nil)
      Button("Flip Drawers") { window?.drawers.flip() }
        .disabled(window == nil)
    }
  }
}
