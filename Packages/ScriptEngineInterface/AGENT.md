# ScriptEngineInterface

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

The seam between the rendering engine and a JavaScript engine (milestone E-13, issue #419): what the renderer asks of any script engine, with no type of either side in it.
JavaScriptCore implements it in `JavaScriptCoreEngine`; the project's own engine will implement it in a package of its own.
See "Two seams, not one" in `project/PLAN.md`.

Not here: the DOM bindings (each engine has its own, between it and `DOM`), the event loop (`EventLoop`, whose `ScriptEngine` protocol an engine implements as well), and deciding which `script` elements run (the page's glue).

## Contract

Exposed, all plain data or `@MainActor` protocols:

- `PageScriptEngine`: `makeWindowRealm(console:document:)` makes a realm for one document; `makeWindowRealm(console:)` makes one with no document.
- `ScriptRealm`: `runClassicScript(_:) throws(ScriptError)`, "run a classic script" with "rethrow errors" false: an uncaught exception comes back for the caller to report.
- `ScriptSource`: text, URL, and the line it starts on.
- `ScriptError`: message, URL, line, and column of an uncaught exception.
- `ConsoleMessage`, `ConsoleLevel`, and `ConsoleSink`, where a realm's `console` output goes.
- `DocumentHost`: the page's `DocumentTree` and `Document` node while scripts can run, which an engine's DOM bindings read and change, with `lending(_:_:)` for whoever holds the tree `inout`; and the page's `SelectorParsing` (for `querySelector()`, `matches()`, `closest()`) and `ComputedStyleReading` (for `getComputedStyle()`), and optionally its `TimerScheduling` (for `setTimeout()` and `setInterval()`: the page's event loop says when a timer is due, the engine keeps and runs the handler), and its `FetchHeaderRules` (for the `Headers` class: the Fetch Standard's header name, value, guard, and combining rules, over `HeaderEntry` lists), and its `URLParsing` (for `URL`, `Request`, and `Response.redirect()`: the URL Standard's parser, giving a `ParsedURL`'s `href`, `origin`, the `URL` interface's other attributes, and whether it has credentials, and the interface's setters, which set a `URLAttribute` of the URL an `href` serializes), and its `URLPatternCompiling` (for `URLPattern`: a `CompiledURLPattern` made from a `URLPatternInput`, a string or a `URLPatternInit`, with an optional base URL and `ignoreCase`, giving each `URLPatternComponent`'s pattern string, `hasRegExpGroups`, a `URLPatternMatch` of what it matches, and the proposed `compareComponent(_:with:)` and `generate(_:groups:)`; a `URLPatternFailure` is the script's `TypeError`), and its `ResourceFetching` (for `fetch()`: the page fetches a `ResourceRequest` and calls back once, as a task, with a `ResourceResponse` or nil for a network error), and its `FormEntryEncoding` (for `URLSearchParams` and form bodies: the `application/x-www-form-urlencoded` parser over bytes and serializer over `NameValuePair` lists, and the `multipart/form-data` encoding of `FormDataEntry` lists, giving a `MultipartBody`'s boundary and bytes, and a form submission's `POSTResource` in a `FormEncodingType`, its `enctype`; #3974), and its `MIMETypeParsing` (for a body's `blob()` and `formData()`: Fetch's "extract a MIME type" from a combined `Content-Type` value, giving a `ParsedMIMEType`'s essence, parameters, and serialization; and for `XMLHttpRequest`'s `send()`, an author's `Content-Type` with its charset rewritten to UTF-8), and its `TextEncodings` (for `TextDecoder` and `TextEncoder`: a `TextDecoding` decoder for an encoding's label, which keeps its own state between streaming calls, and UTF-8 encode; and for `XMLHttpRequest`'s text response, the Encoding Standard's "decode", where a byte order mark overrides the label), and its `Base64Encoding` (for `atob()` and `btoa()`: Infra's forgiving-base64 decode and encode), and its `DocumentBaseURLs` (for every URL the bindings resolve: the document base URL of a node's node document in a `DOMTree`, which the page answers with HTML's algorithm, `base` elements included; #3117), and its `TrustedTypesEnforcement` (for `trustedTypes.createPolicy()` and the injection sinks: Content Security Policy's `trusted-types` and `require-trusted-types-for` checks for a document in a `DOMTree`, each a `TrustedTypesCheck` with the `TrustedTypesViolation`s to report; #3153).
- `ResourceRequest`: method, URL, header list, body bytes (nil for none), and the `Request`'s mode, credentials, cache, redirect, referrer, referrer policy, and integrity, as the Fetch Standard's strings, and the use-CORS-preflight and use-URL-credentials flags `XMLHttpRequest` sets, and the `DocumentOrigin` of the document whose window made it (nil for the page's), which an iframe's requests go out from.
  Its `client`, a `ResourceClient`, names that document (#2411): its URL, its policy container's referrer policy, and for a srcdoc document the URL its referrer comes from; `DocumentHost.resourceClient` makes it from the host's document and `DocumentHost.referrerPolicy`, which the page sets.
  `ResourceResponse`: type, status, status text, header list, body bytes, and URL list (`url`, `isRedirected`), and the referrer its request went out with (`requestReferrer`, #2414), which a frame's document gets as `DocumentHost.referrer`, its `document.referrer`.
  `ResourceFetching.fetchSynchronously(_:)` answers before it returns, for a synchronous `XMLHttpRequest`: the page's event loop runs no task meanwhile.
  `ResourceFetching.fetchStreaming(_:completion:)` answers with a `StreamedResourceResponse`, the head (its `body` empty) and a `ResourceBodyReading` the engine reads a `ResourceBodyPiece` at a time (bytes, the end, or a failure) and can cancel, and returns a `ResourceFetchCancelling` for an abort; its default answers through `fetch`, the body as one piece.
  `ResourceFetching.blocksAsMixedContent(_:)` says whether the page blocks a URL as mixed content before a request goes out, for `navigator.sendBeacon()` to return false; its default blocks nothing.
- `CookieStoreAccess`, which a `DocumentHost` optionally carries as `cookieStore` (for the window's `cookieStore`, the Cookie Store API): `get`, `getAll`, `set`, and `delete` take the converted `CookieStoreQuery`, `ScriptCookieInit`, or `ScriptCookieDeletion` and call back once, as a task, with the `ScriptCookie`s or a `CookieStoreRejection` (`securityError` or `typeError`).
  The page runs the method steps and the algorithms (Cookies' `ScriptCookieStore`); the engine only converts arguments and settles promises.
  `observeChanges(_:)` (#3810) is how the engine hears of cookie changes: the page calls its handler as a task with the `ScriptCookieChanges` the window sees, the lists of the `change` event the engine fires; its default reports none.
- `DocumentCookieAccess`, which a `DocumentHost` optionally carries as `documentCookies` (for `document.cookie`): `cookieString(for:)` and `receive(cookieString:for:)` take the document's URL and run the cookie store's non-HTTP algorithms synchronously, as the attribute is.
  The engine decides whether a document is cookie-averse and does not call it for one.
- `FrameLoading`, which a `DocumentHost` optionally carries as `frames` (for an iframe's `src` and `srcdoc`): the engine decides when an iframe navigates and resolves its `src`, and hands the page a `FrameSource` (a URL or `srcdoc` markup) and a `FrameNavigation`.
  The same carries an auxiliary window's navigation (#2438), whose `destination` is "document" rather than "iframe".
  The page fetches the document, asks the navigation's `makeWindow()` for the `FrameWindow` (a realm and a host with no document) that replaces the iframe's window, parses the document into that host running its scripts in that realm, and then calls `finish()`, as a task, which fires the iframe's `load`.
  The host has the services of the parent's; the page replaces those that depend on the document's policy container (#4034), which are `var`s: `fetcher`, `frames`, `scripts`, `computedStyle`, `baseURLs`, `webSockets`, and the Content Security Policy checks.
  A navigation the engine abandoned since gives no window, and its `finish()` does nothing.
  A navigation's `sandboxesOrigin` says the iframe's `sandbox` attribute lacks `allow-same-origin`, so the page gives the document a new opaque origin.
  Its `client` is the iframe's document, as the client of the navigation's request and the document a srcdoc document inherits its referrer policy from.
  Its `referrerPolicy` (#3372) is the request's own, which a hyperlink's `noreferrer` or `referrerpolicy` sets; empty, the request takes its client's.
  Its `blobURLEntry` (#3923) is the blob a `blob:` URL named when the engine parsed it, for the page to put on the request, so revoking the URL afterwards does not stop the navigation; a `ScriptElementPreparation` has the same for its `src`.
  Its `post` (#3974), a `POSTResource`, is the body and `Content-Type` a form's POST sends, which the page puts on the request with the method `POST`; nil, the request is a GET.
- `ScriptElementLoading`, which a `DocumentHost` optionally carries as `scripts` (for the `script` elements a script inserts, #2363): when a `script` element that has not already started becomes connected, the engine hands the page a `ScriptElementPreparation`, with the element and its `src` parsed against the document's base URL.
  Its `sourceText`, when not nil, is what an inline script runs and Content Security Policy checks in place of its child text content: what the default Trusted Types policy made of it (#3927).
  The page decides from the element's attributes whether it runs, runs an inline script at once or fetches an external one, runs it through the preparation's `run(_:)` in the element's realm, and fires `load` or `error` through it as a task.
  Scripts the parser inserts, and those `innerHTML` and `DOMParser` make, are already started, so the engine never hands them over.
- `StyleDeclarationParsing`, which a `DocumentHost` optionally carries as `styleDeclarations` (for `element.style` and `CSS.supports()`): a block's text as `StyleDeclaration`s (longhand or custom property, serialized value, `isImportant`), the declarations setting one property gives (nil when invalid), a property's longhands, `getPropertyValue()` over a block, the block serialized, and both forms of `CSS.supports()`.
  The engine keeps the declarations in the element's `style` attribute and rewrites it after each change, so the attribute is the only state.
- `HTMLSanitizing`, which a `DocumentHost` optionally carries as `sanitizing` (for the `Sanitizer` class, #2676): the built-in safe default as a `SanitizerDictionary`, and "configure a sanitizer" from a `SanitizerDictionary` the engine converted per Web IDL, giving a `ScriptSanitizer`, or nil for the constructor's `TypeError`; and for `setHTML()` and its kin (#2677), the HTML parser's `HTMLSanitizerConfiguration` from a dictionary, safe or unsafe, or nil when it is not valid.
  A `ScriptSanitizer` is one `Sanitizer` object's configuration: `configuration` is what `get()` returns, and each method is the `Sanitizer` method of its name, saying whether it changed the configuration.
  `SanitizerItem` is an element or attribute name, a string or a dictionary with its namespace; `SanitizerElementDictionary` adds an element's own attribute lists; a processing instruction is its target.
  The page runs the configuration's algorithms (WebSecurity's `SanitizerConfig`); the engine only converts dictionaries and orders `get()`'s members.
- `ImageDecoding`, which a `DocumentHost` optionally carries as `images` (for the images `img` elements fetch, #2435): the natural size, an `ImageNaturalSize` in CSS pixels, of the image a response's body holds, sniffed with its `Content-Type`, or nil when it does not decode, which fires `error`; and its pixels (#2507), `ImagePixels`: width, height, and 8-bit sRGB RGBA, not premultiplied, rows packed, as a 2D canvas that draws the image reads them back.
- `WebSocketConnecting`, which a `DocumentHost` optionally carries as `webSockets` (for the `WebSocket` class, #3280): the engine runs the constructor's steps and hands the page a `WebSocketRequest` (the `ws:` or `wss:` URL, the subprotocols, and the client), with the document whose Content Security Policy the connection's fetch is checked against, and a `WebSocketClient`; the page returns a `WebSocketConnection` to send a `WebSocketMessage` (text or binary) on and to close.
  The page tells the client when the connection is established, each message, a failure, the close (code, reason, and whether it was clean), and the `SecurityPolicyViolation`s its fetch found; the engine queues a task for each, so the page may call it at any time, even before `connect` returns.
  Without one, every connection fails.
- `WindowGeometryReading`, which a `DocumentHost` optionally carries as `windowGeometry` (for the window's `innerWidth`, `scrollY`, `outerHeight`, `screenX`, `screen`, `devicePixelRatio`, and their kin, #3344): the `WindowGeometry` of a document's window as it is now, in CSS pixels: its `ViewportGeometry` (size with scrollbars, and scroll position), its `WindowFrame` on the screen, its `ScreenGeometry` (size, available size, color depth), and its device pixel ratio.
  The engine asks on each read, so a resize or a scroll counts at once.
- `ContentSecurityPolicyDelivery`, which a `DocumentHost` optionally carries as `policyDelivery` (for HTML's nonce hiding, #3634): whether a document's CSP list contains a header-delivered policy, which the engine asks when an element with a `nonce` is inserted into it.
  Without one, no policy came in a header, and no nonce is hidden.
- `EventHandlerAttributeChecking`, which a `DocumentHost` optionally carries as `eventHandlerAttributes` (#3687): Content Security Policy's "should element's inline behavior be blocked" for an event handler content attribute, type "script attribute", which the engine asks in the attribute's change steps with the element, the attribute's name, and its value, giving an `InlineBehaviorCheck` (blocked, and the violations the engine fires in a task).
  A blocked attribute leaves the handler as it was; without one, every handler's text is taken.
- `InlineStyleChecking`, which a `DocumentHost` optionally carries as `inlineStyles` (#3968): the same check for a `style` element's text and a `style` attribute, which the engine asks as each is set, saying which ones the parser set, since a later `<meta>` policy does not apply to those.
  The page keeps what it blocked for its cascade, and the engine tells it when a script's `element.style` makes an attribute apply again.
  Without one, every inline style applies, and `style` elements fire no `load` or `error`.
- `SecurityPolicyViolationReporting`, which the engine gives a `DocumentHost` as its weak `violationReporting` (#3676): the page reports the `SecurityPolicyViolation`s it finds outside the engine (preparing the document's `script` elements, #3660), and the engine fires a `securitypolicyviolation` event at the document for each, in a task.
  Until the engine sets it, the page has nowhere to report them.
- `ScriptElementEvents`, which the engine gives a `DocumentHost` as its weak `scriptElementEvents` (#3707): the page fires `error` at a `script` element the parser inserted and the page runs, when its result is null (a failed fetch, or one the page's Content Security Policy blocked), and the engine fires it in a task.
  A script a script inserts has its `ScriptElementPreparation` for this instead.
- `CryptographicNonces`, which the engine gives a `DocumentHost` as its weak `cryptographicNonces` (#3686): the page reads an element's [[CryptographicNonce]] for its Content Security Policy checks, since nonce hiding empties the `nonce` attribute; nil when no change reached the slot, so the attribute still holds it.
  It reads no tree, so the page may ask while the parser holds it.

Consumed: `DOMTree`, `NodeID`, `DOMError`, and `ElementSelector` from `DOM`; `DocumentTree` from `DocumentParser`; `HTMLSanitizerConfiguration` from `HTMLParser`.

## Conformance

None of its own: the engines' packages and the page glue are tested against what scripts do.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
