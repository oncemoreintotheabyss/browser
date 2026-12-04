# Changelog

## Unreleased

- The iOS target was run for the first time, in iPhone and iPad simulators; what it showed is fixed in `BrowserUI`.
- `EngineRegistry`: the app's engines are a list, handed to every window so each tab can choose one. Today the list is WebKit alone.
- Menu bar commands from `BrowserUI`: Open Location, Reload Page, Stop, Back, Forward.
- The home page can be set with the `HomeURL` user default, for example by launching with `-HomeURL https://example.org/`.
- The Browser app: an Xcode project with one multiplatform SwiftUI target (macOS and iOS) that shows `BrowserUI`'s window rendered by `WebKitEngine`, with `script/build` and `script/run`.
