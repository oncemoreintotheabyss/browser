# On macOS, bookmarks and history are each a window of their own (`BookmarksWindow`, `HistoryWindow`, single-instance `Window` scenes), as in other Mac browsers (issue 289)

Show Bookmarks (Option-Command-B), Show History (Command-Y), and the menu at the end of the tab bar open the window or bring it to the front, and are enabled with no browser window open.
A page opened from either goes to the browser window last in front: each `BrowserWindow` reports itself to `BrowserModel.windowCameToFront(_:)` when `appearsActive` turns true, and `openInFrontmostWindow(_:)` shows the page there, in the newest window when none has been in front, or, with no browser window open, keeps it for the next window and the caller opens one.
How that window is brought forward is in `a-page-opened-from-the-bookmarks-or-history-window-brings.md`.
The Bookmarks submenu's items use the same path, so they work while the bookmarks window has the focus.
Both windows are not restored at launch and are left out of the Window menu.
The lists inside are the same `BookmarkList` and `HistoryList` the iOS sheet uses.
Each has a search field; a row's context menu deletes it (and renames or moves a bookmark); the history has Clear History for the last hour, today, or everything.
