# BrowserUI

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The SwiftUI views and view models of the browser's own interface: the window, the tab bar, the address bar, the navigation buttons, the loading indicator, the menu bar commands, and the place where an engine's content goes.
A window holds any number of tabs, and each tab is rendered by the engine chosen for it.
It knows engines only through `EngineInterface` and must never depend on `WebKitEngine` or any other engine package.
It holds no app entry point (that is `Apps/Browser`) and no persistence (history, bookmarks, settings are later packages).

## Contract

Exposed: `BrowserWindow(engines:homeURL:searchProvider:)`, the root view, one per window; `BrowserCommands`, the menu bar commands; and `SearchProvider`, the value that says where a search goes. Everything else is internal.

Consumed: `Engine` and `Page` from `EngineInterface`.

Layout rules: one view per file, one view model per file, one model per file.

## Conformance

No upstream suite. View models and models are tested with Swift Testing against `FakeEngine` and `FakePage` in the test target, so no test needs WebKit or the network. Views are not unit tested; keep logic out of them and in the view model.

## Decisions

Newest first.

- macOS's own window tabbing is still there (View > Show Tab Bar, Window > Merge All Windows, and its own disabled Show Next Tab items). Turning it off is `NSWindow.allowsAutomaticWindowTabbing`, which is AppKit, so it stays. To keep the two apart, this package's commands are named Select Next Tab and Select Previous Tab.
- Close Tab (Command-W) and Close Window (Shift-Command-W) replace the system's Close and Close All by replacing the `.saveItem` command group, which is where SwiftUI puts them for a `WindowGroup` (checked in the running app's File menu). Close Window closes every tab, which closes the window the same way closing the last tab does.
- Closing the last tab closes the window: the view model reports `hasNoTabsLeft` and `BrowserWindow` calls `dismiss()`. Where the environment says windows cannot be closed (`supportsMultipleWindows` is false, as on an iPhone) the window gets a new empty tab instead of being left blank. Rejected: the view model closing the window itself (it would need a SwiftUI environment action).
- A request to focus the address bar is a flag the address bar clears once it has taken the focus (`isAddressBarFocusRequested`, `addressBarTookFocus()`), replacing the request counter. A tab opened by Command-T asks for the focus before its address bar exists; the address bar reads the flag when it appears. A counter could not tell a new request from one already honored when a tab is shown again.
- `BrowserWindow` shows the selected tab with `.id(tab.id)`, so each tab is a distinct view: focus and text selection do not leak from one tab to the next. A tab that is not selected has no view; its page lives on in its view model and is given a fresh content view when the tab is selected again.
- Switching a tab's engine (`BrowserTabViewModel.switchEngine(to:)`) replaces the tab's page with a new one from the other engine and loads the address the tab was showing. History does not carry over: it belongs to the engine's page, and the contract has no way to move it. The tab keeps its identity and its place in the tab bar.
- Engines are told apart by `name`: the contract has no engine identifier yet, `any Engine` is not `Equatable`, and names are what the picker shows. Two engines with the same name would be one choice.
- The engine choice appears only when the window was given more than one engine (`offersEngineChoice`): the engine's name on each tab, a menu on the New Tab button with one item per engine, and `EnginePicker` in the navigation bar. With one engine none of it is shown. The second engine that proves this is `HelloEngine` in the tests; the app has only WebKit.
- A new tab uses the first engine in the list unless one is chosen, opens next to the selected tab, is empty, and asks for the address bar. Only a window's first tab loads the home page. Rejected: opening every new tab at the home page (Command-T is almost always followed by typing an address).
- Tabs are this package's own (`BrowserWindowViewModel` holding `BrowserTabViewModel`s, drawn by `TabBar`), not macOS window tabs and not `TabView`. Each tab must own a `Page` and an engine, the same tabs must work on iOS, and the tab bar has to be testable through a view model. The tab bar sits above the navigation bar: the address bar and the engine picker belong to the tab, so they are below it.
- Windows are the app's `WindowGroup`; each `BrowserWindow` makes its own `BrowserWindowViewModel` when it appears, so Command-N needs nothing from this package.
- The navigation controls and the address bar are a hand-built `NavigationBar` in the top safe area (`safeAreaBar(edge: .top)`), no longer items in the window toolbar. This reverses the earlier toolbar decision below. Checked in the running macOS app: a `TextField` inside a `ToolbarItem` never takes part in `@FocusState`. Setting the state to `true` did not focus it, and focusing it by hand never set the state, whether the state lived in the address bar or in the view that owns the toolbar. So Command-L could not work there, and the "discard typed text when the field loses focus" behavior had never worked either. In the safe-area bar both work. Rejected: `searchable` with `searchFocused` as the address bar (a search field brings its own clear, cancel, and presentation behavior that an address bar does not want), and keeping only the buttons in the toolbar (two rows of chrome for one row of controls).
- (The counter was later replaced by a flag, see above.) Open Location focuses the address bar through the view model: `focusAddressBar()` bumps `addressBarFocusRequestCount`, and `AddressBar` focuses itself and selects all its text (`TextField(text:selection:)`) when the count changes. A count rather than a Boolean so two requests in a row are two changes. Rejected: a `FocusState` binding passed down from the commands, which a `Commands` value cannot own.
- (The focused value is now the window's view model, `BrowserWindowViewModel`, published by `BrowserWindow`.) The menu bar commands are `BrowserCommands`, a public `Commands` value the app adds to its scene. It finds the focused window's tab with `@FocusedValue(BrowserTabViewModel.self)`, which `BrowserTab` publishes with `focusedSceneValue`. Open Location goes after New Window in the File menu, Reload Page and Stop go at the top of the View menu, Back and Forward in a History menu, as in Safari. The keyboard shortcuts live on the commands only, not also on the buttons, so nothing is bound twice. Stop is Command-Period.
- Scheme-less text is an address only when it starts with something shaped like a host: it contains a dot, has a port, is an IP literal, or is `localhost`. Everything else, including a single word, is a search. Before this a single word such as `swift` was loaded as `https://swift`. Rejected: resolving the name first to see whether it exists (slow, and leaks every search term to DNS). To reach a single-label intranet host, type the scheme (`http://intranet/`) or a port.
- The default search provider is DuckDuckGo's HTML search, `https://html.duckduckgo.com/html/?q={searchTerms}`, as the task asked. Checked on 2026-12-03: that URL answers a GET with a results page, and `https://duckduckgo.com/html/?q=…` redirects to it. Rejected: `https://duckduckgo.com/?q=…` (the script-heavy page; the HTML one is also a page the Swift engine can hope to render early).
- `SearchProvider` is a public value, a name and a URL template with an OpenSearch-style `{searchTerms}` placeholder, handed to `BrowserWindow` by the app and from there to each tab's view model. It is shaped to become a setting; nothing in the view model names a search engine. Search terms are percent-encoded down to RFC 3986's unreserved characters, so a space is `%20` rather than `+` and the template can put the terms in a path as well as a query. Rejected: a closure from text to URL (cannot be stored as a setting or compared), and `URLComponents` query items (leaves `+`, `/` and `?` unescaped, and only fits templates that put the terms in the query).
- The words for each failure reason live in a model, `NavigationFailureMessage`, not in `NavigationFailureView`, so they are tested. The engine's own description is shown only for `other`; for the known reasons the app's wording is used, so every engine's failures read the same.
- Retrying loads `failure.url` again; the Reload button does the same while a failure is showing. The engine's page still holds the content from before the failure, so `reload()` would load the wrong thing. `reload()` is the fallback only when the failure has no URL.
- While a failure is showing, the address bar shows the address that failed and the title is its host, not the previous page's. The tab is showing that address's error, so that is what it says it is showing.
- A failed navigation replaces the engine's content view with `NavigationFailureView` (a `ContentUnavailableView` with a Try Again button) rather than overlaying it or presenting an alert. Rejected: an alert (blocks the window and loses the address), and an overlay on top of the still-live previous page. The engine's view comes back when the next navigation starts.
- A navigation that was stopped (`Reason.cancelled`) is not shown as a failure; the view model filters it out. Stopping is something the person did, not something that went wrong.
- (Superseded: the controls left the toolbar, see above.) Back and forward are two plain buttons in a `ToolbarItemGroup(placement: .navigation)`, and the address bar has a maximum width. Checked in the running macOS app: a `ControlGroup` in a single `.navigation` item was placed after the address bar, and an address bar with no maximum width pushed every toolbar item into the overflow menu.
- `BrowserWindow` makes its tab's view model in `onAppear`, not in `init` or as a `@State` default. SwiftUI may build the view's value many times, and each view model makes an engine page. Rejected: `@State private var tab = BrowserTabViewModel(...)`.
- `BrowserWindow` wraps its tab in a `NavigationStack` so the toolbar and title also work on iOS, where a toolbar needs one. On macOS it changes nothing visible.
- (Superseded, see above.) Controls live in the window toolbar (`.navigation`, `.principal`, `.primaryAction` placements) rather than a hand-built bar above the page, so each platform lays them out its own way.
- The window title is `navigationTitle`: the page title, else the URL's host, else "New Tab".
- Reload and stop are one button that switches on `isLoading`, as in most browsers. Rejected: two buttons.
- (Superseded: the shortcuts are on `BrowserCommands` now.) Keyboard shortcuts are attached to the buttons (Command-R, Command-[, Command-]). A menu bar with commands, and Command-L to focus the address bar, are left for the app's commands work.
- The address bar text is the typed text while there is any, otherwise the page's URL, computed in the view model. Typed text is dropped on submit, on back, forward and reload, and when the field loses focus. Rejected: copying the page URL into a stored string with `onChange`, which needs a view to keep the two in sync and cannot be tested without one.
- Empty text loads nothing and stays in the field. (Superseded for other text that is not an address: it is now a search, see above.)
- A bare host is loaded over HTTPS, never HTTP. `TypedAddress` treats text as already having a scheme only when it contains `://` or starts with `about:` or `data:`, because `localhost:3000` otherwise parses as scheme `localhost`.
- Named the view model `BrowserTabViewModel` and its view `BrowserTab` although there is only one tab: per-tab engine choice means the unit that owns a page is the tab, and the window will later hold several.
- The view model takes `any Engine` and asks it for a page, so choosing an engine per tab is choosing which engine value to pass.
- Only `BrowserWindow` is public. The app is a thin shell and needs nothing else; a smaller surface is easier to change.
- The fake engine lives in this package's tests, not in `EngineInterface`, until a second package needs it.
