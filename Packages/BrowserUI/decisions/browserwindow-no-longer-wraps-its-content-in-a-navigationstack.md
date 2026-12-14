# `BrowserWindow` no longer wraps its content in a `NavigationStack`

This reverses the earlier decision below: the stack was there so the toolbar worked on iOS, and the controls are no longer in a toolbar.
In the iPhone and iPad simulators the stack only added an empty navigation bar with a title above the tab bar (a large title on iPad).
On macOS `navigationTitle` still names the window without it.
On iOS the title is shown by the tab itself.
