# macOS's own window tabbing is still there (View > Show Tab Bar, Window > Merge All Windows, and its own disabled Show Next Tab items)

Turning it off is `NSWindow.allowsAutomaticWindowTabbing` or `NSWindow.tabbingMode`, which are AppKit, so it stays.
To keep the two apart, this package's commands are named Select Next Tab and Select Previous Tab.

Looked for a SwiftUI way in the macOS 27.2 SDK for #1511, and found none:

- No scene or view modifier mentions tabbing; the window modifiers cover style, toolbar, level, size, placement, resizability, and dismiss, minimize, resize, and full-screen behavior.
- `windowManagerRole(.associated)` is about full screen and Stage Manager, not tabbing.
- `CommandGroupPlacement` has no tab bar group. AppKit adds Show Tab Bar and the Window menu's tab items to each tabbing window itself, so replacing `.toolbar` or `.windowArrangement` is not expected to take them out (not tried in the running app), and could not take out the tab bar or its keyboard shortcuts.
- The `AppleWindowTabbingMode` user default set to `manual` stops automatic tabbing, but it is undocumented and leaves the tab bar and its menu items in place.
