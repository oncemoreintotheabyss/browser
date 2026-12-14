# WebKitEngine

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

The adapter that puts the system's WebKit behind `EngineInterface`, using WebKit's SwiftUI API (`WebPage` and `WebView`).
It is the bootstrap engine and the reference to compare the Swift engine against.
It holds no browser UI and no logic beyond translating the contract to WebKit; nothing outside this package should import WebKit to show a page.

## Contract

Exposed: `WebKitEngine`, an `Engine` named "WebKit" with the identifier `io.github.oncemoreintotheabyss.WebKitEngine`, which saved sessions store and so must never change.
Its pages are `any Page`; the concrete page type is internal.

Consumed: `Engine`, `Page`, `PageIcon`, and `IconLink` from `EngineInterface`; `WebPage` from WebKit and `WebView` from its SwiftUI overlay.

Do not write against WebKit from memory.
The API in use is the one in the installed SDK:

- `WebPage`: `$(xcrun --sdk macosx --show-sdk-path)/System/Library/Frameworks/WebKit.framework/Modules/WebKit.swiftmodule/arm64e-apple-macos.swiftinterface`
- `WebView` and the `webView…` view modifiers: the `_WebKit_SwiftUI.framework` interface under `System/Cryptexes/OS/System/Library/Frameworks/` in the same SDK.

## Conformance

No upstream suite.
The tests drive a real `WebPage` through `any Page` only, loading the HTML files in `Tests/Fixtures/` by file URL, so they need no network.
They wait on observable state with a timeout rather than sleeping for a fixed time.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
