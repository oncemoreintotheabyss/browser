# WebKitEngine

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The adapter that puts the system's WebKit behind `EngineInterface`, using WebKit's SwiftUI API (`WebPage` and `WebView`).
It is the bootstrap engine and the reference to compare the Swift engine against.
It holds no browser UI and no logic beyond translating the contract to WebKit; nothing outside this package should import WebKit to show a page.

## Contract

Exposed: `WebKitEngine`, an `Engine` named "WebKit" with the identifier `io.github.oncemoreintotheabyss.WebKitEngine`, which saved sessions store and so must never change. Its pages are `any Page`; the concrete page type is internal.

Consumed: `Engine`, `Page`, `PageIcon`, and `IconLink` from `EngineInterface`; `WebPage` from WebKit and `WebView` from its SwiftUI overlay.

Do not write against WebKit from memory. The API in use is the one in the installed SDK:

- `WebPage`: `$(xcrun --sdk macosx --show-sdk-path)/System/Library/Frameworks/WebKit.framework/Modules/WebKit.swiftmodule/arm64e-apple-macos.swiftinterface`
- `WebView` and the `webView…` view modifiers: the `_WebKit_SwiftUI.framework` interface under `System/Cryptexes/OS/System/Library/Frameworks/` in the same SDK.

## Conformance

No upstream suite. The tests drive a real `WebPage` through `any Page` only, loading the HTML files in `Tests/Fixtures/` by file URL, so they need no network. They wait on observable state with a timeout rather than sleeping for a fixed time.

## Decisions

Newest first.

- SVG site icons (issue 485): the system's image decoders cannot read SVG, so `WebKitVectorIcon` has the page draw one: an `Image` decoded in the `defaultClient` world, drawn on a canvas of `IconLink.preferredPixelSize` and read back with `toDataURL("image/png")`. Vector icons are ranked first (`includesVector`). An SVG from another origin without CORS taints the canvas, and so does a `file:` one; then the next candidate is tried. Seen while building it: `URL(string:)` encodes a `data:` URL that has spaces again, `%3C` becoming `%253C`, so icon `href`s go through `url(fromHref:)`, which encodes only the spaces. On CI's virtual machines (macOS 27.0.1) no canvas can be read back (`toDataURL` gives `"data:,"`), so there the next icon is used; the tests check for that first (`CanvasEncoding`) and expect a drawn icon only where a canvas works, as a known issue elsewhere.
- Downloads carry WebKit's cookies (issue 506): each fetch uses a fresh ephemeral session holding a copy of `WKWebsiteDataStore.default()`'s cookies (`WebKitCookieSession`), the store a default `WebPage` uses, so a file behind a login downloads. A download link's navigation action gives its `URLRequest`, which is fetched as is (method, body, headers); a response WebKit cannot show gives only its URL, so that one is fetched again as a GET, and a download that answers a form POST is still fetched wrongly. Cookies the download's response sets stay in the copy. Rejected: sharing one session (the copy would go stale) and a `.download` policy (the SwiftUI API hands its owner no `WKDownload`).
- Downloads (issue 366): the page's `WebPage` gets a navigation decider (`WebKitNavigationDecider`) that cancels a navigation whose action has `shouldPerformDownload` (a `download` attribute) or whose response WebKit cannot show or marks as an attachment, and starts a `WebKitDownload` instead. The SwiftUI API hands its owner no `WKDownload` (a `.download` policy would download into nowhere the app can see), so the file is fetched again with a `URLSessionDownloadTask`: one more request (now with WebKit's cookies and, for a download link, the page's own request; see above). Rejected: AppKit or `WKWebView`'s download delegate. The cancelled navigation ends with `WebKitErrorDomain` 102 (frame load interrupted), which is not reported as a failure. `WebKitDownloadStarter` reserves the file name with an empty file at once, so two downloads of the same name never pick the same file; an HTTP error status fails the download rather than saving the error page.
- The page's default configuration now has a navigation decider; it allows every navigation that is not a download.
- Site icons (issue 364): when a navigation finishes, `WebKitIconLoader` reads the document's `<link>` elements with `callJavaScript` in the `defaultClient` content world (so page scripts cannot see or change the call), ranks them with `IconLink.ranked`, and fetches them in turn until one decodes as an image (ImageIO). The fetch is `URLSession`, since `WebPage` has no API to fetch a resource through WebKit's own networking: a fresh ephemeral session with a copy of WebKit's cookies (`WebKitCookieSession`, issue 486), so an icon behind a login loads; it still skips WebKit's cache. Rejected: `fetch()` from the page's JavaScript (cross-origin icons on a CDN fail CORS) and AppKit or `WKWebView` routes. The previous icon stays until the next document finishes, so a same-site navigation does not flash an empty icon. A newer navigation cancels an icon fetch still under way.
- The engine identifier is the repo's reverse-DNS prefix (the same as the app's bundle identifier's) plus the package name, `io.github.oncemoreintotheabyss.WebKitEngine`. It names this adapter, not WebKit itself: a different WebKit adapter would be a different engine. Rejected: `com.apple.WebKit` (not ours to claim).
- Errors are classified by `URLError.Code` when the underlying error is a `URLError`, and are `other` with WebKit's `localizedDescription` otherwise (for example `WebKitErrorDomain` 103, a restricted port). The failing URL is read from the error's `NSURLErrorFailingURLErrorKey` user info, which both domains fill in. Observed in the macOS 27.2 SDK by loading unreachable URLs: a failed load throws `WebPage.NavigationError.failedProvisionalNavigation` wrapping an `NSError`; a missing file is `NSURLErrorDomain` -1100, a stop is -999, a bad certificate is -1202. `WebPage.NavigationError`'s other cases (`invalidURL`, `pageClosed`, `webContentProcessTerminated`) become `other` with a description written here, since they carry none.
- `lastNavigationFailure` is also cleared synchronously in `load`, `reload`, `goBack`, and `goForward`, not only when the watcher sees `startedProvisionalNavigation`, so a retry never shows the old failure for a moment.
- `WebKitPage` watches `WebPage.navigations` in one long-lived task to learn of failures, and is now `@Observable` with one stored property, `lastNavigationFailure`; every other property still forwards to `WebPage`. `navigations` covers every navigation, including followed links; it ends by throwing when one fails, and can be subscribed to again, so the watcher loops. It ends without throwing when its task is cancelled, which the page does in an `isolated deinit`; the task holds the `WebPage` and only a weak reference to the page. Rejected: consuming the sequence each `load` and `reload` returns, which never sees a failed link click.
- No AppKit, no UIKit, no `WKWebView`: everything the contract needs is in `WebPage` and `WebView`. Nothing was found that the SwiftUI API cannot do for the current contract.
- Back and forward load the neighboring `BackForwardList` item (`backList.last`, `forwardList.first`) with `WebPage.load(_:)`. `WebPage` has no `goBack()` or `goForward()` in the macOS 27.2 SDK. `canGoBack` and `canGoForward` are whether those lists are empty.
- `WebKitPage` stores no state of its own; every property forwards to `WebPage`, which is `Observable`. Rejected: an `@Observable` page that copies state out of `WebPage.navigations`, which would duplicate state and lag behind it.
- The async sequences that `WebPage.load` and `reload` return are still discarded; failures are read from `WebPage.navigations` instead (see the newer decisions above).
- `WebPage()` is made with the default configuration: default persistent data store and no dialog presenter (the navigation decider for downloads came later, see above). JavaScript dialogs and new-window requests are handled by WebKit's defaults or dropped, until the contract covers them.
- `contentView` is a plain `WebView(webPage)` with no modifiers. Swipe-to-navigate, magnification, and link previews stay at WebKit's defaults; the app can ask for them through the contract later.
- Tests find fixtures from `#filePath` rather than bundling them as resources, so fixtures live in `Tests/Fixtures/` as the root `AGENT.md` asks, outside the test target's folder.
- `WebKitPage` is internal. The app must not be able to reach the `WebPage`; if it could, engine-specific code would leak across the seam.
