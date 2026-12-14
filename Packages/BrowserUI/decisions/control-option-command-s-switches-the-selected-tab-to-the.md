# Control-Option-Command-S switches the selected tab to the next engine in the window's list, the first after the last, keeping its address (`switchToNextEngine()`, issues 365 and 780): with WebKit and Swift registered it flips between the two

The command is in the View menu after Stop, named for the engine it switches to ("Switch Tab to Swift"), and present whenever the app has more than one engine: present only while the focused window offered a choice, it was missing from the menu bar after a window came to front (SwiftUI rebuilds the menus when one opens), and its shortcut did nothing.
A developer's shortcut for comparing the two engines on one page.
Rejected: Control-Tab (issue 365's choice), which a WebKit page takes as macOS's move-focus key, sending focus to the address bar before the menu sees it; no SwiftUI hook gets the key first.
