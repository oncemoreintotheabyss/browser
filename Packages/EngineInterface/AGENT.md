# EngineInterface

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

The seam between the app and any browser engine: the protocols an engine conforms to and the app talks to.
It holds no engine, no UI, and no engine-specific type; it never imports WebKit.
It grows only when the app needs something from an engine that it cannot get today.

## Contract

Exposed:

- `Engine`: a `Sendable` value with an `identifier`, a `name`, an optional `symbolName`, and `makePage()`.
  The app holds several and picks one per tab.
  The identifier is a reverse-DNS-style string that never changes once an engine ships; the app matches and stores engines by it.
  The name is for display only.
  The symbol name is an SF Symbol shown in place of the name where space is short.
- `Page`: a `@MainActor`, observable object made by an engine.
  State: `currentURL`, `title`, `isLoading`, `estimatedProgress`, `canGoBack`, `canGoForward`, `lastNavigationFailure`, `icon`.
  Downloads: `downloadsFolder` and `downloadStarted`, both set by the app.
  Links: `linkFollowed`, set by an app that follows them itself.
  Zoom: `zoom`, set by the app.
  Sound and video: `isMediaSuspended`, set by the app.
  Place in the window: `topInset`, set by the app.
  Commands: `load(_:)`, `load(html:baseURL:)`, `reload()`, `stopLoading()`, `goBack()`, `goForward()`, `find(_:direction:)` (async, returns a `FindResult`), `endFind()`.
  Content: `contentView`, `snapshot(of:width:)` (async, a `CGImage` of a region of the page, for tab thumbnails), and `markup()` (async, the shown document as HTML, or `nil` when it is not an HTML page).
- `Download`: a `@MainActor`, observable object an engine makes for a file it saves instead of showing: `sourceURL`, `fileURL`, `bytesReceived`, `expectedBytes`, `state` (`DownloadState`: `inProgress`, `finished`, `failed(String)`, `cancelled`), `cancel()`, `retry()`.
- `DownloadFilename`: the name a download is saved under (`Content-Disposition` per RFC 6266 and 8187, else the URL), `isAttachment(contentDisposition:)`, and `uniqueFileURL(in:)`.
- `PageZoom`: `range` (0.25 to 5) and `limited(_:)`.
- `FindResult` (`matchCount`, `currentMatch`, `none`, and `moving(from:matchCount:direction:)`, the shared rule for stepping between matches) and `FindDirection` (`forward`, `backward`).
- `PageIcon`: a `Sendable`, `Equatable` value, the site icon an engine fetched: its `url` and the image file's `data`.
- `IconLink`: a `<link rel="icon">` or `apple-touch-icon` an engine found, with `isIconRel(_:)`, `pixelSizes`, and `ranked(_:pixelSize:pageURL:)`, which orders the addresses to try; `preferredPixelSize` is the size engines ask for.
- `NavigationFailure`: a `Sendable`, `Equatable` value an engine translates its own errors into: a `reason` (`cancelled`, `cannotConnectToHost`, `cannotFindHost`, `noNetwork`, `other`, `timedOut`, `tlsFailure`), the `url` that failed, and the engine's `description`.

Consumed: nothing from this repo.
Foundation (`URL`), Observation, and SwiftUI (`AnyView`) only.

Who builds against it: engine adapters (`WebKitEngine`, later `SwiftEngine`) conform; the UI package and the app consume.
A change here that breaks a dependent updates that dependent in the same PR.

Deliberately left out until the app needs them: HTTP status of the loaded content, new-window and permission requests, JavaScript dialogs, session restore, access to the history entries themselves, loading requests, and engine configuration (user agent, private browsing).

## Conformance

No upstream suite.
The tests conform a minimal engine to the protocols and use it only through `any Engine` and `any Page`, which is how the app uses every engine.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
