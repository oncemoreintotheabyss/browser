# A new content view scrolls back to where the last one was

`BrowserUI` gives a tab a new view each time it is selected.
WebKit keeps the page's scroll position across that, but lays the page out at 0 by 0 for a moment first (measured on macOS 27.2), and a page whose height follows its width, such as one of images, is then too short to stay scrolled, so it goes to the top.
`WebKitScrollMemory` keeps the last position reported at a real size, and the new view's first report at a real size sends it back there.
A new document forgets it, since WebKit restores its own position on going back.
Known limit: a page scrolled by its own script, or loaded at a `#fragment`, while its tab is not showing can still lose that place.
Rejected: keeping every tab's view in the window, hidden, which keeps all of their pages drawing.
