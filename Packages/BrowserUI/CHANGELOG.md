# Changelog

## Unreleased

- The Downloads list is kept between launches, and opens as a sheet on iOS and iPadOS.
- Page zoom: Command-plus, Command-minus, and Command-0, remembered per site.
- Find in page: Command-F opens a find bar, Command-G and Shift-Command-G step through the matches.
- Added a Downloads window (Window > Downloads, Option-Command-L) listing downloads with progress, cancel, retry, and Show in Finder.
- Site icons show in tabs and in the Bookmarks and History lists.
- A page opened from the Bookmarks or History window brings its browser window forward, once the app presents each window by its identity.
- Control-Tab switches the tab between the Swift engine and WebKit.
- Fixed the address bar showing part of the URL selected after a page loads.
- A page opened from the Bookmarks or History window opens in a new tab of the browser window last in front.
- Made bookmarks and history windows of their own on macOS; pages opened from them go to the browser window last in front.
- Added an About window, so Command-W closes it instead of a browser tab when it is in front.
- Settings: `BrowserSettingsView` for the home page, the search provider, and restoring the last session; a sheet on iOS.
- Bookmarks and history: Bookmark This Page (Command-D), a Bookmarks menu, and a sheet with the bookmarks (search, rename, move, delete, new folder) and the history (search, delete, clear the last hour, today, or everything), from Show Bookmarks (Option-Command-B), Show History (Command-Y), or a menu at the end of the tab bar.
- The address bar suggests bookmarks and visited pages as an address is typed; the arrow keys move through them, Return opens one, Escape hides them.
- `BrowserModel` holds the store, settings, bookmarks, and windows; the session is saved a second after it last changed and restored at launch, each saved window in its own window. `BrowserWindow(model:)` and `BrowserCommands(model:)` replace the old initializers.
- Tabs record visits in history when a page finishes loading, and update the title when it arrives.
- `SearchProvider` moved to `BrowserData`, which `BrowserUI` now depends on.
- Engines are matched by their stable `identifier` rather than their display name.
- iOS and iPadOS: the empty navigation bar above the tab bar is gone, the page reaches the bottom edge of the screen, and the address bar no longer capitalizes what is typed and has a Go key.
- The engine is chosen per tab: `BrowserWindow` takes a list of engines, and with more than one the tab bar names each tab's engine, the New Tab button offers a tab per engine, and a picker switches the selected tab to another engine.
- Tabs: a window has a tab bar, each tab with its own page. New Tab (Command-T), Close Tab (Command-W), Close Window (Shift-Command-W), Select Next Tab and Select Previous Tab (Shift-Command-] and Shift-Command-[). Closing the last tab closes the window.
- `BrowserWindow(engine:homeURL:searchProvider:)` became `BrowserWindow(engines:homeURL:searchProvider:)`.
- The navigation controls and the address bar moved from the window toolbar to a bar above the page, where the address bar can be given the keyboard focus.
- `BrowserCommands`: menu bar commands for Open Location (Command-L, focuses the address bar and selects its text), Reload Page (Command-R), Stop (Command-.), Back (Command-[), and Forward (Command-]). The shortcuts moved from the buttons to these commands.
- Address bar text that is not an address becomes a web search. `SearchProvider` (a name and a URL template) says where; `BrowserWindow` takes one and defaults to DuckDuckGo's HTML search. A single word such as `swift` is now a search, not `https://swift`.
- A failed navigation shows an error view in place of the page: what went wrong, the address that failed, and a Try Again button. The address bar shows the failed address, and Reload retries it.
- `BrowserWindow`, the root view: a single tab with an address bar, back, forward, reload or stop, a loading progress bar, the page title as the window title, and the engine's content view.
- `BrowserTabViewModel`: one tab's page, address bar text, title, loading state, and navigation actions, tested against a fake engine.
- `TypedAddress` turns address bar text into a URL: text with a scheme is used as written, a bare host is loaded over HTTPS.
- Generated the BrowserUI package.
