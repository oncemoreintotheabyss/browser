# Changelog

## Unreleased

- Downloads are saved to the Downloads folder, and a Downloads window lists them.
- The Swift engine is registered next to WebKit, so a tab's engine picker offers it. WebKit stays the default.

- History, bookmarks, the session, and settings are kept in an SQLite file in the app's Application Support folder, so they survive a relaunch. `-DataStoreName <name>` picks a scratch store for manual checks.
- The app makes one `BrowserModel` for all windows and adds a Settings window (Command-Comma). The store is in memory for now, so history, bookmarks, and the session last until the app quits. `-HomeURL` overrides the home page setting and skips restoring the session.
- The iOS target was run for the first time, in iPhone and iPad simulators; what it showed is fixed in `BrowserUI`.
- `EngineRegistry`: the app's engines are a list, handed to every window so each tab can choose one. Today the list is WebKit alone.
- Menu bar commands from `BrowserUI`: Open Location, Reload Page, Stop, Back, Forward.
- The home page can be set with the `HomeURL` user default, for example by launching with `-HomeURL https://example.org/`.
- The Browser app: an Xcode project with one multiplatform SwiftUI target (macOS and iOS) that shows `BrowserUI`'s window rendered by `WebKitEngine`, with `script/build` and `script/run`.
