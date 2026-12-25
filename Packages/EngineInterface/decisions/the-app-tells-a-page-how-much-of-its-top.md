# The app tells a page how much of its top the title bar covers, with Page.topInset

On macOS the page runs up under the window's clear title bar, and `BrowserUI` has the page's view ignore the safe area for that, so the engine's view measures an inset of 0 and cannot find out by itself.
Only documents the engine lays out itself use it, such as a text file's; a web page is laid out as its author wrote it.
It leaves out bars that come and go, such as the find bar, so that the text does not move when one does.
Rejected: a value in SwiftUI's environment, which reaches only a view, while an engine lays a page out whether or not it is in one.
