# BrowserUI

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

The SwiftUI views and view models of the browser's own interface: the window, its drawers (macOS) or tab bar (iOS), the address bar, the navigation buttons, the loading indicator, the menu bar commands, and the place where an engine's content goes.
A window holds any number of tabs, and each tab is rendered by the engine chosen for it.
It knows engines only through `EngineInterface` and must never depend on `WebKitEngine` or any other engine package.
It decides when history, bookmarks, the session, and settings change (recording visits, saving the session, the settings view) and shows them (suggestions, the Page menu, the bookmarks and history windows or sheet); `BrowserData` stores them.
It holds no app entry point (that is `Apps/Browser`) and does not choose a store: the app hands one in.

## Contract

Exposed:

- `BrowserModel(engines:store:homeURLOverride:sessionSaveDelay:)`: the browser as a whole, one per app, shared by every window: engines, store, settings (`settings`, `updateSettings(_:)`), bookmarks, the open windows, and session save and restore.
- `BrowserWindow(model:)` and `BrowserWindow(model:windowID:)`: the root view, one per window, in a `WindowGroup` whose identifier is `BrowserWindow.sceneID`; the second takes the binding of a `WindowGroup(id:for: UUID.self)`, so the window can be brought forward.
- `BrowserCommands(model:)`: the menu bar commands.
- `BrowserSettingsView(model:)`: the settings form, for the app's `Settings` scene on macOS.
- `DownloadsWindow(model:)`: the Downloads window scene, macOS only, which Window > Downloads opens.
- `SignInPrompts`, with `SignInRequest` and `SignInAnswer`: the proxy sign-ins waiting for the user.
  The app makes one, passes it to `BrowserModel(engines:store:homeURLOverride:sessionSaveDelay:signIns:)`, and has the engines' proxy credential provider call `ask(_:)`.
- `AboutWindow()`: the About window scene, macOS only, which `BrowserCommands` opens from the app menu.
- `BookmarksWindow(model:)`, `LikesWindow(model:)`, `ReadLaterWindow(model:)`, and `HistoryWindow(model:)`: a window scene for each list, macOS only, which Show Bookmarks, Show Likes, Show Read Later, and Show History open.

Everything else is internal.

Consumed: `Engine` and `Page` from `EngineInterface`; the store protocols, models, and `SearchProvider` from `BrowserData` (the tests use its `InMemoryBrowserDataStore`); `ReaderPage` from `ReaderMode`, which makes an article of a page's HTML.

Layout rules: one view per file, one view model per file, one model per file.

## Conformance

No upstream suite.
View models and models are tested with Swift Testing against `FakeEngine` and `FakePage` in the test target, so no test needs WebKit or the network.
Views are not unit tested; keep logic out of them and in the view model.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
