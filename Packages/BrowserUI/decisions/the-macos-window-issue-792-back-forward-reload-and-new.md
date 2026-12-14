# The macOS window (issue 792): back, forward, reload, and new tab are the window's toolbar; the address bar is a row of its own above the tabs, drawn plain with padding because the bordered text field style has a fixed height

(Superseded by the drawers, above.)
Rejected: the address bar as a toolbar item, where focus set from code never takes (Command-L, a new tab's focus, and leaving on Return all broke; owning the `@FocusState` outside the item and deferring the change did not help).
The new tab engine menu, the bookmarks/history/downloads menu button, and the engine picker are iOS only, since the menu bar has them on macOS.
