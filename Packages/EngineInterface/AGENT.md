# EngineInterface

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The seam between the app and any browser engine: the protocols an engine conforms to and the app talks to.
It holds no engine, no UI, and no engine-specific type; it never imports WebKit.
It grows only when the app needs something from an engine that it cannot get today.

## Contract

Exposed:

- `Engine`: a `Sendable` value with an `identifier`, a `name`, and `makePage()`. The app holds several and picks one per tab. The identifier is a reverse-DNS-style string that never changes once an engine ships; the app matches and stores engines by it. The name is for display only.
- `Page`: a `@MainActor`, observable object made by an engine. State: `currentURL`, `title`, `isLoading`, `estimatedProgress`, `canGoBack`, `canGoForward`, `lastNavigationFailure`, `icon`. Downloads: `downloadsFolder` and `downloadStarted`, both set by the app. Zoom: `zoom`, set by the app. Commands: `load(_:)`, `reload()`, `stopLoading()`, `goBack()`, `goForward()`, `find(_:direction:)` (async, returns a `FindResult`), `endFind()`. Content: `contentView`.
- `Download`: a `@MainActor`, observable object an engine makes for a file it saves instead of showing: `sourceURL`, `fileURL`, `bytesReceived`, `expectedBytes`, `state` (`DownloadState`: `inProgress`, `finished`, `failed(String)`, `cancelled`), `cancel()`, `retry()`.
- `DownloadFilename`: the name a download is saved under (`Content-Disposition` per RFC 6266 and 8187, else the URL), `isAttachment(contentDisposition:)`, and `uniqueFileURL(in:)`.
- `PageZoom`: `range` (0.25 to 5) and `limited(_:)`.
- `FindResult` (`matchCount`, `currentMatch`, `none`, and `moving(from:matchCount:direction:)`, the shared rule for stepping between matches) and `FindDirection` (`forward`, `backward`).
- `PageIcon`: a `Sendable`, `Equatable` value, the site icon an engine fetched: its `url` and the image file's `data`.
- `IconLink`: a `<link rel="icon">` or `apple-touch-icon` an engine found, with `isIconRel(_:)`, `pixelSizes`, and `ranked(_:pixelSize:pageURL:)`, which orders the addresses to try; `preferredPixelSize` is the size engines ask for.
- `NavigationFailure`: a `Sendable`, `Equatable` value an engine translates its own errors into: a `reason` (`cancelled`, `cannotConnectToHost`, `cannotFindHost`, `noNetwork`, `other`, `timedOut`, `tlsFailure`), the `url` that failed, and the engine's `description`.

Consumed: nothing from this repo. Foundation (`URL`), Observation, and SwiftUI (`AnyView`) only.

Who builds against it: engine adapters (`WebKitEngine`, later `SwiftEngine`) conform; the UI package and the app consume.
A change here that breaks a dependent updates that dependent in the same PR.

Deliberately left out until the app needs them: HTTP status of the loaded content, new-window and permission requests, JavaScript dialogs, session restore, snapshots, access to the history entries themselves, loading HTML strings or requests, and engine configuration (user agent, private browsing).

## Conformance

No upstream suite. The tests conform a minimal engine to the protocols and use it only through `any Engine` and `any Page`, which is how the app uses every engine.

## Decisions

Newest first.

- `IconLink.ranked` takes `includesVector` (default `false`, so existing callers are unchanged), for an engine that can turn an SVG icon into a bitmap itself (issue 485): vector icons then come first, since they fit any size, and the engine hands the app the bitmap in `PageIcon.data`, keeping `url` the SVG's. `isVector` is public so such an engine can tell which candidates to draw. The app still decodes only bitmaps.
- Page zoom (issue 509) is one settable property, `Page.zoom`, where 1 is the page's own size. Zooming lays the page out again at the width it then has, as CSS `zoom` on the root element does, rather than scaling a picture of it, so text rewraps. The page keeps its zoom across navigations; the app decides per-site zoom and sets it as the site changes. The steps (Command-plus and Command-minus) are the app's; only the range is here, so no engine draws a page at a size the others refuse. Rejected: zoom-in and zoom-out commands on `Page` (steps are a UI choice) and an engine-side per-site memory (the app owns what is remembered).
- Find in page (issue 508) is one command, `find(_:direction:) async -> FindResult`, plus `endFind()`: the page keeps the text and the current match, so the same text again steps to the next or previous match, and new text starts over. Matching ignores case; every match is highlighted and the current one scrolled into view. `async` because WebKit answers asynchronously; the result is returned rather than kept as observable state, since only the find bar that asked needs it. The stepping rule (`FindResult.moving`) is here so both engines wrap alike. Rejected: separate `findNext()` and `findPrevious()` commands (the page would need the text anyway, and a find bar sends the text every time), and options such as whole words or case-sensitive (not asked for; add a parameter when they are).
- Downloads (issue 366): a page reports each download it starts by calling `downloadStarted`, a closure the app sets, with a `Download` object whose progress and state are observable and which it can cancel and retry. A closure, not observable state, because a download is an event the app must not miss even when two start between observations, and the download outlives the page (a closed tab's download goes on). The app sets `downloadsFolder`; the engine names the file with `DownloadFilename`, which both engines share so they name files alike and never leave the folder (path separators and leading dots are dropped), and saves under a name not yet taken ("report 2.pdf"). Rejected: a list of downloads on `Page` (it would have to be emptied, and closing the tab would lose it), a download manager in the contract (keeping and listing downloads is the app's job), and resuming a download where it stopped (`retry()` starts over; neither engine can resume yet).
- The site icon is `Page.icon`, a `PageIcon` holding the fetched image's bytes, not a URL for the app to fetch (issue 364): the icon must come through the engine's own fetching (its cookies, cache, and network rules), as the page did. The app decodes the bytes at the size and scale it shows them, so one icon serves the tab, the bookmarks, and the history. Which icon to fetch is ranked here, `IconLink.ranked`, so both engines pick alike: sized icons at least `preferredPixelSize` (64 pixels, a 16-point icon at 3x or a 32-point one at 2x) smallest first, then smaller ones largest first, then unsized ones in document order, then `/favicon.ico`; an Apple touch icon without `sizes` counts as 180. SVG icons are left out unless an engine can draw them (`includesVector`, below). Rejected: a list of candidates on `Page` with a fetch command (the app would carry the engine's fetching logic), and the app passing its display scale to the engine (the bytes of an ICO or a large PNG already serve every scale).
- `Engine.identifier` is a `String` in reverse-DNS style (`io.github.oncemoreintotheabyss.WebKitEngine`), named `identifier`, not `id`. Saved sessions store it, so it must outlive renames of the display `name` and of the Swift type. Rejected: `Identifiable` (an `any Engine` existential still does not conform, so `ForEach` gains nothing, and `id` reads as a per-instance identity rather than a per-engine one), a UUID (unreadable in a stored session and easy to paste wrong), and an enum of known engines (the contract cannot list engines that do not exist yet). Two values of the same engine type share an identifier, so it identifies the engine, not the value.
- `NavigationFailure.Reason` has `cannotConnectToHost` beyond the cases the task asked for (cannot find host, no network, timed out, TLS failure, cancelled, other). A server that is down is one of the commonest failures and reads differently from a name that does not resolve. Everything rarer is `other`, told apart only by `description`; add a case when the app needs to act on it differently, not before.
- A stopped navigation is reported, as `Reason.cancelled`, rather than hidden by the engine. The engine cannot know whether the app wants to react to a stop; the app decides not to show it as an error. Rejected: leaving `lastNavigationFailure` `nil` on cancel.
- `NavigationFailure` carries the URL that failed. After a failed navigation an engine's `currentURL` is still the previous content's (or `nil`), so `reload()` would not retry the failure; the app retries by loading `failure.url`. Rejected: a `retry()` command on `Page`, which every engine would implement the same way.
- `NavigationFailure` is a struct with a `reason` enum, a `url`, and a `description`, not an enum with an `other(description:)` case. Every failure has a URL and an engine description worth showing, not only the unclassified ones. It does not conform to `Error`: nothing throws it.
- Navigation failure is state, `Page.lastNavigationFailure`, set when a navigation fails and reset to `nil` when the next one starts. Rejected: `async throws` navigation commands (would miss failures of navigations the page starts itself, such as a followed link, and the commands are synchronous by an earlier decision) and an event stream (see the decision on `Page` state below).
- `Page` state is read-only properties on an `Observable` class-bound protocol, not an `AsyncSequence` of events or a separate state struct. Rejected: event streams (every consumer would rebuild the same state from them) and a value snapshot (loses fine-grained SwiftUI invalidation). Observation gives SwiftUI per-property tracking for free and works through `any Page`.
- `contentView` is `AnyView`, not an associated type. The app holds pages from different engines in one collection, so it works with `any Page`; an associated view type would have to be erased at every use site anyway. Rejected: `associatedtype Content: View`.
- `Engine` and `Page` are two protocols: the engine is a cheap `Sendable` descriptor and factory, the page is the stateful object. Rejected: one protocol where the engine is the page (no natural thing to list in an engine picker, and choosing an engine would mean making a page).
- `Page` is `@MainActor` as a whole; `Engine` is not, only `makePage()` is. Page state drives UI. An engine descriptor is plain data that can be listed or stored from anywhere.
- Navigation commands are synchronous and return nothing; outcomes show up as state changes. Rejected: `async throws` commands, because nothing in the app needs the result yet. Failure reporting is left out, not designed away.
- `goBack()` and `goForward()` do nothing when there is nowhere to go, rather than trapping or throwing, so a stale button press is harmless.
- `load(_:)` takes a `URL`. Turning typed text into a URL is the UI's job, not the engine's, so every engine gets the same address bar behavior.
- Named `Page`, not `Tab` or `EnginePage`: a tab is an app concept that may later swap its page for one from another engine.
