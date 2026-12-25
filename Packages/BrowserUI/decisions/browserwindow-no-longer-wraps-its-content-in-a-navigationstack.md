# `BrowserWindow` no longer wraps its content in a `NavigationStack`

The stack was there because a toolbar needs one on iOS, and the controls are no longer in a toolbar (`the-navigation-controls-and-the-address-bar-are-a-hand.md`).
In the iPhone and iPad simulators the stack only added an empty navigation bar with a title above the tab bar (a large title on iPad).
On macOS `navigationTitle` still names the window without it.
On iOS the title is shown by the tab itself.
