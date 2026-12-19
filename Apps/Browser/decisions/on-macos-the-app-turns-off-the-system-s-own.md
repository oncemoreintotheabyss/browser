# On macOS the app turns off the system's own window tabbing with AppKit, the project's one AppKit exception

`SystemWindowTabbing` sets `NSWindow.allowsAutomaticWindowTabbing = false` once, first thing in `BrowserApp.init()`, before any window opens.
That removes the system's tab bar, View › Show Tab Bar, and the Window menu's tab items, which duplicated the browser's own tabs.
It is the only file that imports AppKit, it is macOS only (`#if os(macOS)`), and nothing else may use AppKit alongside it.
The owner approved this exception on #1511 (2026-12-14), because the macOS 27.2 SDK's SwiftUI has no way to turn tabbing off (findings in #1545 and in `BrowserUI`'s decisions).
Rejected: the `AppleWindowTabbingMode` user default (undocumented, and it leaves the tab bar and menu items), replacing `CommandGroupPlacement` groups (cannot remove the tab bar), and setting `NSWindow.tabbingMode` per window (needs a hook on every window).
It goes away once SwiftUI gains a way to turn window tabbing off.
