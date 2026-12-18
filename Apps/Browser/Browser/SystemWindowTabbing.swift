#if os(macOS)
  // The one AppKit exception in the project (#1511): SwiftUI has no way to
  // turn off macOS's automatic window tabbing. Nothing else here uses AppKit.
  import AppKit

  /// macOS's own window tabbing: its tab bar, View › Show Tab Bar, and the
  /// Window menu's tab items. The browser has tabs of its own.
  struct SystemWindowTabbing {
    /// Turns it off for every window. Call once at launch, before any
    /// window opens.
    @MainActor
    func turnOff() {
      NSWindow.allowsAutomaticWindowTabbing = false
    }
  }
#endif
