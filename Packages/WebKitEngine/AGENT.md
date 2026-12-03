# WebKitEngine

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The adapter that puts the system's WebKit behind `EngineInterface`, using WebKit's SwiftUI API (`WebPage` and `WebView`).
It is the bootstrap engine and the reference to compare the Swift engine against.
It holds no browser UI and no logic beyond translating the contract to WebKit; nothing outside this package should import WebKit to show a page.

## Contract

Exposed: `WebKitEngine`, an `Engine` named "WebKit". Its pages are `any Page`; the concrete page type is internal.

Consumed: `Engine` and `Page` from `EngineInterface`; `WebPage` from WebKit and `WebView` from its SwiftUI overlay.

Do not write against WebKit from memory. The API in use is the one in the installed SDK:

- `WebPage`: `$(xcrun --sdk macosx --show-sdk-path)/System/Library/Frameworks/WebKit.framework/Modules/WebKit.swiftmodule/arm64e-apple-macos.swiftinterface`
- `WebView` and the `webView…` view modifiers: the `_WebKit_SwiftUI.framework` interface under `System/Cryptexes/OS/System/Library/Frameworks/` in the same SDK.

## Conformance

No upstream suite. The tests drive a real `WebPage` through `any Page` only, loading the HTML files in `Tests/Fixtures/` by file URL, so they need no network. They wait on observable state with a timeout rather than sleeping for a fixed time.

## Decisions

Newest first.

- No AppKit, no UIKit, no `WKWebView`: everything the contract needs is in `WebPage` and `WebView`. Nothing was found that the SwiftUI API cannot do for the current contract.
- Back and forward load the neighboring `BackForwardList` item (`backList.last`, `forwardList.first`) with `WebPage.load(_:)`. `WebPage` has no `goBack()` or `goForward()` in the macOS 27.2 SDK. `canGoBack` and `canGoForward` are whether those lists are empty.
- `WebKitPage` stores no state of its own; every property forwards to `WebPage`, which is `Observable`. Rejected: an `@Observable` page that copies state out of `WebPage.navigations`, which would duplicate state and lag behind it.
- The async sequences that `WebPage.load` and `reload` return are discarded. Navigation errors arrive there, and the contract has no way to report them yet; add it to `EngineInterface` first.
- `WebPage()` is made with the default configuration: default persistent data store, no navigation decider, no dialog presenter. JavaScript dialogs, new-window requests, and downloads are therefore handled by WebKit's defaults or dropped, until the contract covers them.
- `contentView` is a plain `WebView(webPage)` with no modifiers. Swipe-to-navigate, magnification, and link previews stay at WebKit's defaults; the app can ask for them through the contract later.
- Tests find fixtures from `#filePath` rather than bundling them as resources, so fixtures live in `Tests/Fixtures/` as the root `AGENT.md` asks, outside the test target's folder.
- `WebKitPage` is internal. The app must not be able to reach the `WebPage`; if it could, engine-specific code would leak across the seam.
