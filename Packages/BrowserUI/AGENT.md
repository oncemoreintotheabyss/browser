# BrowserUI

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The SwiftUI views and view models of the browser's own interface: the window, the address bar, the navigation buttons, the loading indicator, and the place where an engine's content goes.
Today that is one window with one tab.
It knows engines only through `EngineInterface` and must never depend on `WebKitEngine` or any other engine package.
It holds no app entry point (that is `Apps/Browser`) and no persistence (history, bookmarks, settings are later packages).

## Contract

Exposed: `BrowserWindow(engine:homeURL:)`, the root view. Everything else is internal.

Consumed: `Engine` and `Page` from `EngineInterface`.

Layout rules: one view per file, one view model per file, one model per file.

## Conformance

No upstream suite. View models and models are tested with Swift Testing against `FakeEngine` and `FakePage` in the test target, so no test needs WebKit or the network. Views are not unit tested; keep logic out of them and in the view model.

## Decisions

Newest first.

- The words for each failure reason live in a model, `NavigationFailureMessage`, not in `NavigationFailureView`, so they are tested. The engine's own description is shown only for `other`; for the known reasons the app's wording is used, so every engine's failures read the same.
- Retrying loads `failure.url` again; the Reload button does the same while a failure is showing. The engine's page still holds the content from before the failure, so `reload()` would load the wrong thing. `reload()` is the fallback only when the failure has no URL.
- While a failure is showing, the address bar shows the address that failed and the title is its host, not the previous page's. The tab is showing that address's error, so that is what it says it is showing.
- A failed navigation replaces the engine's content view with `NavigationFailureView` (a `ContentUnavailableView` with a Try Again button) rather than overlaying it or presenting an alert. Rejected: an alert (blocks the window and loses the address), and an overlay on top of the still-live previous page. The engine's view comes back when the next navigation starts.
- A navigation that was stopped (`Reason.cancelled`) is not shown as a failure; the view model filters it out. Stopping is something the person did, not something that went wrong.
- Back and forward are two plain buttons in a `ToolbarItemGroup(placement: .navigation)`, and the address bar has a maximum width. Checked in the running macOS app: a `ControlGroup` in a single `.navigation` item was placed after the address bar, and an address bar with no maximum width pushed every toolbar item into the overflow menu.
- `BrowserWindow` makes its tab's view model in `onAppear`, not in `init` or as a `@State` default. SwiftUI may build the view's value many times, and each view model makes an engine page. Rejected: `@State private var tab = BrowserTabViewModel(...)`.
- `BrowserWindow` wraps its tab in a `NavigationStack` so the toolbar and title also work on iOS, where a toolbar needs one. On macOS it changes nothing visible.
- Controls live in the window toolbar (`.navigation`, `.principal`, `.primaryAction` placements) rather than a hand-built bar above the page, so each platform lays them out its own way.
- The window title is `navigationTitle`: the page title, else the URL's host, else "New Tab".
- Reload and stop are one button that switches on `isLoading`, as in most browsers. Rejected: two buttons.
- Keyboard shortcuts are attached to the buttons (Command-R, Command-[, Command-]). A menu bar with commands, and Command-L to focus the address bar, are left for the app's commands work.
- The address bar text is the typed text while there is any, otherwise the page's URL, computed in the view model. Typed text is dropped on submit, on back, forward and reload, and when the field loses focus. Rejected: copying the page URL into a stored string with `onChange`, which needs a view to keep the two in sync and cannot be tested without one.
- Text that is not an address (empty, or containing whitespace) loads nothing and stays in the field. There is no search fallback yet; that needs a search engine setting.
- A bare host is loaded over HTTPS, never HTTP. `TypedAddress` treats text as already having a scheme only when it contains `://` or starts with `about:` or `data:`, because `localhost:3000` otherwise parses as scheme `localhost`.
- Named the view model `BrowserTabViewModel` and its view `BrowserTab` although there is only one tab: per-tab engine choice means the unit that owns a page is the tab, and the window will later hold several.
- The view model takes `any Engine` and asks it for a page, so choosing an engine per tab is choosing which engine value to pass.
- Only `BrowserWindow` is public. The app is a thin shell and needs nothing else; a smaller surface is easier to change.
- The fake engine lives in this package's tests, not in `EngineInterface`, until a second package needs it.
